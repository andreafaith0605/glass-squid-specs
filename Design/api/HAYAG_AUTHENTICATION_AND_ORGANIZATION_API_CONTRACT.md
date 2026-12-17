# Hayag Authentication and Organization API Contract

**Version:** 1.5  
**Status:** Team-Approved Direction; Verification and Implementation Gates Remain  
**Change type:** Formalization of team-approved decisions and bounded session refresh  
**Supersedes:** v1.4 draft  
**Client:** Android  
**Backend:** Flask  
**Authentication and database:** Supabase Auth and PostgreSQL

## 1. Document metadata and change history

| Version | Status | Summary |
|---|---|---|
| 1.1–1.3 | Supplied drafts | Authentication, account resolution, organization access, and initial technical decisions. v1.3 controls where drafts differ. |
| 1.4 | Draft for Team Approval | Consolidated technical proposal and D01–D21 register. |
| 1.5 | Team-Approved Direction; Gates Remain | Records approved architecture decisions and clarifies bounded refresh, old/new email locking, /me email requirements, and factual verification gates. No implementation is authorized by this document update. |

> This is a specification, not implementation authorization. Team-approved directions are identified in §18; factual verification and implementation gates remain pending. This revision changes no application code, database object, Auth setting, credential, migration, or repository configuration.

## 2. Purpose and scope

This contract defines the first authenticated Hayag journey: Google sign-in through Supabase, trusted server-side identity verification, account resolution, retrieval of the user's authorized organizations, and Android access/selection behavior. It also defines direct Android and proxied web request boundaries.

In scope: personal Gmail and VSU Google sign-in; Supabase access-token verification; confirmed-email requirements; account link/create/conflict behavior; archived-account denial; current-user and organization-list endpoints; pagination; Android session restoration and logout; web proxy authentication; response/error conventions; security, operations, and tests.

Deferred: administrator membership assignment or approval UI, organization creation, organization-specific data APIs, a separate VSU eligibility workflow, identity replacement/recovery, automatic account merging, unapproved database/Auth changes, and release/deployment work.

## 3. Evidence and verification method

**Verified** means directly observed in checked-out repository files, read-only Supabase catalog inspection, or pinned SDK source. It describes current state only. **Team-approved direction** records decisions stated in the team instruction for this revision, not implementation completion. **Resolved by evidence** means the technical question is answered by evidence. **Not verified** means available evidence does not establish the fact. Implementation gates remain distinct from approval of a design direction.

Repository status was inspected before revision. Existing modified and untracked files were left in place. Inspected areas included the Flask routes, auth/proxy/config/client modules, response and pagination utilities, tests, organization API specification, Android version catalog/client/source manifest, Web proxy and configuration, and relevant live database metadata/functions. No production rows were queried for this revision.

The live Supabase migration-history tool returned an empty list. This does not prove v1.0.2 was never applied manually. Supabase Google-provider settings and deployment secret values were not inspected. The Android merged manifest was not available for verification. None of these facts may be inferred from the presence of code or database functions.

## 4. Current system baseline

### 4.1 Android

**Verified:** Supabase Kotlin SDK 3.9.0 with Auth installed; Credential Manager 1.6.0; Google ID 1.2.1; Ktor Android client dependency 3.4.3; Supabase URL and publishable key supplied through build configuration; Compose starter UI. The inspected source does not yet implement the complete Google sign-in, Flask API client, account state/repository, organization paging/selection, or logout journey. The source manifest does not declare `android.permission.INTERNET`; merged-manifest status is **NOT VERIFIED**.

Supabase Kotlin Auth 3.9.0 supports persisted sessions and automatic refresh with its default settings session manager. The SDK 3.9.0 defaults enable session auto-load, auto-save, and background auto-refresh. Its pinned Auth implementation retries selected background refresh failures after the configured delay. The app has not yet integrated or verified lifecycle restoration. To make the approved retry budget enforceable, the planned flow retains SDK session load/save but disables background auto-refresh and coordinates refresh centrally; this behavior is not implemented. The dependencies appear compatible with native Credential Manager → Google ID token → Supabase ID-token sign-in, but exact SDK calls, nonce handling, IDs, and provider configuration must be verified before implementation.

### 4.2 Flask and Web

Verified Flask routes:

| Method and route | Current behavior |
|---|---|
| `GET /` | Public root response; not the standard API envelope. |
| `GET /api/health` | Public health check; tests the database using the configured Supabase client and returns 200 or 503. |
| `GET /api/organizations` | Stub; validates pagination and returns an empty list. No membership query or stable ordering. |
| `POST /api/organizations` | Stub organization creation; excluded from this milestone. |

There are no verified `/api/auth/session` or `/api/auth/me` routes. Current protected organization routes require both the configured static bearer token and both proxy headers. The static-token middleware assigns the token value to `g.actor_uuid`; it does not verify a Supabase user. It must not be treated as user identity for the proposed endpoints.

The Web proxy currently allow-lists only GET and POST `/api/organizations`. It forwards `authorization`, `content-type`, and `idempotency-key`, copies the query string, and injects `X-Glass-Squid-Api-Proxy-Key` and `X-Glass-Squid-Web-Proxy-Key` from server-only runtime configuration. The proxy does not currently allow the proposed auth routes.

### 4.3 Response, pagination, and tests

The Flask envelope is `{ "data": ..., "feedback": { "opCode": ..., "message": ... } }`; errors default to `data: null`. Existing codes include `OK`, `BAD_REQUEST`, `UNAUTHORIZED`, `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`, and `INTERNAL_ERROR`.

Pagination uses query names `page` and `page_size`: page defaults to 1 and must be at least 1; page size defaults to 50 and must be 1–100. Invalid/non-integer values return HTTP 400 with `BAD_REQUEST`. Response metadata is `{ "page": n, "pageSize": n, "count": n }`. The organization stub sets `count` to the number of returned items, so it is a **current-page count**, not a total. Existing tests cover defaults, a custom page, and oversized page size; they do not test actual organization data or multiple-page traversal.

Existing auth tests exercise the static token/proxy middleware. No Supabase JWT verification tests or complete sign-in-to-organization integration tests were verified. Existing behavior is not evidence that this contract is implemented.

### 4.4 Supabase schema and routines

Read-only live catalog inspection verified:

- `account` includes `uuid`, `auth_user_uuid`, `login_email`, `school_email`, `display_name`, `is_admin`, `created_by`, and `archived_at` (among other columns). No separate status or VSU-eligibility field was found.
- `membership` includes account/organization UUIDs, `role`, `is_active`, `archived_at`, and `created_by`.
- `organization` includes `uuid`, `name`, `description`, `created_by`, and `archived_at`.
- Unique indexes exist individually on `auth_user_uuid`, `login_email`, and `school_email` (as well as UUID keys). Individual indexes do not alone enforce uniqueness across login and school email columns.
- The live `gs_private.validate_account_identity_emails()` trigger function takes advisory locks and rejects exact email values already present on a different account across either email column. It does not normalize stored values. Historical rows or changes that bypassed the trigger are not ruled out by this inspection.

