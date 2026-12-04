// Opening a clinic's export on the server: the one zip their booking software
// sends (Jane's batch chart export, Cliniko's, or a folder they zipped
// themselves). It holds the charts (PDFs or images) and usually a spreadsheet
// listing whose chart each file is. This works out, for each chart, who the
// patient is. No outside library: zip entries are read from the central
// directory and inflated with zlib; an Excel sheet's first tab is read from its
// XML.
import zlib from 'zlib';

export const CHART_RE = /\.(pdf|jpe?g|png|webp)$/i;
export const SHEET_RE = /\.(csv|xlsx|xlsm)$/i;
const ENTRY_MAX = 20 * 1024 * 1024;

export function chartMime(name) {
  return /\.pdf$/i.test(name) ? 'application/pdf'
    : /\.png$/i.test(name) ? 'image/png'
    : /\.webp$/i.test(name) ? 'image/webp'
    : /\.jpe?g$/i.test(name) ? 'image/jpeg' : '';
}

// Every file in a zip, as { path, name, size, read() }. read() returns the bytes
// (inflated), or null when the entry is too big or uses an unknown method.
// Throws on a file that isn't a zip, or one that's password-protected.
export function unzipEntries(buf, { all = false } = {}) {
  if (!Buffer.isBuffer(buf) || buf.length < 22) throw new Error('not a zip');
  let eocd = -1;
  for (let i = buf.length - 22; i >= Math.max(0, buf.length - 65557); i--) {
    if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  }
  if (eocd < 0) throw new Error('not a zip');
  let count = buf.readUInt16LE(eocd + 10), p = buf.readUInt32LE(eocd + 16);
  // Zip64 (very many files, or past 4 GB): the real numbers are in its record.
  if (p === 0xFFFFFFFF || count === 0xFFFF) {
    const loc = eocd - 20;
    if (loc < 0 || buf.readUInt32LE(loc) !== 0x07064b50) throw new Error('not a zip');
    const rec = Number(buf.readBigUInt64LE(loc + 8));
    if (rec + 56 > buf.length || buf.readUInt32LE(rec) !== 0x06064b50) throw new Error('not a zip');
    count = Number(buf.readBigUInt64LE(rec + 32));
    p = Number(buf.readBigUInt64LE(rec + 48));
  }
  const out = [];
  for (let k = 0; k < count && p + 46 <= buf.length; k++) {
    if (buf.readUInt32LE(p) !== 0x02014b50) break;
    const flags = buf.readUInt16LE(p + 8), method = buf.readUInt16LE(p + 10);
    let csize = buf.readUInt32LE(p + 20), size = buf.readUInt32LE(p + 24);
    const nLen = buf.readUInt16LE(p + 28), xLen = buf.readUInt16LE(p + 30), cLen = buf.readUInt16LE(p + 32);
    let local = buf.readUInt32LE(p + 42);
    const utf8 = !!(flags & 0x800);
    const path = buf.subarray(p + 46, p + 46 + nLen).toString(utf8 ? 'utf8' : 'latin1');
    // Zip64 sizes and offset, in the extra field.
    if (csize === 0xFFFFFFFF || size === 0xFFFFFFFF || local === 0xFFFFFFFF) {
      let x = p + 46 + nLen; const xEnd = x + xLen;
      while (x + 4 <= xEnd) {
        const id = buf.readUInt16LE(x), len = buf.readUInt16LE(x + 2);
        if (id === 0x0001) {
          let q = x + 4;
          if (size === 0xFFFFFFFF) { size = Number(buf.readBigUInt64LE(q)); q += 8; }
          if (csize === 0xFFFFFFFF) { csize = Number(buf.readBigUInt64LE(q)); q += 8; }
          if (local === 0xFFFFFFFF) { local = Number(buf.readBigUInt64LE(q)); }
          break;
        }
        x += 4 + len;
      }
    }
    p += 46 + nLen + xLen + cLen;
    const name = path.split('/').pop();
    if (!name || /\/$/.test(path) || /(^|\/)(__MACOSX|\.)/.test(path)) continue;
    if (!all && !CHART_RE.test(name) && !SHEET_RE.test(name) && !/\.zip$/i.test(name)) continue;
    if (flags & 1) throw new Error('encrypted');
    out.push({
      path, name, size,
      read(max = ENTRY_MAX) {
        if (size > max || local + 30 > buf.length) return null;
        const start = local + 30 + buf.readUInt16LE(local + 26) + buf.readUInt16LE(local + 28);
        const raw = buf.subarray(start, start + csize);
        if (method === 0) return Buffer.from(raw);
        if (method !== 8) return null;
        try { return zlib.inflateRawSync(raw, { maxOutputLength: max }); } catch (_) { return null; }
      }
    });
  }
  return out;
}

