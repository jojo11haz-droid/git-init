// Calendar link sync: a clinician pastes the private calendar (iCal) link that
// their booking software gives them (Jane, Cliniko, Owl Practice, Google…),
// and Between reads the next two weeks of it to fill each client's next
// session. Only first names (matched against their own caseload) and dates
// are used; nothing else from the calendar is kept. The link itself is a
// secret (it shows their whole schedule), so it is stored encrypted.
import crypto from 'crypto';
import dns from 'dns';
import net from 'net';

// ---- Encryption of the stored link (AES-256-GCM) ----
// The key comes from FIELD_ENCRYPTION_KEY when set (recommended), else is
// derived from the database URL so a copy of the table alone can't be read.
function key() {
  const base = process.env.FIELD_ENCRYPTION_KEY || ('btw-cal:' + (process.env.DATABASE_URL || 'local'));
  return crypto.createHash('sha256').update(base).digest();
}
export function encryptLink(plain) {
  const iv = crypto.randomBytes(12);
  const c = crypto.createCipheriv('aes-256-gcm', key(), iv);
  const enc = Buffer.concat([c.update(String(plain), 'utf8'), c.final()]);
  return 'v1:' + Buffer.concat([iv, c.getAuthTag(), enc]).toString('base64');
}
export function decryptLink(stored) {
  if (typeof stored !== 'string' || !stored.startsWith('v1:')) return null;
  try {
    const buf = Buffer.from(stored.slice(3), 'base64');
    const d = crypto.createDecipheriv('aes-256-gcm', key(), buf.subarray(0, 12));
    d.setAuthTag(buf.subarray(12, 28));
    return Buffer.concat([d.update(buf.subarray(28)), d.final()]).toString('utf8');
  } catch { return null; }
}

// ---- Checking a link before it is saved or fetched ----
// Returns a normalised https URL, or throws an Error with a user message.
export function normaliseLink(raw) {
  let s = String(raw || '').trim();
  if (!s) throw new Error('Paste your calendar link first.');
  if (s.length > 2000) throw new Error('That link is too long to be a calendar link.');
  if (/^webcals?:\/\//i.test(s)) s = s.replace(/^webcals?:\/\//i, 'https://');
  let u;
  try { u = new URL(s); } catch { throw new Error("That doesn't look like a calendar link. Copy the whole link that starts with https:// or webcal://."); }
  if (u.protocol !== 'https:') throw new Error("That doesn't look like a calendar link. Copy the whole link that starts with https:// or webcal://.");
  if (u.username || u.password || (u.port && u.port !== '443')) throw new Error('That link can’t be used. Copy the calendar link exactly as your booking software gives it.');
  return u.toString();
}

function isPrivateIp(ip) {
  if (net.isIPv4(ip)) {
    const [a, b] = ip.split('.').map(Number);
    return a === 0 || a === 10 || a === 127 || (a === 100 && b >= 64 && b <= 127) || (a === 169 && b === 254)
      || (a === 172 && b >= 16 && b <= 31) || (a === 192 && b === 168) || a >= 224;
  }
  const v = ip.toLowerCase();
  if (v === '::1' || v === '::') return true;
  if (v.startsWith('fc') || v.startsWith('fd') || v.startsWith('fe80')) return true;
  const m = v.match(/^::ffff:(\d+\.\d+\.\d+\.\d+)$/);
  return m ? isPrivateIp(m[1]) : false;
}
async function assertPublicHost(hostname) {
  hostname = String(hostname || '').replace(/^\[|\]$/g, '');
  if (!hostname) throw new Error('That link can’t be used.');
  if (net.isIP(hostname)) { if (isPrivateIp(hostname)) throw new Error('That link can’t be used.'); return; }
  if (/^(localhost|.*\.local|.*\.internal)$/i.test(hostname)) throw new Error('That link can’t be used.');
  const addrs = await dns.promises.lookup(hostname, { all: true });
  if (!addrs.length || addrs.some(a => isPrivateIp(a.address))) throw new Error('That link can’t be used.');
}

// A link that is well formed and points at a public host, ready to save.
export async function checkLink(raw) {
  const link = normaliseLink(raw);
  await assertPublicHost(new URL(link).hostname);
  return link;
}

const MAX_BYTES = 5 * 1024 * 1024;
// Fetch the calendar text: public https hosts only (each redirect checked),
// 10 seconds and 5 MB at most.
export async function fetchCalendar(link) {
  let url = normaliseLink(link);
  for (let hop = 0; hop < 4; hop++) {
    const u = new URL(url);
    await assertPublicHost(u.hostname);
    const res = await fetch(url, { redirect: 'manual', signal: AbortSignal.timeout(10000), headers: { 'User-Agent': 'Between calendar sync', Accept: 'text/calendar, text/plain, */*' } });
    if (res.status >= 300 && res.status < 400 && res.headers.get('location')) {
      url = normaliseLink(new URL(res.headers.get('location'), url).toString());
      continue;
    }
    if (res.status === 401 || res.status === 403 || res.status === 404 || res.status === 410) throw new Error('Your booking software refused that link. It may have been reset: copy a fresh calendar link and connect again.');
    if (!res.ok) throw new Error('Your calendar could not be reached just now. Between will try again later.');
    const reader = res.body.getReader();
    const chunks = []; let size = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > MAX_BYTES) { try { reader.cancel(); } catch {} throw new Error('That calendar is too large to read.'); }
      chunks.push(value);
    }
    const text = Buffer.concat(chunks.map(c => Buffer.from(c))).toString('utf8');
    if (!/BEGIN:VCALENDAR/.test(text)) throw new Error("That link didn't return a calendar. Check that you copied the calendar (iCal) link.");
    return text;
  }
  throw new Error('Your calendar could not be reached just now. Between will try again later.');
}