The live `public.gs_sign_up_account(p_auth_user_uuid uuid, p_verified_email text, p_display_name text)` returns account UUID, admin flag, and creation flag. It is `SECURITY DEFINER`, owner `postgres`, empty `search_path`, and observed EXECUTE is restricted to `service_role` and `postgres`. It verifies a normalized input shape, takes advisory locks, then:

1. Returns a non-archived account already linked by Auth UUID, or raises for an archived linked account.
2. Otherwise selects by exact `login_email = p_verified_email OR school_email = p_verified_email`; archived matches and matches linked to a different Auth UUID raise; an active unlinked match is linked.
3. Otherwise inserts a non-admin account, without membership. `p_display_name` is trimmed; blank/null falls back to the email local part.

**Critical limitation:** The UUID-match branch returns before checking whether the supplied verified email conflicts with another account. The email-match query is not strict and has no `ORDER BY`; if multiple rows match, it does not itself reject ambiguity deterministically. A Flask precheck followed by this routine has a concurrency race. Account resolution remains blocked until the atomic policy in D01 is approved and any database work is separately authorized.

`gs_private.guard_write()` is a write-side guard, not authorization for backend reads. The configured server key is privileged and can bypass RLS. The backend must verify identity and scope every read by the authenticated Hayag account and qualifying membership. Writes must respect database actor-context requirements. The live validator is owned by `postgres`, `SECURITY INVOKER`, has empty `search_path`, and observed EXECUTE grants for `service_role` and `postgres`; checked-in `Development/migration/v1.0.2.sql` creates the validator/trigger but has no explicit owner or EXECUTE grant correction for that validator. Migration provenance is unresolved. This contract authorizes no database correction.

## 5. Identity and access principles

1. Google authentication creates/restores a Supabase identity; it does not establish VSU eligibility, organization membership, or admin privilege.
2. Personal Gmail and VSU Google accounts are accepted. Email domain alone is never proof of eligibility.
3. `account.auth_user_uuid` is the primary link. Email is a trusted, confirmed matching attribute only.
4. Never merge accounts, transfer membership/roles, or trust client-supplied UUID, email, admin flags, or user metadata as identity/authorization evidence.
5. A new account, if safely created after approval, is non-admin and has no membership.
6. `archived_at IS NOT NULL` means archived. `is_admin` is a privilege, not account status.
7. `pending_membership` means no qualifying organization exists; it does not mean VSU eligibility is pending. There is no observed eligibility status field.

## 6. Authentication flow

### 6.1 Android to Supabase

**Team-approved sign-in direction; provider/client facts remain pending D13:** use Credential Manager to obtain a Google ID token, then call the pinned Kotlin SDK's `supabase.auth.signInWith(IDToken) { idToken = googleIdToken; provider = Google; nonce = rawNonce }`. For nonce protection, generate a cryptographically random raw nonce, send its SHA-256 hash with the Google credential request, and pass the raw nonce to Supabase. This call shape is shown in Supabase's Android Kotlin guidance; verify it against the resolved 3.9.0 artifact at implementation time. Ordinary Flask calls use the Supabase **access token**, never the Google ID token.

Before live sign-in, verify the installed SDK method, correct OAuth client IDs/audience, Android package and signing fingerprints, nonce/callback configuration, and that Google is enabled in the project. Settings are **NOT VERIFIED** and must not be changed without separate approval.

### 6.2 Flask verifies Supabase access token

Protected requests use `Authorization: Bearer <SUPABASE_ACCESS_TOKEN>`. The API pins `supabase==2.10.0`; its `auth.get_user(jwt)` performs a trusted Auth user lookup using the supplied token and returns a user response or raises an SDK/API/transport exception. The user model contains `id`, `email`, `email_confirmed_at`, and `confirmed_at`; require non-null `email_confirmed_at` for account linking/creation. Do not use `confirmed_at` alone.

Use UUID and email only from the trusted `get_user(jwt)` result. Never trust a decoded, unverified JWT payload, client UUID/email, or user metadata. A valid bearer token is required even when the web proxy credentials are valid.

### 6.3 Email handling

For account resolution, require an Auth user, non-empty trusted email, and non-null `email_confirmed_at`. Trim and lowercase the email and validate its shape before matching. The database function expects normalized lowercase input, but existing stored values are not guaranteed by inspected indexes to be normalized. Do not silently rewrite stored emails as part of login.

## 7. Account resolution and identity-conflict rules

### 7.1 `POST /api/auth/session`

Proposed new endpoint; it resolves or creates the Hayag account after Supabase sign-in. It is the **only** route in this contract allowed to link or create an account. It requires a verified Supabase bearer token and trusted confirmed email. Proposed request has no body; never accept UUID, email proof, or privilege fields from Android.

Resolution sequence:

1. Verify the access token through Supabase Auth; obtain trusted Auth UUID/email and require confirmed email.
2. Resolve by Auth UUID and inspect all other accounts matching the canonical email atomically under D01. A linked archived account is denied and cannot fall through to email linking or account creation. If the UUID matches an active account and the email has no other-account conflict, return that account without changing its stored emails. If the email conflicts with another account, reject.
3. If no UUID match, evaluate all accounts matching canonical email across `login_email` and `school_email`, including archived and already-linked rows; deduplicate matches by account UUID. Do not pick the first row.
4. Reject if any archived account matches, if more than one distinct account matches, or if the sole match is linked to another Auth UUID. Link only if exactly one matching account exists, it is active (`archived_at IS NULL`), and `auth_user_uuid IS NULL`; recheck conflicts in the atomic database operation.
5. If there is no UUID match and no email candidate or conflict, create only a non-admin account after D01/database approval. Never create membership. The existing resolver signature names this input `p_display_name`; the routine trims it and, when it is null or blank, falls back to the email local part. For this first journey, pass null unless a display-name source is separately agreed. Do not accept a client-supplied display name as identity evidence; any Auth user metadata used for a label is untrusted for authorization and must never affect account matching, admin status, or membership.
6. Preserve UUID, admin flag, and memberships. Do not update existing Hayag email fields during sign-in.
7. Repeat/concurrent requests must resolve consistently without duplicate accounts or membership changes.

### 7.2 Email candidate decision matrix

| Observed candidate condition | Required result |
|---|---|
| Exactly one account matches `login_email` | It may link only if active, unlinked, and atomic conflict checks pass. |
| Exactly one account matches `school_email` | Same eligibility check; field used to match does not grant privileges. |
| One account matches both columns | Count that UUID once; it is one candidate, subject to eligibility checks. |
| Two different account UUIDs match either/both columns | Reject with 409 `CONFLICT`; never select arbitrarily or merge. |
| One archived account matches and no other candidate | Reject; do not create replacement or reactivate. |
| Archived account and active unlinked account both match | Reject as ambiguous/conflicting; archived match must not be bypassed. |
| Email belongs to account linked to another Auth UUID | Reject with 409 `CONFLICT`; do not transfer or merge. |
| No match exists | Create non-admin/no-membership only after D01 is approved. |

