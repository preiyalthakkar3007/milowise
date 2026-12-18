-- 001: move XP, levels and streaks to the server
--
-- Before this, the app wrote xp/level/streak straight into profiles, so any
-- signed-in user could set their own XP. Now:
--   * profiles are created by a trigger when someone signs up
--   * xp/level/streak can only change through award_xp(), which uses fixed
--     amounts and daily caps
--   * deleting an auth user cleans up everything they own
--
-- Safe to run once on an existing project (SQL editor > New query > Run).

-- ─── Profiles: created automatically on sign up ──────────────────────────────

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name)
  values (new.id, split_part(new.email, '@', 1))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Anyone who signed up before the trigger existed but has no profile row
insert into public.profiles (id, name)
select u.id, split_part(u.email, '@', 1)
from auth.users u
on conflict (id) do nothing;

-- ─── Cascade deletes so removing a user removes their data ───────────────────

alter table public.profiles
  drop constraint if exists profiles_id_fkey,
  add constraint profiles_id_fkey
    foreign key (id) references auth.users (id) on delete cascade;

alter table public.transactions
  drop constraint if exists transactions_user_id_fkey,
  add constraint transactions_user_id_fkey
    foreign key (user_id) references public.profiles (id) on delete cascade;

alter table public.budgets
  drop constraint if exists budgets_user_id_fkey,
  add constraint budgets_user_id_fkey
    foreign key (user_id) references public.profiles (id) on delete cascade;

-- ─── XP ledger ───────────────────────────────────────────────────────────────

create table if not exists public.xp_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reason text not null,
  amount integer not null,
  local_date date not null,
  created_at timestamptz not null default now()
);

create index if not exists xp_events_user_date_idx
  on public.xp_events (user_id, local_date);

alter table public.xp_events enable row level security;
revoke all on public.xp_events from anon, authenticated;
grant select on public.xp_events to authenticated;

drop policy if exists "Users can view own xp events" on public.xp_events;
create policy "Users can view own xp events"
  on public.xp_events for select using (auth.uid() = user_id);
-- No insert/update/delete policies: rows only come from award_xp().

-- ─── Lock down the gamification columns ──────────────────────────────────────

revoke insert, update on public.profiles from anon, authenticated;
grant update (name, skin_id) on public.profiles to authenticated;

drop policy if exists "Users can insert own profile" on public.profiles;

-- ─── award_xp ────────────────────────────────────────────────────────────────
--
-- p_reason:     'daily_open' (5 XP, once a day)
--               'log'        (10 XP per expense, up to 100 a day)
--               'import'     (2 XP per imported row, up to 50 a day)
-- p_count:      how many items (only matters for 'import')
-- p_local_date: the user's own calendar date, so streaks follow their
--               timezone. Must be within a day of the server's date.

create or replace function public.award_xp(
  p_reason text,
  p_count integer default 1,
  p_local_date date default null
)
returns table (xp integer, level integer, streak integer, leveled_up boolean)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date;
  v_per integer;
  v_cap integer;
  v_already integer;
  v_amount integer;
  v_profile public.profiles%rowtype;
  v_new_xp integer;
  v_new_level integer;
  v_new_streak integer;
begin
  if v_uid is null then
    raise exception 'not signed in';
  end if;

  v_today := coalesce(p_local_date, (now() at time zone 'utc')::date);
  if abs(v_today - (now() at time zone 'utc')::date) > 1 then
    v_today := (now() at time zone 'utc')::date;
  end if;

  case p_reason
    when 'daily_open' then v_per := 5;  v_cap := 5;
    when 'log'        then v_per := 10; v_cap := 100;
    when 'import'     then v_per := 2;  v_cap := 50;
    else raise exception 'unknown xp reason: %', p_reason;
  end case;

  select * into v_profile from public.profiles where id = v_uid for update;
  if not found then
    raise exception 'profile missing';
  end if;

  select coalesce(sum(e.amount), 0) into v_already
  from public.xp_events e
  where e.user_id = v_uid and e.reason = p_reason and e.local_date = v_today;

  v_amount := least(v_per * greatest(p_count, 1), greatest(v_cap - v_already, 0));

  if v_amount > 0 then
    insert into public.xp_events (user_id, reason, amount, local_date)
    values (v_uid, p_reason, v_amount, v_today);
  end if;

  v_new_xp := v_profile.xp + v_amount;
  v_new_level := v_new_xp / 500 + 1;
  v_new_streak := v_profile.streak;

  -- Streaks count days you logged something, not days you opened the app
  if p_reason in ('log', 'import') then
    if v_profile.last_log_date is null or v_profile.last_log_date < v_today - 1 then
      v_new_streak := 1;
    elsif v_profile.last_log_date = v_today - 1 then
      v_new_streak := v_profile.streak + 1;
    end if;
  end if;

  update public.profiles p
  set xp = v_new_xp,
      level = v_new_level,
      streak = v_new_streak,
      last_log_date = case
        when p_reason in ('log', 'import') then greatest(coalesce(p.last_log_date, v_today), v_today)
        else p.last_log_date
      end
  where p.id = v_uid;

  return query select v_new_xp, v_new_level, v_new_streak, v_new_level > v_profile.level;
end;
$$;

revoke all on function public.award_xp(text, integer, date) from public, anon;
grant execute on function public.award_xp(text, integer, date) to authenticated;