// ---- Reading events ----
// The date (YYYY-MM-DD) each upcoming event falls on, with its title. Times in
// UTC are put in the clinic's time zone; times with their own TZID keep their
// own date. Cancelled events are left out.
export function readEvents(text, { timeZone = 'America/Toronto', fromDay, toDay } = {}) {
  const lines = String(text).replace(/\r?\n[ \t]/g, '').split(/\r?\n/);
  const out = []; let ev = null;
  const dayInZone = (d) => new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(d);
  for (const l of lines) {
    if (l.startsWith('BEGIN:VEVENT')) { ev = {}; continue; }
    if (l.startsWith('END:VEVENT')) {
      if (ev && ev.day && ev.summary && !ev.cancelled && (!fromDay || ev.day >= fromDay) && (!toDay || ev.day <= toDay)) out.push({ day: ev.day, summary: ev.summary });
      ev = null; continue;
    }
    if (!ev) continue;
    let m = l.match(/^SUMMARY[^:]*:(.*)$/);
    if (m) { ev.summary = m[1].replace(/\\([,;\\])/g, '$1').replace(/\\n/gi, ' ').slice(0, 300); continue; }
    if (/^STATUS:CANCELLED/i.test(l)) { ev.cancelled = true; continue; }
    m = l.match(/^DTSTART([^:]*):(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})(Z)?)?/);
    if (m) {
      if (m[8]) ev.day = dayInZone(new Date(Date.UTC(+m[2], +m[3] - 1, +m[4], +m[5], +m[6], +m[7])));
      else ev.day = `${m[2]}-${m[3]}-${m[4]}`;
    }
  }
  return out;
}

const fold = s => String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');
// Match events to people on the caseload by first name. Returns, for each
// matched person, the earliest upcoming day, plus how many events named no one.
export function matchEvents(events, patients) {
  const byFirst = new Map();
  for (const p of patients) {
    if (p.left_at) continue;
    const first = fold(String(p.display_name || '').trim().split(/\s+/)[0]).replace(/[^\p{L}'’-]/gu, '');
    if (first.length < 2) continue;
    if (!byFirst.has(first)) byFirst.set(first, []);
    byFirst.get(first).push(p);
  }
  const next = new Map(); let unmatched = 0;
  for (const ev of events.slice().sort((a, b) => a.day.localeCompare(b.day))) {
    const words = fold(ev.summary).split(/[^\p{L}'’-]+/u).filter(Boolean);
    const hit = words.map(w => byFirst.get(w)).find(Boolean);
    if (!hit) { unmatched++; continue; }
    for (const p of hit) if (!next.has(p.id)) next.set(p.id, { patient: p, day: ev.day });
  }
  return { matches: [...next.values()], unmatched };
}