The existing unique indexes prevent exact duplicates within each individual column, and the live trigger checks exact cross-column collisions on writes. They do **not** prove normalized, case-insensitive, historical, or bypass-resistant uniqueness in all existing data. The current trigger compares stored values as written; the current resolver lowercases/trims its input but compares it to stored columns exactly. The current RPC does not count candidates, can return an arbitrary row if anomalous duplicates exist, and skips email conflict checking on UUID match. Thus the current constraints/routine do not independently guarantee the matrix; do not modify them under this task.

Before any normalization constraint/index is introduced, an authorized read-only data audit must identify canonical collisions without exposing email values in reports. Any collision needs an administrator-approved disposition; never auto-merge or silently rewrite records. The actual historical casing/whitespace and collision state is **NOT VERIFIED**.

### 7.3 Changed verified email for UUID-linked account

If Auth UUID matches a non-archived account but its current confirmed email differs from stored `login_email`/`school_email`, preserve those database fields and do not fall back to email linking or create another account. If the new verified email matches another Hayag account or otherwise conflicts, reject with 409. If it does not conflict, the primary UUID remains the identity and the existing account may be resolved without changing either stored email. Any request to change Hayag email values requires a separately approved identity-update/recovery workflow; none is defined here.

### 7.4 Archived account rule

An archived account is denied on session resolution, `/api/auth/me`, and `/api/organizations`. Do not reactivate or create a replacement through email fallback. Its former memberships grant no access. A matched archived account causes denial even if a separate active candidate also matches; ambiguous matches fail closed.

### 7.5 Atomic database operation required (D01/D17)

The live `gs_sign_up_account()` cannot safely meet the candidate matrix by itself. Do not call it after a Flask-only precheck: another transaction can change/create an email match between the check and RPC, and the current UUID-first branch skips the conflict check.

**Recommended database design, requiring separate review and authorization:** use one server-only PostgreSQL resolver operation in one transaction, either as an approved replacement of `gs_sign_up_account()` or a new routine with a reviewed signature. Flask first verifies the Supabase token and confirmed email; it passes only trusted UUID, canonical email, and display name. The database operation should:

1. Canonicalize email as `lower(btrim(value))` identically for input and stored candidate comparisons. Before enabling this rule, perform an authorized collision preflight; do not expose email values in the audit report or auto-rewrite/merge conflicting rows.
2. Acquire transaction advisory locks for the Auth UUID and canonical email values in a deterministic sorted order. For any update that changes `login_email` or `school_email`, compute canonical values for **both old and new** non-null email values, deduplicate them, sort the complete lock-key set deterministically, and acquire every lock before checking or writing. Every database path that changes either email column, including the validator trigger, must use this same canonical lock scheme; otherwise concurrent administrative writes are outside the resolver's serialization guarantee. Trigger changes require separate approval.
3. Under those locks, read the UUID-linked row and all distinct accounts matching the canonical email in either email column, including archived and linked records. Do not rely on `SELECT INTO` of an unbounded set.
4. If a UUID-linked row exists: reject if archived; reject if any different account owns the canonical email; otherwise return the UUID-linked row without changing stored emails, role, memberships, or archive state.
5. If no UUID row exists: reject any archived match, multiple distinct matches, or candidate already linked to another Auth UUID. Link exactly one active unlinked candidate. If there are no matches, create one non-admin account with no membership.
6. Enforce uniqueness of Auth UUID and consistent normalized identity emails across all write paths. Candidate approaches include normalized per-column unique indexes plus a cross-column trigger that takes the same canonical advisory locks and rejects cross-account collisions. Preflight existing data first; exact constraints and any cleanup need separate database review.
7. Return only the resolver's server-side result to Flask. Keep EXECUTE restricted to the trusted backend role (observed current RPC ACL: `service_role` and `postgres`), retain a hardened `SECURITY DEFINER` configuration if used, and set a safe empty `search_path`. Never grant direct Android execution.

The UUID lock serializes same-identity attempts; the canonical email lock serializes different Auth UUIDs racing for one email. A unique Auth UUID constraint remains a final integrity guard. Repeated calls for one UUID return the same account; a second UUID attempting that email receives conflict, not a second account. These guarantees hold only if all relevant write paths share the lock/constraint rules and the transaction is atomic. The current live indexes/trigger/function do not establish this complete design.

Required before implementation: team approval of the atomic policy; a separately authorized forward migration (do not rewrite historical migrations); duplicate-data preflight and administrator disposition; function/trigger/constraint/grant security review; concurrency tests; rollback plan; and verification of live migration provenance. None is performed here.

## 8. API contract and route authorization matrix

For a direct Android call, proxy headers are absent. For a Web-proxied call, both server-only proxy credentials must be present and valid. In both cases, protected user APIs require a valid Supabase bearer token. Proxy credentials never identify a user.

| Route | User authentication / Supabase bearer | Proxy credentials | Milestone and current behavior |
|---|---|---|---|
| `GET /` | None | None | Public; existing root response remains. |
| `GET /api/health` | None | None | Public current health route; returns database health. No identity or user data. |
| `POST /api/auth/session` | Required; verify token and confirmed email | Android: none. Web: complete valid pair | Proposed new route; included after D01 and database approval. Not implemented. |
| `GET /api/auth/me` | Required; verify token and resolve linked account | Android: none. Web: complete valid pair | Proposed read-only route; included. Not implemented. |
| `GET /api/organizations` | Required; verify token and resolve linked active account | Android: none. Web: complete valid pair | Existing path/stub retained; implementation must replace static-token/proxy-only auth and query. |
| `POST /api/organizations` | Existing behavior only; do not treat as user-auth contract | Current code requires pair; static token remains current stub auth | Deferred. Preserve placeholder, tests, and proxy behavior; no implementation change authorized. |

Current Flask GET/POST organization routes use `require_web_proxy(require_bearer_token(...))`; the outer proxy check runs first. Thus absent/partial/invalid proxy credentials currently return 403, while valid proxy credentials with missing or wrong static bearer return 401. This is current behavior only and must not leak into the proposed direct-Android policy.

### 8.1 Minimal account-resolution/current-user responses

Android needs access state, not internal account identity or authorization data. Do **not** return `account.uuid`, `auth_user_uuid`, `login_email`, `school_email`, `is_admin`, `created_by`, or database metadata in these endpoints. `is_admin` is not needed for the first journey; admin UI/operations are deferred. Do not return `was_created`; Android behavior must not depend on account provenance.

`POST /api/auth/session` successful response (HTTP 200), example for an account with no qualifying membership:

```json
{
  "data": { "access": { "state": "pending_membership" } },
  "feedback": { "opCode": "OK", "message": "Account successfully resolved." }
}
```

`GET /api/auth/me` successful response (HTTP 200), example for an account with an available organization; the state may also be `pending_membership` when the shared predicate finds none:

```json
{
  "data": { "access": { "state": "available" } },
  "feedback": { "opCode": "OK", "message": "Account information retrieved." }
}
```

For a valid Supabase user with no linked Hayag account, `/api/auth/me` returns 404 `NOT_FOUND`; it must not link or create. A valid Supabase access token and trusted Auth user lookup are required to read an already-linked account by Auth UUID. A confirmed email is **not** required for that UUID-only read. By contrast, `POST /api/auth/session` requires a non-empty trusted email with non-null `email_confirmed_at` before any email matching, linking, or account creation. Android must present an explicit account-resolution action before calling POST session.

