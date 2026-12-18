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
- **Configuration:** Android's local values (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`, and optional `HAYAG_API_BASE_URL`) are read from ignored `local.properties` and validated by Gradle. Release builds strip non-HTTPS `HAYAG_API_BASE_URL`. Never copy local values or secrets into source, handoffs, logs, or test evidence.

## Still required for LT8

1. **Hosted database/deployment approval and live end-to-end check.** `v1.0.2.sql` and `v1.0.3.sql` have been verified only against a disposable local PostgreSQL 17.12 database. Hosted deployment of the migrations, Flask API, and live Android ↔ Flask ↔ Supabase verification still require explicit review/approval before touching hosted environments.
2. **Complete Milestone 4 (Quality Control) and evidence.** Test the journey across the minimum supported API (API 26), target API, small and large screen profiles, and physical device where supported. Exercise denied permissions, unavailable/slow networks, lifecycle recreation (verify `HayagViewModel` preserves selected organization on rotation), empty data, unauthorized requests, malformed responses, and upgrade behavior. Record before/after defects, fixes, and evidence.
3. **Complete Milestone 5 (Release Preparation & Submission).** Use the existing app identity and an authorized signing setup (PKCS12 keystore + exported certificate, excluded via `.gitignore`, dynamic credential references in `app/build.gradle.kts`). Build and verify a release-signed `app-release.aab`; record its path, SHA-256 checksum, release notes, and known issues. Do not upload or publish without team approval.
4. **Keep the handoff current.** Record exact test/build outcomes, release output, and unresolved issues in the relevant milestone documentation before pushing and submitting.

## Repositories and files to start with

| Repository | Start here |
|---|---|
| `glass-squid-android` | `MILESTONE-2.md`, `MILESTONE-3.md`; `app/src/main/java/com/vsudcst/hayag/MainActivity.kt`; `SupabaseClient.kt`; `journey/HayagApi.kt`; `journey/HayagJourney.kt`; `ui/MainScreen.kt`; `app/src/androidTest/.../ui/MainScreenTest.kt`; `app/src/test/.../HayagJourneyTest.kt`; Gradle wrapper and version catalog. |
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

- **Local vs. hosted verification:** Milestone 3 is verified locally via mocked API tests (`88/88`), disposable local PostgreSQL 17.12 SQL assertions, Android local unit tests (`12/12`), and Android 15 / API 35 emulator UI tests (`12/12`). Hosted database migration (`v1.0.2.sql` / `v1.0.3.sql`) and live hosted end-to-end execution are not yet approved or exercised.
- **Physical device test-APK install block:** A Xiaomi Android 16 physical device still rejected `app-debug-androidTest.apk` with `SecurityException` (`INSTALL_GRANT_RUNTIME_PERMISSIONS`); automated UI execution succeeded on the local `hayag_api35` emulator instead.
- **Incomplete QC matrix:** Min-SDK (API 26), target-API, small/large screen profiles, live rotation/offline/slow network checks, and upgrade behavior remain for Milestone 4.
- **Release artifact pending:** Release signing configuration, signed `app-release.aab`, SHA-256 checksum, and release notes belong to Milestone 5 and do not exist yet.
- **Machine-local configuration:** Local development depends on ignored `local.properties` / `.env` files. Each teammate must configure their own approved local environment without sharing credentials.

This is a working handoff, not a claim of LT8 completion or release approval. Update it only with verified progress and keep separate approval gates explicit.
