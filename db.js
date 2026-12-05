import pg from 'pg';
import { readFileSync } from 'fs';
import { createHash } from 'crypto';

const { Pool } = pg;

// DATABASE_URL is provided by your host (Neon/Supabase/Render Postgres all give you one
// connection string). Locally, put it in .env as DATABASE_URL=postgres://...
const pool = process.env.DATABASE_URL
  ? new Pool({
      connectionString: process.env.DATABASE_URL,
      ssl: process.env.DATABASE_SSL === 'disable'
        ? false
        : { rejectUnauthorized: false }, // most hosted free-tier Postgres requires SSL
      // Give up on a connection attempt instead of hanging if the database is unreachable.
      connectionTimeoutMillis: 15000,
      // Keep connections open between visits (the default closes them after 10
      // seconds idle, so the next visitor paid for a fresh TLS connection to
      // the database, often 1 to 2 seconds).
      idleTimeoutMillis: 5 * 60 * 1000,
      keepAlive: true
    })
  : null;
// A dropped idle connection (database restart, network blip) must not crash
// the whole server: without this listener Node exits on the 'error' event.
if (pool) pool.on('error', (err) => console.error('Postgres connection error (server keeps running):', err && err.message));

export function dbEnabled() {
  return !!pool;
}

// Minimal schema for now — a trimmed version of backend-spec.md's full model.
const SCHEMA = `
CREATE TABLE IF NOT EXISTS clinicians (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  licence_number TEXT,
  licence_verified BOOLEAN NOT NULL DEFAULT false,
  account_type TEXT NOT NULL DEFAULT 'therapist',
  province TEXT,
  practice_name TEXT,
  mfa_secret TEXT,
  mfa_enabled BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS mfa_challenges (
  token_hash TEXT PRIMARY KEY,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS auth_sessions (
  token_hash TEXT PRIMARY KEY,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS patients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  clinician_id UUID REFERENCES clinicians(id),
  display_name TEXT NOT NULL,
  email TEXT,
  password_hash TEXT,
  invite_code TEXT,
  invite_status TEXT NOT NULL DEFAULT 'pending',
  account_type TEXT NOT NULL DEFAULT 'patient',
  ai_consent_enabled BOOLEAN NOT NULL DEFAULT false,
  consent_recorded_at TIMESTAMPTZ,
  consent_version TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS patient_sessions (
  token_hash TEXT PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS audio_uploads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  mime TEXT NOT NULL,
  data BYTEA NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS audio_upload_tokens (
  token_hash TEXT PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS photo_uploads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  mime TEXT NOT NULL,
  data BYTEA NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS photo_upload_tokens (
  token_hash TEXT PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ
);

-- Patient intake documents (referral, intake form, doctor's note, assessment).
-- Uploaded by the patient or their clinician, reviewed by AI (consent-gated) so
-- the clinician starts from a summary rather than a blank page. File bytes live
-- in Postgres for the MVP, same as photos/audio.
CREATE TABLE IF NOT EXISTS patient_documents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  uploaded_by TEXT NOT NULL DEFAULT 'patient',
  filename TEXT,
  mime TEXT NOT NULL,
  data BYTEA NOT NULL,
  ai_summary TEXT,
  ai_fields JSONB,
  ai_status TEXT NOT NULL DEFAULT 'pending',
  model_version TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS document_upload_tokens (
  token_hash TEXT PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  uploaded_by TEXT NOT NULL DEFAULT 'patient',
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS check_ins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  mood_score INT,
  manual_tags TEXT[],
  raw_text TEXT,
  summary_text TEXT,
  auto_tags TEXT[],
  risk_flag BOOLEAN NOT NULL DEFAULT false,
  model_version TEXT,
  patient_flagged_inaccurate BOOLEAN NOT NULL DEFAULT false,
  audio_upload_id UUID REFERENCES audio_uploads(id),
  photo_upload_id UUID REFERENCES photo_uploads(id),
  submitted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS future_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS password_resets (
  token_hash TEXT PRIMARY KEY,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS patient_password_resets (
  token_hash TEXT PRIMARY KEY,
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS practice_invites (
  token_hash TEXT PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL,
  accepted_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS alerts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  check_in_id UUID NOT NULL REFERENCES check_ins(id) ON DELETE CASCADE,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  delivery_channel TEXT,
  delivered_at TIMESTAMPTZ,
  viewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- One row per patient per day of health data synced from Apple Health (or any
-- future source). The patient's device reads HealthKit on-device and syncs a
-- daily snapshot here; the website only ever displays what was synced, since
-- Apple Health has no web API. Upserted on (patient_id, day).
CREATE TABLE IF NOT EXISTS patient_health (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  day DATE NOT NULL,
  sleep_minutes INT,
  steps INT,
  active_energy_kcal INT,
  resting_hr INT,
  mindful_minutes INT,
  source TEXT NOT NULL DEFAULT 'apple_health',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (patient_id, day)
);

-- Contact-form submissions. Stored so a message is never lost even if email
-- delivery isn't configured or fails; delivered flags whether the notification
-- email went out. Read by the owner via the admin API.
CREATE TABLE IF NOT EXISTS contact_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  message TEXT NOT NULL,
  delivered BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Website statistics: daily totals only. No visitor IDs, IP addresses, cookies
-- or user agents are stored — just "how many of this, that day".
CREATE TABLE IF NOT EXISTS site_stats (
  day DATE NOT NULL,
  event TEXT NOT NULL,
  field TEXT NOT NULL DEFAULT '',
  page TEXT NOT NULL DEFAULT '',
  source TEXT NOT NULL DEFAULT '',
  lang TEXT NOT NULL DEFAULT '',
  device TEXT NOT NULL DEFAULT '',
  n INT NOT NULL DEFAULT 0,
  PRIMARY KEY (day, event, field, page, source, lang, device)
);

-- "Book a 15-min demo" requests from the website.
CREATE TABLE IF NOT EXISTS demo_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  clinic TEXT,
  field TEXT,
  phone TEXT,
  best_time TEXT,
  message TEXT,
  lang TEXT,
  delivered BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Owner's clinic outreach list (who to contact, where each one is in the
-- email sequence). Dates are plain YYYY-MM-DD strings in the owner's day.
CREATE TABLE IF NOT EXISTS outreach_leads (
  id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
  name TEXT NOT NULL,
  contact TEXT NOT NULL DEFAULT '',
  profession TEXT NOT NULL DEFAULT 'other',
  city TEXT NOT NULL DEFAULT '',
  lang TEXT NOT NULL DEFAULT 'fr',
  email TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  website TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'to_contact',
  next_at TEXT NOT NULL DEFAULT '',
  last_at TEXT NOT NULL DEFAULT '',
  notes TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- The owner's LinkedIn profile link (opened by hand to connect; never automated).
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS linkedin TEXT NOT NULL DEFAULT '';
-- The lead's Apollo contact id, so the card can open what Apollo sent them.
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS apollo_id TEXT NOT NULL DEFAULT '';
-- The day the owner connected with them on LinkedIn ('' = not yet).
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS li_at TEXT NOT NULL DEFAULT '';
-- The day they accepted the LinkedIn invitation ('' = not yet). li_at is when it was sent.
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS li_ok TEXT NOT NULL DEFAULT '';
-- The day the owner searched LinkedIn and couldn't find the clinic or person ('' = not marked).
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS li_none TEXT NOT NULL DEFAULT '';
-- The day the owner sent them a LinkedIn message after connecting ('' = not yet).
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS li_msg TEXT NOT NULL DEFAULT '';
-- The booking software the clinic's website points to ('Jane', 'Cliniko'…, 'none' when
-- the site shows none, 'error' when it couldn't be read) and the day it was checked.
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS sched TEXT NOT NULL DEFAULT '';
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS sched_at TEXT NOT NULL DEFAULT '';

-- A clinic the owner sets up for them: the account plus a private link where the
-- clinic sends its software's export (one zip). The owner sees counts only.
CREATE TABLE IF NOT EXISTS clinic_setups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  token_hash TEXT NOT NULL UNIQUE,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  lang TEXT NOT NULL DEFAULT 'fr',
  status TEXT NOT NULL DEFAULT 'waiting',
  charts INT NOT NULL DEFAULT 0,
  patients INT NOT NULL DEFAULT 0,
  skipped INT NOT NULL DEFAULT 0,
  uploads INT NOT NULL DEFAULT 0,
  last_error TEXT,
  last_upload_at TIMESTAMPTZ,
  claim_sent_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS software TEXT NOT NULL DEFAULT '';
-- The clinic now makes its own account on the private page: until then the
-- setup holds only what the owner knew (for the page to prefill).
ALTER TABLE clinic_setups ALTER COLUMN clinician_id DROP NOT NULL;
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS practice TEXT NOT NULL DEFAULT '';
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS contact TEXT NOT NULL DEFAULT '';
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS email TEXT NOT NULL DEFAULT '';
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT '';
-- What earlier uploads made, so a later part reuses the same patients and a
-- file sent twice isn't stored twice: { people: {key: patientId, ...}, firsts:
-- {first: [key, ...]}, seen: [content hash, ...] }.
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS import_state JSONB NOT NULL DEFAULT '{}'::jsonb;
-- The owner's own test runs (sample files, no emails), shown only to the owner.
ALTER TABLE clinic_setups ADD COLUMN IF NOT EXISTS test BOOLEAN NOT NULL DEFAULT false;
-- The practice software they asked Between to connect to (e.g. 'Jane'; '' = never asked).
ALTER TABLE outreach_leads ADD COLUMN IF NOT EXISTS integ TEXT NOT NULL DEFAULT '';
-- Leads added later from data/outreach-updates.json, so each is added once
-- and stays deleted if the owner deletes it.
CREATE TABLE IF NOT EXISTS outreach_imported (
  id TEXT PRIMARY KEY,
  at TIMESTAMPTZ NOT NULL DEFAULT now()
);
`;

// Databases created before the auth release have a patients table without
// clinician_id. Pre-auth rows keep a NULL clinician_id and become invisible
// to every account (rather than leaking to the first signup); reassign them
// manually if they matter.
const MIGRATIONS = `
ALTER TABLE patients ADD COLUMN IF NOT EXISTS clinician_id UUID REFERENCES clinicians(id);
ALTER TABLE patients ADD COLUMN IF NOT EXISTS email TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS password_hash TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS invite_code TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS invite_status TEXT NOT NULL DEFAULT 'pending';
ALTER TABLE patients ADD COLUMN IF NOT EXISTS consent_version TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS mfa_secret TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS mfa_enabled BOOLEAN NOT NULL DEFAULT false;
-- One-time backup codes for two-step sign-in, stored as SHA-256 hashes.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS mfa_backup_codes JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS patient_flagged_inaccurate BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS audio_upload_id UUID REFERENCES audio_uploads(id);
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS photo_upload_id UUID REFERENCES photo_uploads(id);
ALTER TABLE patients ADD COLUMN IF NOT EXISTS plan TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS subscription_status TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS stripe_customer_id TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS stripe_subscription_id TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS clinician_note TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS guardian_ack_at TIMESTAMPTZ;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS plan TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS subscription_status TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS stripe_customer_id TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS stripe_subscription_id TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS last_reviewed_at TIMESTAMPTZ;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS left_at TIMESTAMPTZ;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS licence_order TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS licence_reviewed_at TIMESTAMPTZ;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS mood_inferred BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS pain_map JSONB;
-- How each sore spot feels (aching/stiff/sharp/tingling...), keyed the same
-- "view:region" way as pain_map, so an osteo/physio reads muscle vs joint vs
-- nerve from the patient's own words without the patient having to diagnose.
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS pain_sensations JSONB;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS input_mode TEXT;
-- Which body figure the patient used on the pain map ('m' | 'f'), so the
-- clinician sees the spots on the same figure. NULL for older check-ins.
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS body_sex TEXT;
-- Home exercise program: the exercises a clinician assigns a patient (with a
-- short how-to), and which of them the patient ticked off on each check-in.
CREATE TABLE IF NOT EXISTS patient_exercises (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT,
  dosage TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  archived_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS patient_exercises_patient_idx ON patient_exercises(patient_id);
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS exercises_done JSONB;
-- One short AI follow-up question asked after a check-in, and the patient's
-- (optional) answer, which the clinician sees with the check-in.
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS followup_q TEXT;
-- Clients whose program lives in another exercise app (Wibbi, Physitrack…):
-- the check-in asks "did you do your exercises?" (yes / some / no) instead of
-- listing exercises.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS hep_external BOOLEAN NOT NULL DEFAULT false;
-- The language reminders (texts and emails) go out in: 'en' or 'fr'.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS lang TEXT;
-- The language a professional last used Between in, for their emails.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS lang TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS hep_app TEXT;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS exercise_status TEXT;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS followup_a TEXT;
-- Whether the client had AI summaries on when they sent this check-in. Only
-- check-ins sent with AI on may ever be read by an AI (notes, briefs, reports).
-- NULL on older rows: see aiCheckInsFor() in server.js for how those are treated.
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS ai_consent BOOLEAN;
-- Plan → check-ins: up to 3 short questions the professional set from their
-- plan ("Did you do the step-ups?"), asked in each check-in until replaced, and
-- the client's answers on each check-in ([{id, q, a: yes|some|no}]).
ALTER TABLE patients ADD COLUMN IF NOT EXISTS plan_questions JSONB;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS plan_questions_at TIMESTAMPTZ;
ALTER TABLE check_ins ADD COLUMN IF NOT EXISTS plan_answers JSONB;
-- When the professional last drafted a chart note (a stand-in for "the last
-- visit"), and the one before, for the note's "since last visit" line.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS last_visit_at TIMESTAMPTZ;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS prev_visit_at TIMESTAMPTZ;
-- An individual's own account connected to a professional (they entered the
-- professional's invite code). It stays theirs: leaving or being removed
-- returns it to an individual account instead of erasing it.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS own_account BOOLEAN NOT NULL DEFAULT false;
-- The professional only sees what was sent from this moment (NULL = all of
-- it): an individual who connects keeps their earlier history private
-- unless they choose to share it.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS shared_since TIMESTAMPTZ;
-- Hands-off mode: a morning email listing only the patients who need the
-- clinician (sent only on days someone does), and the last day it went out.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS needs_digest_enabled BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS needs_digest_last_sent DATE;
-- Founding-clinic offer: when this professional started a checkout with the
-- longer founding trial (the spot is only counted once a subscription exists).
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS founding_trial_at TIMESTAMPTZ;
-- Time-saved counter: one row per piece of work Between did for a clinician
-- (note drafted, brief, program item, morning email…). Counts only, no content.
CREATE TABLE IF NOT EXISTS clinician_events (
  id BIGSERIAL PRIMARY KEY,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  kind TEXT NOT NULL,
  n INT NOT NULL DEFAULT 1,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS clinician_events_idx ON clinician_events(clinician_id, created_at);
-- Messages a professional sends to a client in Between, optionally with
-- exercises from the client's program attached. One-way; the client reads
-- them on their check-in page (web and app).
CREATE TABLE IF NOT EXISTS clinician_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
  exercise_ids JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  read_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS clinician_messages_patient_idx ON clinician_messages(patient_id, created_at DESC);
-- Clients can reply: sender is 'clinician' or 'client'. read_at means "read by
-- the other side" (the client for the professional's notes, the professional
-- for the client's replies).
ALTER TABLE clinician_messages ADD COLUMN IF NOT EXISTS sender TEXT NOT NULL DEFAULT 'clinician';
ALTER TABLE clinician_messages ADD COLUMN IF NOT EXISTS reply_to UUID;
-- Things a client wants to bring up at their next session.
CREATE TABLE IF NOT EXISTS session_topics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  discussed_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS session_topics_idx ON session_topics(patient_id, created_at DESC);
-- A signed consent form for recording sessions: the client and the
-- professional both sign on screen before the first recording. The exact
-- wording they signed is kept with the two signatures (PNG data URLs).
CREATE TABLE IF NOT EXISTS recording_consents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id UUID NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
  clinician_id UUID NOT NULL REFERENCES clinicians(id) ON DELETE CASCADE,
  client_name TEXT NOT NULL,
  clinician_name TEXT NOT NULL,
  client_signature TEXT NOT NULL,
  clinician_signature TEXT NOT NULL,
  form_text TEXT NOT NULL,
  lang TEXT NOT NULL DEFAULT 'en',
  signed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL,
  revoked_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS recording_consents_idx ON recording_consents(patient_id, clinician_id, signed_at DESC);
ALTER TABLE patients ADD COLUMN IF NOT EXISTS check_in_mode_lock TEXT NOT NULL DEFAULT 'any';
-- The body map's Man / Woman figure, remembered on the account (web + app).
ALTER TABLE patients ADD COLUMN IF NOT EXISTS body_sex TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS practice_owner_id UUID REFERENCES clinicians(id);
ALTER TABLE patients ADD COLUMN IF NOT EXISTS reminders_enabled BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS last_reminded_at TIMESTAMPTZ;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS reminder_token TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS phone TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS reminder_time TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS reminder_days TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS reminder_tz TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS patients_reminder_token_key ON patients (reminder_token) WHERE reminder_token IS NOT NULL;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS account_type TEXT NOT NULL DEFAULT 'therapist';
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS discipline TEXT;
ALTER TABLE clinicians ALTER COLUMN licence_number DROP NOT NULL;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS account_type TEXT NOT NULL DEFAULT 'patient';
-- The patient's next in-clinic appointment, so the dashboard can show today's
-- roster. Set by the clinician for now; the EMR integration will populate it.
ALTER TABLE patients ADD COLUMN IF NOT EXISTS next_session_at DATE;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS goals JSONB;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS billing_currency TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS billing_currency TEXT;
-- Personalization: a professional's branding for their clients (clinic name,
-- accent, welcome note; the logo bytes live in brand_logo) and an individual's
-- own page preferences.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS brand JSONB;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS brand_logo BYTEA;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS brand_logo_type TEXT;
-- When this account first finished (or skipped) the walkthrough, on any device.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS tour_seen_at TIMESTAMPTZ;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS tour_seen_at TIMESTAMPTZ;
-- A clinician's calendar (iCal) link from their booking software, encrypted,
-- with its site name for display and the last sync's time and result.
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS cal_feed TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS cal_feed_host TEXT;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS cal_feed_synced_at TIMESTAMPTZ;
ALTER TABLE clinicians ADD COLUMN IF NOT EXISTS cal_feed_status TEXT;
ALTER TABLE patients ADD COLUMN IF NOT EXISTS prefs JSONB;
ALTER TABLE future_notes ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'note';
CREATE UNIQUE INDEX IF NOT EXISTS patients_email_key ON patients (lower(email)) WHERE email IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS patients_invite_code_key ON patients (invite_code) WHERE invite_code IS NOT NULL;
`;