### 8.2 Response envelope

All API routes except existing `/` use `{data, feedback:{opCode,message}}`. Errors set `data:null`. Keep the existing code registry; do not introduce a parallel `{error:{...}}` shape or specialized codes without API-wide approval.

## 9. Organization access and pagination

### 9.1 One shared access predicate

Use one shared backend query/helper for `/api/auth/session`, `/api/auth/me`, and `/api/organizations`. A qualifying membership must belong to the resolved authenticated account, have `is_active = true` and `archived_at IS NULL`, and reference an organization with `archived_at IS NULL`. `available` means at least one qualifying organization exists. Otherwise return `pending_membership`. Membership in an archived organization is not available access. Archived accounts are rejected before membership lookup. Return each distinct organization UUID at most once even if qualifying duplicate membership records exist; this contract does not assert a unique account/organization membership constraint.

All three endpoints must call the same predicate/helper, not separately reimplement similar filters. This makes their semantics identical for a given database state. Since HTTP requests run at different times, membership may change after `/session` or `/me` and before `/api/organizations`; the contract cannot promise a cross-request snapshot. The organization list is the current result at its request time and must control selection. A later protected request always rechecks authorization.

This predicate is authorization logic, not an Android filter. Every future organization-specific endpoint must independently verify membership and that the organization is not archived.

### 9.2 Organization response fields

The live schema verifies `organization.uuid`, `organization.name`, and `membership.role`. For the initial selection UI, UUID identifies the selection and name labels it. Membership role is not required for that UI and is omitted to minimize data. Proposed item:

```json
{ "uuid": "ORGANIZATION_UUID", "name": "Organization Name" }
```

The approved initial organization response item is `{uuid, name}`: `uuid` identifies the organization and `name` provides its display name. Do not expose additional organization fields unless separately approved.

### 9.3 Pagination contract

Preserve the existing implementation and specification:

- Query: `GET /api/organizations?page=1&page_size=50`.
- `page`: default 1, minimum 1.
- `page_size`: default 50, minimum 1, maximum 100.
- Invalid/non-integer parameters: HTTP 400, `BAD_REQUEST`, safe validation message.
- Metadata: `{ "page": <requested page>, "pageSize": <effective page size>, "count": <items on this page> }`.
- Query uses snake_case `page_size`; JSON response preserves existing camelCase `pageSize`.
- `count` is current-page count, equal to the number of returned organizations; it is not total count.
- Do not add `total_count` or `has_more` in this iteration. They would change response schema and have not been implemented or approved.

Successful empty response:

```json
{
  "data": {
    "organizations": [],
    "pagination": { "page": 1, "pageSize": 50, "count": 0 }
  },
  "feedback": { "opCode": "OK", "message": "No active organization membership was found." }
}
```

### 9.4 Fetch every page before choosing the UI

Android must fetch pages sequentially until it receives a valid page with `count < pageSize`. Only after the traversal completes may it classify zero, one, or multiple organizations. A full page (`count == pageSize`) means request the next page. If total records are an exact multiple of page size, the client makes one final request and receives an empty page; that is the normal termination case.

For every response, verify HTTP success, envelope shape, requested `page`, expected `pageSize`, that `organizations` is an array, `count == organizations.size`, and `0 <= count <= pageSize`. Empty array with count 0 ends traversal. Inconsistent metadata, duplicate organization UUID across pages, or malformed items mean the collection is incomplete; do not infer one organization or show a partial selection as complete.

If any subsequent page fails, retain no definitive zero/one/multiple result. Show a recoverable error and explicit retry. Retry the traversal from page 1 so pages from different attempts are not combined; never loop indefinitely. On user selection/entry, the backend still checks current membership because membership can change after the list was fetched.

The existing offset-based API does not provide a cross-request snapshot. Stable ordering prevents arbitrary order changes for an unchanged set, but concurrent membership/organization changes between page calls can still shift offsets. The proposed client must treat a completed traversal as a best-effort current list, use UUIDs to detect duplicate items, and refresh before later protected operations. Strong snapshot/cursor semantics would require a separately approved API change.

### 9.5 Stable ordering

No ordering is established by the stub or current organization API documentation. Both `organization.name` and `organization.uuid` exist in the live schema. Organization results must use the approved ordering `organization.name ASC, organization.uuid ASC`; UUID provides a deterministic tie-breaker when names are equal. This is expressible by the current database query, but no supporting composite index/performance need was verified. Implementation and performance testing remain outstanding. Do not claim the stub already sorts or that offset pagination provides snapshot consistency.

## 10. Web proxy and direct Android access

The exact proxy header names are `X-Glass-Squid-Api-Proxy-Key` and `X-Glass-Squid-Web-Proxy-Key`. Current middleware requires both for every organization request and returns 403 otherwise. Proposed behavior:

| API request case | Proposed result |
|---|---|
| Direct Android: no proxy headers, valid Supabase bearer | Allow; authenticate user from bearer token. |
| No proxy headers, no/invalid bearer | 401 `UNAUTHORIZED`. |
| Web proxy: both valid proxy keys and valid Supabase bearer | Allow; bearer token establishes user. |
| Partial proxy pair | 403 `FORBIDDEN`, even if bearer is valid. |
| Malformed/invalid proxy credential(s) | 403 `FORBIDDEN`. |
| Both valid proxy keys but missing/malformed/invalid bearer | 401 `UNAUTHORIZED`. |
| Valid bearer plus invalid/partial proxy pair | 403 `FORBIDDEN`; supplied proxy credentials are treated as an invalid proxy request. |

Never accept forwarded user UUID/email, proxy key, Origin, or a static API token as user identity. If no proxy headers are present, permit direct Android only when the user token is valid. Proxy credentials establish server-to-server origin only.

The current Web catch-all handler rejects any captured path containing `/` before consulting its allow-list. Consequently, merely adding `POST /api/auth/session` and `GET /api/auth/me` to `WEB_ONLY_ROUTES` would still return 404: the path is nested (`auth/session` or `auth/me`). The Web implementation must either add explicit server routes or safely support exact allow-listed nested paths; do not broadly forward arbitrary paths. It must forward Authorization and query data, add `X-Request-ID` if adopted, inject both proxy keys server-side, and preserve response status/content type. Coordinate those changes, proxy policy, and tests with the Web/API owners. Preserve existing organization behavior until authorized. Keep both proxy secrets server-only; never expose them in browser runtime or Android.

## 11. Android lifecycle and UI states

### 11.1 Fresh sign-in and first resolution

1. Show unauthenticated screen; user taps Google sign-in.
2. Credential Manager obtains Google credential; Supabase Auth exchanges it for a Supabase session.
3. Android obtains the session access token from the Supabase SDK and calls `POST /api/auth/session` once to resolve/link/create.
4. On success, call `GET /api/organizations` for every page as in §9.4.
5. After all pages: zero → pending-membership screen; one → show one organization/entry confirmation; multiple → require explicit selection.

