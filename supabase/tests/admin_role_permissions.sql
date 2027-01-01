-- TATLU admin RBAC regression test.
-- Run in the Supabase SQL editor AFTER applying all migrations.
-- This validates the permission matrix from JWT app_metadata without changing data.
-- The transaction is rolled back at the end.

begin;

do $$
declare
  test_case record;
  actual boolean;
begin
  for test_case in
    select * from (values
      ('owner', 'dashboard.read', true),
      ('owner', 'profiles.read', true),
      ('owner', 'settings.manage', true),
      ('owner', 'audit.read', true),
      ('admin', 'reciters.manage', true),
      ('admin', 'announcements.manage', true),
      ('app_manager', 'dashboard.read', true),
      ('app_manager', 'profiles.read', true),
      ('app_manager', 'settings.manage', true),
      ('app_manager', 'audit.read', true),
      ('app_manager', 'reciters.manage', true),
      ('content_manager', 'dashboard.read', true),
      ('content_manager', 'reciters.manage', true),
      ('content_manager', 'announcements.manage', true),
      ('content_manager', 'settings.manage', false),
      ('content_manager', 'profiles.read', false),
      ('content_manager', 'audit.read', false),
      ('support', 'dashboard.read', true),
      ('support', 'profiles.read', true),
      ('support', 'reciters.manage', false),
      ('support', 'announcements.manage', false),
      ('support', 'audit.read', false),
      ('auditor', 'dashboard.read', true),
      ('auditor', 'audit.read', true),
      ('auditor', 'profiles.read', false),
      ('auditor', 'settings.manage', false),
      ('unknown_role', 'dashboard.read', false)
    ) as cases(role_name, permission_name, expected)
  loop
    perform set_config(
      'request.jwt.claims',
      jsonb_build_object(
        'role', 'authenticated',
        'app_metadata', jsonb_build_object('role', test_case.role_name)
      )::text,
      true
    );

    actual := public.tatlu_has_permission(test_case.permission_name);
    if actual is distinct from test_case.expected then
      raise exception 'RBAC failure: role %, permission %, expected %, got %',
        test_case.role_name, test_case.permission_name, test_case.expected, actual;
    end if;
  end loop;

  -- Only owner/admin are considered full administrators by legacy policies.
  for test_case in
    select * from (values
      ('owner', true),
      ('admin', true),
      ('app_manager', false),
      ('content_manager', false),
      ('support', false),
      ('auditor', false),
      ('unknown_role', false)
    ) as cases(role_name, expected)
  loop
    perform set_config(
      'request.jwt.claims',
      jsonb_build_object(
        'role', 'authenticated',
        'app_metadata', jsonb_build_object('role', test_case.role_name)
      )::text,
      true
    );

    actual := public.is_tatlu_admin();
    if actual is distinct from test_case.expected then
      raise exception 'Admin check failure: role %, expected %, got %',
        test_case.role_name, test_case.expected, actual;
    end if;
  end loop;
end;
$$;

rollback;
