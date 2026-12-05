// Unit tests for the pure, health-critical helpers in clinical.js — the logic
// that decides which discipline lens a clinician gets and that sanitises
// patient-entered input before it reaches the database or the AI. No server,
// no database: just the functions. Exits non-zero on the first failure so CI
// turns red.

import { signatureLens, SIGNATURE_LENS, sanitizeGoals, clampPoints, canonicalTags, tagField, LEGACY_TAG_ALIAS, needsAttention, sanitizeExercisesDone, sanitizeExercise, programKind, noteFormat, timeSavedSummary, TIME_SAVED_MINUTES, programContext, sanitizeSuggestion, areaLabel } from '../clinical.js';
import { readFileSync } from 'fs';
import { sanitizeBrand, effectiveBrand, sanitizePrefs, sniffImage } from '../brand.js';
import { sanitizeExerciseStatus, sanitizeAppName } from '../clinical.js';
import { normalizePhone } from '../sms.js';
import { sanitizeStat, cleanSource } from '../sitestats.js';
import { encryptLink, decryptLink, normaliseLink, checkLink, readEvents, matchEvents } from '../calfeed.js';
import { detectBookingInHtml, detectBookingSoftware } from '../site-reader.js';
import http from 'http';
import zlib from 'zlib';
import { qrMatrix } from '../qr.js';
import { unzipEntries, exportEntries, xlsxRows, csvRows, planImport, displayNames, guessPerson, textPdf } from '../clinic-import.js';

let failures = 0;
function eq(actual, expected, msg) {
  const a = JSON.stringify(actual), e = JSON.stringify(expected);
  if (a === e) { console.log('  ✓ ' + msg); }
  else { console.error(`  ✗ ${msg}\n      expected ${e}\n      got      ${a}`); failures++; }
}

console.log('signatureLens — discipline → lens');
eq(signatureLens('physio'), 'trajectory', 'physio → trajectory');
eq(signatureLens('kinesiology'), 'trajectory', 'kinesiology → trajectory');
eq(signatureLens('osteo'), 'trajectory', 'osteo → trajectory');
eq(signatureLens('occupational'), 'trajectory', 'occupational → trajectory');
eq(signatureLens('nutrition'), 'triggers', 'nutrition → triggers');
eq(signatureLens('recovery'), 'radar', 'recovery → radar');
eq(signatureLens('', 'mentor'), 'radar', 'mentor account → radar');
eq(signatureLens('sports'), 'readiness', 'sports → readiness');
eq(signatureLens('fitness'), 'drift', 'fitness → drift');
eq(signatureLens('', 'trainer'), 'drift', 'trainer account → drift');
eq(signatureLens('neuropsych'), 'cognitive', 'neuropsych → cognitive');
eq(signatureLens('speech'), 'carryover', 'speech → carryover');
eq(!!SIGNATURE_LENS.carryover, true, 'carryover lens has a prompt');
eq(signatureLens('therapy'), 'thread', 'therapy → thread');
eq(signatureLens('', 'therapist'), 'thread', 'therapist account → thread');
eq(signatureLens(null, null), 'thread', 'unknown → thread (default)');

console.log('signatureLens — every lens it returns has a spec');
for (const d of ['physio', 'nutrition', 'recovery', 'sports', 'fitness', 'neuropsych', 'therapy', '']) {
  const lens = signatureLens(d, '');
  const spec = SIGNATURE_LENS[lens];
  eq(!!(spec && spec.role && spec.task && spec.read_hint && spec.points_hint), true, `lens "${lens}" (from "${d}") has a full spec`);
}

console.log('sanitizeGoals — trims, caps, drops junk');
eq(sanitizeGoals(['  sleep by 11  ', 'walk daily']), ['sleep by 11', 'walk daily'], 'trims whitespace');
eq(sanitizeGoals(['a', 'b', 'c']), ['a', 'b'], 'keeps at most two');
eq(sanitizeGoals(['', '   ', 'real']), ['real'], 'drops empty / whitespace-only');
eq(sanitizeGoals(['keep', 123, null, { x: 1 }, 'also']), ['keep', 'also'], 'drops non-strings');
eq(sanitizeGoals('x'.repeat(100))[0] === undefined, true, 'non-array input → empty');
eq(sanitizeGoals(['x'.repeat(100)])[0].length, 80, 'caps each goal at 80 chars');
eq(sanitizeGoals(null), [], 'null → []');
eq(sanitizeGoals(undefined), [], 'undefined → []');

console.log('clampPoints — strings only, bounded count and length');
eq(clampPoints(['a', 'b', 'c', 'd', 'e']), ['a', 'b', 'c', 'd'], 'caps at four by default');
eq(clampPoints(['ok', '', '  ', 42, null, 'two']), ['ok', 'two'], 'drops empty and non-strings');
eq(clampPoints('not an array'), [], 'non-array → []');
eq(clampPoints(['y'.repeat(300)])[0].length, 240, 'caps each at 240 chars');
eq(clampPoints(['a', 'b', 'c'], 2), ['a', 'b'], 'respects a custom max');