### 11.2 Session restore after process restart

Keep Supabase SDK session auto-load and auto-save enabled; do not create a parallel manual refresh-token store. For this journey set alwaysAutoRefresh=false because the pinned SDK background refresh retries are not bounded by an attempt count. A centralized session controller performs one refresh operation when required and reads the updated access token from the SDK. On restore, call read-only `GET /api/auth/me`, then retrieve all organization pages. `/me` never creates or links.

If `/me` returns 404, show that the authenticated Google session has no linked Hayag account and offer an explicit **Resolve account** action. Only that action calls `POST /api/auth/session`. Do not auto-call POST on every 404 or at every startup; prevent automatic retry loops. A user may explicitly retry after a recoverable failure.

### 11.3 Invalid session, network failure, and logout

- **One bounded retry budget per protected API operation:** make the initial API request and permit at most one replay of that same request, only after a successful session refresh. Do not layer retries in repositories, interceptors, UI effects, or startup loops. Coordinate refresh through one session controller/single-flight operation so simultaneous failures do not launch nested refresh-and-replay loops. Background auto-refresh is disabled for this flow; session persistence remains enabled. A later user-initiated retry is a new operation, not an automatic loop.
- On a known 401 for an access token, refresh the current session once through the SDK. If refresh succeeds, retry the failed API request once with the new access token. If that retried request is still rejected, clear protected data and sign out/require reauthentication. A definitive invalid or revoked refresh session also permits sign-out.
- If refresh or API access fails due to timeout, network loss, or temporary service failure, do not sign out or claim authorization. Keep the persisted session, block protected screens, show a recoverable error, and wait for an explicit retry. Do not repeat the refresh automatically inside that operation.
- 403 archived/denied: show safe access-denied state; never fall back to creation or retain organization access.
- Network/5xx/503 while verifying session or loading pages: preserve no claimed authorization based on cache; show recoverable retry. Do not classify temporary outage as sign-out or invalid identity.
- Logout: Supabase sign-out, clear in-memory and locally cached protected account/organization data, return to sign-in. Do not claim immediate server revocation of already-issued access JWTs.

Required UI states: unauthenticated, signing in, resolving account, loading organizations, pending membership, one organization, multiple organization selection, archived/denied, invalid session, and recoverable network/server/pagination error.

The app source manifest currently lacks explicit INTERNET permission; verify the merged manifest before network integration and add the needed permission only through separately authorized Android implementation. Android may contain the Supabase URL and publishable key, never a secret/service-role or proxy key.

## 12. Administrator, membership, and eligibility boundaries

No administrator membership-grant workflow was verified. Membership assignment, approval UI, first-admin bootstrap, organization creation, and organization-specific resources are deferred. Do not add temporary membership endpoints or service-role writes to production. Test membership journeys with mocks or an approved disposable non-production fixture only (D08).

There is no separate persisted VSU eligibility field in the inspected schema. This contract does not claim that account resolution verifies VSU eligibility. Google email domain does not grant eligibility. Organization membership is the access check for this journey; any distinct eligibility process requires separate approval and design.

## 13. Security and operational requirements

### 13.1 Supabase key classification and use

**Verified code behavior:** Flask reads one server key from `SUPABASE_KEY`. `get_supabase(require_server_key=True)` accepts a modern `sb_secret_` key or a legacy JWT whose locally decoded (not signature-verified) role claim is `service_role`; it rejects publishable keys and legacy `anon`. That JWT payload check is only a configured-key class gate, not user-token verification. The API `.env.example` describes this as a service-role key. The actual deployed key value/type was not inspected; do not read or print it. Thus code intent/type checking is verified, the live credential itself is **NOT VERIFIED**.

The Flask Supabase service client is initialized with this privileged server key. Current health check reads `organization.uuid`; future account RPC and service database operations use the same server client unless separately designed. The live account-resolution function only grants execution to `service_role` and `postgres`. Supabase secret/service-role credentials use the `service_role` Postgres role and bypass RLS when acting with that role; backend authorization and row scoping must therefore be explicit. Keep the key in server secret storage/environment only, never source, logs, Web browser config, or Android.

Android currently uses only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` from local/build configuration. Publishable keys are designed for shipped clients; access must still be protected by user authentication and RLS for direct database access. Hayag's user data APIs use Flask under this contract. Web proxy base and proxy keys remain server-only.

Development, test, and production must use separate project/configuration credentials. Tests must use disposable/mock test values and cannot point to production writes. Existing API config validation checks for URL/key/proxy variables, but app startup currently warns on missing configuration; lazy Supabase initialization can later fail, and key type validation happens when the client is built. Fail-fast/readiness behavior for missing or invalid server key must be approved (D20). No environment variable names or credentials are changed here.

Observed variable names include API `SUPABASE_URL`, `SUPABASE_KEY`, `CORS_ORIGINS`, `BEARER_TOKEN` (stub only), `GLASS_SQUID_API_PROXY_KEY`, `GLASS_SQUID_WEB_PROXY_KEY`, `IDEMPOTENCY_TTL`, and `PORT`; Web `GLASS_SQUID_API_BASE`, both proxy keys, `APP_URL`, `CONTACT_EMAIL`; Android `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. Deployment values and their environment separation are not verified.

### 13.2 Safe logging and correlation

Never log Supabase access/refresh tokens, Google ID tokens, service keys, proxy credentials, full Auth responses, request bodies containing identity data, or raw database exceptions. Production responses/logs must not contain stack traces or credential-bearing URLs. The existing Flask request logger records method, path, and remote address, and the global error handler logs an exception; this should be reviewed for data minimization before production.

Proposed observability: accept an incoming `X-Request-ID` only if it is a canonical UUID; otherwise generate a UUIDv4. Return the chosen ID in the response and log it with route, status, coarse auth outcome/error class, and duration. The Web proxy does not currently forward this header; forwarding it is part of the coordinated proxy work. Do not log emails or raw tokens. Keep production logs restricted and separate from development; allow useful sanitized debugging information and never enable secret/body dumps. Retention/monitoring details must be set before deployment.

### 13.3 Other controls

Use TLS; validate Authorization, pagination, and JSON types; fail closed on auth/database dependency failure; rate-limit authentication and account-resolution routes before production (D10 approves the policy; operational parameters remain to be defined); preserve RLS/functions/grants/triggers/actor context; never use domain as eligibility; and revalidate membership for every future organization-specific operation. Do not infer disabled/suspended status from fields absent in the schema.

## 14. Error handling and response conventions

Envelope for all API errors:

```json
{
  "data": null,
  "feedback": { "opCode": "UNAUTHORIZED", "message": "A valid Supabase session is required." }
}
```

Use safe, stable messages; no provider text, token, SQL, key, exception detail, or internal account metadata. Existing registry does not contain a dedicated 503 code; use `INTERNAL_ERROR` with HTTP 503 unless the API-wide registry is separately approved for change.

### 14.1 Token and service failure mapping

Pinned `supabase==2.10.0` exposes `AuthApiError` with an HTTP status/code and `AuthRetryableError`; `get_user(jwt)` sends the token to the Auth user endpoint. The SDK can raise errors; it does not make every exception equivalent to a bad token. Classify by known status/error class, not by catching all exceptions as 401.