export async function initDb() {
  if (!pool) {
    console.warn('⚠️  DATABASE_URL not set — running without persistence (check-ins will not be saved).');
    return;
  }
  await pool.query('CREATE EXTENSION IF NOT EXISTS "pgcrypto";'); // needed for gen_random_uuid()
  const hadOutreach = (await pool.query("SELECT to_regclass('public.outreach_leads') AS t")).rows[0].t;
  await pool.query(SCHEMA);
  await pool.query(MIGRATIONS);
  if (!hadOutreach) await seedOutreachLeads();
  await applyOutreachUpdates();
  console.log('✅ Database ready.');
}

// Contact details found later (data/outreach-updates.json) for leads already in
// the table. Only fills fields that are still blank, adds a note once, and can
// move a lead to "replied" / "not_interested" once, so it never overwrites
// anything the owner typed and is safe on every start.
const OUTREACH_FILL = ['contact', 'email', 'phone', 'website', 'city', 'linkedin', 'apollo_id'];
const OUTREACH_FILE_STATUS = ['replied', 'not_interested'];
async function applyOutreachUpdates() {
  let ups = [];
  try { ups = JSON.parse(readFileSync(new URL('./data/outreach-updates.json', import.meta.url), 'utf8')); }
  catch (e) { return; }
  // Entries are only ever appended to the file, so remember how far the last
  // start got (and a hash of that part): each start then applies only the new
  // entries instead of re-running thousands of queries. If the earlier part
  // changed (an entry edited or removed), everything is applied again; every
  // entry is safe to re-apply.
  const sha = (x) => createHash('sha256').update(JSON.stringify(x)).digest('hex').slice(0, 16);
  let start = 0, oldMark = null;
  try {
    const r = await pool.query("SELECT id FROM outreach_imported WHERE id LIKE 'meta:updates:%' ORDER BY at DESC LIMIT 1");
    if (r.rows.length) {
      oldMark = r.rows[0].id;
      const [, , n, h] = oldMark.split(':');
      const done = parseInt(n, 10);
      if (done > 0 && done <= ups.length && sha(ups.slice(0, done)) === h) start = done;
    }
  } catch (e) {}
  for (const u of ups.slice(start)) {
    if (!u || !u.id) continue;
    if (u.add) { // a new lead: insert it once, never again (even after a delete)
      try {
        const done = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', [u.id]);
        if (!done.rows.length) continue;
        await pool.query(
          `INSERT INTO outreach_leads (id, name, contact, profession, city, lang, email, phone, website, status, notes, linkedin)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'to_contact', $10, $11) ON CONFLICT (id) DO NOTHING`,
          [u.id, u.name, u.contact || '', u.profession || 'other', u.city || '', u.lang || 'fr', u.email || '',
           u.phone || '', u.website || '', u.note || '', u.linkedin || '']
        );
      } catch (e) {}
      continue;
    }
    // A status change found later (a reply in the inbox, a "non merci"): applied once ever, and
    // only while the lead is still in the email steps, so it never undoes the owner's own moves.
    if (OUTREACH_FILE_STATUS.includes(u.status)) {
      try {
        const once = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', ['status:' + u.id + ':' + u.status]);
        if (once.rows.length) {
          await pool.query(
            `UPDATE outreach_leads SET status = $2, last_at = to_char(now() AT TIME ZONE 'America/Toronto', 'YYYY-MM-DD'), next_at = '', updated_at = now()
             WHERE id = $1 AND status IN ('to_contact', 'emailed', 'followup1', 'followup2')`, [u.id, u.status]);
        }
      } catch (e) {}
    }
    // A wrong profession found later: corrected once ever, so the owner can still change it afterwards.
    if (u.fix_profession && /^[a-z]{2,20}$/.test(u.fix_profession)) {
      try {
        const once = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', ['profession:' + u.id + ':' + u.fix_profession]);
        if (once.rows.length) {
          await pool.query('UPDATE outreach_leads SET profession = $2, updated_at = now() WHERE id = $1', [u.id, u.fix_profession]);
        }
      } catch (e) {}
    }
    // Taken out of the Apollo queue so the owner emails them by hand: applied once ever, and only
    // while the lead is still waiting for a first email.
    if (u.unqueue === true) {
      try {
        const once = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', ['unqueue:' + u.id]);
        if (once.rows.length) {
          await pool.query(
            `UPDATE outreach_leads SET notes = replace(notes, '[Apollo sequence]', '[Hand-send]'), updated_at = now()
             WHERE id = $1 AND status = 'to_contact'`, [u.id]);
        }
      } catch (e) {}
    }
    // A follow-up reminder for a warm lead (e.g. "sent the video, check back Thursday"):
    // set once per date, so the owner can still move or clear it on the page.
    const isDay = (d) => /^\d{4}-\d{2}-\d{2}$/.test(String(d || ''));
    if (isDay(u.next)) {
      try {
        const once = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', ['next:' + u.id + ':' + u.next]);
        if (once.rows.length) {
          await pool.query(
            `UPDATE outreach_leads SET next_at = $2, last_at = CASE WHEN $3 = '' THEN last_at ELSE $3 END, updated_at = now() WHERE id = $1`,
            [u.id, u.next, isDay(u.last) ? u.last : '']);
        }
      } catch (e) {}
    }
    // First email sent by hand, follow-ups handed to Apollo: mark it sent (if the owner hadn't)
    // and clear the page's own follow-up date so it never asks for a duplicate. Applied once ever.
    if (isDay(u.apollo_followups)) {
      try {
        const once = await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING RETURNING id', ['apollofu:' + u.id]);
        if (once.rows.length) {
          await pool.query(
            `UPDATE outreach_leads SET status = CASE WHEN status = 'to_contact' THEN 'emailed' ELSE status END,
               last_at = CASE WHEN status = 'to_contact' OR last_at = '' THEN $2 ELSE last_at END,
               next_at = '', notes = CASE WHEN position('[Hand-send]' in notes) > 0 THEN replace(notes, '[Hand-send]', '[Apollo follow-ups]')
                 WHEN position('[Apollo follow-ups]' in notes) > 0 THEN notes ELSE trim(notes || E'\n[Apollo follow-ups]') END, updated_at = now()
             WHERE id = $1 AND status IN ('to_contact', 'emailed', 'followup1')`, [u.id, u.apollo_followups]);
        }
      } catch (e) {}
    }
    // Accepted a LinkedIn invitation (seen in the owner's connections list): fill the
    // connected date, and the sent date if missing, only where the page has none.
    if (isDay(u.li_ok)) {
      try {
        await pool.query(
          `UPDATE outreach_leads SET li_ok = CASE WHEN li_ok = '' THEN $2 ELSE li_ok END,
             li_at = CASE WHEN li_at = '' THEN $2 ELSE li_at END, updated_at = now()
           WHERE id = $1 AND li_ok = ''`, [u.id, u.li_ok]);
      } catch (e) {}
    }
    // Booking software found by a web search (e.g. a clinic's own Jane page): filled only
    // where the page has none yet, so the website check or the owner's own entry wins.
    if (typeof u.sched === 'string' && /^[\w .+-]{2,40}$/.test(u.sched)) {
      try {
        await pool.query(`UPDATE outreach_leads SET sched = $2, sched_at = $3, updated_at = now() WHERE id = $1 AND sched = ''`,
          [u.id, u.sched, isDay(u.last) ? u.last : new Date().toISOString().slice(0, 10)]);
      } catch (e) {}
    }
    // Sent them a LinkedIn message after they connected: filled once, only where the page has none.
    if (isDay(u.li_msg)) {
      try {
        await pool.query(`UPDATE outreach_leads SET li_msg = $2, updated_at = now() WHERE id = $1 AND li_msg = ''`, [u.id, u.li_msg]);
      } catch (e) {}
    }
    const sets = []; const vals = [u.id];
    for (const f of OUTREACH_FILL) {
      if (!u[f]) continue;
      vals.push(String(u[f]));
      sets.push(`${f} = CASE WHEN ${f} = '' THEN $${vals.length} ELSE ${f} END`);
    }
    if (u.note) {
      vals.push(String(u.note));
      const n = vals.length;
      sets.push(`notes = CASE WHEN position($${n} in notes) > 0 THEN notes WHEN notes = '' THEN $${n} ELSE notes || ' ' || $${n} END`);
    }
    if (!sets.length) continue;
    try { await pool.query(`UPDATE outreach_leads SET ${sets.join(', ')} WHERE id = $1`, vals); } catch (e) {}
  }
  try {
    const mark = 'meta:updates:' + ups.length + ':' + sha(ups);
    if (mark !== oldMark) {
      await pool.query('INSERT INTO outreach_imported (id) VALUES ($1) ON CONFLICT DO NOTHING', [mark]);
      await pool.query("DELETE FROM outreach_imported WHERE id LIKE 'meta:updates:%' AND id <> $1", [mark]);
    }
  } catch (e) {}
  if (ups.length - start) console.log(`Outreach updates: applied ${ups.length - start} new entr${ups.length - start === 1 ? 'y' : 'ies'}.`);
}

// The first time the outreach table is created, fill it with the starting
// lead list (data/outreach-seed.json). Never runs again, so leads the owner
// deletes stay deleted.
async function seedOutreachLeads() {
  let leads = [];
  try { leads = JSON.parse(readFileSync(new URL('./data/outreach-seed.json', import.meta.url), 'utf8')); }
  catch (e) { return; }
  for (const l of leads) {
    await pool.query(
      `INSERT INTO outreach_leads (id, name, contact, profession, city, lang, email, phone, website, status, next_at, last_at, notes)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13) ON CONFLICT (id) DO NOTHING`,
      [l.id, l.name, l.contact || '', l.profession || 'other', l.city || '', l.lang || 'fr', l.email || '', l.phone || '',
       l.website || '', l.status || 'to_contact', l.next || '', l.last || '', l.notes || '']
    );
  }
}

// --- Clinicians & sessions ---

const CLINICIAN_PUBLIC_COLS = 'id, name, email, licence_number, licence_order, licence_verified, licence_reviewed_at, province, practice_name, account_type, discipline, mfa_enabled, plan, subscription_status, billing_currency, practice_owner_id, needs_digest_enabled, brand, lang, created_at, tour_seen_at, cal_feed_host';

export async function createClinician({ name, email, passwordHash, licenceNumber, licenceOrder, province, practiceName, plan }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, licence_number, licence_order, province, practice_name, plan)
     VALUES ($1, lower($2), $3, $4, $5, $6, $7, $8)
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, licenceNumber, licenceOrder || null, province || null, practiceName || null, plan || null]
  );
  return rows[0];
}

// A coach account is a clinician row with account_type='coach'. Most coach-type
// disciplines (sports, kinesiology, osteopathy) hold no professional licence, so
// there's nothing to review: created already verified, usable immediately. Physio
// is regulated, so it comes through with licenceVerified=false and a licence on
// file, and goes through the same manual review as a therapist before it's active.
// The team/clinic name is stored in practice_name, reusing the existing column.
export async function createCoach({ name, email, passwordHash, teamName, plan, discipline, licenceVerified = true, licenceNumber = null, licenceOrder = null, province = null }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, account_type, licence_verified, licence_number, licence_order, province, practice_name, plan, discipline)
     VALUES ($1, lower($2), $3, 'coach', $4, $5, $6, $7, $8, $9, $10)
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, licenceVerified, licenceNumber, licenceOrder, province, teamName || null, plan || null, discipline || null]
  );
  return rows[0];
}

// A mentor account (addiction recovery) is a clinician row with
// account_type='mentor'. Like a coach, there's no licence to review, so it's
// created already verified and usable immediately.
export async function createMentor({ name, email, passwordHash, plan }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, account_type, licence_verified, plan)
     VALUES ($1, lower($2), $3, 'mentor', true, $4)
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, plan || null]
  );
  return rows[0];
}

// A school account is a clinician row with account_type='school'. Like a coach
// or mentor, school staff hold no professional licence to review, so the
// account is created already verified and usable immediately.
export async function createSchool({ name, email, passwordHash, plan }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, account_type, licence_verified, plan)
     VALUES ($1, lower($2), $3, 'school', true, $4)
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, plan || null]
  );
  return rows[0];
}

// A trainer account is a clinician row with account_type='trainer' (fitness).
// Personal trainers hold no professional licence, so nothing to review — the
// account is usable immediately, exactly like coaches and schools.
export async function createTrainer({ name, email, passwordHash, plan }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, account_type, licence_verified, plan, discipline)
     VALUES ($1, lower($2), $3, 'trainer', true, $4, 'fitness')
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, plan || null]
  );
  return rows[0];
}

// --- Licence verification (manual, owner-reviewed) ---
// New clinicians start unverified and can't reach patient data until the owner
// checks their name/number against the public professional-order registry and
// approves them. There's no public API for those registries, so this is a
// human review step, not an automated lookup.
// Only therapist accounts are ever reviewed. Coaches, schools, and mentors
// hold no professional licence and are auto-verified, so they never appear in
// the owner's approval list.
export async function listCliniciansForReview() {
  const { rows } = await pool.query(
    `SELECT ${CLINICIAN_PUBLIC_COLS} FROM clinicians
     WHERE account_type = 'therapist' OR (account_type = 'coach' AND discipline IN ('physio', 'nutrition', 'neuropsych', 'speech'))
     ORDER BY licence_verified ASC, licence_reviewed_at IS NOT NULL ASC, created_at DESC`
  );
  return rows;
}

export async function setClinicianLicenceVerified(clinicianId, verified) {
  const { rows } = await pool.query(
    `UPDATE clinicians
     SET licence_verified = $1, licence_reviewed_at = now()
     WHERE id = $2 RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [!!verified, clinicianId]
  );
  return rows[0] || null;
}

// Stripe subscription state for a clinician (mirrors the patient helper).
export async function updateClinicianSubscription(clinicianId, { status, plan, customerId, subscriptionId, currency }) {
  const { rows } = await pool.query(
    `UPDATE clinicians SET
       subscription_status = coalesce($1, subscription_status),
       plan = coalesce($2, plan),
       stripe_customer_id = coalesce($3, stripe_customer_id),
       stripe_subscription_id = coalesce($4, stripe_subscription_id),
       billing_currency = coalesce($5, billing_currency)
     WHERE id = $6 RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [status || null, plan || null, customerId || null, subscriptionId || null, currency || null, clinicianId]
  );
  return rows[0] || null;
}

export async function getClinicianStripe(clinicianId) {
  const { rows } = await pool.query(
    `SELECT stripe_subscription_id, stripe_customer_id, subscription_status FROM clinicians WHERE id = $1`,
    [clinicianId]
  );
  return rows[0] || null;
}

