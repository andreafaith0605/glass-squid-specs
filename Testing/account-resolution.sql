-- Run against a disposable PostgreSQL database after v1.0.3, as postgres.
-- All fixtures are synthetic. Test changes are rolled back.
BEGIN;
SET LOCAL plpgsql.check_asserts = on;

INSERT INTO public.account (login_email, school_email, display_name, auth_user_uuid, archived_at)
VALUES
  ('linked-before@example.test', NULL, 'Linked', '10000000-0000-0000-0000-000000000001', NULL),
  (NULL, 'conflict@example.test', 'Other account', NULL, NULL),
  ('two-fields@example.test', 'two-fields@example.test', 'Unlinked', NULL, NULL),
  ('archived@example.test', NULL, 'Archived', '10000000-0000-0000-0000-000000000002', now());

-- Represent historical cross-column collisions from before trigger enforcement.
ALTER TABLE public.account DISABLE TRIGGER a_identity_emails;
INSERT INTO public.account (login_email, school_email, display_name)
VALUES ('ambiguous@example.test', NULL, 'Login match'),
       (NULL, 'ambiguous@example.test', 'School match');
ALTER TABLE public.account ENABLE TRIGGER a_identity_emails;

DO $$
DECLARE
  v_result record;
  v_new_account uuid;
  v_resolver regprocedure := 'public.gs_sign_up_account(uuid,text,text)'::regprocedure;
BEGIN
  ASSERT NOT has_function_privilege('anon', v_resolver, 'EXECUTE');
  ASSERT NOT has_function_privilege('authenticated', v_resolver, 'EXECUTE');
  ASSERT has_function_privilege('service_role', v_resolver, 'EXECUTE');

  BEGIN
    PERFORM public.gs_sign_up_account('10000000-0000-0000-0000-000000000001', 'conflict@example.test', NULL);
    RAISE EXCEPTION 'Expected a conflict for a linked user with a different account email';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  SELECT * INTO STRICT v_result FROM public.gs_sign_up_account(
    '10000000-0000-0000-0000-000000000001', 'changed-without-conflict@example.test', NULL);
  ASSERT NOT v_result.was_created;
  ASSERT EXISTS (SELECT 1 FROM public.account WHERE uuid = v_result.account_uuid
    AND login_email = 'linked-before@example.test');

  BEGIN
    PERFORM public.gs_sign_up_account('10000000-0000-0000-0000-000000000003', 'ambiguous@example.test', NULL);
    RAISE EXCEPTION 'Expected a conflict for ambiguous email matches';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;
  ASSERT NOT EXISTS (SELECT 1 FROM public.account WHERE auth_user_uuid = '10000000-0000-0000-0000-000000000003');

  BEGIN
    PERFORM public.gs_sign_up_account('10000000-0000-0000-0000-000000000002', 'brand-new@example.test', NULL);
    RAISE EXCEPTION 'Expected an archived linked account to be denied';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    PERFORM public.gs_sign_up_account('10000000-0000-0000-0000-000000000004', 'archived@example.test', NULL);
    RAISE EXCEPTION 'Expected an archived email match to be denied';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  SELECT * INTO STRICT v_result FROM public.gs_sign_up_account(
    '10000000-0000-0000-0000-000000000004', 'two-fields@example.test', NULL);
  ASSERT NOT v_result.was_created;
  ASSERT EXISTS (SELECT 1 FROM public.account WHERE uuid = v_result.account_uuid
    AND auth_user_uuid = '10000000-0000-0000-0000-000000000004');

  BEGIN
    PERFORM public.gs_sign_up_account('10000000-0000-0000-0000-000000000005', 'two-fields@example.test', NULL);
    RAISE EXCEPTION 'Expected a conflict for an email linked to another Auth user';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  SELECT * INTO STRICT v_result FROM public.gs_sign_up_account(
    '10000000-0000-0000-0000-000000000005', 'brand-new@example.test', NULL);
  ASSERT v_result.was_created AND NOT v_result.is_admin;
  v_new_account := v_result.account_uuid;
  ASSERT NOT EXISTS (SELECT 1 FROM public.membership WHERE account_uuid = v_new_account);

  SELECT * INTO STRICT v_result FROM public.gs_sign_up_account(
    '10000000-0000-0000-0000-000000000005', 'brand-new@example.test', NULL);
  ASSERT NOT v_result.was_created AND v_result.account_uuid = v_new_account;
END;
$$;

SET LOCAL ROLE service_role;
SELECT was_created FROM public.gs_sign_up_account(
  '10000000-0000-0000-0000-000000000005', 'brand-new@example.test', NULL);

ROLLBACK;
