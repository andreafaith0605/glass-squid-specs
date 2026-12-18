# Hayag LT8 Team Handoff

## Purpose and source of truth

Use the instructor's **CSIT 105 Learning Task 8** instructions as the grading checklist. Continue the existing Hayag application in the four repositories; do not replace it with a sample app. The API and access behavior must follow [the team-approved API contract v1.5](../Design/api/HAYAG_AUTHENTICATION_AND_ORGANIZATION_API_CONTRACT.md). Preserve existing security boundaries, deployment records, application identity, and prior learning-task work.

## Completed work

- **Milestone 1 planning:** the repositories contain handoff and traceability records. These are inventories, not proof that every product feature is complete.
- **Milestone 2 Android foundation and sign-in:** the existing Hayag Android project retains its application ID (`com.vsudcst.hayag`), configured Gradle/Kotlin/SDK versions, Compose UI, Google Credential Manager sign-in, Google ID-token exchange with Supabase Auth, safe stage diagnostics, and Supabase session persistence/restoration. Google ID tokens are not Flask bearer tokens. See `glass-squid-android/MILESTONE-2.md`.
- **Milestone 3 authorized account-resolution & organization-selection journey (verified locally on 2026-12-18):**
  - **SQL review artifacts (`glass-squid-specs`):** `Development/migration/v1.0.3.sql` defines `public.gs_sign_up_account(uuid, text, text)` (canonical email collision guard, `SHARE ROW EXCLUSIVE` locking under Read Committed, archived/conflict checks, `service_role`-only execute) and `Testing/account-resolution.sql` verifies its edge cases and privileges. Applied `v1.0.0.sql`–`v1.0.3.sql` and passed all assertions on a disposable local PostgreSQL 17.12 database (production `glass-squid-db` was not touched).
  - **Flask API (`glass-squid-api`):** implemented `POST /api/auth/session`, `GET /api/auth/me`, and live membership-scoped paginated `GET /api/organizations` via `api/services/auth_session.py`, `api/services/user_access.py`, `api/services/organization_access.py`, `api/services/organizations.py`, `api/services/proxy_auth.py` (optional direct calls + strict proxy pair validation), and `api/services/supabase_token_verifier.py` (`email_confirmed_at` + error classification). All `88/88` pytest checks pass locally (using mocks for upstream Supabase). `POST /api/organizations` remains a stub under static bearer auth.
  - **Android client (`glass-squid-android`):** implemented `journey/HayagApi.kt`, `journey/HayagJourney.kt`, `journey/HayagViewModel.kt` (preserves journey/sign-in state across configuration changes), `SupabaseClient.kt` (`HayagSession`), `MainActivity.kt`, `ui/theme/Theme.kt` (Hayag Ocean Teal / Warm Sand / Slate light & dark Material 3 palette), vector logo & adaptive launcher icons, `ui/MainScreen.kt` (card layout, loading, `NeedsResolution`, `PendingMembership`, `Organizations`, `Selected`, `Failed`, retry, `SignInRequired`, sign-out, `heading()`, and `LiveRegionMode.Polite`), and debug-only cleartext network security config scoped to `127.0.0.1` and `10.0.2.2`. Verified `:app:assembleDebug`, `:app:testDebugUnitTest` (`HayagJourneyTest` 11/11 + `ExampleUnitTest` 1/1), and `:app:connectedDebugAndroidTest` on a local Android 15 / API 35 emulator (`hayag_api35`, **12/12 executed and passed**, including full journey selection/switching, empty, retry/non-retry error, sign-in-required, and accessibility semantics tests). See `glass-squid-android/MILESTONE-3.md`.
- **Milestone 4 quality control (verified locally on 2026-12-18):** fixed 6 reproducible defects at the root (`debug_network_security.xml` `includeSubdomains`, `NoCredentialException` handling, `android:allowBackup="false"` + explicit backup/device-transfer exclusions protecting auth storage, `HayagViewModel` lifecycle-safe Google ID-token exchange + `onGoogleSignInInterrupted()`, HTTP 404 `FeedbackEnvelope` decoupling, and unused resources). Verified `:app:lintDebug` (**0 errors**), Android unit tests (**20/20 passed**), API 35 phone instrumentation (**15/15 passed**) + in-place upgrade persistence + `ALLOW_BACKUP` absent, API 26 (`minSdk = 26`) small-screen (`360dp × 640dp`, **15/15 passed**) & large-screen/tablet (`800dp × 1280dp`, **12/12 passed**), Flask `pytest` (**88/88 passed**), and disposable PostgreSQL 17.12 SQL assertions. See `glass-squid-android/MILESTONE-4.md`.
- **Milestone 5 release preparation (verified locally on 2026-12-18):** updated `.gitignore` to exclude `/android/app/`, keystores/certificates, and `.aab` outputs; configured dynamic non-hardcoded `signingConfigs` in `app/build.gradle.kts` (`HAYAG_RELEASE_*` env vars / ignored `local.properties`); built and signature-verified `app/build/outputs/bundle/release/app-release.aab` (`8,056,257` bytes, SHA-256 `1C3BB87D29F4BE7E65DB06334713AF2433140E982B3270EF04FD6220EA10DB1C`, `jarsigner -verify`: `jar verified.`). Not uploaded or published. See `glass-squid-android/MILESTONE-5.md`.
- **Configuration:** Android's local values (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`, optional `HAYAG_API_BASE_URL`, and release signing credentials) are read from ignored `local.properties` or environment variables and validated by Gradle. Release builds strip non-HTTPS `HAYAG_API_BASE_URL`. Never copy local values, keystores, or passwords into source, handoffs, logs, or test evidence.