// Founding-clinic offer. A spot counts once the professional really has a
// subscription (trial or paid), so an abandoned checkout doesn't use one up.
export async function countFoundingClinicians() {
  const { rows } = await pool.query(
    `SELECT count(*)::int AS n FROM clinicians
     WHERE founding_trial_at IS NOT NULL AND stripe_subscription_id IS NOT NULL`
  );
  return rows[0] ? rows[0].n : 0;
}
export async function markFoundingTrial(clinicianId) {
  await pool.query(`UPDATE clinicians SET founding_trial_at = coalesce(founding_trial_at, now()) WHERE id = $1`, [clinicianId]);
}
export async function getFoundingTrialAt(clinicianId) {
  const { rows } = await pool.query(`SELECT founding_trial_at FROM clinicians WHERE id = $1`, [clinicianId]);
  return rows[0] ? rows[0].founding_trial_at : null;
}

export async function getClinicianByStripeSubscription(subscriptionId) {
  const { rows } = await pool.query(
    `SELECT ${CLINICIAN_PUBLIC_COLS} FROM clinicians WHERE stripe_subscription_id = $1`,
    [subscriptionId]
  );
  return rows[0] || null;
}

export async function getClinicianById(id) {
  const { rows } = await pool.query(
    `SELECT ${CLINICIAN_PUBLIC_COLS} FROM clinicians WHERE id = $1`,
    [id]
  );
  return rows[0] || null;
}

export async function getClinicianByEmail(email) {
  const { rows } = await pool.query(
    `SELECT * FROM clinicians WHERE email = lower($1)`,
    [email]
  );
  return rows[0] || null;
}

export async function createSession(tokenHash, clinicianId, ttlDays) {
  await pool.query(
    `INSERT INTO auth_sessions (token_hash, clinician_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' days')::interval)`,
    [tokenHash, clinicianId, String(ttlDays)]
  );
}

export async function getClinicianBySession(tokenHash) {
  const { rows } = await pool.query(
    `SELECT ${CLINICIAN_PUBLIC_COLS.split(', ').map(c => 'c.' + c).join(', ')}
     FROM auth_sessions s JOIN clinicians c ON c.id = s.clinician_id
     WHERE s.token_hash = $1 AND s.expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function deleteSession(tokenHash) {
  await pool.query(`DELETE FROM auth_sessions WHERE token_hash = $1`, [tokenHash]);
}

export async function deleteClinicianSessions(clinicianId) {
  await pool.query(`DELETE FROM auth_sessions WHERE clinician_id = $1`, [clinicianId]);
}

// --- Practices (multi-seat) ---
// A "practice" is an owner clinician (practice_owner_id IS NULL) plus every
// clinician whose practice_owner_id points at them. Each seat keeps its own
// private caseload; the owner holds the one subscription that covers them all.
// Seats are added by emailed invite, mirroring the patient invite-code flow.

export async function createPracticeMember({ name, email, passwordHash, ownerId, accountType, discipline, licenceVerified, licenceNumber, licenceOrder, province }) {
  const { rows } = await pool.query(
    `INSERT INTO clinicians (name, email, password_hash, account_type, discipline, practice_owner_id, licence_verified, licence_number, licence_order, province)
     VALUES ($1, lower($2), $3, $4, $5, $6, $7, $8, $9, $10)
     RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [name, email, passwordHash, accountType || 'therapist', discipline || null, ownerId, !!licenceVerified, licenceNumber || null, licenceOrder || null, province || null]
  );
  return rows[0];
}

export async function createPracticeInvite(tokenHash, ownerId, email, ttlDays) {
  await pool.query(
    `INSERT INTO practice_invites (token_hash, owner_id, email, expires_at)
     VALUES ($1, $2, lower($3), now() + ($4 || ' days')::interval)`,
    [tokenHash, ownerId, email, String(ttlDays)]
  );
}

export async function getValidPracticeInvite(tokenHash) {
  const { rows } = await pool.query(
    `SELECT token_hash, owner_id, email FROM practice_invites
     WHERE token_hash = $1 AND accepted_at IS NULL AND expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function markPracticeInviteAccepted(tokenHash) {
  await pool.query(`UPDATE practice_invites SET accepted_at = now() WHERE token_hash = $1`, [tokenHash]);
}

export async function hasPendingPracticeInvite(ownerId, email) {
  const { rows } = await pool.query(
    `SELECT 1 FROM practice_invites
     WHERE owner_id = $1 AND email = lower($2) AND accepted_at IS NULL AND expires_at > now()`,
    [ownerId, email]
  );
  return rows.length > 0;
}

export async function revokePracticeInvite(ownerId, email) {
  const { rows } = await pool.query(
    `DELETE FROM practice_invites
     WHERE owner_id = $1 AND email = lower($2) AND accepted_at IS NULL RETURNING email`,
    [ownerId, email]
  );
  return rows[0] ? rows[0].email : null;
}

// Pending (not-yet-accepted, not-expired) invites for an owner's practice.
export async function listPendingPracticeInvites(ownerId) {
  const { rows } = await pool.query(
    `SELECT email, created_at, expires_at FROM practice_invites
     WHERE owner_id = $1 AND accepted_at IS NULL AND expires_at > now()
     ORDER BY created_at DESC`,
    [ownerId]
  );
  return rows;
}

// Everyone in the practice: the owner first, then members. Each row carries a
// live patient count so the owner can see activity without crossing into any
// colleague's actual caseload.
export async function listPracticeSeats(ownerId) {
  const { rows } = await pool.query(
    `SELECT c.id, c.name, c.email, c.account_type, c.discipline, c.licence_verified, c.created_at,
            (c.id = $1) AS is_owner,
            (SELECT count(*)::int FROM patients p WHERE p.clinician_id = c.id AND p.left_at IS NULL) AS patient_count
     FROM clinicians c
     WHERE c.id = $1 OR c.practice_owner_id = $1
     ORDER BY (c.id = $1) DESC, c.created_at ASC`,
    [ownerId]
  );
  return rows;
}

export async function countPracticeSeats(ownerId) {
  const { rows } = await pool.query(
    `SELECT count(*)::int AS n FROM clinicians WHERE id = $1 OR practice_owner_id = $1`,
    [ownerId]
  );
  return rows[0] ? rows[0].n : 0;
}

// Remove a member from a practice: their account and caseload stay theirs, but
// they detach from the practice (and so lose the owner's billing cover). Scoped
// to the owner, and can never target the owner's own row. Returns the member.
export async function removePracticeSeat(ownerId, memberId) {
  const { rows } = await pool.query(
    `UPDATE clinicians SET practice_owner_id = NULL
     WHERE id = $1 AND practice_owner_id = $2 RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [memberId, ownerId]
  );
  const member = rows[0] || null;
  if (member) await pool.query(`DELETE FROM auth_sessions WHERE clinician_id = $1`, [memberId]);
  return member;
}

// --- MFA (TOTP) ---

export async function getClinicianMfa(clinicianId) {
  const { rows } = await pool.query(
    `SELECT id, mfa_secret, mfa_enabled FROM clinicians WHERE id = $1`,
    [clinicianId]
  );
  return rows[0] || null;
}

export async function setMfaSecret(clinicianId, secret) {
  await pool.query(
    `UPDATE clinicians SET mfa_secret = $1, mfa_enabled = false, updated_at = now() WHERE id = $2`,
    [secret, clinicianId]
  );
}

export async function setMfaEnabled(clinicianId, enabled) {
  await pool.query(
    `UPDATE clinicians SET mfa_enabled = $1, mfa_secret = CASE WHEN $1 THEN mfa_secret ELSE NULL END,
       mfa_backup_codes = CASE WHEN $1 THEN mfa_backup_codes ELSE '[]'::jsonb END, updated_at = now() WHERE id = $2`,
    [enabled, clinicianId]
  );
}

// Backup codes: replace the whole set (hashes only), or use one up. Using one
// removes it in the same statement, so it can't be used twice even by two
// requests at once. Returns how many are left, or null if it wasn't a code.
export async function setMfaBackupCodes(clinicianId, hashes) {
  await pool.query(`UPDATE clinicians SET mfa_backup_codes = $2::jsonb, updated_at = now() WHERE id = $1`, [clinicianId, JSON.stringify(hashes)]);
}
export async function useMfaBackupCode(clinicianId, hash) {
  const { rows } = await pool.query(
    `UPDATE clinicians SET mfa_backup_codes = mfa_backup_codes - $2::text, updated_at = now()
     WHERE id = $1 AND mfa_enabled AND mfa_backup_codes ? $2::text
     RETURNING jsonb_array_length(mfa_backup_codes) AS left`,
    [clinicianId, hash]
  );
  return rows[0] ? rows[0].left : null;
}
export async function countMfaBackupCodes(clinicianId) {
  const { rows } = await pool.query(`SELECT jsonb_array_length(mfa_backup_codes) AS n FROM clinicians WHERE id = $1`, [clinicianId]);
  return rows[0] ? rows[0].n : 0;
}

