# Authentication Open Decisions

This document records the sign-in decisions that the current schema and
business-logic documents require but do not fully specify. It does not choose
an implementation.

## 1. Sign-in provider and flow

**What the current files say**

- `Analysis/business-logic-v1.1.md` requires Google Sign-In integration and permits
  a personal Gmail address or school email through Google and Supabase Auth.
- It excludes email-and-password login from this version and includes logout
  in the MVP.
- `Design/db-schema/v1.0.0.sql` refers to a verified Google/Supabase session.

**What is unknown**

- The exact Google/Supabase Auth flow, including the OAuth flow type, callback
  and redirect URLs, client(s) responsible for starting and completing the
  flow, and how the application handles flow errors or cancelled sign-in.
- The Supabase and Google configuration required for the chosen flow.
- Google is the only enabled sign-in provider. Other providers, including
  email-and-password login, must be disabled at the Supabase project level.

## 2. Mapping a verified Supabase user to an account row

**What the current files say**

- The v1.0 schema baseline defines a unique, nullable Supabase `auth.users` UUID
  and a unique normalized school email. Its successor migration adds a unique,
  normalized `login_email`, makes `school_email` optional, and prevents either email
  from identifying a different account in the other column.
- Anyone may sign up at first verified Google sign-in. This creates a non-admin
  account with no membership, unless an active unlinked account matches its login or
  school email. An admin approves access by adding a membership.
- `Development/migration/bootstrap-first-admin.sql` instead expects the first
  admin's Supabase Auth user to already exist and inserts an account row with
  that UUID and verified school email.
- `Design/api/organization-api.md` says Flask derives the matching active
  `account.uuid` after verifying the Supabase session.

**What is unknown**

- The authoritative operation is a service-role-only database function called only
  after API token verification. It first looks up `auth_user_uuid`; only when no
  such account exists does it use the verified lowercase email. It locks concurrent
  first sign-ins, links only an active account with no auth user, or creates an
  account with `login_email`.
- A verified Google email proves control of that mailbox only; it does not establish
  eligibility. Eligibility comes only from an admin adding a membership. The API
  refuses a token whose email is not marked verified, never relinks an account that
  already has a different `auth_user_uuid`, and never revives an archived account.
  An admin fixes a duplicate account by archiving the extra row.
- Each account has one sign-in identity. A future admin-only reset-link procedure
  will clear `auth_user_uuid`, write the action to the audit log, and let the person
  sign in with their other address. It is not part of this migration or current API.
- Future admin work: list accounts that have no membership yet.
- Sign-up requires rate limiting in the API. The exact limit, key, storage, response,
  and operational monitoring remain to be chosen.
- `allowed_school_email_domains` remains stored for future school-policy use, but it
  no longer gates sign-in. Its administration and any future use remain to be chosen.

## 3. API verification of the access token on every request

**What the current files say**

- `Design/api/organization-api.md` says Flask verifies the Supabase session,
  derives the matching active `account.uuid`, and performs authorization.
- `Analysis/business-logic-v1.1.md` requires the server to check active
  organization membership on every request and enforce roles on the server.
- The schema says actors must be derived from a verified Google/Supabase
  session, never request input; the service key and raw tables must not be
  exposed to clients.

**Decisions**

- On every request, the API verifies the token signature, expiry, issuer, and
  audience, and requires the email-verification claim.
- For every protected request, the API re-reads the account, membership, and role
  from the database; it never relies on state saved at sign-in. "My organizations"
  returns only active memberships whose organizations are not archived.

**What is unknown**

- The chosen verification implementation (for example, local JWT validation versus
  a Supabase Auth validation call), including JWKS rotation, revocation handling,
  and failure handling.
- The exact claims used for the Supabase user, verified email, issuer, and audience.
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
