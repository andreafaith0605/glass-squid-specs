# Cross-repository traceability audit

**Purpose:** Distinguish specified Glass Squid MVP behavior from implemented behavior across Android, web, API, and database artifacts; use this before planning Android milestones.

**Confidence note:** Reviewed local source at specs cfd18b4, web 334507d, API e87082d, and Android 936af11 on 2026-12-13. Tests were inventoried but not run. The live Supabase schema, deployed services, and runtime behavior were not inspected. “Implemented” means code exists locally, not that the feature is production-ready.

## Current LT8 status (reviewed 2026-12-18)

This status reflects the working trees and recorded Android Milestone 2 evidence. No tests, live authentication, database, hosted service, or deployment were exercised for this documentation update.

| LT8 area | Status | Evidence and remaining work |
|---|---|---|
| Project foundation | **Completed and documented** | Existing Hayag identity and pinned Gradle/Kotlin/SDK setup remain in place. See `glass-squid-android/MILESTONE-2.md`. |
| Google sign-in and Supabase session | **Implemented; limited manual evidence** | Android Credential Manager sign-in and Google ID-token exchange with Supabase Auth are implemented. The user reported a successful sign-in; session restoration was physically checked on one Android 14 device. This does not grant Hayag account or organization access. |
| Flask token verification | **Implemented in isolation** | `glass-squid-api/api/services/supabase_token_verifier.py` calls Supabase Auth `get_user(jwt)` and has mock tests. It is not connected to `api/services/auth.py` or any route. |
| Complete authorized journey | **Incomplete / gated** | No Android API/account-resolution/authorized organization-selection flow exists. Follow API contract v1.5 and its approval gates; do not infer endpoints or authorization. |
| LT8 states, accessibility, UI outcome test | **Partial / incomplete** | Sign-in/session states and Compose state tests exist. Broader empty/invalid/failure/retry/accessibility coverage and an executed UI/instrumented test reaching the main journey outcome remain. The recorded connected run executed zero tests because device installation was denied. |
| Quality control | **Incomplete** | Build/unit results and one device session-restoration check are recorded. API/device and screen-size matrix, failure cases, and usable UI-test environment remain. |
| Release artifact | **Not done / unverified** | No signed AAB, checksum, release notes, or release signing setup is recorded. |

`Development/HANDOFF.md` is the primary continuation guide. Broader business requirements later in this file are specification context; they are not additional LT8 tasks to start without scope approval.

## Baseline and status vocabulary

The requirement IDs below map to numbered items in ../Analysis/business-logic-v1.1.md. That document is the finalized baseline. ../Analysis/business-logic-v1.1-proposed.md is not approved as the baseline.

- **Implemented:** relevant code exists; this label does not certify end-to-end behavior.
- **Partial/stub:** only scaffolding, proxy, or placeholder behavior exists.
- **Specified only:** requirements or schema exist, but executable app/API behavior was not found.
- **Unverified:** evidence requires the live database, deployment, or runtime.

## Requirements, implementation, contracts, security, and tests