console.log('canonicalTags — old relabelled topics read back as what was tapped');
eq(tagField({ accountType: 'coach', discipline: 'nutrition' }), 'nutrition', 'nutrition coach → nutrition');
eq(tagField({ accountType: 'mentor' }), 'recovery', 'mentor → recovery');
eq(tagField({ accountType: 'school' }), 'schools', 'school → schools');
eq(tagField({ accountType: 'coach', discipline: 'physio' }), null, 'physio → no remapping');
eq(tagField({ accountType: 'therapist' }), null, 'therapist → no remapping');
eq(tagField(), null, 'no context → no remapping');
eq(canonicalTags(['Panic', 'Anger', 'Sleep'], 'nutrition'), ['Hydration', 'Habits', 'Sleep'], 'nutrition: Panic → Hydration, Anger → Habits');
eq(canonicalTags(['Work', 'Meals'], 'nutrition'), ['Meals'], 'old and new spelling of a topic merge');
eq(canonicalTags(['Work', 'Craving', 'Family'], 'recovery'), ['Cravings', 'Triggers'], 'recovery: Work/Craving → Cravings, Family → Triggers');
eq(canonicalTags(['Work', 'Family', 'Craving'], 'schools'), ['School', 'Home life', 'Craving'], 'schools: Work → School, Family → Home life');
eq(canonicalTags(['Panic', 'Work'], null), ['Panic', 'Work'], 'other fields keep their tags as saved');
eq(canonicalTags(null, 'nutrition'), [], 'null → []');
eq(canonicalTags(['', 'Sleep', 'Sleep'], 'nutrition'), ['Sleep'], 'drops empties and duplicates');
// The client keeps its own copy of the alias table; they must not drift.
{
  const html = readFileSync(new URL('../public/index.html', import.meta.url), 'utf8');
  const m = html.match(/const LEGACY_TAG_ALIAS = (\{[\s\S]*?\n  \});/);
  let client = null;
  try { client = m && Function('return ' + m[1])(); } catch (e) {}
  eq(client, LEGACY_TAG_ALIAS, 'index.html LEGACY_TAG_ALIAS matches clinical.js');
}
// …and so does the patient app's (a Dart map literal, read as JSON).
{
  const dart = readFileSync(new URL('../patient_app/lib/app_state.dart', import.meta.url), 'utf8');
  const m = dart.match(/kLegacyTagAlias = (\{[\s\S]*?\n\});/);
  let app = null;
  try { app = m && JSON.parse(m[1].replace(/'/g, '"').replace(/,(\s*[}\]])/g, '$1')); } catch (e) {}
  eq(app, LEGACY_TAG_ALIAS, 'patient app kLegacyTagAlias matches clinical.js');
}

console.log('needsAttention — who needs the clinician today');
{
  const now = Date.parse('2026-11-10T12:00:00Z');
  const ago = (d) => new Date(now - d * 86400000).toISOString();
  const pts = [
    { id: 'a', display_name: 'Ann', check_in_count: 5, last_check_in_at: ago(1) },                       // pain up 3
    { id: 'b', display_name: 'Ben', check_in_count: 4, last_check_in_at: ago(1), has_recent_risk: true }, // risk
    { id: 'c', display_name: 'Cy', check_in_count: 3, last_check_in_at: ago(10) },                        // quiet
    { id: 'd', display_name: 'Di', check_in_count: 3, last_check_in_at: ago(1) },                         // steady → none
    { id: 'e', display_name: 'Ed', check_in_count: 2, last_check_in_at: ago(1), has_recent_nerve_flag: true },
    { id: 'f', display_name: 'Fi', check_in_count: 0, last_check_in_at: null },                           // never checked in → none
    { id: 'g', display_name: 'Gus', check_in_count: 9, last_check_in_at: ago(30), left_at: ago(5) }       // left → skipped
  ];
  const scores = { a: [7, 4, 4, 4], b: [5, 5], c: [4, 4], d: [5, 5, 6, 5], e: [3, 3] };
  const pain = needsAttention(pts, scores, { pain: true, now });
  eq(pain.map(x => x.id), ['b', 'e', 'a', 'c'], 'pain: order risk → nerve → worse → quiet; steady/new/left excluded');
  eq(pain.find(x => x.id === 'a').reasons[0].en, 'Pain up 3 points', 'pain: rise of 3 over baseline reads as worse');
  eq(pain.find(x => x.id === 'c').reasons[0].en, 'Quiet for 10 days', 'quiet after 7+ days');
  const mood = needsAttention(pts, { a: [3, 6, 6, 6] }, { pain: false, now });
  eq(mood.find(x => x.id === 'a').reasons[0].en, 'Down 3 points', 'mood: drop of 3 reads as worse');
  eq(needsAttention([{ id: 'h', display_name: 'H', check_in_count: 1, last_check_in_at: ago(0) }], { h: [9] }, { pain: true, now })[0].reasons[0].en, 'High pain (9/10)', 'pain: single high score flagged');
  eq(needsAttention([{ id: 'h', display_name: 'H', check_in_count: 1, last_check_in_at: ago(0) }], { h: [9] }, { pain: false, now }), [], 'mood: 9/10 is good, not flagged');
}

console.log('exercise sanitizers');
eq(sanitizeExercisesDone(['x', 'y', 'x', 'evil', 5], ['x', 'y']), ['x', 'y'], 'ticks limited to the program, de-duplicated');
eq(sanitizeExercisesDone('x', ['x']), null, 'non-array ignored');
eq(sanitizeExercisesDone([], ['x']), null, 'empty → null');
eq(sanitizeExercise({ name: '  Wall  squat ', description: 'Back on wall.', dosage: '3x10' }), { name: 'Wall squat', description: 'Back on wall.', dosage: '3x10' }, 'exercise trimmed');
eq(sanitizeExercise({ name: '   ' }), null, 'nameless exercise rejected');
eq(sanitizeExercise({ name: 'X'.repeat(200) }).name.length, 80, 'name capped at 80');

console.log('programKind / noteFormat — per profession');
eq(programKind({ accountType: 'coach', discipline: 'physio' }), 'exercise', 'physio → exercises');
eq(programKind({ accountType: 'coach', discipline: 'sports' }), 'exercise', 'sports coach → exercises');
eq(programKind({ accountType: 'trainer' }), 'exercise', 'trainer → exercises');
eq(programKind({ accountType: 'coach', discipline: 'speech' }), 'speech', 'speech → home practice');
eq(programKind({ accountType: 'therapist' }), 'practice', 'psychotherapist → practices');
eq(programKind({ accountType: 'coach', discipline: 'neuropsych' }), 'practice', 'neuropsych → practices');
eq(programKind({ accountType: 'coach', discipline: 'nutrition' }), 'habit', 'nutrition → habits');
eq(programKind({ accountType: 'mentor' }), 'recovery', 'recovery mentor → daily practices');
eq(programKind({ accountType: 'school' }), 'school', 'school → strategies');
eq(noteFormat({ accountType: 'therapist' }), 'dap', 'psychotherapist → DAP note');
eq(noteFormat({ accountType: 'mentor' }), 'dap', 'recovery → DAP note');
eq(noteFormat({ accountType: 'coach', discipline: 'neuropsych' }), 'dap', 'neuropsych → DAP note');
eq(noteFormat({ accountType: 'coach', discipline: 'physio' }), 'soap', 'physio → SOAP note');
eq(noteFormat({ accountType: 'coach', discipline: 'nutrition' }), 'adime', 'nutrition → ADIME note');
eq(noteFormat({ accountType: 'trainer' }), 'soap', 'trainer → SOAP note');

console.log('timeSavedSummary — the time-saved counter');
eq(timeSavedSummary({ note: 3, summary: 10, prep: 0, bogus: 9 }), { items: [{ kind: 'note', count: 3, minutes: 18 }, { kind: 'summary', count: 10, minutes: 10 }], totalMinutes: 28, label: '28 min' }, 'counts → minutes; zero and unknown kinds dropped');
eq(timeSavedSummary({ note: 10, program_item: 5 }).label, '1 h 10 min', 'hours + minutes label');
eq(timeSavedSummary({ note: 10 }).label, '1 h', 'whole hours label');
eq(timeSavedSummary({}).totalMinutes, 0, 'nothing yet → 0');
eq(Object.values(TIME_SAVED_MINUTES).every(m => m > 0 && m <= 15), true, 'every estimate is conservative (1–15 min)');
eq(timeSavedSummary({ scribe: 2 }).totalMinutes, 24, 'a recorded session written up counts 12 min');

// --- program context (AI program suggestions) ---
{
  const NOW = Date.UTC(2026, 10, 7);
  const day = n => new Date(NOW - n * 86400000).toISOString();
  const knee = [
    { submitted_at: day(10), mood_score: 3, pain_map: { 'front:l_knee_cap': 3 } },
    { submitted_at: day(6), mood_score: 4, pain_map: { 'front:l_knee_cap': 4 } },
    { submitted_at: day(3), mood_score: 6, pain_map: { 'front:l_knee_cap': 6 }, pain_sensations: { 'front:l_knee_cap': 'sharp' }, exercises_done: ['e1'] },
    { submitted_at: day(1), mood_score: 6, pain_map: { 'front:l_knee_cap': 6, 'back:lower_back': 2 } },
    { submitted_at: day(40), mood_score: 9, pain_map: { 'front:r_wrist': 9 } }   // older than 4 weeks: ignored
  ];
  const c = programContext(knee, [{ id: 'e1', name: 'Wall squat', dosage: '3 x 10' }], { pain: true, now: NOW });
  eq(c.checkIns, 4, 'program context: only the last 4 weeks');
  eq(c.trend, 'worse', 'program context: pain rising reads as worse');
  eq(c.hint, 'Left kneecap, about 6/10, getting worse (sharp)', 'program context: goal hint from the most-marked area');
  eq(JSON.stringify(c.caution), JSON.stringify({ reasons: ['sharp pain that is getting worse'], areas: ['Left kneecap'] }), 'program context: sharp + worsening raises a caution for that area only');
  eq(/Wall squat \(3 x 10\) — ticked in 1 of 4/.test(c.text), true, 'program context: adherence in the AI summary');
  const numb = programContext([{ submitted_at: day(1), mood_score: 3, pain_map: { 'front:r_wrist': 3 }, pain_sensations: { 'front:r_wrist': 'numb' } }], [], { pain: true, now: NOW });
  eq(numb.caution && numb.caution.reasons[0], 'tingling or numbness', 'program context: tingling/numbness always raises a caution');
  const sev = programContext([{ submitted_at: day(2), mood_score: 8 }], [], { pain: true, now: NOW });
  eq(!!sev.caution, true, 'program context: 8/10 this week raises a caution');
  const mood = programContext([{ submitted_at: day(5), mood_score: 3 }, { submitted_at: day(3), mood_score: 5 }, { submitted_at: day(1), mood_score: 7 }], [], { pain: false, now: NOW });
  eq(mood.trend + '|' + (mood.caution === null) + '|' + mood.hint, 'better|true|', 'program context: mood rising is better, no caution or body hint');
  eq(areaLabel('back:lower_back'), 'Lower back', 'area label: plain anatomy');
  const sg = sanitizeSuggestion({ name: '  Step-downs ', description: 'Slow.', dosage: 'x'.repeat(200), pain_rule: 'Up to 3/10.', why: 'Stairs.', harder: 'Higher step', easier: 'Lower step', junk: 1 });
  eq(sg.name + '|' + sg.dosage.length + '|' + sg.pain_rule + '|' + ('junk' in sg), 'Step-downs|120|Up to 3/10.|false', 'suggestion: trimmed, capped, extra keys dropped');
}

console.log('personalization — branding and page prefs');
{
  const b = sanitizeBrand({ clinic: '  Lee Physio  ', welcome: 'Hi!\u0007', accent: 'neon', junk: 1 }, { logo_v: 'abc' });
  eq(b, { clinic: 'Lee Physio', welcome: 'Hi!', accent: '', logo_v: 'abc' }, 'brand: trimmed, control chars and unknown accent dropped, logo version kept');
  const saved = { clinic: 'Lee Physio', welcome: 'Check in anytime.', accent: 'teal', logo_v: 'k1' };
  eq(effectiveBrand('c1', saved, false), { welcome: 'Check in anytime.' }, 'brand: without Premium clients only get the welcome note');
  eq(effectiveBrand('c1', saved, true), { welcome: 'Check in anytime.', clinic: 'Lee Physio', accent: 'teal', logo_url: '/api/brand-logo/c1?v=k1' }, 'brand: Premium shows clinic, accent and logo');
  eq(effectiveBrand('c1', {}, true), null, 'brand: nothing saved → null');
  eq(sanitizePrefs({ accent: 'plum', hide: ['streak', 'streak', 'evil'] }), { accent: 'plum', hide: ['streak'] }, 'prefs: known sections only, de-duplicated');
  eq(sniffImage(Buffer.from('<svg xmlns="http://www.w3.org/2000/svg"></svg>')), null, 'logo: SVG refused');
  eq(sniffImage(Buffer.from([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0])), 'image/png', 'logo: PNG recognised by its bytes');
}

console.log('exercises in another app');
eq([sanitizeExerciseStatus('yes'), sanitizeExerciseStatus('some'), sanitizeExerciseStatus('no'), sanitizeExerciseStatus('maybe'), sanitizeExerciseStatus(3)], ['yes', 'some', 'no', null, null], 'exercise status: only yes / some / no');
eq(sanitizeAppName('  Wibbi<script>  '), 'Wibbiscript', 'app name: trimmed, no angle brackets');
eq(sanitizeAppName('x'.repeat(60)).length, 40, 'app name: capped at 40');

console.log('phone numbers for texting (E.164)');
eq([normalizePhone('514-555-0122'), normalizePhone('(514) 555 0122'), normalizePhone('1 514 555 0122'), normalizePhone('+1 514 555 0122'), normalizePhone('+44 20 7946 0958'), normalizePhone('123')],
   ['+15145550122', '+15145550122', '+15145550122', '+15145550122', '+442079460958', null], 'phone: North American numbers get +1; international kept; too short refused');
console.log('website statistics (privacy)');
eq(sanitizeStat({ e:'view', f:'physio', p:'pricing', l:'fr', d:'phone', ip:'1.2.3.4', id:'abc' }, 'Mozilla/5.0 (iPad)'), { event:'view', field:'physio', page:'pricing', source:'', lang:'fr', device:'phone' }, 'stat: only the known fields are kept (no IP / ID ever)');
eq(sanitizeStat({ e:'hack', f:'physio' }, 'Mozilla'), null, 'stat: unknown event ignored');
eq(sanitizeStat({ e:'visit' }, 'Googlebot/2.1'), null, 'stat: bots ignored');
eq(sanitizeStat({ e:'view', f:"x'; drop table", p:'<script>' }, 'Mozilla'), { event:'view', field:'', page:'', source:'', lang:'en', device:'' }, 'stat: junk field/page dropped');
eq([cleanSource('https://www.google.ca/search?q=x'), cleanSource('https://l.instagram.com/?u=1'), cleanSource('https://betweenpsych.com/physio'), cleanSource(''), cleanSource('Kinatex Newsletter!')], ['google', 'instagram', 'direct', 'direct', 'kinatexnewsletter'], 'stat: sources grouped and cleaned');
eq(sanitizeStat({ e:'visit', s:'https://www.linkedin.com/feed' }, 'Mozilla').source, 'linkedin', 'stat: a visit keeps where it came from');
console.log('French error messages');
{
  const { frError, hasFrError, LEFT_IN_ENGLISH, localizeErrors } = await import('../errors_fr.js');
  eq(frError('Incorrect email or password.'), 'Courriel ou mot de passe incorrect.', 'errors: a known message comes back in French');
  eq(frError('Some brand new message.'), 'Some brand new message.', 'errors: an unknown message is left as it is');
  eq(frError("You've reached the 30-patient limit on your plan."), 'Vous avez atteint la limite de 30 patients de votre forfait.', 'errors: a message with a number keeps the number');
  eq([frError(''), frError(null), frError(undefined)], ['', null, undefined], 'errors: empty input is passed through');
  // The middleware only touches replies for a French page, and only the error text.
  const reply = (lang, body) => { let sent; const res = { json: (b) => { sent = b; return res; } }; localizeErrors({ get: (h) => (h === 'X-Btw-Lang' ? lang : undefined) }, res, () => {}); res.json(body); return sent; };
  eq(reply('fr', { error: 'Patient not found.', code: 'x' }), { error: 'Patient introuvable.', code: 'x' }, 'errors: French page gets the French message, other fields untouched');
  eq(reply('en', { error: 'Patient not found.' }), { error: 'Patient not found.' }, 'errors: English page is not changed');
  eq(reply(undefined, { error: 'Patient not found.' }), { error: 'Patient not found.' }, 'errors: no language header means English');
  eq(reply('fr', { ok: true, patients: [] }), { ok: true, patients: [] }, 'errors: a normal reply is not touched');
  // Every message the server can send has French (or is deliberately left in English).
  const src = readFileSync(new URL('../server.js', import.meta.url), 'utf8');
  const found = new Set();
  for (const m of src.matchAll(/\berror:\s*'((?:\\.|[^'\\\n])*)'\s*[,})]/g)) found.add(m[1].replace(/\\'/g, "'"));
  for (const m of src.matchAll(/\berror:\s*"((?:\\.|[^"\\\n])*)"\s*[,})]/g)) found.add(m[1]);
  // ...and what each rate limiter says when someone goes too fast.
  for (const block of src.matchAll(/rateLimit\(\{[\s\S]*?\}\)/g)) {
    for (const m of block[0].matchAll(/\bmessage:\s*'((?:\\.|[^'\\\n])*)'/g)) found.add(m[1].replace(/\\'/g, "'"));
  }
  const untranslated = [...found].filter((msg) => !hasFrError(msg) && !LEFT_IN_ENGLISH.has(msg));
  eq(found.size > 200, true, 'errors: the scan finds the server messages (' + found.size + ')');
  eq(untranslated, [], 'errors: every server message has a French version in errors_fr.js');
}
{
  // Which check-ins an AI may read: none with AI off; with AI on, only those
  // sent while AI was on (older rows: AI-processed ones, or ones with no words).
  const { aiCheckInsFor, sanitizePlanQuestions, sanitizePlanAnswers, visitStats } = await import('../clinical.js');
  console.log('aiCheckInsFor — AI consent for check-in data');
  const cis = [
    { id: 1, ai_consent: true, raw_text: 'sore' },
    { id: 2, ai_consent: false, raw_text: 'typed with AI off' },
    { id: 3, ai_consent: null, model_version: 'm', raw_text: 'old, AI-processed' },
    { id: 4, ai_consent: null, model_version: null, raw_text: 'old, typed with AI off' },
    { id: 5, ai_consent: null, model_version: null, raw_text: null, mood_score: 4 }
  ];
  eq(aiCheckInsFor({ ai_consent_enabled: false }, cis), [], 'AI off for the client → nothing');
  eq(aiCheckInsFor(null, cis), [], 'no client → nothing');
  eq(aiCheckInsFor({ ai_consent_enabled: true }, cis).map(c => c.id), [1, 3, 5], 'AI on → only check-ins sent with AI on (or wordless old ones)');

  console.log('Plan questions');
  const qs = sanitizePlanQuestions(['Did you do the step-ups?', '  did you do the step-ups? ', '', 'Ice <b>after</b> stairs?', 'One', 'Two']);
  eq(qs.map(q => q.q), ['Did you do the step-ups?', 'Ice b after /b stairs?', 'One'], 'trims, drops duplicates/empties/markup, max 3');
  eq(qs.every(q => /^[a-z0-9]{4,12}$/.test(q.id)), true, 'each question gets a short id');
  eq(sanitizePlanQuestions([{ id: 'abcd1234', q: 'Kept id?' }])[0].id, 'abcd1234', 'a valid id is kept');
  const ans = sanitizePlanAnswers([{ id: qs[0].id, a: 'yes' }, { id: qs[0].id, a: 'no' }, { id: 'zzzz9999', a: 'yes' }, { id: qs[1].id, a: 'maybe' }, { id: qs[2].id, a: 'some' }], qs);
  eq(ans, [{ id: qs[0].id, q: qs[0].q, a: 'yes' }, { id: qs[2].id, q: 'One', a: 'some' }], 'answers: current questions only, yes/some/no, one each, question text kept');
  eq(sanitizePlanAnswers([{ id: 'x', a: 'yes' }], null), [], 'no questions set → no answers');

  console.log('visitStats — "since last visit" figures');
  const now = Date.parse('2026-11-16T12:00:00Z');
  const day = d => new Date(now - d * 86400000).toISOString();
  const list = [
    { submitted_at: day(1), mood_score: 3, pain_map: { 'front:l_knee_cap': 3 }, exercises_done: ['e1'], plan_answers: [{ id: 'q1', q: 'Step-ups?', a: 'yes' }] },
    { submitted_at: day(4), mood_score: 6, pain_map: { 'front:l_knee_cap': 6, 'back:lower_back': 2 }, plan_answers: [{ id: 'q1', q: 'Step-ups?', a: 'no' }] },
    { submitted_at: day(20), mood_score: 7, pain_map: { 'back:lower_back': 5 } }
  ];
  const s = visitStats({ checkIns: list, exercises: [{ id: 'e1', name: 'Step-ups' }], since: day(10), pain: true, lang: 'en', now });
  eq(s.count, 2, 'counts only check-ins since the last visit');
  eq(s.lines[0], '2 check-ins', 'count line');
  eq(s.lines[1], 'pain 6 → 3/10 (range 3–6)', 'score oldest → newest with range');
  eq(s.lines[2], 'areas: left kneecap, lower back (new: left kneecap)', 'areas in plain words, with the new one flagged');
  eq(s.lines[3], 'program done in 1 of 2 check-ins (Step-ups 1/2)', 'program completion');
  eq(s.lines[4], '"Step-ups?": yes 1 · partly 0 · no 1', 'plan answers tallied');
  eq(/^Since last visit/.test(s.head), true, 'header names the last visit');
  const none = visitStats({ checkIns: [], since: null, pain: false, lang: 'fr', now });
  eq([none.head, none.count], ['4 dernières semaines', 0], 'no visit yet → last 4 weeks (French)');
}


