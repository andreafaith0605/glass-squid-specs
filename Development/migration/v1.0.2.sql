-- Glass Squid forward migration v1.0.2
-- REVIEW ONLY: do not run until approved
--
-- This migration supersedes the v1.0 school-email-first sign-in rule. It does
-- not change RLS or existing table grants. `allowed_school_email_domains` is
-- deliberately retained as a future school-policy setting; it does not gate
-- sign-in under this decision. Google is the only enabled sign-in provider.
-- The API must verify token signature, expiry, issuer, audience, and verified-email
-- status before calling the function; mailbox control is not membership eligibility.

BEGIN;
SELECT pg_advisory_xact_lock(731940, 10002);

-- NULL school_email is now valid; its existing CHECK already accepts NULL.
ALTER TABLE public.account ALTER COLUMN school_email DROP NOT NULL;
ALTER TABLE public.account ADD COLUMN IF NOT EXISTS login_email text;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid = 'public.account'::regclass
      AND conname = 'account_login_email_format'
  ) THEN
    ALTER TABLE public.account ADD CONSTRAINT account_login_email_format
      CHECK (login_email IS NULL OR
        (login_email = lower(btrim(login_email)) AND login_email LIKE '%@%'));
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_constraint
    WHERE conrelid = 'public.account'::regclass
      AND conname = 'account_identity_email_present'
  ) THEN
    ALTER TABLE public.account ADD CONSTRAINT account_identity_email_present
      CHECK (login_email IS NOT NULL OR school_email IS NOT NULL);
  END IF;
END $$;

-- A normal unique index includes archived rows, so identity addresses cannot
-- be recycled.  The existing unique school_email constraint remains in place.
CREATE UNIQUE INDEX IF NOT EXISTS account_login_email_unique
  ON public.account (login_email);

-- The two per-column unique constraints cannot prevent a cross-column collision
-- by themselves. This trigger is the smallest enforcement that allows both
-- addresses on one row while preventing either address from identifying another
-- row. Transaction advisory locks serialize conflicting concurrent changes.
CREATE OR REPLACE FUNCTION gs_private.validate_account_identity_emails()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
  v_login_lock bigint;
  v_school_lock bigint;
BEGIN
  IF NEW.login_email IS NOT NULL THEN
    v_login_lock := hashtextextended(NEW.login_email, 731940);
  END IF;
  IF NEW.school_email IS NOT NULL AND NEW.school_email IS DISTINCT FROM NEW.login_email THEN
    v_school_lock := hashtextextended(NEW.school_email, 731940);
  END IF;
  IF v_login_lock IS NULL THEN
    PERFORM pg_advisory_xact_lock(v_school_lock);
  ELSIF v_school_lock IS NULL OR v_login_lock <= v_school_lock THEN
    PERFORM pg_advisory_xact_lock(v_login_lock);
    IF v_school_lock IS NOT NULL AND v_school_lock <> v_login_lock THEN
      PERFORM pg_advisory_xact_lock(v_school_lock);
    END IF;
  ELSE
    PERFORM pg_advisory_xact_lock(v_school_lock);
    PERFORM pg_advisory_xact_lock(v_login_lock);
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.account AS a
    WHERE a.uuid <> NEW.uuid
      AND (a.login_email IN (NEW.login_email, NEW.school_email)
        OR a.school_email IN (NEW.login_email, NEW.school_email))
  ) THEN
    RAISE EXCEPTION 'An identity email already belongs to another account';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS a_identity_emails ON public.account;
CREATE TRIGGER a_identity_emails
BEFORE INSERT OR UPDATE OF login_email, school_email ON public.account
FOR EACH ROW EXECUTE FUNCTION gs_private.validate_account_identity_emails();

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
  v_display_name text;
  v_user_lock bigint := hashtextextended(p_auth_user_uuid::text, 731940);
  v_email_lock bigint := hashtextextended(p_verified_email, 731940);