// Short-lived challenge issued after a correct password when MFA is on; the
// session only starts once the TOTP code checks out.
export async function createMfaChallenge(tokenHash, clinicianId, ttlMinutes) {
  await pool.query(
    `INSERT INTO mfa_challenges (token_hash, clinician_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
    [tokenHash, clinicianId, String(ttlMinutes)]
  );
}

export async function getValidMfaChallenge(tokenHash) {
  const { rows } = await pool.query(
    `SELECT * FROM mfa_challenges WHERE token_hash = $1 AND expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function deleteMfaChallenge(tokenHash) {
  await pool.query(`DELETE FROM mfa_challenges WHERE token_hash = $1`, [tokenHash]);
}

// --- Clinician password reset ---

export async function createPasswordReset(tokenHash, clinicianId, ttlMinutes) {
  await pool.query(
    `INSERT INTO password_resets (token_hash, clinician_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
    [tokenHash, clinicianId, String(ttlMinutes)]
  );
}

export async function getValidPasswordReset(tokenHash) {
  const { rows } = await pool.query(
    `SELECT * FROM password_resets
     WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function consumePasswordReset(tokenHash, clinicianId, newPasswordHash) {
  // One transaction: mark the token used, set the new password, and revoke
  // every existing session for the account.
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      `UPDATE password_resets SET used_at = now() WHERE token_hash = $1`,
      [tokenHash]
    );
    await client.query(
      `UPDATE clinicians SET password_hash = $1, updated_at = now() WHERE id = $2`,
      [newPasswordHash, clinicianId]
    );
    await client.query(
      `DELETE FROM auth_sessions WHERE clinician_id = $1`,
      [clinicianId]
    );
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// --- Patient password resets (self-serve and invited patients) ---
export async function createPatientPasswordReset(tokenHash, patientId, ttlMinutes) {
  await pool.query(
    `INSERT INTO patient_password_resets (token_hash, patient_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
    [tokenHash, patientId, String(ttlMinutes)]
  );
}

export async function getValidPatientPasswordReset(tokenHash) {
  const { rows } = await pool.query(
    `SELECT * FROM patient_password_resets
     WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function consumePatientPasswordReset(tokenHash, patientId, newPasswordHash) {
  // One transaction: mark the token used, set the new password, and sign the
  // patient out everywhere so an old session can't keep the previous password.
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(`UPDATE patient_password_resets SET used_at = now() WHERE token_hash = $1`, [tokenHash]);
    await client.query(`UPDATE patients SET password_hash = $1 WHERE id = $2`, [newPasswordHash, patientId]);
    await client.query(`DELETE FROM patient_sessions WHERE patient_id = $1`, [patientId]);
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// --- Patients ---
// Every query below is scoped by clinician_id: a clinician can only ever see
// or touch their own patients, no matter what IDs the client sends.
// PATIENT_ROW_COLS deliberately excludes password_hash so patient credentials
// never ride along in an API response.

const PATIENT_ROW_COLS = 'id, clinician_id, display_name, email, phone, invite_code, invite_status, account_type, ai_consent_enabled, consent_recorded_at, consent_version, guardian_ack_at, plan, subscription_status, check_in_mode_lock, reminders_enabled, reminder_time, reminder_days, reminder_tz, next_session_at, goals, body_sex, prefs, hep_external, hep_app, lang, plan_questions, created_at, left_at, own_account, shared_since, tour_seen_at';
// SQL for "this check-in (alias c) is one the professional may see".
const PRO_SEES = (c, p) => `${c}.submitted_at >= coalesce(${p}.shared_since, '-infinity'::timestamptz)`;

export async function createPatient(clinicianId, displayName, inviteCode, accountType = 'patient') {
  const { rows } = await pool.query(
    `INSERT INTO patients (clinician_id, display_name, invite_code, account_type) VALUES ($1, $2, $3, $4)
     RETURNING ${PATIENT_ROW_COLS}`,
    [clinicianId, displayName, inviteCode, ['player', 'member'].includes(accountType) ? accountType : 'patient']
  );
  return rows[0];
}

export async function setPatientConsent(clinicianId, patientId, enabled, consentVersion) {
  const { rows } = await pool.query(
    `UPDATE patients SET ai_consent_enabled = $1, consent_recorded_at = now(), consent_version = $2
     WHERE id = $3 AND clinician_id = $4 RETURNING ${PATIENT_ROW_COLS}`,
    [enabled, consentVersion, patientId, clinicianId]
  );
  return rows[0] || null;
}

// Records that the clinician has looked at this patient, so the caseload can
// show "new since you last looked" counts. Scoped by clinician_id.
export async function markPatientReviewed(clinicianId, patientId) {
  await pool.query(
    `UPDATE patients SET last_reviewed_at = now() WHERE id = $1 AND clinician_id = $2`,
    [patientId, clinicianId]
  );
}

export async function getPatient(clinicianId, patientId) {
  // clinician_note is included here (clinician-scoped read only) — it is a
  // private note for the clinician and must never reach the patient scope.
  const { rows } = await pool.query(
    `SELECT ${PATIENT_ROW_COLS}, clinician_note FROM patients WHERE id = $1 AND clinician_id = $2`,
    [patientId, clinicianId]
  );
  return rows[0] || null;
}

// Update the clinician's private note/reminders for one of their patients.
// Ownership is enforced in the WHERE clause; a patient can never call this.
export async function updatePatientNote(clinicianId, patientId, note) {
  const { rows } = await pool.query(
    `UPDATE patients SET clinician_note = $1 WHERE id = $2 AND clinician_id = $3 RETURNING id`,
    [note, patientId, clinicianId]
  );
  return rows[0] || null;
}

// Set (or clear, with null) a patient's next in-clinic appointment date, so the
// dashboard can show today's roster. Clinician-owned; ownership is in the WHERE.
export async function setPatientNextSession(clinicianId, patientId, dateOrNull) {
  const { rows } = await pool.query(
    `UPDATE patients SET next_session_at = $1 WHERE id = $2 AND clinician_id = $3 RETURNING ${PATIENT_ROW_COLS}`,
    [dateOrNull, patientId, clinicianId]
  );
  return rows[0] || null;
}

// Set how a patient may check in: 'any' (questions or write/speak), 'questions'
// (guided questions only) or 'free' (write or speak only). Clinician-owned and
// enforced server-side when a check-in comes in. Ownership is in the WHERE.
export async function setPatientCheckInMode(clinicianId, patientId, mode) {
  const { rows } = await pool.query(
    `UPDATE patients SET check_in_mode_lock = $1 WHERE id = $2 AND clinician_id = $3 RETURNING ${PATIENT_ROW_COLS}`,
    [mode, patientId, clinicianId]
  );
  return rows[0] || null;
}

// Count a clinician's active patients (excludes those already marked as having
// left — removing one frees a slot immediately). Used to enforce plan caps.
export async function countActivePatients(clinicianId) {
  const { rows } = await pool.query(
    `SELECT count(*)::int AS n FROM patients WHERE clinician_id = $1 AND left_at IS NULL`,
    [clinicianId]
  );
  return rows[0] ? rows[0].n : 0;
}

export async function listPatients(clinicianId) {
  // Triage-oriented: per patient we return recent activity so the caseload can
  // surface who needs attention without the clinician opening each profile.
  // Ordered flagged-first, then most-recent check-in, so the top of the list
  // is always "who to look at now".
  const { rows } = await pool.query(
    `SELECT ${PATIENT_ROW_COLS.split(', ').map(c => 'p.' + c).join(', ')}, p.clinician_note,
       count(c.id) FILTER (WHERE c.deleted_at IS NULL)::int AS check_in_count,
       count(c.id) FILTER (WHERE c.deleted_at IS NULL AND c.submitted_at > now() - interval '7 days')::int AS recent_check_in_count,
       count(c.id) FILTER (WHERE c.deleted_at IS NULL AND c.submitted_at > coalesce(p.last_reviewed_at, '-infinity'::timestamptz))::int AS new_check_in_count,
       max(c.submitted_at) FILTER (WHERE c.deleted_at IS NULL) AS last_check_in_at,
       coalesce(bool_or(c.risk_flag AND c.deleted_at IS NULL AND c.submitted_at > now() - interval '48 hours'), false) AS has_recent_risk,
       coalesce(bool_or((c.pain_sensations @? '$.* ? (@ == "numb")') AND c.deleted_at IS NULL AND c.submitted_at > now() - interval '14 days'), false) AS has_recent_nerve_flag,
       last.mood_score AS last_mood
     FROM patients p
     LEFT JOIN check_ins c ON c.patient_id = p.id AND ${PRO_SEES('c', 'p')}
     LEFT JOIN LATERAL (
       SELECT mood_score FROM check_ins lc
       WHERE lc.patient_id = p.id AND lc.deleted_at IS NULL AND ${PRO_SEES('lc', 'p')}
       ORDER BY lc.submitted_at DESC LIMIT 1
     ) last ON true
     WHERE p.clinician_id = $1
     GROUP BY p.id, last.mood_score
     ORDER BY has_recent_risk DESC,
       max(c.submitted_at) FILTER (WHERE c.deleted_at IS NULL) DESC NULLS LAST,
       p.created_at DESC`,
    [clinicianId]
  );
  return rows;
}

// --- Patient auth (patient-facing scope) ---
// A patient signs in with credentials attached to their own patients row.
// There is deliberately no query here that returns more than one patient:
// the patient scope has no caseload concept at all.

export async function getPatientByInviteCode(inviteCode) {
  const { rows } = await pool.query(
    `SELECT * FROM patients WHERE invite_code = $1`,
    [inviteCode]
  );
  return rows[0] || null;
}

export async function getPatientByEmail(email) {
  const { rows } = await pool.query(
    `SELECT * FROM patients WHERE lower(email) = lower($1)`,
    [email]
  );
  return rows[0] || null;
}

// Self-serve signup: a patient who bought Between on their own, with no
// therapist behind them. clinician_id stays NULL — there is no caseload and
// no clinician can ever see this row (all therapist queries are scoped by
// clinician_id). invite_status is 'accepted' since there was never an invite.
export async function createSelfServePatient(displayName, email, passwordHash, plan, guardianAck) {
  const { rows } = await pool.query(
    `INSERT INTO patients (clinician_id, display_name, email, password_hash, invite_status, plan, subscription_status, guardian_ack_at)
     VALUES (NULL, $1, $2, $3, 'accepted', $4, $5, $6)
     RETURNING ${PATIENT_ROW_COLS}`,
    [displayName, email, passwordHash, plan || null, plan ? 'incomplete' : null, guardianAck ? new Date() : null]
  );
  return rows[0];
}

// Stripe subscription state for a self-serve patient. Scoped by id only — a
// patient owns exactly one row and there's no clinician in this flow.
export async function updatePatientSubscription(patientId, { status, plan, customerId, subscriptionId, currency }) {
  const { rows } = await pool.query(
    `UPDATE patients SET
       subscription_status = coalesce($1, subscription_status),
       plan = coalesce($2, plan),
       stripe_customer_id = coalesce($3, stripe_customer_id),
       stripe_subscription_id = coalesce($4, stripe_subscription_id),
       billing_currency = coalesce($5, billing_currency)
     WHERE id = $6 RETURNING ${PATIENT_ROW_COLS}`,
    [status || null, plan || null, customerId || null, subscriptionId || null, currency || null, patientId]
  );
  return rows[0] || null;
}

export async function getPatientById(patientId) {
  const { rows } = await pool.query(
    `SELECT ${PATIENT_ROW_COLS} FROM patients WHERE id = $1`,
    [patientId]
  );
  return rows[0] || null;
}

export async function getPatientStripe(patientId) {
  const { rows } = await pool.query(
    `SELECT stripe_subscription_id, stripe_customer_id, subscription_status FROM patients WHERE id = $1`,
    [patientId]
  );
  return rows[0] || null;
}

export async function getPatientByStripeSubscription(subscriptionId) {
  const { rows } = await pool.query(
    `SELECT ${PATIENT_ROW_COLS} FROM patients WHERE stripe_subscription_id = $1`,
    [subscriptionId]
  );
  return rows[0] || null;
}

export async function acceptPatientInvite(patientId, email, passwordHash, guardianAck) {
  const { rows } = await pool.query(
    `UPDATE patients SET email = $1, password_hash = $2, invite_status = 'accepted',
       guardian_ack_at = COALESCE(guardian_ack_at, $4)
     WHERE id = $3 AND invite_status = 'pending'
     RETURNING ${PATIENT_ROW_COLS}`,
    [email, passwordHash, patientId, guardianAck ? new Date() : null]
  );
  return rows[0] || null;
}

export async function setOwnConsent(patientId, enabled, consentVersion) {
  const { rows } = await pool.query(
    `UPDATE patients SET ai_consent_enabled = $1, consent_recorded_at = now(), consent_version = $2
     WHERE id = $3 RETURNING ${PATIENT_ROW_COLS}`,
    [enabled, consentVersion, patientId]
  );
  return rows[0] || null;
}

export async function createPatientSession(tokenHash, patientId, ttlDays) {
  await pool.query(
    `INSERT INTO patient_sessions (token_hash, patient_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' days')::interval)`,
    [tokenHash, patientId, String(ttlDays)]
  );
}

// When this person's professional last opened their check-ins (null if they
// have no professional or it hasn't happened). Lets a client see "Seen".
export async function setCalendarFeed(clinicianId, encrypted, host) {
  await pool.query(
    `UPDATE clinicians SET cal_feed = $2, cal_feed_host = $3, cal_feed_synced_at = NULL, cal_feed_status = NULL WHERE id = $1`,
    [clinicianId, encrypted, host]
  );
}
export async function getCalendarFeed(clinicianId) {
  const { rows } = await pool.query(
    `SELECT cal_feed, cal_feed_host, cal_feed_synced_at, cal_feed_status FROM clinicians WHERE id = $1`, [clinicianId]);
  return rows[0] || null;
}
export async function setCalendarFeedResult(clinicianId, status) {
  await pool.query(`UPDATE clinicians SET cal_feed_synced_at = now(), cal_feed_status = $2 WHERE id = $1`, [clinicianId, String(status).slice(0, 300)]);
}
// Feeds not read in the last `hours` hours, oldest first.
export async function listCalendarFeedsDue(hours, limit = 50) {
  const { rows } = await pool.query(
    `SELECT id FROM clinicians WHERE cal_feed IS NOT NULL
       AND (cal_feed_synced_at IS NULL OR cal_feed_synced_at < now() - ($1 || ' hours')::interval)
     ORDER BY cal_feed_synced_at NULLS FIRST LIMIT $2`, [String(hours), limit]);
  return rows.map(r => r.id);
}

export async function markTourSeen(table, id) {
  if (table !== 'clinicians' && table !== 'patients') return;
  await pool.query(`UPDATE ${table} SET tour_seen_at = coalesce(tour_seen_at, now()) WHERE id = $1`, [id]);
}

export async function getPatientLastReviewed(patientId) {
  const { rows } = await pool.query(
    `SELECT p.last_reviewed_at FROM patients p WHERE p.id = $1 AND p.clinician_id IS NOT NULL`,
    [patientId]
  );
  return rows[0] ? rows[0].last_reviewed_at : null;
}

export async function getPatientBySession(tokenHash) {
  const { rows } = await pool.query(
    `SELECT ${PATIENT_ROW_COLS.split(', ').map(c => 'p.' + c).join(', ')}, c.account_type AS clinician_account_type, c.discipline AS clinician_discipline, c.name AS clinician_name, c.brand AS clinician_brand, c.plan AS clinician_plan, c.email AS clinician_email
     FROM patient_sessions s JOIN patients p ON p.id = s.patient_id
     LEFT JOIN clinicians c ON c.id = p.clinician_id
     WHERE s.token_hash = $1 AND s.expires_at > now()`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function deletePatientSession(tokenHash) {
  await pool.query(`DELETE FROM patient_sessions WHERE token_hash = $1`, [tokenHash]);
}

// Patient "password reset" is therapist-mediated (no patient email infra
// needed): the clinician resets app access, which issues a fresh one-time
// invite code, clears the old password, and revokes the patient's sessions.
// History and consent stay intact — same patient row.
export async function resetPatientAccess(clinicianId, patientId, newInviteCode) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    // Never on a person's own account: their login is theirs, not the professional's.
    const { rows } = await client.query(
      `UPDATE patients SET invite_code = $1, invite_status = 'pending', password_hash = NULL
       WHERE id = $2 AND clinician_id = $3 AND own_account = false RETURNING ${PATIENT_ROW_COLS}`,
      [newInviteCode, patientId, clinicianId]
    );
    if (rows[0]) {
      await client.query(`DELETE FROM patient_sessions WHERE patient_id = $1`, [patientId]);
    }
    await client.query('COMMIT');
    return rows[0] || null;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// Permanently delete a patient and everything tied to them. Scoped to the
// owning clinician so no one can delete another clinician's patient. Foreign
// keys cascade to check-ins (and their alerts), audio, and sessions.
// "Removing" a patient no longer erases them immediately. It marks them as
// having left: their login/check-in access is cut (their sessions are dropped),
// but the clinician keeps read + download access to the existing record for a
// grace period. purgeExpiredPatients() hard-deletes them once the window is up.
export async function markPatientLeft(clinicianId, patientId) {
  // Their own account: removing them disconnects it (it goes back to being an
  // individual account) instead of scheduling it for erasure.
  const own = await pool.query(`SELECT own_account FROM patients WHERE id = $1 AND clinician_id = $2`, [patientId, clinicianId]);
  if (own.rows[0] && own.rows[0].own_account) {
    const back = await disconnectOwnAccount(patientId, clinicianId);
    return back ? { ...back, disconnected: true } : null;
  }
  const { rows } = await pool.query(
    `UPDATE patients SET left_at = now()
     WHERE id = $1 AND clinician_id = $2 AND left_at IS NULL
     RETURNING ${PATIENT_ROW_COLS}`,
    [patientId, clinicianId]
  );
  const patient = rows[0] || null;
  if (patient) {
    await pool.query(`DELETE FROM patient_sessions WHERE patient_id = $1`, [patientId]);
  }
  return patient;
}

// The person deletes their own account (App Store rule: anyone who can create
// an account must be able to delete it in the app). Invited by a professional:
// they leave now (access cut, sessions dropped) and purgeExpiredPatients()
// erases everything after the same grace window, so the professional can
// keep the record they're responsible for. Self-serve: erased right away.
export async function deleteOwnPatientAccount(patientId) {
  const { rows } = await pool.query(`SELECT clinician_id FROM patients WHERE id = $1`, [patientId]);
  if (!rows[0]) return null;
  if (rows[0].clinician_id) {
    await pool.query(`UPDATE patients SET left_at = coalesce(left_at, now()), reminders_enabled = false WHERE id = $1`, [patientId]);
    await pool.query(`DELETE FROM patient_sessions WHERE patient_id = $1`, [patientId]);
    return { mode: 'left' };
  }
  await pool.query(`DELETE FROM patients WHERE id = $1`, [patientId]);
  return { mode: 'deleted' };
}

// An individual (self-serve) account connects to a professional with the
// invite code the professional made for them. The professional's placeholder
// (what they set up before the person joined: name, private note, program,
// plan questions, messages, documents) moves onto the person's own account,
// and the placeholder is removed: one record, owned by the person. Their
// earlier check-ins stay private unless shareHistory is true.
// Returns { patient } or { error: 'invalid' | 'connected' | 'unavailable' }.
export async function connectOwnAccount(patientId, inviteCode, shareHistory) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const me = (await client.query(`SELECT id, clinician_id, left_at FROM patients WHERE id = $1 FOR UPDATE`, [patientId])).rows[0];
    if (!me) { await client.query('ROLLBACK'); return { error: 'invalid' }; }
    if (me.clinician_id) { await client.query('ROLLBACK'); return { error: 'connected' }; }
    const ph = (await client.query(
      `SELECT p.* FROM patients p JOIN clinicians c ON c.id = p.clinician_id
       WHERE p.invite_code = $1 AND p.invite_status = 'pending' AND p.email IS NULL
         AND p.left_at IS NULL AND p.id <> $2
       FOR UPDATE OF p`,
      [inviteCode, patientId]
    )).rows[0];
    if (!ph) { await client.query('ROLLBACK'); return { error: 'invalid' }; }
    for (const t of ['patient_exercises', 'clinician_messages', 'patient_documents', 'recording_consents', 'session_topics']) {
      await client.query(`UPDATE ${t} SET patient_id = $1 WHERE patient_id = $2`, [patientId, ph.id]);
    }
    await client.query(`DELETE FROM patients WHERE id = $1`, [ph.id]);
    const { rows } = await client.query(
      `UPDATE patients SET clinician_id = $2, account_type = $3, display_name = coalesce($4, display_name),
         clinician_note = $5, next_session_at = $6, check_in_mode_lock = $7,
         plan_questions = $8, plan_questions_at = $9, hep_external = coalesce($10, false), hep_app = $11,
         own_account = true, shared_since = $12, last_reviewed_at = NULL, left_at = NULL
       WHERE id = $1 RETURNING ${PATIENT_ROW_COLS}`,
      [patientId, ph.clinician_id, ph.account_type || 'patient', ph.display_name || null,
        ph.clinician_note || null, ph.next_session_at || null, ph.check_in_mode_lock || 'any',
        ph.plan_questions ? JSON.stringify(ph.plan_questions) : null, ph.plan_questions_at || null,
        ph.hep_external, ph.hep_app || null, shareHistory ? null : new Date()]
    );
    await client.query('COMMIT');
    return { patient: rows[0] };
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// Back to an individual account: the person leaves (or the professional
// removes them). Everything the professional added (private note, program,
// plan questions, messages, recording consent, documents they uploaded) goes,
// and the professional loses access at once. The person keeps all their own
// check-ins, goals and notes. clinicianId (optional) scopes it to that professional.
export async function disconnectOwnAccount(patientId, clinicianId = null) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const me = (await client.query(
      `SELECT id, clinician_id FROM patients WHERE id = $1 AND own_account = true AND clinician_id IS NOT NULL
         AND ($2::uuid IS NULL OR clinician_id = $2) FOR UPDATE`,
      [patientId, clinicianId]
    )).rows[0];
    if (!me) { await client.query('ROLLBACK'); return null; }
    await client.query(`DELETE FROM clinician_messages WHERE patient_id = $1`, [patientId]);
    await client.query(`DELETE FROM patient_exercises WHERE patient_id = $1`, [patientId]);
    await client.query(`DELETE FROM recording_consents WHERE patient_id = $1`, [patientId]);
    await client.query(`DELETE FROM patient_documents WHERE patient_id = $1 AND uploaded_by = 'clinician'`, [patientId]);
    const { rows } = await client.query(
      `UPDATE patients SET clinician_id = NULL, account_type = 'patient', own_account = false, shared_since = NULL,
         clinician_note = NULL, next_session_at = NULL, check_in_mode_lock = 'any', plan_questions = NULL,
         plan_questions_at = NULL, hep_external = false, hep_app = NULL, last_reviewed_at = NULL,
         last_visit_at = NULL, prev_visit_at = NULL, invite_code = NULL, left_at = NULL
       WHERE id = $1 RETURNING ${PATIENT_ROW_COLS}`,
      [patientId]
    );
    await client.query('COMMIT');
    return rows[0] || null;
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}

// Permanently erase a patient and all their data (cascades to check-ins,
// summaries, voice memos, alerts, notes, sessions). Scoped to the clinician.
export async function deletePatient(clinicianId, patientId) {
  const own = await pool.query(`SELECT own_account FROM patients WHERE id = $1 AND clinician_id = $2`, [patientId, clinicianId]);
  if (own.rows[0] && own.rows[0].own_account) {
    const back = await disconnectOwnAccount(patientId, clinicianId);
    return back ? { id: back.id, disconnected: true } : null;
  }
  const { rows } = await pool.query(
    `DELETE FROM patients WHERE id = $1 AND clinician_id = $2 RETURNING id`,
    [patientId, clinicianId]
  );
  return rows[0] || null;
}

// Sweep that permanently deletes patients whose grace period has elapsed. Runs
// lazily (called when a clinician loads their caseload) so no cron is needed;
// the interval is expressed in days. Returns how many were purged.
export async function purgeExpiredPatients(graceDays = 14) {
  const { rows } = await pool.query(
    `DELETE FROM patients
     WHERE left_at IS NOT NULL AND left_at < now() - ($1 || ' days')::interval
     RETURNING id`,
    [String(Math.max(0, Math.floor(graceDays)))]
  );
  return rows.length;
}

// --- Check-in reminders ---
// A patient can opt in to check-in reminders on their own schedule. It's their
// own choice (set from patient settings), off by default. Reminders go by text
// to the phone number they give, at the time(s) they pick; the nudge also
// carries a stable per-patient token so it can be unsubscribed in one click
// without signing in. The token is minted the first time reminders are turned
// on and kept thereafter so old links keep working. Null phone/time/days/tz
// leave the stored value as-is (so toggling off doesn't wipe the schedule).
export async function setPatientReminders(patientId, enabled, token, { phone, time, days, tz, lang } = {}) {
  const { rows } = await pool.query(
    `UPDATE patients SET
       reminders_enabled = $1,
       reminder_token = CASE WHEN $1 AND reminder_token IS NULL THEN $2 ELSE reminder_token END,
       phone = COALESCE($4, phone),
       reminder_time = COALESCE($5, reminder_time),
       reminder_days = COALESCE($6, reminder_days),
       reminder_tz = COALESCE($7, reminder_tz),
       lang = COALESCE($8, lang)
     WHERE id = $3 RETURNING ${PATIENT_ROW_COLS}`,
    [!!enabled, token || null, patientId, phone || null, time || null, days == null ? null : days, tz || null, lang === 'fr' || lang === 'en' ? lang : null]
  );
  return rows[0] || null;
}

// A self-serve individual's own intentions/goals (a small JSON array of short
// strings). Set by the patient for themselves; read back on their profile.
export async function setPatientBodySex(patientId, sex) {
  const { rows } = await pool.query(
    `UPDATE patients SET body_sex = $2 WHERE id = $1 RETURNING ${PATIENT_ROW_COLS}`,
    [patientId, sex === 'f' ? 'f' : 'm']
  );
  return rows[0] || null;
}

export async function setPatientGoals(patientId, goals) {
  const { rows } = await pool.query(
    `UPDATE patients SET goals = $2 WHERE id = $1 RETURNING ${PATIENT_ROW_COLS}`,
    [patientId, JSON.stringify(Array.isArray(goals) ? goals : [])]
  );
  return rows[0] || null;
}

// One-click unsubscribe from the email link. Scoped by the opaque token only —
// no session needed. Returns the patient's display name so the landing page can
// confirm, or null if the token is unknown.
export async function disableRemindersByToken(token) {
  const { rows } = await pool.query(
    `UPDATE patients SET reminders_enabled = false
     WHERE reminder_token = $1 RETURNING display_name`,
    [token]
  );
  return rows[0] ? rows[0].display_name : null;
}

// The daily sweep's query: patients who opted in, have a usable account, and
// whose most recent live check-in (or account creation, if they've never
// checked in) is older than quietDays — excluding anyone reminded within
// cooldownDays so we never nag. Capped for safety. Returns only what the email
// needs.
export async function findPatientsNeedingReminder(quietDays, cooldownDays) {
  const { rows } = await pool.query(
    `SELECT p.id, p.email, p.phone, p.display_name, p.reminder_token, p.lang,
            cl.account_type AS clinician_account_type, cl.discipline AS clinician_discipline
     FROM patients p
     LEFT JOIN clinicians cl ON cl.id = p.clinician_id
     LEFT JOIN LATERAL (
       SELECT max(c.submitted_at) AS last_at
       FROM check_ins c
       WHERE c.patient_id = p.id AND c.deleted_at IS NULL
     ) ci ON true
     WHERE p.reminders_enabled = true
       AND p.reminder_time IS NULL
       AND (p.phone IS NOT NULL OR p.email IS NOT NULL)
       AND p.password_hash IS NOT NULL
       AND p.reminder_token IS NOT NULL
       AND p.left_at IS NULL
       AND (p.last_reminded_at IS NULL OR p.last_reminded_at < now() - ($2 || ' days')::interval)
       AND coalesce(ci.last_at, p.created_at) < now() - ($1 || ' days')::interval
     ORDER BY coalesce(ci.last_at, p.created_at) ASC
     LIMIT 500`,
    [String(Math.max(1, Math.floor(quietDays))), String(Math.max(0, Math.floor(cooldownDays)))]
  );
  return rows;
}

// Patients who set their own reminder schedule (a time of day, and optionally
// which weekdays). Timezone/day/time matching is done in the app layer — SQL
// just returns the opted-in, reachable ones with their schedule and when they
// were last reminded, so the sweep can decide who's due right now.
export async function findScheduledReminderCandidates() {
  const { rows } = await pool.query(
    `SELECT p.id, p.email, p.phone, p.display_name, p.reminder_token, p.lang,
            p.reminder_time, p.reminder_days, p.reminder_tz, p.last_reminded_at,
            c.account_type AS clinician_account_type, c.discipline AS clinician_discipline
     FROM patients p
     LEFT JOIN clinicians c ON c.id = p.clinician_id
     WHERE p.reminders_enabled = true
       AND p.reminder_time IS NOT NULL
       AND (p.phone IS NOT NULL OR p.email IS NOT NULL)
       AND p.password_hash IS NOT NULL
       AND p.reminder_token IS NOT NULL
       AND p.left_at IS NULL
     LIMIT 2000`
  );
  return rows;
}

// Atomically claim the right to remind this patient now: stamps last_reminded_at
// only if it's unset or older than minGapHours, and returns true only to the
// caller that won the claim. This makes the sweep safe against overlapping runs
// (or a mis-set tick) — two concurrent sweeps can never both text one patient,
// because the loser's conditional UPDATE matches no row. Default gap (20h) sits
// safely under a daily cadence so it never blocks the next day's reminder.
export async function markPatientReminded(patientId, minGapHours = 20) {
  const { rows } = await pool.query(
    `UPDATE patients SET last_reminded_at = now()
     WHERE id = $1 AND (last_reminded_at IS NULL OR last_reminded_at < now() - ($2 || ' hours')::interval)
     RETURNING id`,
    [patientId, String(Math.max(0, Math.floor(minGapHours)))]
  );
  return rows.length > 0;
}

// --- Audio uploads (voice memos) ---
// Stored as bytea for the MVP so no object-storage account is needed.
// TODO before real scale: move to S3/R2-style object storage and keep only
// the object key here (backend-spec.md's audio_object_key).

export async function createAudioUploadToken(tokenHash, patientId, ttlMinutes) {
  await pool.query(
    `INSERT INTO audio_upload_tokens (token_hash, patient_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
    [tokenHash, patientId, String(ttlMinutes)]
  );
}

export async function consumeAudioUploadToken(tokenHash) {
  const { rows } = await pool.query(
    `UPDATE audio_upload_tokens SET used_at = now()
     WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()
     RETURNING patient_id`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function storeAudioUpload(patientId, mime, data) {
  const { rows } = await pool.query(
    `INSERT INTO audio_uploads (patient_id, mime, data) VALUES ($1, $2, $3) RETURNING id`,
    [patientId, mime, data]
  );
  return rows[0].id;
}

export async function getAudioUploadOwned(uploadId, patientId) {
  const { rows } = await pool.query(
    `SELECT id, mime, data FROM audio_uploads WHERE id = $1 AND patient_id = $2`,
    [uploadId, patientId]
  );
  return rows[0] || null;
}

export async function getAudioForClinician(uploadId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT a.id, a.mime, a.data
     FROM audio_uploads a JOIN patients p ON p.id = a.patient_id
     WHERE a.id = $1 AND p.clinician_id = $2 AND a.created_at >= coalesce(p.shared_since, '-infinity'::timestamptz)`,
    [uploadId, clinicianId]
  );
  return rows[0] || null;
}

// Photos of a hurting body part, attached to a pain check-in. Same signed-URL
// upload flow as voice memos, stored as bytea for the MVP.

export async function createPhotoUploadToken(tokenHash, patientId, ttlMinutes) {
  await pool.query(
    `INSERT INTO photo_upload_tokens (token_hash, patient_id, expires_at)
     VALUES ($1, $2, now() + ($3 || ' minutes')::interval)`,
    [tokenHash, patientId, String(ttlMinutes)]
  );
}

export async function consumePhotoUploadToken(tokenHash) {
  const { rows } = await pool.query(
    `UPDATE photo_upload_tokens SET used_at = now()
     WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()
     RETURNING patient_id`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function storePhotoUpload(patientId, mime, data) {
  const { rows } = await pool.query(
    `INSERT INTO photo_uploads (patient_id, mime, data) VALUES ($1, $2, $3) RETURNING id`,
    [patientId, mime, data]
  );
  return rows[0].id;
}

export async function getPhotoUploadOwned(uploadId, patientId) {
  const { rows } = await pool.query(
    `SELECT id, mime, data FROM photo_uploads WHERE id = $1 AND patient_id = $2`,
    [uploadId, patientId]
  );
  return rows[0] || null;
}

export async function getPhotoForClinician(uploadId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT a.id, a.mime, a.data
     FROM photo_uploads a JOIN patients p ON p.id = a.patient_id
     WHERE a.id = $1 AND p.clinician_id = $2 AND a.created_at >= coalesce(p.shared_since, '-infinity'::timestamptz)`,
    [uploadId, clinicianId]
  );
  return rows[0] || null;
}

// --- Patient intake documents (AI-reviewed) ---

// The context the AI needs to interpret a document for the right profession:
// the patient's display name and consent, plus the clinician's discipline /
// account type (null for an individual using Between on their own).
export async function getPatientDocContext(patientId) {
  const { rows } = await pool.query(
    `SELECT p.id, p.display_name, p.account_type, p.ai_consent_enabled, p.lang,
            c.account_type AS clinician_account_type, c.discipline AS clinician_discipline, c.lang AS clinician_lang
     FROM patients p LEFT JOIN clinicians c ON c.id = p.clinician_id
     WHERE p.id = $1`,
    [patientId]
  );
  return rows[0] || null;
}

export async function createDocumentUploadToken(tokenHash, patientId, uploadedBy, ttlMinutes) {
  await pool.query(
    `INSERT INTO document_upload_tokens (token_hash, patient_id, uploaded_by, expires_at)
     VALUES ($1, $2, $3, now() + ($4 || ' minutes')::interval)`,
    [tokenHash, patientId, uploadedBy, String(ttlMinutes)]
  );
}

export async function consumeDocumentUploadToken(tokenHash) {
  const { rows } = await pool.query(
    `UPDATE document_upload_tokens SET used_at = now()
     WHERE token_hash = $1 AND used_at IS NULL AND expires_at > now()
     RETURNING patient_id, uploaded_by`,
    [tokenHash]
  );
  return rows[0] || null;
}

export async function storePatientDocument(patientId, { uploadedBy, filename, mime, data }) {
  const { rows } = await pool.query(
    `INSERT INTO patient_documents (patient_id, uploaded_by, filename, mime, data)
     VALUES ($1, $2, $3, $4, $5) RETURNING id`,
    [patientId, uploadedBy || 'patient', filename || null, mime, data]
  );
  return rows[0].id;
}

// --- Clinic setups (owner-made accounts with a private export link) ---

const SETUP_COLS = `s.id, s.clinician_id, s.lang, s.software, s.test, s.status, s.charts, s.patients, s.skipped, s.uploads, s.last_error,
  s.last_upload_at, s.claim_sent_at, s.expires_at, s.created_at, s.kind,
  (s.status = 'processing' AND s.last_upload_at < now() - interval '30 minutes') AS stuck,
  COALESCE(c.name, NULLIF(s.contact, '')) AS name, COALESCE(c.email, NULLIF(s.email, '')) AS email,
  COALESCE(NULLIF(c.practice_name, ''), NULLIF(s.practice, '')) AS practice_name,
  s.contact AS prefill_name, s.email AS prefill_email,
  c.licence_verified, c.licence_number, c.licence_order, c.discipline, c.account_type,
  (SELECT max(cs.created_at) FROM auth_sessions cs WHERE cs.clinician_id = c.id) AS signed_in_at`;

export async function createClinicSetup(tokenHash, lang, ttlDays, { software = '', practice = '', contact = '', email = '', kind = '', test = false } = {}) {
  const { rows } = await pool.query(
    `INSERT INTO clinic_setups (token_hash, lang, expires_at, software, practice, contact, email, kind, test)
     VALUES ($1, $2, now() + ($3 || ' days')::interval, $4, $5, $6, $7, $8, $9) RETURNING id`,
    [tokenHash, lang === 'en' ? 'en' : 'fr', String(ttlDays), String(software).slice(0, 40), String(practice).slice(0, 160), String(contact).slice(0, 120), String(email).slice(0, 200), String(kind).slice(0, 40), !!test]
  );
  return rows[0].id;
}

// The clinic made (or signed in to) its account on the private page.
export async function linkClinicSetup(id, clinicianId) {
  await pool.query(`UPDATE clinic_setups SET clinician_id = $2 WHERE id = $1`, [id, clinicianId]);
}

export async function listClinicSetups() {
  const { rows } = await pool.query(
    `SELECT ${SETUP_COLS} FROM clinic_setups s LEFT JOIN clinicians c ON c.id = s.clinician_id ORDER BY s.created_at DESC LIMIT 100`
  );
  return rows;
}

export async function getClinicSetup(id) {
  const { rows } = await pool.query(
    `SELECT ${SETUP_COLS} FROM clinic_setups s LEFT JOIN clinicians c ON c.id = s.clinician_id WHERE s.id = $1`, [id]
  );
  return rows[0] || null;
}

// The setup a private link points to, while it hasn't expired.
export async function getClinicSetupByToken(tokenHash) {
  const { rows } = await pool.query(
    `SELECT ${SETUP_COLS} FROM clinic_setups s LEFT JOIN clinicians c ON c.id = s.clinician_id
     WHERE s.token_hash = $1 AND s.expires_at > now()`, [tokenHash]
  );
  return rows[0] || null;
}

export async function replaceClinicSetupToken(id, tokenHash, ttlDays) {
  await pool.query(
    `UPDATE clinic_setups SET token_hash = $2, expires_at = now() + ($3 || ' days')::interval WHERE id = $1`,
    [id, tokenHash, String(ttlDays)]
  );
}

// Claim the setup for one upload at a time; false when one is already running.
export async function startClinicSetupUpload(id) {
  const { rowCount } = await pool.query(
    `UPDATE clinic_setups SET status = 'processing', last_error = NULL
     WHERE id = $1 AND (status <> 'processing' OR last_upload_at < now() - interval '30 minutes')`, [id]
  );
  if (rowCount) await pool.query(`UPDATE clinic_setups SET last_upload_at = now() WHERE id = $1`, [id]);
  return rowCount > 0;
}

export async function finishClinicSetupUpload(id, { charts = 0, patients = 0, skipped = 0, fail = null }) {
  await pool.query(
    `UPDATE clinic_setups SET status = $2, charts = charts + $3, patients = patients + $4, skipped = skipped + $5,
       uploads = uploads + CASE WHEN $2 = 'received' THEN 1 ELSE 0 END, last_error = $6, last_upload_at = now()
     WHERE id = $1`,
    [id, fail ? 'error' : 'received', charts, patients, skipped, fail]
  );
}

export async function getClinicSetupImportState(id) {
  const { rows } = await pool.query(`SELECT import_state FROM clinic_setups WHERE id = $1`, [id]);
  return (rows[0] && rows[0].import_state) || {};
}
export async function saveClinicSetupImportState(id, state) {
  await pool.query(`UPDATE clinic_setups SET import_state = $2 WHERE id = $1`, [id, JSON.stringify(state)]);
}
// Rename a patient only if their name is still what we expect (never over a
// name the professional changed).
export async function renamePatientIfUnchanged(clinicianId, patientId, from, to) {
  await pool.query(`UPDATE patients SET display_name = $4 WHERE id = $2 AND clinician_id = $1 AND display_name = $3`, [clinicianId, patientId, from, to]);
}
// Is this patient still on the clinician's active list (not removed since)?
export async function activePatientIds(clinicianId, ids) {
  if (!ids.length) return new Set();
  const { rows } = await pool.query(`SELECT id FROM patients WHERE clinician_id = $1 AND left_at IS NULL AND id = ANY($2::uuid[])`, [clinicianId, ids]);
  return new Set(rows.map(r => r.id));
}

// What a test import made, for the owner to check: each patient with their
// documents (name and reading status) and private note.
export async function clinicImportResults(clinicianId) {
  const { rows } = await pool.query(
    `SELECT p.id, p.display_name, p.clinician_note, p.ai_consent_enabled,
       COALESCE(json_agg(json_build_object('filename', d.filename, 'status', d.ai_status, 'summary', d.ai_summary) ORDER BY d.created_at)
         FILTER (WHERE d.id IS NOT NULL), '[]') AS docs
     FROM patients p LEFT JOIN patient_documents d ON d.patient_id = p.id
     WHERE p.clinician_id = $1 AND p.left_at IS NULL
     GROUP BY p.id ORDER BY p.display_name`, [clinicianId]);
  return rows;
}
// A test clinic, removed with everything it made (patients go with it).
export async function deleteTestClinician(clinicianId) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(`SELECT 1 FROM clinic_setups WHERE clinician_id = $1 AND test`, [clinicianId]);
    if (rows.length) {
      await client.query(`DELETE FROM patients WHERE clinician_id = $1`, [clinicianId]);
      await client.query(`DELETE FROM clinicians WHERE id = $1`, [clinicianId]);
    }
    await client.query('COMMIT');
  } catch (e) { await client.query('ROLLBACK').catch(() => {}); throw e; }
  finally { client.release(); }
}

export async function setClinicSetupStatus(id, status) {
  await pool.query(`UPDATE clinic_setups SET status = $2 WHERE id = $1`, [id, status]);
}

export async function markClinicSetupClaimSent(id) {
  await pool.query(`UPDATE clinic_setups SET claim_sent_at = now() WHERE id = $1`, [id]);
}

export async function deleteClinicSetup(id) {
  await pool.query(`DELETE FROM clinic_setups WHERE id = $1`, [id]);
}

// Patients of this clinician with imported charts still waiting to be read, and
// no decision of their own on AI review.
export async function listPatientsWithUnreadCharts(clinicianId) {
  const { rows } = await pool.query(
    `SELECT p.id, count(d.id)::int AS charts FROM patients p
     JOIN patient_documents d ON d.patient_id = p.id AND d.ai_status = 'skipped' AND d.uploaded_by = 'clinician'
     WHERE p.clinician_id = $1 AND p.left_at IS NULL AND p.consent_recorded_at IS NULL
     GROUP BY p.id`, [clinicianId]
  );
  return rows;
}

// Documents left unread because the patient hadn't agreed to AI review yet,
// so they can be read once consent is given.
export async function listSkippedDocumentIds(patientId) {
  const { rows } = await pool.query(
    `SELECT id FROM patient_documents WHERE patient_id = $1 AND ai_status = 'skipped' ORDER BY created_at`,
    [patientId]
  );
  return rows.map(r => r.id);
}

export async function setDocumentInterpretation(documentId, { summary, fields, status, modelVersion }) {
  const { rows } = await pool.query(
    `UPDATE patient_documents
     SET ai_summary = $1, ai_fields = $2, ai_status = $3, model_version = $4
     WHERE id = $5
     RETURNING id, uploaded_by, filename, mime, ai_summary, ai_fields, ai_status, created_at`,
    [summary || null, fields ? JSON.stringify(fields) : null, status, modelVersion || null, documentId]
  );
  return rows[0] || null;
}

// Metadata + interpretation for one patient, newest first — never the bytes.
export async function listPatientDocuments(patientId) {
  const { rows } = await pool.query(
    `SELECT id, uploaded_by, filename, mime, ai_summary, ai_fields, ai_status, created_at
     FROM patient_documents WHERE patient_id = $1 ORDER BY created_at DESC`,
    [patientId]
  );
  return rows;
}

// Clinician-scoped list: only documents for a patient on this clinician's caseload.
export async function listPatientDocumentsForClinician(patientId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT d.id, d.uploaded_by, d.filename, d.mime, d.ai_summary, d.ai_fields, d.ai_status, d.created_at
     FROM patient_documents d JOIN patients p ON p.id = d.patient_id
     WHERE d.patient_id = $1 AND p.clinician_id = $2 AND d.created_at >= coalesce(p.shared_since, '-infinity'::timestamptz)
     ORDER BY d.created_at DESC`,
    [patientId, clinicianId]
  );
  return rows;
}

export async function getDocumentBytes(documentId) {
  const { rows } = await pool.query(
    `SELECT id, patient_id, filename, mime, data FROM patient_documents WHERE id = $1`,
    [documentId]
  );
  return rows[0] || null;
}

export async function getDocumentForPatient(documentId, patientId) {
  const { rows } = await pool.query(
    `SELECT id, filename, mime, data FROM patient_documents WHERE id = $1 AND patient_id = $2`,
    [documentId, patientId]
  );
  return rows[0] || null;
}

export async function getDocumentForClinician(documentId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT d.id, d.filename, d.mime, d.data
     FROM patient_documents d JOIN patients p ON p.id = d.patient_id
     WHERE d.id = $1 AND p.clinician_id = $2 AND d.created_at >= coalesce(p.shared_since, '-infinity'::timestamptz)`,
    [documentId, clinicianId]
  );
  return rows[0] || null;
}

export async function deleteDocumentForPatient(documentId, patientId) {
  const { rows } = await pool.query(
    `DELETE FROM patient_documents WHERE id = $1 AND patient_id = $2 RETURNING id`,
    [documentId, patientId]
  );
  return rows[0] || null;
}

export async function deleteDocumentForClinician(documentId, clinicianId) {
  const { rows } = await pool.query(
    `DELETE FROM patient_documents d USING patients p
     WHERE d.id = $1 AND p.id = d.patient_id AND p.clinician_id = $2
       AND d.created_at >= coalesce(p.shared_since, '-infinity'::timestamptz)
     RETURNING d.id`,
    [documentId, clinicianId]
  );
  return rows[0] || null;
}

// --- Alerts (risk-flag notifications for clinicians) ---

export async function createAlert({ checkInId, clinicianId, deliveryChannel, deliveredAt }) {
  const { rows } = await pool.query(
    `INSERT INTO alerts (check_in_id, clinician_id, delivery_channel, delivered_at)
     VALUES ($1, $2, $3, $4) RETURNING *`,
    [checkInId, clinicianId, deliveryChannel || null, deliveredAt || null]
  );
  return rows[0];
}

export async function storeContactMessage({ name, email, message, delivered }) {
  const { rows } = await pool.query(
    `INSERT INTO contact_messages (name, email, message, delivered)
     VALUES ($1, $2, $3, $4) RETURNING id, created_at`,
    [name, email, message, !!delivered]
  );
  return rows[0];
}

export async function listContactMessages(limit = 200) {
  const { rows } = await pool.query(
    `SELECT id, name, email, message, delivered, created_at
       FROM contact_messages ORDER BY created_at DESC LIMIT $1`,
    [Math.min(Math.max(1, limit), 500)]
  );
  return rows;
}

export async function listAlerts(clinicianId) {
  const { rows } = await pool.query(
    `SELECT al.id, al.check_in_id, al.viewed_at, al.created_at,
            al.delivery_channel, al.delivered_at,
            p.id AS patient_id, p.display_name AS patient_name,
            c.summary_text, c.submitted_at
     FROM alerts al
     JOIN check_ins c ON c.id = al.check_in_id
     JOIN patients p ON p.id = c.patient_id
     WHERE al.clinician_id = $1 AND p.clinician_id = al.clinician_id AND c.deleted_at IS NULL
     ORDER BY al.created_at DESC
     LIMIT 50`,
    [clinicianId]
  );
  return rows;
}

export async function markAlertViewed(alertId, clinicianId) {
  const { rows } = await pool.query(
    `UPDATE alerts SET viewed_at = now() WHERE id = $1 AND clinician_id = $2 RETURNING *`,
    [alertId, clinicianId]
  );
  return rows[0] || null;
}

export async function flagCheckInInaccurate(checkInId, patientId) {
  const { rows } = await pool.query(
    `UPDATE check_ins SET patient_flagged_inaccurate = true
     WHERE id = $1 AND patient_id = $2 AND deleted_at IS NULL RETURNING *`,
    [checkInId, patientId]
  );
  return rows[0] || null;
}

export async function getCheckIn(checkInId, patientId) {
  const { rows } = await pool.query(
    `SELECT * FROM check_ins WHERE id = $1 AND patient_id = $2 AND deleted_at IS NULL`,
    [checkInId, patientId]
  );
  return rows[0] || null;
}

// --- Check-ins ---
// Routes must resolve the patient through getPatient (clinician-scoped) first,
// so by the time these run, patientId is known to belong to the caller.

export async function createCheckIn({ patientId, moodScore, moodInferred, manualTags, rawText, summaryText, autoTags, riskFlag, modelVersion, audioUploadId, photoUploadId, painMap, painSens, inputMode, bodySex, exercisesDone, followupQ, exerciseStatus, aiConsent, planAnswers }) {
  const { rows } = await pool.query(
    `INSERT INTO check_ins (patient_id, mood_score, mood_inferred, manual_tags, raw_text, summary_text, auto_tags, risk_flag, model_version, audio_upload_id, photo_upload_id, pain_map, pain_sensations, input_mode, body_sex, exercises_done, followup_q, exercise_status, ai_consent, plan_answers)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20) RETURNING *`,
    [patientId, moodScore == null ? null : moodScore, !!moodInferred, manualTags || [], rawText || null, summaryText || null, autoTags || [], !!riskFlag, modelVersion || null, audioUploadId || null, photoUploadId || null, painMap ? JSON.stringify(painMap) : null, painSens ? JSON.stringify(painSens) : null, inputMode || null, bodySex || null, (exercisesDone && exercisesDone.length) ? JSON.stringify(exercisesDone) : null, followupQ || null, exerciseStatus || null, !!aiConsent, (planAnswers && planAnswers.length) ? JSON.stringify(planAnswers) : null]
  );
  return rows[0];
}

// Plan → check-ins: the professional's questions for this client ([] clears).
export async function setPlanQuestions(clinicianId, patientId, questions) {
  const { rows } = await pool.query(
    `UPDATE patients SET plan_questions = $1, plan_questions_at = now() WHERE id = $2 AND clinician_id = $3 RETURNING ${PATIENT_ROW_COLS}`,
    [questions && questions.length ? JSON.stringify(questions) : null, patientId, clinicianId]
  );
  return rows[0] || null;
}

// A chart note was drafted: count it as a visit, unless one was already
// counted in the last 12 hours (redrafting the same note). Returns the
// previous visit's time (or null), which starts the "since last visit" window.
export async function markVisit(patientId) {
  const { rows } = await pool.query(
    `UPDATE patients SET
       prev_visit_at = CASE WHEN last_visit_at IS NULL OR last_visit_at < now() - interval '12 hours' THEN last_visit_at ELSE prev_visit_at END,
       last_visit_at = CASE WHEN last_visit_at IS NULL OR last_visit_at < now() - interval '12 hours' THEN now() ELSE last_visit_at END
     WHERE id = $1 RETURNING prev_visit_at`,
    [patientId]
  );
  return rows[0] ? rows[0].prev_visit_at : null;
}

// A backdated check-in the clinician typed in from a patient's earlier history,
// so trends have something to draw from day one. Stored directly, no AI and no
// risk alert — these are past facts the clinician is entering, not live events.
export async function createHistoricalCheckIn({ patientId, submittedAt, moodScore, manualTags, summaryText, painMap }) {
  const { rows } = await pool.query(
    `INSERT INTO check_ins (patient_id, mood_score, mood_inferred, manual_tags, raw_text, summary_text, auto_tags, risk_flag, model_version, submitted_at, pain_map)
     VALUES ($1,$2,false,$3,$4,$5,$6,false,$7,$8,$9) RETURNING *`,
    [patientId, moodScore == null ? null : moodScore, manualTags || [], summaryText || null, summaryText || null, [], null, submittedAt, painMap ? JSON.stringify(painMap) : null]
  );
  return rows[0];
}

// --- Storage usage & media retention -------------------------------------
// Photos and voice memos are stored as BYTEA in Postgres, so they dominate the
// database size. These let the owner see usage and reclaim space.

export async function storageStats() {
  const one = async (sql) => (await pool.query(sql)).rows[0];
  const db = await one("SELECT pg_database_size(current_database())::bigint AS b");
  const ph = await one("SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b, min(created_at) AS oldest FROM photo_uploads");
  const au = await one("SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b, min(created_at) AS oldest FROM audio_uploads");
  // The Render Postgres plan's storage limit (in MB) so the card can show how
  // full you actually are. Set DB_STORAGE_LIMIT_MB to your plan's storage.
  const limitMb = parseInt(process.env.DB_STORAGE_LIMIT_MB, 10);
  const limitBytes = Number.isFinite(limitMb) && limitMb > 0 ? limitMb * 1024 * 1024 : null;
  // On usage-based plans (e.g. Neon Launch) there's no cap — set
  // DB_STORAGE_COST_PER_GB to the plan's $/GB-month and the card shows the
  // estimated monthly storage cost instead of a "% full" bar.
  const costPerGb = parseFloat(process.env.DB_STORAGE_COST_PER_GB);
  return {
    dbBytes: Number(db.b),
    limitBytes,
    costPerGb: Number.isFinite(costPerGb) && costPerGb > 0 ? costPerGb : null,
    photos: { count: ph.n, bytes: Number(ph.b), oldest: ph.oldest },
    audio: { count: au.n, bytes: Number(au.b), oldest: au.oldest }
  };
}

// Delete photos and voice memos older than `months` (the check-in and its text
// summary are kept). The check-in's reference is nulled first because the FK
// has no cascade. Runs in one transaction. `months` is clamped to a sane
// integer range, so it is safe to interpolate into the interval literal.
export async function purgeOldMedia(months = 12, { dryRun = false } = {}) {
  const m = Math.max(1, Math.min(120, Math.round(Number(months) || 12)));
  const cutoff = `now() - interval '${m} months'`;
  // Preview mode: count what WOULD be deleted, delete nothing.
  if (dryRun) {
    const ph = (await pool.query(`SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b FROM photo_uploads WHERE created_at < ${cutoff}`)).rows[0];
    const au = (await pool.query(`SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b FROM audio_uploads WHERE created_at < ${cutoff}`)).rows[0];
    return { months: m, dryRun: true, photos: { count: ph.n, bytes: Number(ph.b) }, audio: { count: au.n, bytes: Number(au.b) } };
  }
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const ph = (await client.query(`SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b FROM photo_uploads WHERE created_at < ${cutoff}`)).rows[0];
    const au = (await client.query(`SELECT count(*)::int AS n, coalesce(sum(octet_length(data)),0)::bigint AS b FROM audio_uploads WHERE created_at < ${cutoff}`)).rows[0];
    await client.query(`UPDATE check_ins SET photo_upload_id = NULL WHERE photo_upload_id IN (SELECT id FROM photo_uploads WHERE created_at < ${cutoff})`);
    await client.query(`DELETE FROM photo_uploads WHERE created_at < ${cutoff}`);
    await client.query(`UPDATE check_ins SET audio_upload_id = NULL WHERE audio_upload_id IN (SELECT id FROM audio_uploads WHERE created_at < ${cutoff})`);
    await client.query(`DELETE FROM audio_uploads WHERE created_at < ${cutoff}`);
    await client.query('COMMIT');
    return { months: m, photos: { count: ph.n, bytes: Number(ph.b) }, audio: { count: au.n, bytes: Number(au.b) } };
  } catch (e) {
    await client.query('ROLLBACK');
    throw e;
  } finally {
    client.release();
  }
}

export async function listCheckIns(patientId) {
  const { rows } = await pool.query(
    `SELECT * FROM check_ins WHERE patient_id = $1 AND deleted_at IS NULL ORDER BY submitted_at DESC`,
    [patientId]
  );
  return rows;
}

// Caseload outcomes: for each active patient, the average self-rated score over
// an "early" window (weeks 5-8 ago) vs a "late" window (last 4 weeks), plus a
// caseload-wide weekly average series. The caller classifies direction, since
// higher = better for mood but higher = worse for pain. Computed, no AI.
export async function caseloadOutcomes(clinicianId) {
  const perPatient = await pool.query(
    `SELECT p.id, p.display_name,
        AVG(CASE WHEN ci.submitted_at <  now() - interval '28 days' THEN ci.mood_score END) AS early,
        AVG(CASE WHEN ci.submitted_at >= now() - interval '28 days' THEN ci.mood_score END) AS late,
        COUNT(ci.id) AS n
       FROM patients p
       LEFT JOIN check_ins ci
         ON ci.patient_id = p.id AND ci.deleted_at IS NULL AND ${PRO_SEES('ci', 'p')}
        AND ci.mood_score IS NOT NULL
        AND ci.submitted_at >= now() - interval '56 days'
      WHERE p.clinician_id = $1 AND p.left_at IS NULL
      GROUP BY p.id, p.display_name`,
    [clinicianId]
  );
  const weekly = await pool.query(
    `SELECT date_trunc('week', ci.submitted_at) AS week,
            AVG(ci.mood_score) AS avg, COUNT(ci.id) AS n
       FROM check_ins ci
       JOIN patients p ON p.id = ci.patient_id
      WHERE p.clinician_id = $1 AND p.left_at IS NULL AND ci.deleted_at IS NULL AND ${PRO_SEES('ci', 'p')}
        AND ci.mood_score IS NOT NULL
        AND ci.submitted_at >= now() - interval '56 days'
      GROUP BY week ORDER BY week`,
    [clinicianId]
  );
  return {
    patients: perPatient.rows.map(r => ({
      id: r.id,
      name: r.display_name,
      early: r.early == null ? null : Number(r.early),
      late: r.late == null ? null : Number(r.late),
      n: Number(r.n) || 0
    })),
    weekly: weekly.rows.map(r => ({ week: r.week, avg: Number(r.avg), n: Number(r.n) || 0 }))
  };
}

// How many check-ins a patient has sent in the last `days` days. Used to
// enforce the free-tier weekly cap for self-serve individuals. Counts only
// live (not soft-deleted) rows, so deleting an entry frees a slot.
export async function countRecentCheckIns(patientId, days) {
  const { rows } = await pool.query(
    `SELECT count(*)::int AS n FROM check_ins
       WHERE patient_id = $1 AND deleted_at IS NULL
         AND submitted_at >= now() - ($2 || ' days')::interval`,
    [patientId, String(days)]
  );
  return rows[0] ? rows[0].n : 0;
}

export async function softDeleteCheckIn(checkInId, patientId) {
  const { rows } = await pool.query(
    `UPDATE check_ins SET deleted_at = now() WHERE id = $1 AND patient_id = $2 RETURNING *`,
    [checkInId, patientId]
  );
  return rows[0] || null;
}

export async function deleteAllCheckIns(patientId) {
  await pool.query(`UPDATE check_ins SET deleted_at = now() WHERE patient_id = $1`, [patientId]);
}

// --- Apple Health (and future sources) ---
// The patient's device reads HealthKit on-device and syncs a daily snapshot.
// Upsert one row per (patient, day); re-syncing the same day overwrites it.
// Null metrics are left alone on conflict so a partial sync never wipes a
// value an earlier, fuller sync wrote.
export async function upsertHealthDay(patientId, day, metrics) {
  const { sleepMinutes, steps, activeEnergy, restingHr, mindfulMinutes, source } = metrics;
  const { rows } = await pool.query(
    `INSERT INTO patient_health
       (patient_id, day, sleep_minutes, steps, active_energy_kcal, resting_hr, mindful_minutes, source, updated_at)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8, now())
     ON CONFLICT (patient_id, day) DO UPDATE SET
       sleep_minutes = COALESCE(EXCLUDED.sleep_minutes, patient_health.sleep_minutes),
       steps = COALESCE(EXCLUDED.steps, patient_health.steps),
       active_energy_kcal = COALESCE(EXCLUDED.active_energy_kcal, patient_health.active_energy_kcal),
       resting_hr = COALESCE(EXCLUDED.resting_hr, patient_health.resting_hr),
       mindful_minutes = COALESCE(EXCLUDED.mindful_minutes, patient_health.mindful_minutes),
       source = EXCLUDED.source,
       updated_at = now()
     RETURNING *`,
    [patientId, day,
     sleepMinutes == null ? null : sleepMinutes,
     steps == null ? null : steps,
     activeEnergy == null ? null : activeEnergy,
     restingHr == null ? null : restingHr,
     mindfulMinutes == null ? null : mindfulMinutes,
     source || 'apple_health']
  );
  return rows[0];
}

// Most recent `days` days of synced health data, newest first.
export async function listRecentHealth(patientId, days = 30) {
  const { rows } = await pool.query(
    `SELECT day, sleep_minutes, steps, active_energy_kcal, resting_hr, mindful_minutes, source, updated_at
       FROM patient_health
      WHERE patient_id = $1 AND day >= (current_date - ($2::int - 1))
      ORDER BY day DESC`,
    [patientId, days]
  );
  return rows;
}

export async function deleteAllHealth(patientId) {
  await pool.query(`DELETE FROM patient_health WHERE patient_id = $1`, [patientId]);
}

// --- Engagement analytics (owner only) ---
// Measures the D2 assumption from the EMT pass: do clients actually keep
// checking in on their own? Returns headline totals, 12 weeks of activity,
// and a retention curve (what share of people are still checking in N weeks
// after their first check-in). All platform-wide; no per-patient content.
export async function getEngagementStats() {
  const totals = (await pool.query(`
    SELECT
      (SELECT count(*)::int FROM patients) AS total_patients,
      (SELECT count(DISTINCT patient_id)::int FROM check_ins WHERE deleted_at IS NULL) AS patients_with_checkins,
      (SELECT count(*)::int FROM patients WHERE reminders_enabled = true) AS reminders_on,
      (SELECT count(*)::int FROM check_ins WHERE deleted_at IS NULL) AS total_checkins
  `)).rows[0];

  // Last 12 ISO weeks: new patients, active patients, check-ins.
  const weekly = (await pool.query(`
    WITH weeks AS (
      SELECT generate_series(
        date_trunc('week', now()) - interval '11 weeks',
        date_trunc('week', now()), interval '1 week') AS wk
    )
    SELECT to_char(w.wk, 'YYYY-MM-DD') AS week,
      (SELECT count(*)::int FROM patients p
         WHERE date_trunc('week', p.created_at) = w.wk) AS new_patients,
      (SELECT count(DISTINCT c.patient_id)::int FROM check_ins c
         WHERE c.deleted_at IS NULL AND date_trunc('week', c.submitted_at) = w.wk) AS active_patients,
      (SELECT count(*)::int FROM check_ins c
         WHERE c.deleted_at IS NULL AND date_trunc('week', c.submitted_at) = w.wk) AS checkins
    FROM weeks w ORDER BY w.wk
  `)).rows;

  // Retention curve by whole weeks since each patient's first check-in. For
  // week k, eligible = patients whose first check-in is at least k+1 weeks ago
  // (so the window has fully elapsed); active = those with a check-in in that
  // week. Week 0 is ~100% by definition; the decay after it is the signal.
  const retention = (await pool.query(`
    WITH firsts AS (
      SELECT patient_id, min(submitted_at) AS first_at
        FROM check_ins WHERE deleted_at IS NULL GROUP BY patient_id
    ),
    off AS (
      SELECT c.patient_id,
             floor(EXTRACT(EPOCH FROM (c.submitted_at - f.first_at)) / 604800)::int AS wk
        FROM check_ins c JOIN firsts f ON f.patient_id = c.patient_id
       WHERE c.deleted_at IS NULL
    )
    SELECT k AS week,
      (SELECT count(*)::int FROM firsts f
         WHERE f.first_at <= now() - ((k + 1) * interval '1 week')) AS eligible,
      (SELECT count(DISTINCT o.patient_id)::int FROM off o
         WHERE o.wk = k AND o.patient_id IN (
           SELECT patient_id FROM firsts f
            WHERE f.first_at <= now() - ((k + 1) * interval '1 week'))) AS active
    FROM generate_series(0, 5) AS k ORDER BY k
  `)).rows;

  return { totals, weekly, retention };
}

// Owner-only account overview — the business-side counts behind the product:
// how many clinicians and patients, how many verified / subscribed, recent
// signups, and clinicians by discipline. Counts only, no patient content.
// Owner: engagement per professional — how many clients they have, how many
// joined and check in, and how much they use Between. Counts only; nothing
// from inside a check-in or a message.
export async function getEngagementByClinician() {
  const { rows } = await pool.query(`
    WITH pt AS (
      SELECT clinician_id,
        count(*) FILTER (WHERE left_at IS NULL)::int AS patients,
        count(*) FILTER (WHERE left_at IS NULL AND invite_status = 'accepted')::int AS joined,
        count(*) FILTER (WHERE left_at IS NULL AND invite_status <> 'accepted')::int AS pending
      FROM patients WHERE clinician_id IS NOT NULL GROUP BY clinician_id
    ), ci AS (
      SELECT p.clinician_id,
        count(DISTINCT c.patient_id) FILTER (WHERE c.submitted_at > now() - interval '7 days')::int AS active_7d,
        count(DISTINCT c.patient_id) FILTER (WHERE c.submitted_at > now() - interval '30 days')::int AS active_30d,
        count(*) FILTER (WHERE c.submitted_at > now() - interval '7 days')::int AS checkins_7d,
        count(*) FILTER (WHERE c.submitted_at > now() - interval '30 days')::int AS checkins_30d,
        count(*)::int AS checkins_total,
        max(c.submitted_at) AS last_checkin
      FROM check_ins c JOIN patients p ON p.id = c.patient_id
      WHERE p.clinician_id IS NOT NULL GROUP BY p.clinician_id
    ), msg AS (
      SELECT clinician_id,
        count(*) FILTER (WHERE sender = 'clinician' AND created_at > now() - interval '30 days')::int AS messages_30d,
        count(*) FILTER (WHERE sender = 'client' AND created_at > now() - interval '30 days')::int AS replies_30d
      FROM clinician_messages GROUP BY clinician_id
    ), ses AS (
      SELECT clinician_id, max(created_at) AS last_signin FROM auth_sessions GROUP BY clinician_id
    )
    SELECT c.id, c.name, c.email, c.practice_name, c.account_type, c.discipline, c.plan, c.subscription_status,
      c.licence_verified, c.created_at,
      coalesce(pt.patients, 0) AS patients, coalesce(pt.joined, 0) AS joined, coalesce(pt.pending, 0) AS pending,
      coalesce(ci.active_7d, 0) AS active_7d, coalesce(ci.active_30d, 0) AS active_30d,
      coalesce(ci.checkins_7d, 0) AS checkins_7d, coalesce(ci.checkins_30d, 0) AS checkins_30d,
      coalesce(ci.checkins_total, 0) AS checkins_total, ci.last_checkin,
      coalesce(msg.messages_30d, 0) AS messages_30d, coalesce(msg.replies_30d, 0) AS replies_30d,
      ses.last_signin
    FROM clinicians c
    LEFT JOIN pt ON pt.clinician_id = c.id LEFT JOIN ci ON ci.clinician_id = c.id
    LEFT JOIN msg ON msg.clinician_id = c.id LEFT JOIN ses ON ses.clinician_id = c.id
    ORDER BY coalesce(ci.checkins_30d, 0) DESC, coalesce(pt.patients, 0) DESC, c.created_at DESC
    LIMIT 500`);
  return rows;
}

export async function getOwnerOverview() {
  const counts = (await pool.query(`
    SELECT
      (SELECT count(*)::int FROM clinicians) AS clinicians,
      (SELECT count(*)::int FROM clinicians WHERE licence_verified = true) AS clinicians_verified,
      (SELECT count(*)::int FROM clinicians WHERE licence_verified = false) AS clinicians_pending,
      (SELECT count(*)::int FROM clinicians WHERE subscription_status IN ('active','trialing','canceling')) AS clinicians_subscribed,
      (SELECT count(*)::int FROM clinicians WHERE created_at >= now() - interval '7 days') AS clinicians_new_7d,
      (SELECT count(*)::int FROM clinicians WHERE created_at >= now() - interval '30 days') AS clinicians_new_30d,
      (SELECT count(*)::int FROM patients) AS patients,
      (SELECT count(*)::int FROM patients WHERE invite_status = 'active') AS patients_active,
      (SELECT count(*)::int FROM patients WHERE invite_status = 'pending') AS patients_pending,
      (SELECT count(*)::int FROM patients WHERE subscription_status IN ('active','trialing','canceling')) AS patients_subscribed,
      (SELECT count(*)::int FROM patients WHERE left_at IS NOT NULL) AS patients_left,
      (SELECT count(*)::int FROM patients WHERE created_at >= now() - interval '7 days') AS patients_new_7d,
      (SELECT count(*)::int FROM patients WHERE created_at >= now() - interval '30 days') AS patients_new_30d,
      (SELECT count(*)::int FROM check_ins WHERE deleted_at IS NULL) AS checkins,
      (SELECT count(*)::int FROM check_ins WHERE deleted_at IS NULL AND submitted_at >= now() - interval '7 days') AS checkins_7d
  `)).rows[0];

  const byType = (await pool.query(`
    SELECT account_type, count(*)::int AS n
      FROM clinicians GROUP BY account_type ORDER BY n DESC, account_type
  `)).rows;

  return { counts, byType };
}

// Owner-only activity feed — the most recent signups and messages across the
// platform, newest first: new clinicians (pending = still needs licence
// review), new patients, and contact-form messages (pending = not delivered).
// Counts/metadata only; no check-in content.
export async function getOwnerNotifications() {
  const { rows } = await pool.query(`
    SELECT type, id, title, detail, pending, at FROM (
      (SELECT 'clinician' AS type, id::text AS id, name AS title,
              COALESCE(NULLIF(discipline, ''), account_type) AS detail, (NOT licence_verified) AS pending, created_at AS at
         FROM clinicians ORDER BY created_at DESC LIMIT 40)
      UNION ALL
      (SELECT 'patient', id::text, display_name, invite_status,
              (invite_status = 'pending'), created_at
         FROM patients ORDER BY created_at DESC LIMIT 40)
      UNION ALL
      (SELECT 'contact', id::text, name, email,
              (NOT delivered), created_at
         FROM contact_messages ORDER BY created_at DESC LIMIT 40)
    ) u ORDER BY at DESC LIMIT 50
  `);
  return rows;
}

// --- Future-self notes ---
// A patient's private encouragement to themselves, surfaced back to them on a
// hard day. Private to the patient — never exposed on the clinician side.
export async function createFutureNote(patientId, body, kind = 'note') {
  const { rows } = await pool.query(
    `INSERT INTO future_notes (patient_id, body, kind) VALUES ($1, $2, $3) RETURNING id, body, kind, created_at`,
    [patientId, body, kind]
  );
  return rows[0];
}

export async function listFutureNotes(patientId) {
  const { rows } = await pool.query(
    `SELECT id, body, kind, created_at FROM future_notes WHERE patient_id = $1 ORDER BY created_at DESC`,
    [patientId]
  );
  return rows;
}

export async function deleteFutureNote(id, patientId) {
  const { rows } = await pool.query(
    `DELETE FROM future_notes WHERE id = $1 AND patient_id = $2 RETURNING id`,
    [id, patientId]
  );
  return rows[0] || null;
}

// --- Things to bring up next session ---
// Topics a client jots down between sessions ("talk about my sister", "knee
// worse on stairs"). Their professional sees the open ones in Session prep
// and can mark them discussed. Written by the client, shared with their own
// professional only.
export async function createSessionTopic(patientId, body) {
  const { rows } = await pool.query(
    `INSERT INTO session_topics (patient_id, body) VALUES ($1, $2) RETURNING id, body, created_at, discussed_at`,
    [patientId, body]
  );
  return rows[0];
}

export async function listSessionTopics(patientId) {
  const { rows } = await pool.query(
    `SELECT id, body, created_at, discussed_at FROM session_topics
     WHERE patient_id = $1 AND (discussed_at IS NULL OR discussed_at > now() - interval '30 days')
     ORDER BY (discussed_at IS NOT NULL), created_at DESC LIMIT 40`,
    [patientId]
  );
  return rows;
}

export async function countOpenSessionTopics(patientId) {
  const { rows } = await pool.query(
    `SELECT count(*)::int AS n FROM session_topics WHERE patient_id = $1 AND discussed_at IS NULL`,
    [patientId]
  );
  return rows[0].n;
}

export async function deleteSessionTopic(id, patientId) {
  const { rows } = await pool.query(
    `DELETE FROM session_topics WHERE id = $1 AND patient_id = $2 RETURNING id`,
    [id, patientId]
  );
  return rows[0] || null;
}

export async function setSessionTopicDiscussed(id, patientId, discussed) {
  const { rows } = await pool.query(
    `UPDATE session_topics SET discussed_at = CASE WHEN $3 THEN now() ELSE NULL END
     WHERE id = $1 AND patient_id = $2 RETURNING id, body, created_at, discussed_at`,
    [id, patientId, !!discussed]
  );
  return rows[0] || null;
}

export async function deleteAllSessionTopics(patientId) {
  await pool.query(`DELETE FROM session_topics WHERE patient_id = $1`, [patientId]);
}


// --- Home exercise program ---
// A patient's active (not archived) exercises, oldest first so the order the
// clinician built the program in is the order the patient sees.
export async function listExercises(patientId) {
  const { rows } = await pool.query(
    `SELECT id, name, description, dosage, created_at FROM patient_exercises
     WHERE patient_id = $1 AND archived_at IS NULL ORDER BY created_at ASC, id ASC`,
    [patientId]
  );
  return rows;
}

export async function addExercise(patientId, { name, description, dosage }) {
  const { rows } = await pool.query(
    `INSERT INTO patient_exercises (patient_id, name, description, dosage)
     VALUES ($1, $2, $3, $4) RETURNING id, name, description, dosage, created_at`,
    [patientId, name, description || null, dosage || null]
  );
  return rows[0];
}

// Archive rather than delete, so past check-ins that ticked it still resolve.
export async function archiveExercise(patientId, exerciseId) {
  const { rowCount } = await pool.query(
    `UPDATE patient_exercises SET archived_at = now()
     WHERE id = $1 AND patient_id = $2 AND archived_at IS NULL`,
    [exerciseId, patientId]
  );
  return rowCount > 0;
}

// Every exercise a patient was ever assigned (archived too), for labelling
// what past check-ins ticked.
export async function listAllExercises(patientId) {
  const { rows } = await pool.query(
    `SELECT id, name, description, dosage, created_at, archived_at FROM patient_exercises
     WHERE patient_id = $1 ORDER BY created_at ASC, id ASC`,
    [patientId]
  );
  return rows;
}

// --- Hands-off "needs you" digest ---
export async function setClinicianNeedsDigest(clinicianId, enabled) {
  await pool.query(`UPDATE clinicians SET needs_digest_enabled = $2 WHERE id = $1`, [clinicianId, !!enabled]);
}

export async function listNeedsDigestClinicians() {
  const { rows } = await pool.query(
    `SELECT id, name, email, account_type, discipline, lang, needs_digest_last_sent::text AS needs_digest_last_sent FROM clinicians
     WHERE needs_digest_enabled = true AND licence_verified = true AND email IS NOT NULL`
  );
  return rows;
}

// Claim today's send for a clinician (local date string). Returns true once per
// day, so overlapping sweeps can never email twice.
export async function claimNeedsDigest(clinicianId, localDate) {
  const { rowCount } = await pool.query(
    `UPDATE clinicians SET needs_digest_last_sent = $2::date
     WHERE id = $1 AND needs_digest_last_sent IS DISTINCT FROM $2::date`,
    [clinicianId, localDate]
  );
  return rowCount > 0;
}

// The last few scores per patient of a clinician (newest first), to spot a
// worsening trend without loading every check-in.
export async function recentScoresForClinician(clinicianId, n = 4) {
  const { rows } = await pool.query(
    `SELECT p.id AS patient_id,
       (SELECT array_agg(s.mood_score ORDER BY s.submitted_at DESC) FROM (
          SELECT mood_score, submitted_at FROM check_ins rc
          WHERE rc.patient_id = p.id AND rc.deleted_at IS NULL AND rc.mood_score IS NOT NULL AND ${PRO_SEES('rc', 'p')}
          ORDER BY submitted_at DESC LIMIT $2) s) AS scores
     FROM patients p WHERE p.clinician_id = $1 AND p.left_at IS NULL`,
    [clinicianId, n]
  );
  const out = {};
  for (const r of rows) out[r.patient_id] = r.scores || [];
  return out;
}


// --- Time-saved counter ---
export async function logClinicianEvent(clinicianId, kind, n = 1) {
  await pool.query(
    `INSERT INTO clinician_events (clinician_id, kind, n) VALUES ($1, $2, $3)`,
    [clinicianId, kind, Math.max(1, Math.floor(n) || 1)]
  );
}

// Counts per kind over the last `days`, plus the check-ins Between condensed
// (AI-summarised) for this clinician's patients in the same window.
export async function clinicianEventCounts(clinicianId, days = 30) {
  const { rows } = await pool.query(
    `SELECT kind, sum(n)::int AS n FROM clinician_events
     WHERE clinician_id = $1 AND created_at > now() - ($2 || ' days')::interval
     GROUP BY kind`,
    [clinicianId, String(days)]
  );
  const out = {};
  for (const r of rows) out[r.kind] = r.n;
  const { rows: s } = await pool.query(
    `SELECT count(*)::int AS n FROM check_ins c JOIN patients p ON p.id = c.patient_id
     WHERE p.clinician_id = $1 AND c.deleted_at IS NULL AND c.model_version IS NOT NULL AND ${PRO_SEES('c', 'p')}
       AND c.submitted_at > now() - ($2 || ' days')::interval`,
    [clinicianId, String(days)]
  );
  out.summary = s[0] ? s[0].n : 0;
  return out;
}


// Patient answers their check-in's follow-up question (once; their own check-in only).
export async function answerFollowup(patientId, checkInId, answer) {
  const { rows } = await pool.query(
    `UPDATE check_ins SET followup_a = $3
     WHERE id = $1 AND patient_id = $2 AND deleted_at IS NULL AND followup_q IS NOT NULL AND followup_a IS NULL
     RETURNING *`,
    [checkInId, patientId, answer]
  );
  return rows[0] || null;
}

// A follow-up answer raised a safety concern: flag the check-in so it shows
// as flagged for the clinician (and in their "needs you" list).
export async function flagCheckInRisk(checkInId) {
  await pool.query(`UPDATE check_ins SET risk_flag = true WHERE id = $1`, [checkInId]);
}

// Edit one exercise of a patient's program in place (progressions/regressions).
export async function updateExercise(patientId, exerciseId, { name, description, dosage }) {
  const { rows } = await pool.query(
    `UPDATE patient_exercises SET name = $3, description = $4, dosage = $5
     WHERE id = $1 AND patient_id = $2 AND archived_at IS NULL
     RETURNING id, name, description, dosage, created_at`,
    [exerciseId, patientId, name, description || null, dosage || null]
  );
  return rows[0] || null;
}

// The language someone last used Between in ('en' / 'fr'), so emails that
// another person's action triggers (a message, a reply) arrive in it.
export async function setPatientLang(patientId, lang) {
  await pool.query(`UPDATE patients SET lang = $2 WHERE id = $1 AND lang IS DISTINCT FROM $2`, [patientId, lang]);
}
export async function setClinicianLang(clinicianId, lang) {
  await pool.query(`UPDATE clinicians SET lang = $2 WHERE id = $1 AND lang IS DISTINCT FROM $2`, [clinicianId, lang]);
}

// --- Messages from the professional to a client ---
export async function addClinicianMessage(patientId, clinicianId, body, exerciseIds) {
  const { rows } = await pool.query(
    `INSERT INTO clinician_messages (patient_id, clinician_id, body, exercise_ids) VALUES ($1, $2, $3, $4)
     RETURNING id, body, exercise_ids, created_at, read_at, sender, reply_to`,
    [patientId, clinicianId, body, exerciseIds && exerciseIds.length ? JSON.stringify(exerciseIds) : null]
  );
  return rows[0];
}
// A reply from the client to their professional. replyTo must be one of the
// professional's messages to this same client, else it's dropped.
export async function addClientReply(patientId, clinicianId, body, replyTo) {
  const { rows } = await pool.query(
    `INSERT INTO clinician_messages (patient_id, clinician_id, body, sender, reply_to)
     VALUES ($1, $2, $3, 'client',
       (SELECT id FROM clinician_messages WHERE id = $4::uuid AND patient_id = $1 AND clinician_id = $2 AND sender = 'clinician'))
     RETURNING id, body, exercise_ids, created_at, read_at, sender, reply_to`,
    [patientId, clinicianId, body, replyTo || null]
  );
  return rows[0];
}
// clinicianId (optional) limits it to one professional's conversation, so a
// client's new professional never sees messages from a previous one.
export async function listClinicianMessages(patientId, limit = 30, clinicianId = null) {
  const { rows } = await pool.query(
    `SELECT id, body, exercise_ids, created_at, read_at, sender, reply_to FROM clinician_messages
     WHERE patient_id = $1 AND ($3::uuid IS NULL OR clinician_id = $3) ORDER BY created_at DESC LIMIT $2`,
    [patientId, limit, clinicianId]
  );
  return rows;
}
// The client has read their professional's messages.
export async function markClinicianMessagesRead(patientId) {
  await pool.query(`UPDATE clinician_messages SET read_at = now() WHERE patient_id = $1 AND sender = 'clinician' AND read_at IS NULL`, [patientId]);
}
// The professional has read the client's replies.
export async function markClientRepliesRead(patientId, clinicianId) {
  await pool.query(`UPDATE clinician_messages SET read_at = now() WHERE patient_id = $1 AND clinician_id = $2 AND sender = 'client' AND read_at IS NULL`, [patientId, clinicianId]);
}
// Unread replies per client for one professional (for the client list badge).
export async function countUnreadReplies(clinicianId) {
  const { rows } = await pool.query(
    `SELECT patient_id, COUNT(*)::int AS n FROM clinician_messages
     WHERE clinician_id = $1 AND sender = 'client' AND read_at IS NULL GROUP BY patient_id`,
    [clinicianId]
  );
  return Object.fromEntries(rows.map(r => [r.patient_id, r.n]));
}

// --- Personalization ---
export async function setClinicianBrand(clinicianId, brand) {
  const { rows } = await pool.query(
    `UPDATE clinicians SET brand = $2 WHERE id = $1 RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [clinicianId, JSON.stringify(brand)]
  );
  return rows[0] || null;
}

// Logo bytes + type; pass null to remove. The version stamp in brand.logo_v
// changes with each upload so clients' cached copies refresh.
export async function setClinicianBrandLogo(clinicianId, bytes, type) {
  const { rows } = await pool.query(
    `UPDATE clinicians SET brand_logo = $2, brand_logo_type = $3,
       brand = jsonb_strip_nulls(COALESCE(brand, '{}'::jsonb) || jsonb_build_object('logo_v', $4::text))
     WHERE id = $1 RETURNING ${CLINICIAN_PUBLIC_COLS}`,
    [clinicianId, bytes, bytes ? type : null, bytes ? Date.now().toString(36) : null]
  );
  return rows[0] || null;
}

export async function getClinicianBrandLogo(clinicianId) {
  const { rows } = await pool.query(
    `SELECT brand_logo, brand_logo_type FROM clinicians WHERE id = $1 AND brand_logo IS NOT NULL`,
    [clinicianId]
  );
  return rows[0] || null;
}

// The professional marks that this client's exercises are in another app.
export async function setPatientExerciseSource(clinicianId, patientId, external, appName) {
  const { rows } = await pool.query(
    `UPDATE patients SET hep_external = $3, hep_app = $4 WHERE id = $1 AND clinician_id = $2 RETURNING ${PATIENT_ROW_COLS}`,
    [patientId, clinicianId, !!external, appName || null]
  );
  return rows[0] || null;
}

export async function setPatientPrefs(patientId, prefs) {
  const { rows } = await pool.query(
    `UPDATE patients SET prefs = $2 WHERE id = $1 RETURNING ${PATIENT_ROW_COLS}`,
    [patientId, JSON.stringify(prefs)]
  );
  return rows[0] || null;
}

// --- Website statistics (daily totals, nothing per visitor) ---
export async function bumpSiteStat({ event, field = '', page = '', source = '', lang = '', device = '' }) {
  await pool.query(
    `INSERT INTO site_stats (day, event, field, page, source, lang, device, n)
     VALUES ((now() AT TIME ZONE 'America/Toronto')::date, $1, $2, $3, $4, $5, $6, 1)
     ON CONFLICT (day, event, field, page, source, lang, device) DO UPDATE SET n = site_stats.n + 1`,
    [event, field || '', page || '', source || '', lang || '', device || '']
  );
}

export async function siteStatsSummary(days = 30) {
  const d = Math.min(Math.max(1, parseInt(days, 10) || 30), 366);
  const since = `(now() AT TIME ZONE 'America/Toronto')::date - ($1::int - 1)`;
  const q = sql => pool.query(sql, [d]).then(r => r.rows);
  const [daily, totals, fields, sources, pages, devices, langs] = await Promise.all([
    q(`SELECT day::text AS day, event, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} GROUP BY day, event ORDER BY day`),
    q(`SELECT event, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} GROUP BY event`),
    q(`SELECT field, event, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} AND event IN ('visit','signup_click','signup','demo_sent') GROUP BY field, event`),
    q(`SELECT source, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} AND event = 'visit' GROUP BY source ORDER BY n DESC LIMIT 12`),
    q(`SELECT page, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} AND event = 'view' GROUP BY page ORDER BY n DESC`),
    q(`SELECT device, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} AND event = 'visit' GROUP BY device ORDER BY n DESC`),
    q(`SELECT lang, SUM(n)::int AS n FROM site_stats WHERE day >= ${since} AND event = 'visit' GROUP BY lang ORDER BY n DESC`)
  ]);
  return { days: d, daily, totals, fields, sources, pages, devices, langs };
}

// --- Demo requests ---
export async function storeDemoRequest(r) {
  const { rows } = await pool.query(
    `INSERT INTO demo_requests (name, email, clinic, field, phone, best_time, message, lang, delivered)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id, created_at`,
    [r.name, r.email, r.clinic || null, r.field || null, r.phone || null, r.bestTime || null, r.message || null, r.lang || null, !!r.delivered]
  );
  return rows[0];
}

export async function listDemoRequests(limit = 100) {
  const { rows } = await pool.query(
    `SELECT id, name, email, clinic, field, phone, best_time, message, lang, delivered, created_at
       FROM demo_requests ORDER BY created_at DESC LIMIT $1`,
    [Math.min(Math.max(1, limit), 500)]
  );
  return rows;
}

// --- Owner: clinic outreach list ---
const OUTREACH_COLS = `id, name, contact, profession, city, lang, email, phone, website, linkedin, apollo_id, li_at, li_ok, li_none, li_msg, integ, sched, sched_at, status,
  next_at AS next, last_at AS last, notes, created_at, updated_at`;
const OUTREACH_SET = { name: 'name', contact: 'contact', profession: 'profession', city: 'city', lang: 'lang', email: 'email',
  phone: 'phone', website: 'website', linkedin: 'linkedin', apollo_id: 'apollo_id', li_at: 'li_at', li_ok: 'li_ok', li_none: 'li_none', li_msg: 'li_msg', integ: 'integ', sched: 'sched', sched_at: 'sched_at', status: 'status', next: 'next_at', last: 'last_at', notes: 'notes' };

export async function listOutreachLeads() {
  const { rows } = await pool.query(`SELECT ${OUTREACH_COLS} FROM outreach_leads ORDER BY created_at, name`);
  return rows;
}

export async function createOutreachLead(l) {
  const keys = Object.keys(OUTREACH_SET).filter((k) => l[k] !== undefined);
  const cols = keys.map((k) => OUTREACH_SET[k]);
  const { rows } = await pool.query(
    `INSERT INTO outreach_leads (${cols.join(', ')}) VALUES (${keys.map((_, i) => '$' + (i + 1)).join(', ')}) RETURNING ${OUTREACH_COLS}`,
    keys.map((k) => l[k])
  );
  return rows[0];
}

export async function updateOutreachLead(id, patch) {
  const keys = Object.keys(OUTREACH_SET).filter((k) => patch[k] !== undefined);
  if (!keys.length) {
    const { rows } = await pool.query(`SELECT ${OUTREACH_COLS} FROM outreach_leads WHERE id = $1`, [id]);
    return rows[0] || null;
  }
  const { rows } = await pool.query(
    `UPDATE outreach_leads SET ${keys.map((k, i) => OUTREACH_SET[k] + ' = $' + (i + 2)).join(', ')}, updated_at = now()
      WHERE id = $1 RETURNING ${OUTREACH_COLS}`,
    [id, ...keys.map((k) => patch[k])]
  );
  return rows[0] || null;
}

export async function deleteOutreachLead(id) {
  const { rowCount } = await pool.query('DELETE FROM outreach_leads WHERE id = $1', [id]);
  return rowCount > 0;
}

// ---- Recording consent (signed by client and professional) ----
export async function createRecordingConsent({ patientId, clinicianId, clientName, clinicianName, clientSignature, clinicianSignature, formText, lang, months = 12 }) {
  const { rows } = await pool.query(
    `INSERT INTO recording_consents (patient_id, clinician_id, client_name, clinician_name, client_signature, clinician_signature, form_text, lang, expires_at)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8, now() + ($9 || ' months')::interval)
     RETURNING id, client_name, clinician_name, lang, signed_at, expires_at, (form_text LIKE '%"deviceBackup":true%') AS device_backup`,
    [patientId, clinicianId, clientName, clinicianName, clientSignature, clinicianSignature, formText, lang, String(months)]
  );
  return rows[0];
}

// The form in force for this client with this professional: signed, not
// withdrawn, not expired. Null when a new signature is needed.
export async function getValidRecordingConsent(patientId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT id, client_name, clinician_name, lang, signed_at, expires_at, (form_text LIKE '%"deviceBackup":true%') AS device_backup
     FROM recording_consents
     WHERE patient_id = $1 AND clinician_id = $2 AND revoked_at IS NULL AND expires_at > now()
     ORDER BY signed_at DESC LIMIT 1`,
    [patientId, clinicianId]
  );
  return rows[0] || null;
}

export async function getRecordingConsent(id, patientId, clinicianId) {
  const { rows } = await pool.query(
    `SELECT id, client_name, clinician_name, client_signature, clinician_signature, form_text, lang, signed_at, expires_at, revoked_at
     FROM recording_consents WHERE id = $1 AND patient_id = $2 AND clinician_id = $3`,
    [id, patientId, clinicianId]
  );
  return rows[0] || null;
}

export async function revokeRecordingConsent(patientId, clinicianId) {
  const { rowCount } = await pool.query(
    `UPDATE recording_consents SET revoked_at = now()
     WHERE patient_id = $1 AND clinician_id = $2 AND revoked_at IS NULL`,
    [patientId, clinicianId]
  );
  return rowCount;
}