console.log('calfeed — calendar link sync');
{
  eq(normaliseLink('webcal://cal.example.com/feed.ics'), 'https://cal.example.com/feed.ics', 'webcal:// becomes https://');
  let threw = ''; try { normaliseLink('http://cal.example.com/feed.ics'); } catch (e) { threw = e.message; }
  eq(/calendar link/.test(threw), true, 'plain http is refused');
  threw = ''; try { normaliseLink('https://user:pw@cal.example.com/x'); } catch (e) { threw = e.message; }
  eq(/can’t be used/.test(threw), true, 'links with a password are refused');
  for (const bad of ['https://127.0.0.1/x.ics', 'https://10.1.2.3/x.ics', 'https://192.168.0.5/x.ics', 'https://169.254.169.254/latest', 'https://[::1]/x', 'https://localhost/x.ics']) {
    let msg = ''; try { await checkLink(bad); } catch (e) { msg = e.message; }
    eq(/can’t be used/.test(msg), true, 'private address refused: ' + bad);
  }
  const enc = encryptLink('https://cal.example.com/secret-123');
  eq([enc.startsWith('v1:'), enc.includes('secret-123'), decryptLink(enc)], [true, false, 'https://cal.example.com/secret-123'], 'link is stored encrypted and reads back');
  eq(decryptLink('v1:garbage'), null, 'a damaged value reads as nothing');
  const ics = ['BEGIN:VCALENDAR',
    'BEGIN:VEVENT', 'DTSTART:20261202T150000Z', 'SUMMARY:Peggy S. - Follow-up', 'END:VEVENT',
    'BEGIN:VEVENT', 'DTSTART;TZID=America/Vancouver:20261203T090000', 'SUMMARY:Suivi\\, Léo', 'END:VEVENT',
    'BEGIN:VEVENT', 'DTSTART;VALUE=DATE:20261204', 'SUMMARY:Wei Chen', 'STATUS:CANCELLED', 'END:VEVENT',
    'BEGIN:VEVENT', 'DTSTART:20261205T030000Z', 'SUMMARY:Late Peggy visit', 'END:VEVENT',
    'BEGIN:VEVENT', 'DTSTART:20270301T150000Z', 'SUMMARY:Peggy far away', 'END:VEVENT',
    'BEGIN:VEVENT', 'DTSTART:20261202T160000Z', 'SUMMARY:Lunch break', 'END:VEVENT',
    'END:VCALENDAR'].join('\r\n');
  const evs = readEvents(ics, { fromDay: '2026-12-01', toDay: '2026-12-15' });
  eq(evs.map(e => e.day + ' ' + e.summary), ['2026-12-02 Peggy S. - Follow-up', '2026-12-03 Suivi, Léo', '2026-12-04 Late Peggy visit', '2026-12-02 Lunch break'],
    'dates in the clinic’s zone (03:00 UTC is the evening before), cancelled and out-of-range left out');
  const m = matchEvents(evs, [{ id: 'a', display_name: 'Peggy' }, { id: 'b', display_name: 'Leo' }, { id: 'c', display_name: 'Wei' }, { id: 'd', display_name: 'Old', left_at: '2026-01-01' }]);
  eq(m.matches.map(x => x.patient.id + ' ' + x.day), ['a 2026-12-02', 'b 2026-12-03'], 'earliest visit per person, matched by first name (accents ignored)');
  eq(m.unmatched, 1, 'a title that names no one is counted, not matched');
}