BEGIN
  IF p_auth_user_uuid IS NULL
     OR p_verified_email IS NULL
     OR p_verified_email <> lower(btrim(p_verified_email))
     OR p_verified_email NOT LIKE '%@%'
     OR nullif(split_part(p_verified_email, '@', 1), '') IS NULL THEN
    RAISE EXCEPTION 'A verified lowercase email and auth user UUID are required';
  END IF;

  -- Acquire in a stable order so concurrent first sign-ins cannot create two
  -- accounts for one auth UUID or one email, and cannot deadlock each other.
  IF v_user_lock <= v_email_lock THEN
    PERFORM pg_advisory_xact_lock(v_user_lock);
    IF v_email_lock <> v_user_lock THEN PERFORM pg_advisory_xact_lock(v_email_lock); END IF;
  ELSE
    PERFORM pg_advisory_xact_lock(v_email_lock);
    PERFORM pg_advisory_xact_lock(v_user_lock);
  END IF;

  -- Auth UUID always wins. Only if it has no account may verified email be used.
  -- A result here is never relinked or revived; protected-request authorization
  -- must still reject archived accounts after re-reading the database.
  SELECT * INTO v_account
  FROM public.account
  WHERE auth_user_uuid = p_auth_user_uuid;
  IF FOUND THEN
    IF v_account.archived_at IS NOT NULL THEN
      RAISE EXCEPTION 'This account is archived';
    END IF;
    RETURN QUERY SELECT v_account.uuid, v_account.is_admin, false;
    RETURN;
  END IF;

  -- Email linking is permitted only for an active account with no auth user.
  SELECT * INTO v_account
  FROM public.account
  WHERE login_email = p_verified_email OR school_email = p_verified_email
  FOR UPDATE;
  IF FOUND THEN
    IF v_account.archived_at IS NOT NULL THEN
      RAISE EXCEPTION 'This account is archived';
    END IF;
    IF v_account.auth_user_uuid IS NOT NULL THEN
      RAISE EXCEPTION 'This email is already linked to a different account';
    END IF;
    UPDATE public.account
    SET auth_user_uuid = p_auth_user_uuid
    WHERE uuid = v_account.uuid
    RETURNING * INTO v_account;
    RETURN QUERY SELECT v_account.uuid, v_account.is_admin, false;
    RETURN;
  END IF;

  v_display_name := coalesce(
    nullif(btrim(p_display_name), ''),
    nullif(split_part(p_verified_email, '@', 1), '')
  );
  INSERT INTO public.account (auth_user_uuid, login_email, display_name, is_admin)
  VALUES (p_auth_user_uuid, p_verified_email, v_display_name, false)
  RETURNING * INTO v_account;
  RETURN QUERY SELECT v_account.uuid, v_account.is_admin, true;
END;
$$;

-- guard_write permits an unset actor only when current_user is postgres or
-- supabase_admin. This owner-rights function must therefore run as postgres.
ALTER FUNCTION public.gs_sign_up_account(uuid, text, text) OWNER TO postgres;

-- This function uses owner rights so its account insert/link can pass the
-- existing account write trigger without inventing an actor. Do not test
-- current_user inside it: SECURITY DEFINER makes that the owner, not the
-- caller. PostgreSQL checks EXECUTE against the invoking role before entering
-- the function; revoking PUBLIC/anon/authenticated and granting only
-- service_role is therefore the caller restriction. The API must keep the
-- service-role credential private and call this only after token verification.
REVOKE ALL ON FUNCTION public.gs_sign_up_account(uuid, text, text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.gs_sign_up_account(uuid, text, text)
  TO service_role;

-- No existing view or function reads school_email, so nullable school_email
-- does not break them. Existing RLS and table grants are intentionally unchanged.
-- Every protected request must re-read account, membership, and role from the
-- database; "My organizations" includes only active memberships in non-archived
-- organizations. Future work: an admin list of accounts without memberships.
-- Future work, not implemented here: an admin-only reset-link procedure clears
-- auth_user_uuid and writes an audit event before the person signs in with another
-- address. Each account otherwise has one sign-in identity.

COMMIT;

-- Post-approval verification queries (run manually after the migration):
-- SELECT column_name, is_nullable FROM information_schema.columns
--   WHERE table_schema = 'public' AND table_name = 'account'
--     AND column_name IN ('login_email', 'school_email');
-- SELECT conname, pg_get_constraintdef(oid) FROM pg_catalog.pg_constraint
--   WHERE conrelid = 'public.account'::regclass
--     AND conname IN ('account_login_email_format', 'account_identity_email_present');
-- SELECT indexname, indexdef FROM pg_indexes
--   WHERE schemaname = 'public' AND tablename = 'account'
--     AND indexname = 'account_login_email_unique';
-- SELECT r.rolname,
--   has_function_privilege(
--     r.oid, 'public.gs_sign_up_account(uuid,text,text)'::regprocedure, 'EXECUTE'
--   ) AS can_execute
-- FROM pg_catalog.pg_roles AS r
-- WHERE r.rolname IN ('anon', 'authenticated', 'service_role')
-- ORDER BY r.rolname;
-- SELECT p.proowner::regrole, p.prosecdef, p.proconfig
-- FROM pg_catalog.pg_proc AS p
-- WHERE p.oid = 'public.gs_sign_up_account(uuid,text,text)'::regprocedure;