## Still required beyond LT8

1. **Team submission & approval:** Send the LT8 submission email to the instructor, and do not upload or publish `app-release.aab` to Google Play internal testing without team approval and a hosted HTTPS `HAYAG_API_BASE_URL` release build.
2. **Hosted database/deployment approval and live end-to-end check (separate gate).** `v1.0.2.sql` and `v1.0.3.sql` have been verified only against a disposable local PostgreSQL 17.12 database. Hosted deployment of the migrations, Flask API, and live Android ↔ Flask ↔ Supabase verification still require explicit review/approval before touching hosted environments.
3. **Post-LT8 product modules:** Implement inner organization screens/endpoints (dashboard, categories, transactions, receipts, audit history, CSV export, fines, admin/membership management) in subsequent iterations.

## Repositories and files to start with

| Repository | Start here |
|---|---|
| `glass-squid-android` | `MILESTONE-2.md`, `MILESTONE-3.md`, `MILESTONE-4.md`, `MILESTONE-5.md`; `app/src/main/java/com/vsudcst/hayag/MainActivity.kt`; `SupabaseClient.kt`; `journey/HayagApi.kt`; `journey/HayagJourney.kt`; `journey/HayagViewModel.kt`; `ui/MainScreen.kt`; `app/src/androidTest/.../ui/MainScreenTest.kt`; `app/src/test/.../HayagJourneyTest.kt`; Gradle wrapper and version catalog. |
| `glass-squid-api` | `HANDOFF.md`, `TRACEABILITY.md`; `app.py`; `api/services/auth_session.py`; `api/services/user_access.py`; `api/services/organization_access.py`; `api/services/organizations.py`; `api/services/supabase_token_verifier.py`; `tests/test_auth_session.py`. Note: `api/services/auth.py` remains static-token middleware used only by the `POST /api/organizations` stub. |
| `glass-squid-web` | `HANDOFF.md`, `TRACEABILITY.md`; existing Nuxt server proxy and its allow-list. |
| `glass-squid-specs` | This handoff; `TRACEABILITY.md`; `development-prompt.md`; API contract v1.5; approved product/access specifications; deployment records; `Development/migration/v1.0.0.sql`–`v1.0.3.sql`; `Testing/account-resolution.sql`. |

## Safe continuation order

1. Read the instructor LT8 PDF, this handoff, Android `MILESTONE-2.md`, current traceability, and API contract v1.5.
2. Check each repository's Git status before editing. Preserve all existing local work and coordinate ownership with the teammate.
3. Resolve any contract/database approval gate with the project owner before implementing account resolution or organization access. Historical SQL is not authorization to run a migration. The production `glass-squid-db` project must not be used for development changes.
4. Implement only the authorized slice of the LT8 journey; use existing contracts and test seams. Do not trust client-supplied account UUID, email confirmation, or privilege data.
5. Run the relevant checks and document actual results. Report environment-blocked tests as blocked, not passed.
6. Complete quality-control evidence and the signed AAB requirements before declaring LT8 release-ready.

## Known limitations

- **Local vs. hosted verification:** Milestones 3 and 4 are verified locally via mocked API tests (`88/88`), disposable local PostgreSQL 17.12 SQL assertions, Android Lint (`0 errors`), Android unit tests (`20/20`), API 35 phone instrumentation (`15/15`) + in-place upgrade persistence, and API 26 (`minSdk = 26`) small-screen (`15/15`) & large-screen/tablet (`12/12`) UI suites. Hosted database migration (`v1.0.2.sql` / `v1.0.3.sql`) and live hosted end-to-end execution are not yet approved or exercised.
- **Target API 37 emulator not run locally:** `compileSdk`/`targetSdk` is 37; emulator execution covered API 26 (`minSdk`) and API 35 due to local C: drive free-space limits.
- **Physical device test-APK install block:** A Xiaomi Android 16 physical device still rejected `app-debug-androidTest.apk` with `SecurityException` (`INSTALL_GRANT_RUNTIME_PERMISSIONS`); automated UI execution succeeded on local API 26 and API 35 emulators instead.
- **Release artifact built locally, not published:** Signed `app-release.aab` (`SHA-256: 1C3BB87D29F4BE7E65DB06334713AF2433140E982B3270EF04FD6220EA10DB1C`) is verified locally and excluded from Git; rebuild with the approved hosted HTTPS `HAYAG_API_BASE_URL` before distributing for live internal testing. Do not upload without team approval.
- **Machine-local configuration:** Local development depends on ignored `local.properties` / `.env` files. Each teammate must configure their own approved local environment without sharing credentials.

This is a working handoff, not a claim of LT8 completion or release approval. Update it only with verified progress and keep separate approval gates explicit.
