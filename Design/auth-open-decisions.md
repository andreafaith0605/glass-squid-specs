# Authentication Open Decisions

This document records the sign-in decisions that the current schema and
business-logic documents require but do not fully specify. It does not choose
an implementation.

## 1. Sign-in provider and flow

**What the current files say**

- `Analysis/business-logic-v1.1.md` requires Google Sign-In integration and
  says users sign in with a school email through Google and Supabase Auth.
- It excludes email-and-password login from this version and includes logout
  in the MVP.
- `Design/db-schema/v1.0.0.sql` refers to a verified Google/Supabase session.

**What is unknown**

- The exact Google/Supabase Auth flow, including the OAuth flow type, callback
  and redirect URLs, client(s) responsible for starting and completing the
  flow, and how the application handles flow errors or cancelled sign-in.
- The Supabase and Google configuration required for the chosen flow.
- Whether any provider other than Google is intentionally disabled at the
  Supabase project level, beyond the business requirement that password login
  is out of scope.

## 2. Mapping a verified Supabase user to an account row

**What the current files say**

- `Design/db-schema/v1.0.0.sql` defines `account.auth_user_uuid` as a unique,
  nullable Supabase `auth.users` UUID and `account.school_email` as a unique,
  normalized email. It explicitly says accounts exist before first login and
  that the auth UUID is nullable until then.
- `Analysis/business-logic-v1.1.md` says an admin adds a student by school
  email before the student's first login, then the app links the Google account
  to that email when the student signs in.
- `Development/migration/bootstrap-first-admin.sql` instead expects the first
  admin's Supabase Auth user to already exist and inserts an account row with
  that UUID and verified school email.
- `Design/api/organization-api.md` says Flask derives the matching active
  `account.uuid` after verifying the Supabase session.

**What is unknown**

- The authoritative linking operation: its endpoint or transaction, the
  component allowed to perform it, and how it atomically matches a verified
  Supabase user to the pre-created row by `school_email` and writes
  `auth_user_uuid`.
- The precise first-account bootstrap sequence. The one-time SQL aid describes
  an already-created Auth user, while the normal student flow describes an
  already-created account row; the files do not specify the complete ordering
  for all account types.
- The behavior for no matching account, an archived account, an already-linked
  row, an email mismatch, duplicate/concurrent linking, or a Supabase user
  whose email changes.
- How the allowed-school-domain setting is evaluated against the verified
  email. The schema seeds an empty list and says to fail closed until configured,
  but does not specify the runtime check or who manages that setting.

## 3. API verification of the access token on every request

**What the current files say**

- `Design/api/organization-api.md` says Flask verifies the Supabase session,
  derives the matching active `account.uuid`, and performs authorization.
- `Analysis/business-logic-v1.1.md` requires the server to check active
  organization membership on every request and enforce roles on the server.
- The schema says actors must be derived from a verified Google/Supabase
  session, never request input; the service key and raw tables must not be
  exposed to clients.

**What is unknown**

- The verification method on every request (for example, local JWT validation
  versus a Supabase Auth validation call), including issuer, audience, signing
  key/JWKS handling, expiry and revocation checks, and failure handling.
- The exact claim(s) used to identify the Supabase user and verified email, and
  the order of token verification, account lookup, archived-account check,
  membership check, and role check.
- Whether authentication is applied centrally to every API route and how
  unauthenticated, expired, malformed, or unauthorized requests are represented
  in API responses.

## 4. Web-proxy forwarding of the token

**What the current files say**

- `Design/api/organization-api.md` says the browser calls the Nuxt server
  proxy rather than Flask directly, and the proxy forwards the verified
  Supabase access token as `Authorization: Bearer <access-token>`.

**What is unknown**

- Where the web client stores the access token and how the Nuxt server proxy
  obtains it for each request.
- What "verified" means at the proxy boundary, whether the proxy validates the
  token itself or only forwards it, and which component is authoritative for
  verification.
- The proxy route scope, forwarding rules, treatment of absent/expired tokens,
  prevention of client-supplied identity headers, and protection against token
  logging or leakage.

## 5. Session expiry and sign-out

**What the current files say**

- `Analysis/business-logic-v1.1.md` includes logout in the MVP and says only
  signed-in users can proceed beyond the login page.
- The API reference depends on a Supabase access token, and the schema refers
  to a verified session.

**What is unknown**

- Access-token and refresh-token/session lifetimes, refresh behavior, idle or
  absolute timeout policy, and the user experience when a session expires.
- What sign-out does in Supabase Auth, in browser/proxy token storage, and for
  in-flight requests; whether it is local-only or revokes the server-side
  session.
- How logout, expiry, and revoked sessions are communicated to the API and
  redirected by the web application.

## 6. Static `BEARER_TOKEN` stub after real sign-in

**What the current files say**

- No file under `glass-squid-specs` mentions `BEARER_TOKEN`.
- The API reference requires a per-request verified Supabase access token in
  the `Authorization` header, rather than a static token.

**What is unknown**

- Where the static stub is defined and which development, web-proxy, API, test,
  or deployment paths currently depend on it.
- The approved retirement plan: when it is removed or disabled, how affected
  tests/local development authenticate, and how the project prevents the stub
  from being accepted in production once real sign-in exists.