console.log('site-reader — booking software from a clinic website');
{
  eq(detectBookingInHtml('<a href="https://physiox.janeapp.com/#/staff">Prendre rendez-vous</a>', 'https://physiox.ca/'), 'Jane', 'a Jane booking link');
  eq(detectBookingInHtml('<iframe src="https://www.gorendezvous.com/fr/clinique-x"></iframe>', 'https://x.ca'), 'GOrendezvous', 'an embedded GOrendezvous widget');
  eq(detectBookingInHtml('<p>Nous sommes une clinique de physio.</p>', 'https://x.ca'), null, 'no booking tool named');
  eq(detectBookingInHtml('<a href="https://x.cliniko.com/bookings">Book</a> <a href="https://x.cliniko.com/bookings#p">Book</a> <a href="https://calendly.com/x">call</a>', 'https://x.ca'), 'Cliniko', 'the software named most often wins');
  eq(detectBookingInHtml('', 'https://clinicx.janeapp.com/'), 'Jane', 'a site that redirected straight to its booking page');
  // A local site whose home page links to a booking page that embeds the tool.
  const srv = http.createServer((req, res) => {
    res.setHeader('Content-Type', 'text/html');
    if (req.url === '/') res.end('<a href="/a-propos">À propos</a> <a href="/prendre-rendez-vous">Prendre rendez-vous</a>');
    else if (req.url === '/prendre-rendez-vous') res.end('<iframe src="https://clinicx.juvonno.com/portal"></iframe>');
    else { res.statusCode = 404; res.end('no'); }
  });
  await new Promise(r => srv.listen(0, '127.0.0.1', r));
  const base = 'http://127.0.0.1:' + srv.address().port + '/';
  eq(await detectBookingSoftware(base, { allowLocal: true }), 'Juvonno', 'follows the booking page from the home page');
  let blocked = '';
  try { await detectBookingSoftware(base); } catch (e) { blocked = e.message; }
  eq(blocked, 'bad_url', 'a private address is refused outside tests');
  let badScheme = '';
  try { await detectBookingSoftware('file:///etc/passwd'); } catch (e) { badScheme = e.message; }
  eq(badScheme, 'bad_url', 'only http(s) addresses');
  srv.close();
}

