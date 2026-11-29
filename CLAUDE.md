# Between — project notes for Claude

## Golden rule: website changes must also land in the mobile app
Whenever a user-facing feature is added or changed on the **website**, make the
matching change in the **Flutter app** in the same piece of work — don't ship
the web side alone. The user expects the app and site to stay in lockstep.
The app has two sides: the **patient** side and a **professional** side
(clinicians sign in from the welcome screen and get their caseload, check-ins,
notes, next session and messaging). So a clinician dashboard feature is
mirrored there too, not skipped. If a feature genuinely has no place in the
app (marketing pages, owner-only tools, heavy desktop tools like session
recording or import/export, which the app links to on the website), say so
explicitly rather than skipping it silently.

The two surfaces:
- **Website / backend**: `public/index.html` (SPA: marketing site + clinician
  & patient dashboards), `server.js`, `db.js`, `stripe.js`, `email.js`, `errors_fr.js`.
- **Mobile**: `patient_app/` (Flutter: patient side + professional side). Key files:
  `lib/screens/home_screen.dart` (check-in composer), `lib/body_map.dart`,
  `lib/app_state.dart` (API + models), `lib/api.dart`, `lib/strings.dart`
  (EN/FR `S` class). Professional side: `lib/pro_state.dart` (sign-in by
  `X-Btw-Session` header token, caseload, messages), `lib/screens/pro_login_screen.dart`,
  `lib/screens/pro_home_screen.dart` (caseload, client page, messages).

When a change touches a check-in's data (new field on a check-in), wire it the
whole way: `db.js` column + `createCheckIn`, `server.js` sanitizer + the two
check-in endpoints (`/api/patients/:id/check-ins` and `/api/patient/check-ins`)
+ serializers, web `public/index.html`, and the app (`sendCheckIn` payload +
`CheckIn` getter + the relevant screens).

## Error messages in French
Server error text is written in English in `server.js`. `errors_fr.js` holds the
French for each one, and its `localizeErrors` middleware swaps it in whenever a
request carries `X-Btw-Lang: fr` (the website adds that header to every `/api/`
call while the page is in French; the app adds it in `lib/api.dart`). Adding or
rewording an `error:` string, or a rate limiter `message:`, means adding its
French to `errors_fr.js` too: the unit tests fail if one is missing.

## Verifying
- Backend/web: `npm test`, and for DB work use the ephemeral Postgres cluster
  (user `pgtest`, socket `/home/pgtest/pg2`, port 5434, db `dashdemo`); it gets
  reclaimed on idle — restart with
  `pg_ctl -D /home/pgtest/pg2 -o "-k /home/pgtest/pg2 -p 5434" start`.
  Run app code against it with `DATABASE_SSL=disable`.
- **Mobile has no Dart/Flutter toolchain in this environment**, so app code is
  not compile-verified locally. Hand-check it (bracket balance, theme tokens,
  call sites) — then push: CI (`.github/workflows/ci.yml`, `app` job) runs
  `flutter analyze` on every push to a `claude/**` branch, so it's the real
  compile-check. Watch that run (GitHub Actions tools) and fix what it flags.
  Note `flutter analyze` fails on **any** issue, including info-level lints.
  CI pins Flutter **3.47.9** (`flutter-version` in `ci.yml`). Flutter 3.50
  deprecates `package:flutter/material.dart` in favour of `package:material_ui`,
  which fails the check in every file; moving the app to it is a deliberate,
  separate change (bump the pin and the imports together).

## Branch
Develop on `claude/between-clinician-auth-vvl9zb`. Don't open a PR unless asked.
