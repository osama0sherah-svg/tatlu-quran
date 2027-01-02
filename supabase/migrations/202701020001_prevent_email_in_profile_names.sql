-- Prevent email addresses from being copied into profile display names.
-- Support/app-manager profile listings expose display_name, so it must not
-- silently become a second channel for exposing Auth email addresses.

update public.profiles p
set display_name = 'مستخدم تَتْلُو',
    updated_at = now()
from auth.users u
where p.id = u.id
  and p.display_name is not null
  and lower(trim(p.display_name)) = lower(trim(coalesce(u.email, '')));

create or replace function public.handle_new_tatlu_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles(id, display_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''), 'مستخدم تَتْلُو')
  )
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