// A tiny zip writer for the tests (CRC left at 0: the reader doesn't check it).
function makeZip(files, { deflate = true } = {}) {
  const locals = [], centrals = []; let off = 0;
  for (const [name, content] of Object.entries(files)) {
    const data = Buffer.isBuffer(content) ? content : Buffer.from(content);
    const comp = deflate ? zlib.deflateRawSync(data) : data;
    const n = Buffer.from(name);
    const lh = Buffer.alloc(30); lh.writeUInt32LE(0x04034b50, 0); lh.writeUInt16LE(20, 4); lh.writeUInt16LE(0x800, 6); lh.writeUInt16LE(deflate ? 8 : 0, 8);
    lh.writeUInt32LE(comp.length, 18); lh.writeUInt32LE(data.length, 22); lh.writeUInt16LE(n.length, 26);
    const ch = Buffer.alloc(46); ch.writeUInt32LE(0x02014b50, 0); ch.writeUInt16LE(20, 4); ch.writeUInt16LE(20, 6); ch.writeUInt16LE(0x800, 8); ch.writeUInt16LE(deflate ? 8 : 0, 10);
    ch.writeUInt32LE(comp.length, 20); ch.writeUInt32LE(data.length, 24); ch.writeUInt16LE(n.length, 28); ch.writeUInt32LE(off, 42);
    locals.push(lh, n, comp); centrals.push(ch, n); off += 30 + n.length + comp.length;
  }
  const cd = Buffer.concat(centrals);
  const end = Buffer.alloc(22); end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(centrals.length / 2, 8); end.writeUInt16LE(centrals.length / 2, 10);
  end.writeUInt32LE(cd.length, 12); end.writeUInt32LE(off, 16);
  return Buffer.concat([...locals, cd, end]);
}
function makeXlsx(rows) {
  const strings = []; const idx = v => { let i = strings.indexOf(v); if (i < 0) { strings.push(v); i = strings.length - 1; } return i; };
  const col = i => String.fromCharCode(65 + i);
  const sheet = '<worksheet><sheetData>' + rows.map((r, ri) => '<row r="' + (ri + 1) + '">' + r.map((v, ci) => v === '' ? '' : '<c r="' + col(ci) + (ri + 1) + '" t="s"><v>' + idx(v) + '</v></c>').join('') + '</row>').join('') + '</sheetData></worksheet>';
  return makeZip({
    'xl/workbook.xml': '<workbook xmlns:r="x"><sheets><sheet name="Charts" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '<Relationships><Relationship Id="rId1" Type="x" Target="worksheets/sheet1.xml"/></Relationships>',
    'xl/sharedStrings.xml': '<sst>' + strings.map(v => '<si><t>' + v.replace(/&/g, '&amp;') + '</t></si>').join('') + '</sst>',
    'xl/worksheets/sheet1.xml': sheet
  });
}

