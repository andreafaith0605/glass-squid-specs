-- Glass Squid forward migration v1.0.1
-- REVIEW ONLY: do not run until approved by the project owner.
--
-- PostgREST requests cannot share transaction-local settings.  This RPC makes
-- actor attribution and the bounded command batch one transaction.  Flask must
-- pass p_actor_uuid only after deriving it from a verified Supabase session;
-- it is never accepted from a browser request body.

BEGIN;
SELECT pg_advisory_xact_lock(731940, 10001);

CREATE OR REPLACE FUNCTION public.gs_apply_sync_push(
  p_actor_uuid uuid,
  p_operations jsonb
) RETURNS jsonb
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_operation jsonb;
  v_index integer := 0;
  v_uuid uuid;
  v_results jsonb := '[]'::jsonb;
  v_name text;
  v_description text;
  v_archived_at timestamptz;
BEGIN
  IF current_user <> 'service_role' THEN
    RAISE EXCEPTION 'gs_apply_sync_push is restricted to service_role';
  END IF;
  IF p_actor_uuid IS NULL THEN
    RAISE EXCEPTION 'Verified actor is required';
  END IF;
  IF jsonb_typeof(p_operations) <> 'array'
     OR jsonb_array_length(p_operations) = 0
     OR jsonb_array_length(p_operations) > 25 THEN
    RAISE EXCEPTION 'operations must contain between 1 and 25 commands';
  END IF;

  -- true makes the value transaction-local.  guard_write additionally checks
  -- that this account is active and authorizes each individual mutation.
  PERFORM set_config('glass_squid.actor_uuid', p_actor_uuid::text, true);

  FOR v_operation IN SELECT value FROM jsonb_array_elements(p_operations)
  LOOP
    v_index := v_index + 1;
    IF jsonb_typeof(v_operation) <> 'object' THEN
      RAISE EXCEPTION 'Operation % must be an object', v_index;
    END IF;

    CASE v_operation->>'type'
      WHEN 'organization.create' THEN
        v_name := nullif(btrim(v_operation #>> '{data,name}'), '');
        v_description := nullif(btrim(v_operation #>> '{data,description}'), '');
        IF v_name IS NULL THEN
          RAISE EXCEPTION 'Operation % requires data.name', v_index;
        END IF;
        INSERT INTO public.organization (name, description)
        VALUES (v_name, v_description)
        RETURNING uuid INTO v_uuid;

      WHEN 'organization.archive' THEN
        BEGIN
          v_uuid := (v_operation->>'uuid')::uuid;
        EXCEPTION WHEN invalid_text_representation THEN
          RAISE EXCEPTION 'Operation % requires a UUID', v_index;
        END;
        UPDATE public.organization
        SET archived_at = coalesce(archived_at, clock_timestamp())
        WHERE uuid = v_uuid
        RETURNING archived_at INTO v_archived_at;
        IF NOT FOUND THEN
          RAISE EXCEPTION 'Organization % was not found', v_uuid;
        END IF;

      ELSE
        RAISE EXCEPTION 'Operation % has unsupported type', v_index;
    END CASE;

    v_results := v_results || jsonb_build_array(jsonb_build_object(
      'index', v_index,
      'type', v_operation->>'type',
      'uuid', v_uuid
    ));
  END LOOP;

  RETURN v_results;
END;
$$;

REVOKE ALL ON FUNCTION public.gs_apply_sync_push(uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.gs_apply_sync_push(uuid, jsonb) TO service_role;

COMMIT;