| ID | Requirement | Implementation locations and status | API/data contract | Security behavior in code vs requirement | Existing tests and gap |
|---|---|---|---|---|---|
| R01 | Google sign-in and logout | Android `MainActivity.kt`, `SupabaseClient.kt`, and `ui/MainScreen.kt` implement Credential Manager sign-in, Supabase ID-token exchange, session observation, and sign-in states. Logout is not implemented. Web has no Supabase Auth client. | API contract v1.5; access-token verifier is isolated and not routed. | Google ID token is exchanged with Supabase and is not a Flask bearer token. Flask middleware still uses static bearer auth; the verifier does not establish Hayag access. | Android `MainScreenTest.kt` covers selected Compose states; milestone records build/unit success and manual session restoration. UI instrumentation compiled but did not execute. API verifier tests mock Supabase Auth; no live auth or route integration test. |
| R02 | List, choose, and switch organizations | API organization handlers remain stubs; Android has no API client or organization picker. Partial/stub. | API contract v1.5; schema organization and membership. | Membership scope is not enforced by the stub; Web proxy keys do not establish user identity. | API paging tests do not prove membership authorization or persistence; no picker tests. |
| R03 | Admin creates organizations, adds/deactivates members, changes roles | No admin or membership routes/screens. Specified only. | Schema account, organization, membership; no implemented endpoint contract. | Business logic requires system-admin checks and active membership; no executing handler covers these actions. | No feature tests. |
| R04 | Officers manage income/expense categories; protected Fines category | No category routes/screens. Specified only. | Schema category; trigger seeds protected Fines category; category budget view. | Required officer-only enforcement is specified in SQL/business logic, not connected to app routes. | No feature tests. |
| R05 | Record income/expense with date, amount, category, description, payee/source | No transaction routes/screens. Specified only. | Schema financial_transaction plus transaction_private; amounts are centavos. No request/response contract. | Service-key backend must authorize and stamp the verified actor; no such flow exists. | No feature tests. |
| R06 | Upload supported receipt, at most 5 MiB; every expense has one | No upload UI/API. Specified only. | Schema receipt; private gs-receipts bucket requirements are comments/specification only. | Actual bytes, MIME, size, object existence, and membership must be checked before signed URL access; no handler exists. | No upload/security tests. |
| R07 | Different officer verifies/rejects; rejection requires reason | No review endpoint/screen. Specified only. | financial_transaction.status, reviewer fields, validation triggers; no route contract. | SQL validates a different actor; current API does not supply a verified account actor to SQL. | No transition tests. |
| R08 | Void with reason; preserve history; voided fine payment reopens fine | No void endpoint/screen. Specified only. | Transaction status/history and derived fine_state in schema. | Append-only audit and state rules are database-side design, unexercised by API. | No transition tests. |
| R09 | Dashboard totals and expense allocation/spend chart | No dashboard endpoint or app screen. Specified only. | organization_dashboard, category_budget, fine_state views define database calculations. | Views are restricted to service_role; server still must check membership and serialize only allowed data. | No aggregate tests in current clients/API. |
| R10 | Search/filter/sort/browse transaction list and details | No transaction list/detail screen or endpoint. Specified only. | No query contract, sort allow-list, or pagination contract for transactions. | Tenant scoping and fine redaction are required but absent. | No feature tests. |
| R11 | Short-lived private receipt links; fine payment detail privacy | No receipt/signing endpoint. Specified only. | receipt, transaction_private; no response contract for signed URLs or fine redaction. | Must check org membership and officer/fined-student access. No code path performs the check. | No access-control tests. |
| R12 | Read-only history of financial and role actions | No history endpoint/screen. Specified only. | audit_event schema and append triggers; no safe API projection. | Raw before/after audit JSON is sensitive; business logic requires organization-scoped reads and fine redaction. No serializer exists. | No audit-read tests. |
| R13 | Officer CSV export scoped to organization | No export endpoint/screen. Specified only. | No CSV format or endpoint contract. | Officer-only authorization and org scoping are required; absent. | No export tests. |
| R14 | Officers configure fine types/default amounts | No fine-type endpoint/screen. Specified only. | Schema fine_type; no API contract. | Officer role required by business logic; no handler. | No feature tests. |
| R15 | Issue one/bulk fines; adjust only unpaid/no-payment fines with reason | No issue/adjust endpoint/screen. Specified only. | Schema fine; migration v1.0.1 does not cover fines. | Trigger rules are specified, but API actor attribution/transaction wrapper is missing. | No feature tests. |
| R16 | Members see their own fines and amount owed | No My Fines endpoint/screen. Specified only. | fine_state; no list/aggregate API contract. | Must filter by fined account; absent. | No privacy/aggregate tests. |
| R17 | Record full fine payment; digital payment needs reference or proof | No payment UI/API. Specified only. | Fine payment is a linked financial_transaction; transaction_private and receipt; deferred SQL validation. | Database must atomically validate actor, fine, amount, organization, and evidence. Current REST wrapper does not provide the required transaction context. | No payment tests. |
| R18 | Payment paid only after second officer verifies; rejection returns unpaid | No payment review endpoint/screen. Specified only. | Derived status from fine_state; no route contract. | Different reviewer is a database invariant but current auth actor is unverified. | No state-transition tests. |
| R19 | Officer waives fine with reason; cannot waive own fine | No waiver endpoint/screen. Specified only. | fine.waived_at/actor and trigger validation; no API contract. | Different actor and no effective payment rules are specified in SQL but untested through API. | No feature tests. |
| R20 | Officers see all fines; members see only own fines and aggregate totals | No fines screens/endpoints. Specified only. | Fine and dashboard views exist in schema. | Row projection/redaction in every response is required; no backend serializer exists. | No role/privacy tests. |
| R21 | Admin is system-wide, not an organization role | No admin UI or role-management handler. Specified only. | account.is_admin; memberships hold only organization roles. | Admin checks are not performed in current organization stubs. | No role tests. |
| R22 | Pre-provision by school email and link at first Google login | Android Google/Supabase sign-in exists; no API account-linking endpoint or resolver integration exists. | v1.5 contract and account schema; database gate remains. | Use trusted Supabase Auth identity only; never accept client-supplied account identity/admin flags. The isolated verifier does not resolve accounts. | No account-linking tests. |
| R23 | Restrict sign-in to school email addresses | Google sign-in UI exists; school-domain eligibility enforcement is not established end to end. | v1.5 contract and domain policy are not implemented in an API journey. | Successful Google/Supabase authentication does not establish school eligibility. | No domain-eligibility tests. |
| R24 | Show specified message when signed-in user has no organization | Supabase-authenticated Android state exists; no account/organization API client or no-organization state exists. | Must follow the approved authenticated organization-list contract. | Must distinguish a valid empty membership set from unauthorized/error states; no current route/client implements this. | No no-organization client tests. |