// The charts and sheets of a zip, opening zips inside it one level down (some
// exports come as one zip per batch, zipped together).
export function exportEntries(buf) {
  const out = [];
  for (const e of unzipEntries(buf)) {
    if (!/\.zip$/i.test(e.name)) { out.push(e); continue; }
    const inner = e.read(buf.length * 2);
    if (!inner) continue;
    try { for (const x of unzipEntries(inner)) if (!/\.zip$/i.test(x.name)) out.push(x); }
    catch (_) { /* a broken inner zip is skipped */ }
  }
  return out;
}

// ---- Spreadsheets -----------------------------------------------------------

function xmlText(s) {
  return String(s).replace(/<[^>]+>/g, '')
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'")
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(+n))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&amp;/g, '&');
}
function colIndex(ref) {
  const m = /^([A-Z]+)/.exec(ref || ''); if (!m) return -1;
  let n = 0; for (const ch of m[1]) n = n * 26 + (ch.charCodeAt(0) - 64);
  return n - 1;
}

// The first sheet of an .xlsx as rows of strings.
export function xlsxRows(buf) {
  const files = {};
  for (const e of unzipEntries(buf, { all: true })) files[e.path] = e;
  const get = p => { const e = files[p]; const b = e && e.read(); return b ? b.toString('utf8') : ''; };
  const shared = [];
  const ss = get('xl/sharedStrings.xml');
  for (const m of ss.matchAll(/<si>([\s\S]*?)<\/si>/g)) {
    shared.push(xmlText((m[1].match(/<t[^>]*>[\s\S]*?<\/t>/g) || []).join('')));
  }
  // The first tab in workbook order, else sheet1.
  let sheetPath = 'xl/worksheets/sheet1.xml';
  const wb = get('xl/workbook.xml'), rels = get('xl/_rels/workbook.xml.rels');
  const first = /<sheet\b[^>]*\br:id="([^"]+)"/.exec(wb);
  if (first) {
    const rel = new RegExp('<Relationship\\b[^>]*Id="' + first[1] + '"[^>]*Target="([^"]+)"').exec(rels)
      || new RegExp('<Relationship\\b[^>]*Target="([^"]+)"[^>]*Id="' + first[1] + '"').exec(rels);
    if (rel) sheetPath = rel[1].startsWith('/') ? rel[1].slice(1) : 'xl/' + rel[1].replace(/^\.\//, '');
  }
  const xml = get(sheetPath);
  const rows = [];
  for (const rm of xml.matchAll(/<row\b[^>]*>([\s\S]*?)<\/row>/g)) {
    const row = [];
    for (const cm of rm[1].matchAll(/<c\b([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)) {
      const attrs = cm[1], body = cm[2] || '';
      const ref = (/\br="([A-Z]+\d+)"/.exec(attrs) || [])[1];
      const type = (/\bt="([^"]+)"/.exec(attrs) || [])[1];
      let v = '';
      if (type === 'inlineStr') v = xmlText((body.match(/<t[^>]*>[\s\S]*?<\/t>/g) || []).join(''));
      else {
        const raw = (/<v>([\s\S]*?)<\/v>/.exec(body) || [])[1];
        if (raw != null) v = type === 's' ? (shared[+raw] || '') : xmlText(raw);
      }
      const i = ref ? colIndex(ref) : row.length;
      while (row.length < i) row.push('');
      row[i] = v;
    }
    if (row.some(c => String(c).trim())) rows.push(row);
  }
  return rows;
}

// CSV (comma, semicolon or tab) as rows of strings.
export function csvRows(text) {
  text = String(text || '').replace(/^﻿/, '');
  const headLine = text.split(/\r?\n/, 1)[0] || '';
  const delim = [',', ';', '\t'].sort((a, b) => headLine.split(b).length - headLine.split(a).length)[0];
  const out = []; let row = [], cell = '', q = false;
  for (let i = 0; i < text.length; i++) {
    const ch = text[i];
    if (q) { if (ch === '"') { if (text[i + 1] === '"') { cell += '"'; i++; } else q = false; } else cell += ch; }
    else if (ch === '"') q = true;
    else if (ch === delim) { row.push(cell); cell = ''; }
    else if (ch === '\n' || ch === '\r') { if (ch === '\r' && text[i + 1] === '\n') i++; row.push(cell); cell = ''; if (row.some(c => c.trim())) out.push(row); row = []; }
    else cell += ch;
  }
  row.push(cell); if (row.some(c => c.trim())) out.push(row);
  return out;
}

// ---- Names ------------------------------------------------------------------

const norm = h => String(h || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^a-z]+/g, ' ').trim();

