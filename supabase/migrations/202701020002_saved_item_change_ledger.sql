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
