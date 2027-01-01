-- TATLU cloud schema foundation (Supabase/PostgreSQL).
-- Apply only after creating the project's Supabase instance.
create extension if not exists pgcrypto;

create or replace function public.is_tatlu_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false);
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reading_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  page integer not null default 1 check (page between 1 and 604),
  surah integer check (surah between 1 and 114),
  ayah integer check (ayah > 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.bookmarks (
  user_id uuid not null references auth.users(id) on delete cascade,
  page integer not null check (page between 1 and 604),
  created_at timestamptz not null default now(),
  primary key (user_id, page)
);

create table if not exists public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  surah integer not null check (surah between 1 and 114),
  ayah integer not null check (ayah > 0),
  page integer not null check (page between 1 and 604),
  surah_name text not null default '',
  text text not null default '',
  created_at timestamptz not null default now(),
  primary key (user_id, surah, ayah)
);

create table if not exists public.notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  local_id text not null,
  surah integer check (surah between 1 and 114),
  ayah integer check (ayah > 0),
  title text not null default '',
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((surah is null and ayah is null) or (surah is not null and ayah is not null)),
  unique (user_id, local_id)
);

create table if not exists public.khatmah_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  start_date date not null default current_date,
  target_days integer not null default 30 check (target_days in (7, 15, 30, 60)),
  last_page integer not null default 0 check (last_page between 0 and 604),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  theme text not null default 'system' check (theme in ('light', 'dark', 'system')),
  quran_font_size integer not null default 22 check (quran_font_size between 16 and 34),
  updated_at timestamptz not null default now()
);

-- Reciter metadata is public-read; writes are restricted to administrators.
create table if not exists public.reciters (
  id text primary key,
  name text not null,
  rewayah text not null default '',
  server_url text not null,
  file_pattern text not null default '{base}{surah}.mp3',
  surah_list smallint[] not null default '{}',
  enabled boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.announcements (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  body text not null,
  enabled boolean not null default false,
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.app_settings (
  key text primary key,
  value jsonb not null default '{}'::jsonb,
  is_public boolean not null default false,
  updated_by uuid references auth.users(id) on delete set null,
  updated_at timestamptz not null default now()
);

create table if not exists public.admin_audit_log (
  id bigint generated always as identity primary key,
  admin_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.reading_progress enable row level security;
alter table public.bookmarks enable row level security;
alter table public.favorites enable row level security;
alter table public.notes enable row level security;
alter table public.khatmah_progress enable row level security;
alter table public.user_settings enable row level security;
alter table public.reciters enable row level security;
alter table public.announcements enable row level security;
alter table public.app_settings enable row level security;
alter table public.admin_audit_log enable row level security;

create policy "profile owner or admin can read"
on public.profiles for select
using (id = auth.uid() or public.is_tatlu_admin());

create policy "profile owner can update own display profile"
on public.profiles for update
using (id = auth.uid())
with check (id = auth.uid());

create policy "admin manages profiles"
on public.profiles for all
using (public.is_tatlu_admin())
with check (public.is_tatlu_admin());

create policy "owner or admin manages reading progress"
on public.reading_progress for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "owner or admin manages bookmarks"
on public.bookmarks for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "owner or admin manages favorites"
on public.favorites for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "owner or admin manages notes"
on public.notes for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "owner or admin manages khatmah"
on public.khatmah_progress for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "owner or admin manages user settings"
on public.user_settings for all
using (user_id = auth.uid() or public.is_tatlu_admin())
with check (user_id = auth.uid() or public.is_tatlu_admin());

create policy "public can read enabled reciters"
on public.reciters for select
using (enabled or public.is_tatlu_admin());

create policy "admins manage reciters"
on public.reciters for all
using (public.is_tatlu_admin())
with check (public.is_tatlu_admin());

create policy "public can read active announcements"
on public.announcements for select
using (
  public.is_tatlu_admin()
  or (
    enabled
    and (starts_at is null or starts_at <= now())
    and (ends_at is null or ends_at >= now())
  )
);

create policy "admins manage announcements"
on public.announcements for all
using (public.is_tatlu_admin())
with check (public.is_tatlu_admin());

create policy "public can read public app settings"
on public.app_settings for select
using (is_public or public.is_tatlu_admin());

create policy "admins manage app settings"
on public.app_settings for all
using (public.is_tatlu_admin())
with check (public.is_tatlu_admin());

create policy "admins can read audit log"
on public.admin_audit_log for select
using (public.is_tatlu_admin());

create policy "admins can write audit log"
on public.admin_audit_log for insert
with check (public.is_tatlu_admin());

-- Create a minimal local profile and default progress rows for each new account.
create or replace function public.handle_new_tatlu_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles(id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.email))
  on conflict (id) do nothing;

  insert into public.reading_progress(user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  insert into public.khatmah_progress(user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  insert into public.user_settings(user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_tatlu_user();

create index if not exists notes_user_updated_idx
on public.notes(user_id, updated_at desc);

create index if not exists announcements_active_idx
on public.announcements(enabled, starts_at, ends_at);

-- Never place the Supabase service-role key in the mobile app or browser.
-- Assign the admin role only through trusted Supabase server-side tooling
-- in auth.users.app_metadata; users must not be able to edit this claim.
