# Hayag LT8 Team Handoff

## Purpose and source of truth

Use the instructor's **CSIT 105 Learning Task 8** instructions as the grading checklist. Continue the existing Hayag application in the four repositories; do not replace it with a sample app. The API and access behavior must follow [the team-approved API contract v1.5](../Design/api/HAYAG_AUTHENTICATION_AND_ORGANIZATION_API_CONTRACT.md). Preserve existing security boundaries, deployment records, application identity, and prior learning-task work.

## Completed work

- **Milestone 1 planning:** the repositories contain handoff and traceability records. These are inventories, not proof that every product feature is complete.
- **Android foundation and sign-in:** the existing Hayag Android project retains its application ID, configured Gradle/Kotlin/SDK versions, Compose UI, Google Credential Manager sign-in, Google ID-token exchange with Supabase Auth, safe stage diagnostics, and Supabase session persistence/restoration. Google ID tokens are not Flask bearer tokens.
- **Android evidence:** `glass-squid-android/MILESTONE-2.md` records the successful debug build and local unit test, the physically tested session restoration on one Android 14 device, and the instrumentation test that compiled but did not execute because device installation was denied.
- **Flask Milestone 1:** `glass-squid-api/api/services/supabase_token_verifier.py` verifies access tokens through Supabase Auth. Its focused tests are in `glass-squid-api/tests/test_supabase_token_verifier.py`. The existing static-token middleware remains separate and is not a completed account-resolution flow.
- **Configuration:** Android's local Supabase values are read from ignored `local.properties` and validated by Gradle. Never copy local values or secrets into source, handoffs, logs, or test evidence.

## Still required for LT8

1. **Complete one authorized product journey.** Android currently reaches Supabase-authenticated state. Account resolution, account-access states, authorized organization retrieval/selection, and the corresponding Flask integration are not complete. Do not invent endpoints or treat sign-in as account eligibility, membership, or administrator approval. The database/resolver gate and separate implementation authorization remain blockers.
2. **Finish user-facing states and accessibility.** Check the chosen journey for loading, empty, invalid input, failure, retry, lifecycle behavior, and accessibility. Add tests for new business rules and at least one UI/instrumented test that reaches the journey's main outcome.
3. **Complete quality control and evidence.** Run the available unit, UI, and integration tests. Record device/API and screen-size coverage, network and authorization failure cases, lifecycle behavior, defects/fixes, and evidence. Arrange an emulator/device environment that can install instrumentation APKs.
4. **Prepare the release artifact.** Use the existing app identity and an authorized signing setup. Protect signing credentials. Build and verify a release-signed AAB; record its path, SHA-256, release notes, and known issues. Do not publish or upload without approval.
5. **Keep the handoff current.** Record configuration requirements, exact test/build outcomes, release output, and unresolved issues in the relevant existing milestone documentation.

## Repositories and files to start with

| Repository | Start here |
|---|---|
| `glass-squid-android` | `MILESTONE-2.md`; `app/src/main/java/com/vsudcst/hayag/MainActivity.kt`; `SupabaseClient.kt`; `ui/MainScreen.kt`; `app/src/androidTest/.../ui/MainScreenTest.kt`; `app/src/test/.../ExampleUnitTest.kt`; Gradle wrapper and version catalog. |
| `glass-squid-api` | `HANDOFF.md`, `TRACEABILITY.md`; `api/services/supabase_token_verifier.py` and its tests; existing routes and `api/services/auth.py`. The latter is existing static-token middleware; do not assume it verifies Supabase users. |
| `glass-squid-web` | `HANDOFF.md`, `TRACEABILITY.md`; existing Nuxt server proxy and its allow-list. |
| `glass-squid-specs` | This handoff; `TRACEABILITY.md`; `development-prompt.md`; API contract v1.5; approved product/access specifications; deployment records; schema baseline and historical migrations. |

## Safe continuation order

1. Read the instructor LT8 PDF, this handoff, Android `MILESTONE-2.md`, current traceability, and API contract v1.5.
2. Check each repository's Git status before editing. Preserve all existing local work and coordinate ownership with the teammate.
3. Resolve any contract/database approval gate with the project owner before implementing account resolution or organization access. Historical SQL is not authorization to run a migration. The production `glass-squid-db` project must not be used for development changes.
4. Implement only the authorized slice of the LT8 journey; use existing contracts and test seams. Do not trust client-supplied account UUID, email confirmation, or privilege data.
5. Run the relevant checks and document actual results. Report environment-blocked tests as blocked, not passed.
6. Complete quality-control evidence and the signed AAB requirements before declaring LT8 release-ready.

## Known limitations

- The Android sign-in/session-restoration path is functional, but the authenticated state does not mean the user has a Hayag account, organization membership, or access.
- Android unit/build checks are recorded in `MILESTONE-2.md`. UI instrumentation compiled but recorded **zero executed tests** because installation was blocked on the tested device. Current device/API and screen-size quality-control coverage is incomplete.
- The contract's account-resolution and organization-access journey is not implemented end to end; no database migration is approved by this handoff.
- A release signing configuration, signed AAB, checksum, and release notes are not recorded. The expected output should be verified from the actual build; do not assume an artifact exists.
- Local development depends on ignored machine configuration. A teammate must configure their own approved local environment without sharing credentials.

This is a working handoff, not a claim of LT8 completion or release approval. Update it only with verified progress and keep separate approval gates explicit.
