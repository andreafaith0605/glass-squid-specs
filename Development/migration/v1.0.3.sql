-- Hayag account resolution, forward migration for isolated development review.
-- Requires v1.0.2. Hosted deployment requires a separate data and locking review.
-- The checked-in v1.0.2 function is the rollback reference; retain its owner and ACL.

BEGIN;
SELECT pg_advisory_xact_lock(731940, 10003);
LOCK TABLE public.account IN SHARE ROW EXCLUSIVE MODE;

-- Refuse to install against unresolved collisions. Report no email or account data.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM (
      SELECT uuid, lower(btrim(login_email)) AS email FROM public.account
      UNION ALL
      SELECT uuid, lower(btrim(school_email)) AS email FROM public.account
    ) AS identity_emails
    WHERE email IS NOT NULL
    GROUP BY email
    HAVING count(DISTINCT uuid) > 1
  ) THEN
    RAISE EXCEPTION 'Review canonical email collisions before enabling account resolution';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.gs_sign_up_account(
  p_auth_user_uuid uuid,
  p_verified_email text,
  p_display_name text
) RETURNS TABLE (account_uuid uuid, is_admin boolean, was_created boolean)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_account public.account;
  v_candidate_uuids uuid[];
BEGIN
  IF p_auth_user_uuid IS NULL
     OR p_verified_email IS NULL
     OR p_verified_email <> lower(btrim(p_verified_email))
     OR p_verified_email !~ '^[^@[:space:]]+@[^@[:space:]]+$' THEN
    RAISE EXCEPTION 'A verified lowercase email and auth user UUID are required'
      USING ERRCODE = '22023';
  END IF;

  IF current_setting('transaction_isolation') <> 'read committed' THEN
    RAISE EXCEPTION 'Account resolution requires Read Committed isolation';
  END IF;

  -- Call as a standalone RPC. The development implementation serializes account
  -- writes, including administrative writes that do not use canonical email locks.
  -- Read Committed lets the queries below see writes committed while acquiring it.
  LOCK TABLE public.account IN SHARE ROW EXCLUSIVE MODE;

  SELECT a.* INTO v_account
  FROM public.account AS a
  WHERE a.auth_user_uuid = p_auth_user_uuid;

  IF FOUND THEN
    IF v_account.archived_at IS NOT NULL THEN
      RAISE EXCEPTION 'This account is archived' USING ERRCODE = '42501';
    END IF;
    IF EXISTS (
      SELECT 1 FROM public.account AS a
      WHERE a.uuid <> v_account.uuid
        AND p_verified_email IN (lower(btrim(a.login_email)), lower(btrim(a.school_email)))
    ) THEN
      RAISE EXCEPTION 'This email belongs to a different account' USING ERRCODE = '23505';
    END IF;
    RETURN QUERY SELECT v_account.uuid, v_account.is_admin, false;
    RETURN;
  END IF;

  -- OR across the two columns counts a match in both fields on one row only once.
  v_candidate_uuids := ARRAY(
    SELECT a.uuid FROM public.account AS a
    WHERE p_verified_email IN (lower(btrim(a.login_email)), lower(btrim(a.school_email)))
    LIMIT 2
  );

  IF cardinality(v_candidate_uuids) > 1 THEN
    RAISE EXCEPTION 'This email matches multiple accounts' USING ERRCODE = '23505';
  END IF;

  IF cardinality(v_candidate_uuids) = 1 THEN
    SELECT a.* INTO STRICT v_account FROM public.account AS a WHERE a.uuid = v_candidate_uuids[1];
    IF v_account.archived_at IS NOT NULL THEN
      RAISE EXCEPTION 'This account is archived' USING ERRCODE = '42501';
    END IF;
    IF v_account.auth_user_uuid IS NOT NULL THEN
      RAISE EXCEPTION 'This email is linked to a different Auth user' USING ERRCODE = '23505';
    END IF;
    UPDATE public.account SET auth_user_uuid = p_auth_user_uuid
    WHERE uuid = v_account.uuid
    RETURNING * INTO v_account;
    RETURN QUERY SELECT v_account.uuid, v_account.is_admin, false;
    RETURN;
  END IF;

  INSERT INTO public.account (auth_user_uuid, login_email, display_name, is_admin)
  VALUES (p_auth_user_uuid, p_verified_email,
    coalesce(nullif(btrim(p_display_name), ''), split_part(p_verified_email, '@', 1)), false)
  RETURNING * INTO v_account;
  RETURN QUERY SELECT v_account.uuid, v_account.is_admin, true;
END;
$$;

ALTER FUNCTION public.gs_sign_up_account(uuid, text, text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.gs_sign_up_account(uuid, text, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.gs_sign_up_account(uuid, text, text) TO service_role;

COMMIT;
