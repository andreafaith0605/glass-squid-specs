-- Run manually in the Supabase SQL Editor as the project owner, after v1.0.0.
-- This is a one-time bootstrap aid. It must never be called by the API.
-- Replace the three placeholders with the already-created Supabase Auth user's
-- UUID, verified school email, and display name. Keep the transaction intact.

BEGIN;

INSERT INTO public.account (
  auth_user_uuid,
  school_email,
  display_name,
  is_admin
) VALUES (
  '00000000-0000-0000-0000-000000000000'::uuid, -- Auth user UUID
  'owner@school.edu',                              -- lowercase school email
  'Project Owner',
  true
);

COMMIT;