| Condition | HTTP | Code | Safe message/behavior |
|---|---:|---|---|
| Missing bearer | 401 | `UNAUTHORIZED` | “A Supabase access token is required.” |
| Malformed scheme/empty bearer | 401 | `UNAUTHORIZED` | Same safe message; do not call Auth. |
| Auth confirms invalid/expired token (known 401/invalid-token error) | 401 | `UNAUTHORIZED` | “The Supabase session is invalid or expired.” |
| Revoked/invalidated token | 401 only when Auth lookup reliably rejects it | `UNAUTHORIZED` | Do not promise immediate access-token revocation if Auth still accepts an unexpired JWT. |
| Supabase Auth timeout, connection failure, temporary outage, upstream retryable 5xx/429 | 503 | `INTERNAL_ERROR` | “Authentication service is temporarily unavailable.” Optional safe `Retry-After` only if supported/approved. |
| Database connection/timeout/temporary service failure | 503 | `INTERNAL_ERROR` | “Hayag data service is temporarily unavailable.” |
| Unverified/missing trusted email for resolution | 403 | `FORBIDDEN` | “A verified email address is required to resolve a Hayag account.” |
| Archived account or forbidden organization access | 403 | `FORBIDDEN` | Safe denial; no fallback creation. |
| Missing linked account on `/me` | 404 | `NOT_FOUND` | “No Hayag account is linked to this authenticated user.” |
| Identity conflict/ambiguity | 409 | `CONFLICT` | “This identity cannot be safely linked. Contact an administrator.” |
| Invalid pagination/body input | 400 | `BAD_REQUEST` | Safe validation message. |
| Unexpected application error or unclassified SDK exception | 500 | `INTERNAL_ERROR` | “An internal error occurred.” Log class and request ID only. |

Only a known Auth rejection for the supplied token maps to 401. Do not map configuration errors, malformed server responses, unknown 4xx, database exceptions, or arbitrary Python exceptions to “invalid token.” For unknown/unclassified SDK failures, return safe 500; known connectivity/timeouts and retryable upstream failures return 503. Exact dependency exception classification and HTTPX timeout settings need implementation tests; current code has no token-verification adapter.

## 15. Acceptance criteria

### Authentication and accounts

- Personal Gmail and VSU Google sign-in work after provider/client configuration is verified.
- Flask verifies Supabase access token through trusted Auth lookup.
- Missing, malformed, invalid, expired, and reliably revoked tokens return 401; infrastructure failures return 503 rather than false invalid-token responses.
- Account link/create requires trusted `email_confirmed_at`.
- UUID-first handling preserves stored emails and rejects conflicting identity under atomic approved policy.
- Email candidate matrix is enforced, including same-account deduplication, ambiguous matches, archived matches, and other-UUID links.
- No account auto-merge; new account non-admin with no membership; archive never falls through to replacement creation.
- Account resolution is idempotent and safe under concurrency after D01/database authorization.
- Auth/account endpoints return no internal UUID, email, admin flag, or database metadata to Android unless separately approved.

### Organization and paging

- One shared access predicate drives session, `/me`, and organization retrieval.
- Only qualifying membership and non-archived organization provide `available`.
- `/api/organizations` preserves current route, pagination names, limits, and current-page `count`.
- Backend returns deterministically ordered `(name, uuid)` results after D18 approval.
- Android retrieves all pages before selecting zero/one/multiple; exact multiples cause a final empty request; malformed/failed page never becomes a partial authorization state.
- Future resource operations independently re-check membership.

### Proxy, Android, and operations

- Direct Android works with a valid user bearer and no proxy headers.
- Web requests use both server proxy credentials and a valid user bearer; proxy headers never determine identity.
- Partial/malformed/invalid proxy headers are rejected; invalid/missing user bearer is rejected even with good proxy keys.
- `/me` 404 requires explicit user action before POST session; automatic retry loops are prevented.
- Logout clears Supabase session and protected local data; network errors do not grant cached access.
- No service key or proxy secret ships in Android/web client bundles.
- Correlation IDs and sanitized logs support debugging without recording credentials/identity payloads.

## 16. Test plan

Use mocks and isolated non-production configuration. Do not create production records or alter production settings.

**Flask:** missing/malformed/invalid/expired token; known Auth 401; Auth timeout, connection, 429/5xx; malformed/unexpected SDK response; database outage; missing/unconfirmed email; UUID match; changed email/no conflict; changed email/conflict; login-only/school-only/same-account dual-field match; two different matching accounts; archived-only and archived-plus-active matches; email linked to other Auth UUID; no match; display-name fallback; atomic concurrent attempts; preserved role/membership; shared access predicate; archived account across all protected routes; pagination invalid inputs; empty, short, full, exact-multiple pages; stable name/UUID ordering; response schemas/minimization; request ID; safe errors/logs.

**Android:** fresh sign-in; restored session; `/me` 404 and explicit resolution; no automatic loop; invalid token; recoverable backend/network failure; all-page loading; 0/1/multiple organizations; page size/default/error mismatch; exact multiple; duplicate UUID or malformed metadata; failure on later page; retry restarts traversal; logout/cache clearing.

**Web:** allow-list for approved auth routes; Authorization/query forwarding; server-only proxy pair; no proxy headers for Android; partial/malformed/invalid proxy keys; valid proxy keys without bearer; valid bearer with invalid proxy keys; no user identity from forwarded headers.

Existing tests only cover static auth/proxy requirements, organization pagination parsing/stub results, and existing Android UI smoke coverage. No tests were run for this documentation task; all listed tests are future acceptance coverage.

## 17. Implementation sequence

1. Record the v1.5 team-approved directions; verify D13/D20 facts and identify the isolated non-production test environment; preserve all repository working-tree changes.
2. Verify provider/client configuration, Android merged Internet permission, exact pinned SDK calls/nonce, deployment key source/classification without exposing values, and non-production environment.
3. Implement an isolated Flask Supabase token-verification component and failure mapping with focused tests. This is the recommended first implementation slice, subject to explicit authorization; do not change database, account resolution, organization route, or proxy in that slice.
4. Implement atomic account resolution only after the D01/D17 collision data review, concurrency and locking review, separate database-change authorization, migration safety review, and rollback plan. Never use a Flask precheck followed by the existing RPC.
5. Implement `/api/auth/me` and authenticated `/api/organizations`, shared access predicate, stable ordering, and agreed minimal schemas. Coordinate Web proxy allow-list/middleware and tests.
6. Implement Android sign-in, session restoration, explicit resolution retry, API repositories/state, complete pagination, pending/selection UI, and logout/cache clearing.
7. Run backend, Android, Web, and non-production integration tests; record real results.
8. Complete LT8 quality control and release preparation only after blockers and security decisions are resolved.

## 18. Decision register D01–D21

