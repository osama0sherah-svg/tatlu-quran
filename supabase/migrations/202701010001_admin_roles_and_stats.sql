-- TATLU v2: granular administrator roles and aggregate-only dashboard stats.
-- Roles are assigned only through trusted server-side Auth app_metadata.

create or replace function public.is_tatlu_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') in ('owner', 'admin'),
    false
  );
$$;

create or replace function public.tatlu_has_permission(p_permission text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select case coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '')
    when 'owner' then true
    when 'admin' then true
    when 'app_manager' then p_permission in (
      'dashboard.read', 'profiles.read', 'reciters.manage',
      'announcements.manage', 'settings.manage', 'audit.read', 'audit.write'
    )
    when 'content_manager' then p_permission in (
      'dashboard.read', 'reciters.manage', 'announcements.manage', 'audit.write'
    )
    when 'support' then p_permission in (
      'dashboard.read', 'profiles.read'
    )
    when 'auditor' then p_permission in (
      'dashboard.read', 'audit.read'
    )
    else false
  end;
$$;

-- User-owned private records remain private to their owner and the owner/admin role.
drop policy if exists "profile owner or admin can read" on public.profiles;
drop policy if exists "admin manages profiles" on public.profiles;
create policy "profile owner or permitted support role can read"
on public.profiles for select
using (id = auth.uid() or public.tatlu_has_permission('profiles.read'));

create policy "owner admin manages profiles"
on public.profiles for all
using (public.is_tatlu_admin())
with check (public.is_tatlu_admin());

-- Replace broad admin checks on public service content with granular permissions.
drop policy if exists "public can read enabled reciters" on public.reciters;
drop policy if exists "admins manage reciters" on public.reciters;
create policy "public or permitted roles read reciters"
on public.reciters for select
using (enabled or public.tatlu_has_permission('reciters.manage'));
create policy "permitted roles manage reciters"
on public.reciters for all
using (public.tatlu_has_permission('reciters.manage'))
with check (public.tatlu_has_permission('reciters.manage'));

drop policy if exists "public can read active announcements" on public.announcements;
drop policy if exists "admins manage announcements" on public.announcements;
create policy "public or permitted roles read announcements"
on public.announcements for select
using (
  public.tatlu_has_permission('announcements.manage')
  or (
    enabled
    and (starts_at is null or starts_at <= now())
    and (ends_at is null or ends_at >= now())
  )
);
create policy "permitted roles manage announcements"
on public.announcements for all
using (public.tatlu_has_permission('announcements.manage'))
with check (public.tatlu_has_permission('announcements.manage'));

drop policy if exists "public can read public app settings" on public.app_settings;
drop policy if exists "admins manage app settings" on public.app_settings;
create policy "public or permitted roles read app settings"
on public.app_settings for select
using (is_public or public.tatlu_has_permission('settings.manage'));
create policy "permitted roles manage app settings"
on public.app_settings for all
using (public.tatlu_has_permission('settings.manage'))
with check (public.tatlu_has_permission('settings.manage'));

drop policy if exists "admins can read audit log" on public.admin_audit_log;
drop policy if exists "admins can write audit log" on public.admin_audit_log;
create policy "permitted roles read audit log"
on public.admin_audit_log for select
using (public.tatlu_has_permission('audit.read'));
create policy "permitted roles write audit log"
on public.admin_audit_log for insert
with check (public.tatlu_has_permission('audit.write'));

-- Return aggregate counts only; dashboard roles never receive arbitrary private rows.
create or replace function public.get_tatlu_admin_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.tatlu_has_permission('dashboard.read') then
    raise exception 'not authorized' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'users', (select count(*) from public.profiles),
    'notes', (select count(*) from public.notes),
    'favorites', (select count(*) from public.favorites),
    'bookmarks', (select count(*) from public.bookmarks)
  );
end;
$$;

revoke all on function public.get_tatlu_admin_stats() from public;
grant execute on function public.get_tatlu_admin_stats() to authenticated;

revoke all on function public.tatlu_has_permission(text) from public;
grant execute on function public.tatlu_has_permission(text) to anon, authenticated;

-- Explicitly document that Quran and tafsir assets are immutable from this console.

-- Record privileged changes without copying sensitive row contents into the audit log.
create or replace function public.log_tatlu_admin_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  changed_row jsonb;
  changed_id text;
begin
  if tg_op = 'DELETE' then
    changed_row := to_jsonb(old);
  else
    changed_row := to_jsonb(new);
  end if;

  changed_id := coalesce(
    changed_row ->> 'id',
    changed_row ->> 'key'
  );

  insert into public.admin_audit_log(
    admin_id, action, entity_type, entity_id, details
  ) values (
    auth.uid(), lower(tg_op), tg_table_name, changed_id,
    jsonb_build_object('source', 'admin_console')
  );

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists audit_reciters_changes on public.reciters;
create trigger audit_reciters_changes
after insert or update or delete on public.reciters
for each row execute function public.log_tatlu_admin_change();

drop trigger if exists audit_announcements_changes on public.announcements;
create trigger audit_announcements_changes
after insert or update or delete on public.announcements
for each row execute function public.log_tatlu_admin_change();

drop trigger if exists audit_app_settings_changes on public.app_settings;
create trigger audit_app_settings_changes
after insert or update or delete on public.app_settings
for each row execute function public.log_tatlu_admin_change();