console.log('clinic-import — opening a clinic export');
{
  const pdf = Buffer.from('%PDF-1.4 chart');
  const zip = makeZip({ 'export/a1.pdf': pdf, 'export/b2.pdf': pdf, '__MACOSX/._a1.pdf': 'x', 'export/readme.txt': 'hi' });
  const es = unzipEntries(zip);
  eq(es.map(e => e.path), ['export/a1.pdf', 'export/b2.pdf'], 'lists charts, skips Mac metadata and other files');
  eq(es[0].read().toString(), '%PDF-1.4 chart', 'inflates a deflated entry');
  eq(unzipEntries(makeZip({ 'x.pdf': pdf }, { deflate: false }))[0].read().toString(), '%PDF-1.4 chart', 'reads a stored entry');
  let bad = ''; try { unzipEntries(Buffer.from('not a zip at all, sorry about that')); } catch (e) { bad = e.message; }
  eq(bad, 'not a zip', 'refuses a file that is not a zip');

  // Jane-style: an Excel list naming each chart's file and patient.
  const xlsx = makeXlsx([['Patient First Name', 'Patient Last Name', 'Practitioner', 'File'], ['Maya', 'Rivera', 'Dr Smith', 'a1.pdf'], ['Maya', 'Côté', 'Dr Smith', 'b2.pdf'], ['Léo', 'Martin', 'Dr Smith', 'c3.pdf']]);
  eq(xlsxRows(xlsx)[1], ['Maya', 'Rivera', 'Dr Smith', 'a1.pdf'], 'reads an Excel sheet');
  const jane = makeZip({ 'charts/a1.pdf': pdf, 'charts/b2.pdf': pdf, 'charts/c3.pdf': pdf, 'charts/a1-2.pdf': pdf, 'index.xlsx': xlsx });
  const { plan, fromSheet } = planImport(exportEntries(jane));
  eq(fromSheet, 3, 'three charts matched from the spreadsheet');
  eq(plan.find(p => p.entry.name === 'a1.pdf').key, 'maya rivera', 'chart a1 → Maya Rivera');
  const names = displayNames(plan);
  eq([names['maya rivera'], names['maya côté'], names['léo martin']], ['Maya R.', 'Maya C.', 'Léo'], 'two Mayas get a last initial; first names otherwise');

  // No spreadsheet: one folder per patient, else the file name.
  const folders = planImport(exportEntries(makeZip({ 'Rivera, Maya/visit1.pdf': pdf, 'Rivera, Maya/visit2.pdf': pdf, 'Léo Martin/intake.pdf': pdf }))).plan;
  eq(folders.map(p => p.key), ['maya rivera', 'maya rivera', 'léo martin'], 'one folder per patient');
  eq(guessPerson('Maya_Rivera_notes_2026-11-02.pdf'), { first: 'Maya', last: 'Rivera' }, 'a name from a file name');

  // A zip inside the zip (an export split into parts, zipped together).
  const nested = makeZip({ 'part1.zip': makeZip({ 'Ana Roy.pdf': pdf }), 'part2.zip': makeZip({ 'Sam Lee.pdf': pdf }) });
  eq(planImport(exportEntries(nested)).plan.map(p => p.key), ['ana roy', 'sam lee'], 'opens zips inside the zip');
  eq(csvRows('Prénom;Nom\nAna;Roy\n'), [['Prénom', 'Nom'], ['Ana', 'Roy']], 'reads a semicolon CSV');

  // Notes kept as spreadsheet rows (Cliniko, Zanda): one PDF per patient.
  const notesCsv = 'Patient,Appointment Date,Treatment Note,Practitioner\n"Rivera, Maya",2026-10-08,Mieux: 3/10. On continue.,Dr X\n"Rivera, Maya",2026-10-01,"Douleur épaule droite après une chute, 6/10. Exercices pendulaires.",Dr X\nLéo Martin,2026-09-02,Lombalgie “mécanique” depuis trois semaines.,Dr X\n';
  const notesPlan = planImport(exportEntries(makeZip({ 'export/patients.csv': 'First Name,Last Name,Email\nMaya,Rivera,m@x.ca\n', 'export/treatment_notes.csv': notesCsv }))).plan;
  eq(notesPlan.map(p => [p.key, p.notes]), [['maya rivera', 2], ['léo martin', 1]], 'a notes spreadsheet becomes one file per patient');
  const notesPdf = notesPlan[0].entry.read().toString('latin1');
  eq([notesPdf.startsWith('%PDF-1.4'), notesPdf.includes('(2026-10-01)'), notesPdf.indexOf('2026-10-01') < notesPdf.indexOf('2026-10-08'), notesPdf.includes('\xe9paule')], [true, true, true, true], 'the notes PDF lists each note under its date, oldest first, with accents');
  eq(/startxref\n(\d+)\n%%EOF\n$/.test(textPdf('A', [{ date: '', text: 'x' }]).toString('latin1')), true, 'the PDF ends with a cross-reference');

  // Jane's list with a wordy chart-title column is still read as the list, not as notes.
  const wordy = 'Patient First Name,Patient Last Name,Chart Entry Title,File\nMaya,Rivera,Initial assessment of the right shoulder after a fall,a1.pdf\nLéo,Martin,Follow-up visit for lower back pain and exercises,b2.pdf\n';
  const wplan = planImport(exportEntries(makeZip({ 'a1.pdf': pdf, 'b2.pdf': pdf, 'list.csv': wordy })));
  eq([wplan.fromSheet, wplan.plan.length, wplan.plan.map(p => p.key).join('|')], [2, 2, 'maya rivera|léo martin'], 'a chart list with long titles is used as the list, not turned into notes');

  // SimplePractice-style folders: the person's folder is above "Medical Records".
  const sp = planImport(exportEntries(makeZip({ 'Export/Ana Roy/Medical Records/note1.pdf': pdf, 'Export/Sam Lee/Medical Records/note2.pdf': pdf }))).plan;
  eq(sp.map(p => p.key), ['ana roy', 'sam lee'], 'skips generic folders to find the patient');
}

{
  // QR codes for the two-step setup link (decoded by real QR readers when written).
  const url = 'otpauth://totp/Between%3Aowner%40example.com?secret=JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP&issuer=Between';
  const m = qrMatrix(url), n = m.length;
  eq([n, (n - 17) % 4], [41, 0], 'a setup link fits a version 6 QR code');
  const finder = (x0, y0) => [0, 1, 2, 3, 4, 5, 6].every(i => m[y0][x0 + i] && m[y0 + 6][x0 + i] && m[y0 + i][x0] && m[y0 + i][x0 + 6]) && m[y0 + 3][x0 + 3];
  eq([finder(0, 0), finder(n - 7, 0), finder(0, n - 7), m[n - 8][8]], [true, true, true, true], 'the three corner squares and the dark module are in place');
  eq(qrMatrix('x'.repeat(210)).length, 57, 'long text grows to version 10');
  let threw = false; try { qrMatrix('x'.repeat(300)); } catch (_) { threw = true; }
  eq(threw, true, 'text too long for version 10 is refused');
}

if (failures) { console.error(`\nUnit tests: ${failures} failing.`); process.exit(1); }
console.log('\nAll unit tests passed.');
