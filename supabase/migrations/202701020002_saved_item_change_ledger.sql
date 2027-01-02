-- TATLU: durable change ledger for cross-device saved-item synchronization.
-- The latest operation for each user-owned item is the source of truth.
create table if not exists public.saved_item_changes (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_type text not null check (item_type in ('bookmark', 'favorite', 'note')),
  item_key text not null,
  operation text not null check (operation in ('upsert', 'delete')),
  payload jsonb not null default '{}'::jsonb,
  changed_at timestamptz not null,
  primary key (user_id, item_type, item_key)
);

create index if not exists saved_item_changes_user_changed_idx
on public.saved_item_changes(user_id, changed_at desc);

alter table public.saved_item_changes enable row level security;

drop policy if exists "owner manages saved item changes" on public.saved_item_changes;
create policy "owner manages saved item changes"
on public.saved_item_changes for all
using (user_id = auth.uid())
with check (user_id = auth.uid());

comment on table public.saved_item_changes is
'Durable per-item change ledger. Delete operations are retained as tombstones so stale offline devices cannot resurrect removed saved items.';


-- Reject stale concurrent writes and make deletion win timestamp ties.
create or replace function public.guard_saved_item_change_order()
returns trigger
language plpgsql
set search_path = public
as $$
declare
  existing public.saved_item_changes%rowtype;
begin
  select * into existing
  from public.saved_item_changes
  where user_id = new.user_id
    and item_type = new.item_type
    and item_key = new.item_key;

  if found then
    if new.changed_at < existing.changed_at
      or (
        new.changed_at = existing.changed_at
        and existing.operation = 'delete'
        and new.operation = 'upsert'
      ) then
      return existing;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists saved_item_changes_order_guard on public.saved_item_changes;
create trigger saved_item_changes_order_guard
before insert or update on public.saved_item_changes
for each row execute function public.guard_saved_item_change_order();

-- Rebuild compatibility tables atomically from the authoritative ledger.
create or replace function public.refresh_saved_item_materialized_state()
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  current_user_id uuid := auth.uid();
  bookmark_count integer;
  favorite_count integer;
  note_count integer;
begin
  if current_user_id is null then
    raise exception 'Authentication required';
  end if;

  delete from public.bookmarks where user_id = current_user_id;
  insert into public.bookmarks(user_id, page)
  select current_user_id, (payload->>'page')::integer
  from public.saved_item_changes
  where user_id = current_user_id
    and item_type = 'bookmark'
    and operation = 'upsert'
    and (payload->>'page') ~ '^[0-9]+$'
    and (payload->>'page')::integer between 1 and 604;
  get diagnostics bookmark_count = row_count;

  delete from public.favorites where user_id = current_user_id;
  insert into public.favorites(user_id, surah, ayah, page, surah_name, text)
  select current_user_id,
         (payload->>'surah')::integer,
         (payload->>'number')::integer,
         (payload->>'page')::integer,
         coalesce(payload->>'surahName', ''),
         coalesce(payload->>'text', '')
  from public.saved_item_changes
  where user_id = current_user_id
    and item_type = 'favorite'
    and operation = 'upsert'
    and (payload->>'surah') ~ '^[0-9]+$'
    and (payload->>'number') ~ '^[0-9]+$'
    and (payload->>'page') ~ '^[0-9]+$'
    and (payload->>'surah')::integer between 1 and 114
    and (payload->>'number')::integer > 0
    and (payload->>'page')::integer between 1 and 604;
  get diagnostics favorite_count = row_count;

  delete from public.notes where user_id = current_user_id;
  insert into public.notes(user_id, local_id, surah, ayah, title, body, updated_at)
  select current_user_id,
         payload->>'id',
         nullif(payload->>'surah', '')::integer,
         nullif(payload->>'number', '')::integer,
         coalesce(payload->>'title', ''),
         coalesce(payload->>'body', ''),
         coalesce(nullif(payload->>'updatedAt', '')::timestamptz, changed_at)
  from public.saved_item_changes
  where user_id = current_user_id
    and item_type = 'note'
    and operation = 'upsert'
    and payload ? 'id'
    and payload ? 'body';
  get diagnostics note_count = row_count;

  return jsonb_build_object(
    'bookmarks', bookmark_count,
    'favorites', favorite_count,
    'notes', note_count
  );
end;
$$;

revoke all on function public.refresh_saved_item_materialized_state() from public, anon;
grant execute on function public.refresh_saved_item_materialized_state() to authenticated;