## Implemented contracts and boundaries

| Boundary | Current evidence | Gap |
|---|---|---|
| Web to API | Nuxt server proxy allow-lists GET and POST /api/organizations; forwards Authorization, Content-Type, and Idempotency-Key; injects two server-only proxy keys. | No other web operations are proxyable. No Android API client exists. |
| API envelope | api/utils/envelope.py, api/utils/opcodes.py; organization API doc describes data plus feedback. | Real organization handlers return placeholders and do not use Supabase. |
| API authentication | `api/services/auth.py` still compares Authorization: Bearer to `BEARER_TOKEN`; isolated `api/services/supabase_token_verifier.py` calls Supabase Auth `get_user(jwt)`. | The verifier is not wired into middleware or a route, returns only trusted user ID/email, and does not resolve an account, enforce email confirmation in a request, or authorize a tenant. The static bearer actor is not a schema account UUID. |
| Proxy authentication | api/services/proxy_auth.py requires API and web proxy keys on organization handlers. | Static shared keys identify proxy path, not end-user identity or role. |
| Idempotency | api/services/idempotency_middleware.py uses a process-local store scoped by actor, method, path, and key. | Not durable across serverless instances/restarts; current scope actor is a static token. It does not make an unimplemented database write transactional. |
| Database | SQL baseline and views/triggers exist in specs. API Supabase client validates a server-role key; health check can query a table. | Organization services are stubs; no user/session verification, actor transaction context, CRUD, file flow, or migrations applied by the code. |

## Schema and data risks

1. Design/db-schema/v1.0.0.sql and Development/migration/v1.0.0.sql are parallel copies. Their content should be compared whenever one changes; otherwise fresh and upgraded databases can diverge.
2. Application tables intentionally omit physical foreign keys. The spec assigns critical online financial integrity to triggers and other logical reference checks to Flask. The Flask handlers that would perform those checks are not implemented.
3. Development/migration/v1.0.1.sql is explicitly review-only and supports only organization create/archive. Do not assume it is applied or sufficient for financial workflows.
4. Snapshot/migration application state, storage bucket state, auth provider configuration, school-domain settings, backups, and production data are unverified.
5. SQL tests/migration replay checks are not present in the inspected test suites. API test fixtures mock Supabase.

## Environment/configuration trace