The team instruction for this revision approves the directions listed below; this records approval of design direction only. It does not authorize application or database implementation. Every row has exactly one current classification: **APPROVED BY TEAM**, **RESOLVED BY EVIDENCE**, **BLOCKED BY TEAM DECISION**, **BLOCKED BY SEPARATE AUTHORIZATION**, **RECOMMENDATION READY FOR APPROVAL**, or **NOT VERIFIED**. D13 and D20 remain factually unverified. D01 and D17 are approved design directions but remain separately gated from database implementation.

| ID | Current issue | Evidence | Can be resolved technically? | Recommended resolution | Approval required? / status | Implementation blocker / phase | Classification |
|---|---|---|---|---|---|---|---|
| D01 | Current RPC skips email conflict on UUID match and cannot guarantee unique resolution atomically. | Live gs_sign_up_account; migration v1.0.2; section 7.5 design. | Design direction approved; live routine does not meet it. | One server-only atomic database operation; lock Auth UUID and canonical email; for email changes lock old and new canonical values in deterministic order; inspect every matching row; reject archived/ambiguous/conflicting candidates; create only when no match exists. Never use a Flask precheck followed by the current RPC. | Team approved the design direction. Separate data/security review and database-change authorization remain required. | Blocks account resolution and POST session until data preflight, database design, migration/rollback review, and tests are separately authorized and complete. | **APPROVED BY TEAM** |
| D02 | Whether POST session needs a JSON body. | Authenticated identity comes from verified bearer; no client identity fields are needed. | Yes. | No request body; reject or ignore client-supplied identity/privilege fields. | Evidence-based direction retained. | None beyond implementation authorization. | **RESOLVED BY EVIDENCE** |
| D03 | /me behavior for a valid Supabase identity without a Hayag account. | /me is read-only; existing envelope supports 404 NOT_FOUND; POST session is the separate resolver. | Yes. | Return 404; require explicit user action before POST session. A confirmed email is required for linking/creation, not for UUID-only retrieval of an already-linked account. | Evidence-based direction retained. | /me implementation requires implementation authorization. | **RESOLVED BY EVIDENCE** |
| D04 | Minimum organization item fields. | Live schema has organization.uuid and organization.name; initial journey only needs selection. | Yes, for initial selection. | Return {uuid,name}; omit role and description. | Evidence-based direction retained. | No unresolved field decision for this journey. | **RESOLVED BY EVIDENCE** |
| D05 | Meaning of pagination count. | pagination.py and tests establish current-page item count. | Yes. | Keep count equal to items on the current page; retain page_size query and pageSize response. | Evidence-based direction retained. | No unresolved meaning decision. | **RESOLVED BY EVIDENCE** |
| D06 | Direct Android access must coexist with the Web proxy. | Existing API middleware requires proxy credentials; Web has a server-side proxy and nested auth paths need explicit allow-list support. | Yes. | Android calls Flask directly with a valid Supabase bearer and no proxy headers. Web calls Flask through the existing server-side proxy, with both server-only proxy credentials plus the user bearer. Proxy credentials never identify the user. | Team-approved architecture direction. | API middleware and Web proxy changes require separate implementation authorization and coordinated tests. | **APPROVED BY TEAM** |
| D07 | Google sign-in implementation. | Android dependencies include Credential Manager and Google ID; pinned Supabase Kotlin SDK supports native ID-token sign-in. | Yes, technically. | Use Google Credential Manager to obtain the Google ID token, then exchange it with Supabase Kotlin Auth signInWith(IDToken); use the nonce procedure in section 6.1. | Team-approved architecture direction; provider/client facts remain D13. | Android implementation awaits explicit authorization and D13 verification. | **APPROVED BY TEAM** |
| D08 | Non-production test identities and data. | Production fixtures are prohibited; no specific non-production environment was verified. | Direction: yes. Environment availability: not verified. | Use separate non-production test accounts and data in an isolated non-production environment. Never prepare test memberships or accounts in production. | Team-approved direction; identify and verify the environment before integration fixtures. | Blocks live end-to-end fixture testing until a non-production environment is confirmed and its use authorized. | **APPROVED BY TEAM** |
| D09 | Boundary of the initial Android journey. | No approved organization-specific data endpoint is in scope. | Yes. | Limit initial implementation to authentication, account resolution, and organization retrieval. The client may present the returned list for selection, but organization-specific data features are out of scope. | Team-approved scope direction. | Organization-specific screens/API work is deferred. | **APPROVED BY TEAM** |
| D10 | Rate limiting for authentication and account resolution. | Current API does not establish numerical limits or a complete rate-limit policy. | Policy direction: yes. Numerical/operational values: not established. | Apply rate limiting to authentication and account-resolution endpoints. Do not invent numerical limits. Before production, define limit values, window, keying/storage, and an accurate response mapping; preserve the existing response envelope. | Team-approved policy direction; operational parameters remain to be set before production. | Production readiness is blocked until parameters and a suitable existing or separately approved operation code are selected. | **APPROVED BY TEAM** |
| D11 | Verified email changes for a UUID-linked account. | Auth UUID is primary identity; existing resolver does not update Hayag email fields on UUID match. | Yes. | Preserve existing account identity and stored emails. If the new verified email belongs to another account, fail with conflict; never automatically link or merge another account. | Team-approved direction. | Identity/email-change behavior requires tests; any email update/recovery workflow is out of scope. | **APPROVED BY TEAM** |
| D12 | Shared access predicate across session, /me, and organization listing. | Live membership/org fields support the predicate; current routes are stubs. | Predicate: yes. Cross-request snapshot: no. | Reuse one predicate: account not archived; membership belongs to that account, active, and not archived; organization not archived; return distinct organization UUIDs. Separate requests may observe changed membership; the latest organization response controls selection. | Evidence-based direction retained. | Implementation and tests remain outstanding. | **RESOLVED BY EVIDENCE** |
| D13 | Actual Google provider/client configuration. | Supabase Auth provider settings were not inspected. | No, with current evidence. | Verify in the correct Supabase project that Google is enabled; verify configured OAuth client ID/audience against Android/server client configuration; verify Android application ID and signing certificate fingerprints are registered; verify redirect/callback settings required by the selected flow. Do not expose client secrets. | Pending factual verification by the authorized Supabase/Android owner; no setting changes authorized here. | Blocks live Google sign-in. | **NOT VERIFIED** |
| D14 | Temporary Supabase Auth/database outage response. | Pinned Python SDK uses Auth lookup; response envelope supports existing INTERNAL_ERROR; current adapter is absent. | Yes. | Map temporary Supabase Auth and database outages/timeouts to HTTP 503 with INTERNAL_ERROR and a safe message. Invalid credentials remain distinct from service outages. | Team-approved response direction. | Exact exception handling and configured timeouts require implementation tests. | **APPROVED BY TEAM** |
| D15 | Whether VSU eligibility is represented in this milestone. | No separate eligibility field was found; membership is a separate access condition. | Yes, for current scope. | Do not claim eligibility is pending or approved; keep a distinct eligibility workflow deferred. Email domain is not eligibility proof. | Evidence-based direction retained. | Any later eligibility feature requires separate design and approval. | **RESOLVED BY EVIDENCE** |
| D16 | Offset pagination and changes while pages are fetched. | Current pagination has page/page_size and current-page count; no cursor or snapshot token exists. | Best-effort traversal: yes. Consistent snapshot across changing rows: no. | Retain offset pagination for the initial version. Fetch sequentially until a short page, making a final empty request for exact multiples. Treat traversal as best-effort if memberships or organizations change between requests; discard partial results on page failure and retry from page one only after explicit retry. | Team-approved direction; stronger snapshot/cursor semantics are not approved. | Paging implementation/tests must cover changing data, duplicate UUIDs, and later-page failures. | **APPROVED BY TEAM** |
| D17 | Duplicate, ambiguous, archived, or differently linked email candidates. | Per-column uniqueness and exact-value trigger do not guarantee canonical historical uniqueness; current resolver can select an arbitrary candidate. | Fail-closed rule: yes. Database guarantee: requires separate work. | Reject ambiguous or conflicting matches; never choose arbitrarily, merge, or fall through archived matches to account creation. Require a separate database/data review and atomic implementation design before coding. | Team-approved fail-closed direction; separate database review and change authorization remain required. | Blocks account resolution until collision audit, concurrency/locking review, migration safety, and rollback procedures are approved and completed. | **APPROVED BY TEAM** |
| D18 | Deterministic organization ordering. | organization.name and organization.uuid exist; existing stub does not sort. | Yes. | Order by name ASC, uuid ASC before offset pagination. Profile performance before proposing any index. | Team-approved direction. | Add ordering and pagination tests during authorized implementation. | **APPROVED BY TEAM** |
| D19 | Account response data exposed to Android. | Initial journey needs access state; profile/admin data is not in scope. | Yes. | Return only minimum account data required by Android: data.access.state for session/me; do not return account UUID, emails, admin flag, creation flag, or internal metadata. | Team-approved direction. | Response schema and Android parser need implementation tests. | **APPROVED BY TEAM** |
| D20 | Deployed backend key classification and runtime configuration. | Source accepts secret/service-role key classes and rejects publishable/anon, but deployed values and secret store were not inspected. | Source behavior: yes. Deployment facts: no. | Verify without revealing values: deployed SUPABASE_URL targets the intended project/environment; deployed SUPABASE_KEY is a secret/service-role class, not publishable/anon; key is in server-only secret storage and absent from Android/Web client bundles; proxy keys are server-only; environment separation and missing/invalid-key startup/readiness behavior are documented. | Pending factual verification by API/operations owner; no credentials or settings inspected or changed here. | Blocks deployment/production readiness. | **NOT VERIFIED** |
| D21 | Consistent classification of authentication, network, database, and unexpected SDK errors. | Pinned Python Auth errors carry status/class information; network and timeout exceptions are distinct possibilities; no local verifier adapter or runtime tests exist. | Recommended mapping: yes; exact pinned runtime behavior needs tests. | Known invalid/expired-token rejection → 401; temporary Auth/network/database failure → 503 INTERNAL_ERROR; unexpected or unclassified SDK/application error → 500 INTERNAL_ERROR; never blanket-map every SDK exception to 401. Keep safe envelope/messages and classify using known exception/status types. | Team-approved classification direction; pinned runtime tests remain required. | Blocks production error handling until adapter behavior, timeouts, and tests are verified. | **APPROVED BY TEAM** |