// Which columns hold the patient's name (same rules as the website's import).
export function nameCols(hs) {
  const other = /(practitioner|provider|staff|therapist|clinician|doctor|physician|(?:^| )referr|emergency|contact|guardian|parent|insur|employer|praticien|intervenant|therapeute|medecin|referent|tuteur|urgence|assureur)/;
  const notName = /(^| )(id|number|no|email|courriel|phone|telephone|mobile|type|status|statut|date|address|adresse|code)( |$)/;
  const find = re => hs.findIndex(h => re.test(h) && !other.test(h));
  const pref = find(/(preferred|nom usuel|prefere)/);
  const first = find(/(first name|firstname|given name|prenom|^first$)/);
  const last = find(/(last name|lastname|family name|surname|nom de famille|^last$|^nom$)/);
  const full = hs.findIndex(h => /(^| )(name|full name|patient|client|customer|nom|participant|member|membre|personne)( |$)/.test(h) && !other.test(h) && !notName.test(h) && !/(last|family|surname|middle|nom de famille|^nom$)/.test(h));
  return { pref, first, last, full };
}

function cap(w) { return w ? w.charAt(0).toUpperCase() + w.slice(1).toLowerCase() : ''; }
function word(v) { return String(v || '').trim().split(/\s+/)[0].replace(/[^\p{L}'’-]/gu, '').slice(0, 40); }

// { first, last } from one spreadsheet row.
export function rowPerson(r, cols) {
  const pick = i => (i >= 0 ? String(r[i] || '').trim() : '');
  let first = word(pick(cols.pref) || pick(cols.first));
  let last = word(pick(cols.last));
  if (!first && cols.full >= 0) {
    const v = pick(cols.full);
    if (v.includes(',')) { last = last || word(v.split(',')[0]); first = word(v.split(',')[1]); }
    else { const ws = v.split(/\s+/); first = word(ws[0]); last = last || word(ws[ws.length - 1] !== ws[0] ? ws[ws.length - 1] : ''); }
  }
  return first.length >= 2 ? { first: cap(first), last: cap(last) } : null;
}

const SKIP = /^(chart|charts|notes?|dossier|dossiers|patient|patients|client|clients|export|exports|batch|file|files|fichier|fichiers|scan|report|rapport|treatment|traitement|soap|intake|initial|eval|evaluation|évaluation|assessment|summary|resume|résumé|pdf|img|image|copy|copie|final|draft|entries|entry|part|partie|lot|the|le|la|les|de|du|des|and|et)$/i;

// A person from a file or folder name: "Rivera, Maya - Chart.pdf" → Maya Rivera,
// "Maya_Rivera_notes_2026-11-02.pdf" → Maya Rivera.
export function guessPerson(fn) {
  const b = String(fn || '').replace(/\.[^.]+$/, '');
  const comma = b.match(/^\s*([^,\d]+),\s*([^\s,_\-–]+)/);
  if (comma) return { first: cap(word(comma[2])), last: cap(word(comma[1].trim().split(/\s+/).pop())) };
  const words = b.split(/[^\p{L}'’-]+/u).filter(w => w.length >= 2 && !SKIP.test(w));
  if (!words[0]) return null;
  return { first: cap(words[0].slice(0, 40)), last: cap((words[1] || '').slice(0, 40)) };
}

// From the zip's entries: [{ entry, first, last, key }] for each chart, where key
// groups the charts of one person. Uses the export's spreadsheet when there is
// one, else one folder per patient, else the file name.
export function planImport(entries) {
  const charts = entries.filter(e => CHART_RE.test(e.name));
  const sheets = entries.filter(e => SHEET_RE.test(e.name));
  const byBase = new Set();
  for (const c of charts) { byBase.add(c.name.toLowerCase()); byBase.add(c.name.toLowerCase().replace(/\.[^.]+$/, '')); }
  const index = {};
  for (const sh of sheets) {
    let rows = [];
    try {
      const b = sh.read(); if (!b) continue;
      rows = /\.csv$/i.test(sh.name) ? csvRows(b.toString('utf8')) : xlsxRows(b);
    } catch (_) { continue; }
    if (rows.length < 2) continue;
    const cols = nameCols(rows[0].map(norm));
    if (cols.pref < 0 && cols.first < 0 && cols.full < 0) continue;
    for (const r of rows.slice(1)) {
      const who = rowPerson(r, cols); if (!who) continue;
      for (const c of r) {
        const v = String(c || '').trim().split(/[\\/]/).pop().toLowerCase(); if (!v) continue;
        if (byBase.has(v)) index[v] = who;
        else if (byBase.has(v.replace(/\.[^.]+$/, ''))) index[v.replace(/\.[^.]+$/, '')] = who;
      }
    }
  }
  const folderOf = c => { const parts = c.path.split('/'); return parts.length > 1 ? parts[parts.length - 2] : ''; };
  const byFolder = new Set(charts.map(folderOf)).size > 1;
  let fromSheet = 0;
  const plan = charts.map(c => {
    const k = c.name.toLowerCase(), k2 = k.replace(/\.[^.]+$/, '');
    let who = index[k] || index[k2] || null;
    if (who) fromSheet++;
    if (!who && byFolder && folderOf(c)) who = guessPerson(folderOf(c));
    if (!who) who = guessPerson(c.name);
    if (!who) return { entry: c, first: '', last: '', key: '' };
    return { entry: c, first: who.first, last: who.last, key: (who.first + ' ' + who.last).trim().toLowerCase() };
  });
  return { plan, fromSheet };
}

// Display names for the people found: the first name, plus a last initial when
// two different people share a first name. Returns { key: 'Maya R.' }.
export function displayNames(plan) {
  const people = new Map();
  for (const p of plan) if (p.key && !people.has(p.key)) people.set(p.key, p);
  const firstCount = {};
  for (const p of people.values()) firstCount[p.first.toLowerCase()] = (firstCount[p.first.toLowerCase()] || 0) + 1;
  const out = {};
  for (const [key, p] of people) {
    out[key] = firstCount[p.first.toLowerCase()] > 1 && p.last ? p.first + ' ' + p.last.charAt(0) + '.' : p.first;
  }
  return out;
}
