# Organization API

This reference describes the currently implemented organization endpoints.
Every response uses `{ "data": ..., "feedback": { "opCode": "...", "message": "..." } }`.

## Authentication and authorization

The browser calls the Nuxt server proxy, not Flask directly. The proxy forwards
the verified Supabase access token in `Authorization: Bearer <access-token>`.
Flask verifies that session, derives the matching active `account.uuid`, and
performs authorization. Clients never supply an actor UUID.

All writes require an `Idempotency-Key` header. A key is scoped to the verified
actor, HTTP method, and route. Duplicate requests return the original result
with `feedback.opCode` set to `IDEMPOTENT_REPLAY`.

## List organizations

`GET /api/organizations?page=1&page_size=50`

Returns the caller's active organizations. `page` starts at 1; `page_size` is
1 through 100 and defaults to 50. The result includes
`data.pagination` with `page`, `pageSize`, and `count`.

## Create organizations

`POST /api/organizations`

Body may be one organization object or an array of up to 25 objects. A batch is
atomic when routed through the transactional RPC. The caller must be an active
system admin. The API never uses `DELETE`; removal archives a record by setting
`archived_at`.

## Transactional sync RPC (server internal)

`POST /rest/v1/rpc/gs_apply_sync_push`

This is not browser-facing. Flask calls it with the service-role key only:

```json
{
  "p_actor_uuid": "derived-from-verified-session",
  "p_operations": [
    { "type": "organization.create", "data": { "name": "Science Club" } }
  ]
}
```

The RPC accepts 1–25 commands atomically and supports
`organization.create` and `organization.archive`. It sets
`glass_squid.actor_uuid` transaction-locally before changing data. Only
`service_role` has execute permission; `anon` and `authenticated` are revoked.