## 19. Explicit non-authorization and change control

This v1.5 contract records team-approved design directions but does not authorize API, Android, or Web implementation; database SQL, migrations, functions, triggers, grants, ownership, indexes, constraints, or RLS changes; Auth-provider changes; membership/account edits; deployment; commits; or pushes. D01/D17 implementation is separately gated on review and authorization of data collisions, concurrency, locking, migration safety, and rollback. Never implement account resolution as a Flask precheck followed by the existing RPC.

Preserve all existing modified and untracked files. Do not overwrite teammate work, modify historical migrations, or treat empty migration history as evidence of installation status.

## 20. References and evidence limitations

Checked-in references: `glass-squid-api/app.py`; `api/services/auth.py`, `proxy_auth.py`, `supabase.py`, `organizations.py`; `api/utils/config.py`, `pagination.py`, `envelope.py`, `opcodes.py`; `tests/test_auth.py`, `test_organizations.py`, `test_supabase.py`; `requirements.txt`, `.env.example`; `glass-squid-specs/Design/api/organization-api.md`, `Design/db-schema/v1.0.0.sql`, and `Development/migration/v1.0.0.sql`, `v1.0.1.sql`, `v1.0.2.sql`; `glass-squid-web/server/api/[...path].ts`, `nuxt.config.ts`; `glass-squid-android/gradle/libs.versions.toml`, `app/src/main/AndroidManifest.xml`, `SupabaseClient.kt`, and Gradle configuration.

Pinned Python Auth source reviewed: [`get_user(jwt)` implementation and model](https://raw.githubusercontent.com/supabase/auth-py/v2.10.0/supabase_auth/_sync/gotrue_client.py), [Auth exception classes](https://raw.githubusercontent.com/supabase/auth-py/v2.10.0/supabase_auth/errors.py), and [User response model](https://raw.githubusercontent.com/supabase/auth-py/v2.10.0/supabase_auth/types.py). The installed runtime exception behavior still needs focused tests with the pinned dependency.

Pinned Supabase Kotlin 3.9.0 AuthImpl source documents that failed background session refreshes retry after retryDelay for network and selected server errors: [AuthImpl.kt](https://raw.githubusercontent.com/supabase/supabase-kt/3.9.0/Auth/src/commonMain/kotlin/io/github/jan/supabase/auth/AuthImpl.kt). This is why this contract disables that background retry loop for the bounded journey.

Android authentication references: [Supabase native Google sign-in guide](https://supabase.com/docs/guides/auth/social-sign-in/auth-google?platform=android) and [Kotlin `signInWith(IDToken)` reference](https://supabase.com/docs/reference/kotlin/auth-signinwithidtoken). The [pinned Supabase Kotlin 3.9.0 Auth configuration source](https://raw.githubusercontent.com/supabase/supabase-kt/3.9.0/Auth/src/commonMain/kotlin/io/github/jan/supabase/auth/AuthConfig.kt) sets auto-load, auto-save, and automatic refresh defaults. These references support the proposed flow; the app runtime/provider configuration remains subject to verification.

Supabase key/RLS references: [API keys](https://supabase.com/docs/guides/getting-started/api-keys) and [Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security). Android Auth/session guidance remains subject to the exact installed Kotlin SDK version and project-provider configuration.

Not verified: whether Google is enabled in the target Supabase project; configured OAuth client IDs/audience and Android package/signing fingerprint alignment; redirect/callback settings required by the selected flow; deployed SUPABASE_URL target; deployed SUPABASE_KEY classification and server-only secret storage; Web proxy secret storage and environment separation; missing/invalid-key startup/readiness behavior; merged Android manifest; migration application provenance; historical normalized-email collisions; availability of a supporting (name, uuid) index; numerical rate-limit policy; and actual network timeout settings. No provider setting, deployed key type, or runtime secret configuration was inspected or changed.

**End of v1.5 - Team-Approved Direction; Verification and Implementation Gates Remain**