| App | Names read by code | Documented | Issue |
|---|---|---|---|
| API | SUPABASE_URL, SUPABASE_KEY, CORS_ORIGINS, BEARER_TOKEN, GLASS_SQUID_API_PROXY_KEY, GLASS_SQUID_WEB_PROXY_KEY, IDEMPOTENCY_TTL, PORT | All appear in API .env.example/CLAUDE.md. | BEARER_TOKEN is stub auth and must not be mistaken for production identity. |
| Web | GLASS_SQUID_API_BASE, GLASS_SQUID_API_PROXY_KEY, GLASS_SQUID_WEB_PROXY_KEY, APP_URL, CONTACT_EMAIL | First three appear in web .env.example; API base and proxy keys are server-only. | APP_URL and CONTACT_EMAIL are undocumented there; effective date is hard-coded. |
| Android | SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, GOOGLE_WEB_CLIENT_ID from ignored root `local.properties` | No checked-in example/setup guide found. | Gradle validates required Supabase URL/key values; each teammate must configure their own local file. These are distinct from the API service-role key. No values belong in Git or this report. |

## Android milestones: measurable acceptance criteria

These are proposed gates derived from the finalized business logic, not authorization to implement. Resolve API and authentication decisions before dependent client work.

| Milestone | Acceptance conditions |
|---|---|
| M0 — Contract readiness | Each endpoint Android will call has a versioned request/response/error contract and role matrix. Auth decisions and required school domain are accepted. For every contract field, name its schema source and API test. Do not start a screen against a stub response. |
| M1 — Authentication and organizations | On a clean install, a verified Google account linked to a pre-provisioned school email signs in; unverified, wrong-domain, unlinked, cancelled, and failed flows show distinct recoverable states. A user with zero active memberships sees the exact required message. The picker lists only active memberships and switching changes all subsequent request scopes. Automated tests prove an unrelated organization is denied on every protected request. |
| M2 — Categories and transaction capture/review | Category CRUD respects role and the protected Fines category. Income/expense creates persist centavo amounts, date, category and private payee/source. An expense accepts only JPEG/PNG/PDF files at or below 5 MiB and cannot be submitted without a persisted receipt. Pending transactions affect no verified totals. A different officer can verify/reject; self-review is denied and rejection needs a non-empty reason. Retry with the same idempotency key creates exactly one result. |
| M3 — Dashboard, browsing, receipts, history, export | For seeded fixture records, dashboard and category totals exactly match the documented formulas. Search/filter/sort/pagination produce stable results scoped to the active organization. Receipt links expire and unauthorized roles/accounts cannot obtain or use them. History is append-only and redacts fine identities/private fields for unrelated members. Before export implementation, approve a CSV field allow-list; tests prove each exported field is allowed, each included transaction is organization-scoped, and non-officers are denied. |
| M4 — Fine lifecycle | Bulk issuance creates one fine per selected active member at the default amount. Adjustment succeeds only while unpaid with no payment attempt and records a reason. Payment must equal the full fine amount; digital payment requires reference or proof. Same-recorder review and self-waiver are denied. Verify marks a fine paid; reject/void returns it to unpaid; waiver requires a reason and removes it from outstanding totals. Members see only their own fine rows and aggregate organization totals. |
| M5 — Integrated release evidence | API, schema, web, and Android integration tests exercise allowed and denied roles, two organizations, all financial/fine state transitions, network/auth failures, retries, and empty/loading/error states. Execute on the agreed Android API/device matrix and verify the exact build artifact. Record the tested API/schema revisions and no unresolved blocking contract mismatches. |

## Existing tests and evidence limits

- API: existing tests cover stubs, middleware, paging, and key validation. `tests/test_supabase_token_verifier.py` mocks Auth `get_user(jwt)` for normalized-user success, missing/malformed tokens, Auth 401/403, 5xx/429, network timeout, and unexpected exceptions. It does not establish live Auth behavior, route integration, confirmed-email policy, account resolution, or organization authorization.
- Web: tests/composables/useCookieConsent.test.ts covers local preference defaults, load/save, toggles, and manager state. There are no organization/API-proxy behavior or product-feature tests in the inventory.
- Android: `ExampleUnitTest.kt` is a starter local unit test; `ui/MainScreenTest.kt` covers welcome, progress, authenticated, cancellation/retry, and failure/retry states. `MILESTONE-2.md` records one local unit test passing, instrumentation compilation, and a connected run with zero executed tests because installation was denied. Session restoration was manually checked on one Android 14 device. These results were not rerun for this documentation update.
- Web: existing cookie-consent tests are described in the historical Web traceability snapshot; no Web tests were run for this documentation update.
- No live Supabase authentication, deployed service, or database was tested for this update.

