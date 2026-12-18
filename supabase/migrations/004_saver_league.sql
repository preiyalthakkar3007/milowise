-- 004: a real, opt-in Saver League
--
-- People only show up if they join. Names are generated ("Thrifty Otter 17")
-- rather than typed, so nobody's real name or email is shown and there's no
-- free text from other users to moderate. Rankings use XP earned in the
-- current week (Monday to Sunday) or all time.

alter table public.profiles
  add column if not exists league_name text,
  add column if not exists league_opt_in boolean not null default false;

create unique index if not exists profiles_league_name_key
  on public.profiles (lower(league_name));

create index if not exists xp_events_date_idx on public.xp_events (local_date);

-- ─── Names ───────────────────────────────────────────────────────────────────

create or replace function public._random_league_name()
returns text
language plpgsql
volatile
set search_path = public
as $$
declare
  adjectives text[] := array[
    'Thrifty', 'Savvy', 'Frugal', 'Sneaky', 'Steady', 'Clever', 'Chill',
    'Brave', 'Lucky', 'Sunny', 'Cozy', 'Swift', 'Mighty', 'Gentle', 'Bold',
    'Witty', 'Quiet', 'Zippy', 'Plucky', 'Nimble'
  ];
  animals text[] := array[
    'Panda', 'Otter', 'Fox', 'Koala', 'Penguin', 'Owl', 'Hedgehog', 'Badger',
    'Raccoon', 'Squirrel', 'Turtle', 'Beaver', 'Lynx', 'Puffin', 'Hamster',
    'Seal', 'Llama', 'Gecko', 'Moose', 'Wombat'
  ];
  candidate text;
begin
  for i in 1..20 loop
    candidate := adjectives[1 + floor(random() * array_length(adjectives, 1))::int]
      || ' ' || animals[1 + floor(random() * array_length(animals, 1))::int]
      || ' ' || (10 + floor(random() * 90))::int;
    if not exists (
      select 1 from public.profiles where lower(league_name) = lower(candidate)
    ) then
      return candidate;
    end if;
  end loop;
  -- 36,000 combinations, so this is very unlikely; fall back to a longer number
  return candidate || floor(random() * 1000)::int;
end;
$$;

-- ─── Join / leave / new name ─────────────────────────────────────────────────

create or replace function public.join_league()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_name text;
begin
  if v_uid is null then raise exception 'not signed in'; end if;

  select league_name into v_name from public.profiles where id = v_uid;
  if v_name is null then
    v_name := public._random_league_name();
  end if;

  update public.profiles
  set league_opt_in = true, league_name = v_name
  where id = v_uid;

  return v_name;
end;
$$;

create or replace function public.reroll_league_name()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_name text := public._random_league_name();
begin
  if v_uid is null then raise exception 'not signed in'; end if;
  update public.profiles set league_name = v_name where id = v_uid;
  return v_name;
end;
$$;

create or replace function public.leave_league()
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  update public.profiles set league_opt_in = false where id = auth.uid();
end;
$$;

-- ─── Leaderboard ─────────────────────────────────────────────────────────────
--
-- p_period: 'week' or 'all'
-- Returns the top 50, plus your own row if you're further down.

create or replace function public.get_league(
  p_period text default 'week',
  p_local_date date default null
)
returns table (rank bigint, league_name text, xp bigint, is_me boolean, players bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_day date := public._clamp_local_date(p_local_date);
  v_week_start date := date_trunc('week', v_day)::date;
begin
  if v_uid is null then raise exception 'not signed in'; end if;
  if p_period not in ('week', 'all') then
    raise exception 'unknown period: %', p_period;
  end if;

  return query
  with scores as (
    select
      p.id,
      p.league_name,
      case
        when p_period = 'all' then p.xp::bigint
        else coalesce((
          select sum(e.amount) from public.xp_events e
          where e.user_id = p.id and e.local_date >= v_week_start
        ), 0)::bigint
      end as score
    from public.profiles p
    where p.league_opt_in and p.league_name is not null
  ),
  ranked as (
    select
      rank() over (order by s.score desc) as r,
      s.league_name,
      s.score,
      s.id = v_uid as me,
      count(*) over () as total
    from scores s
  )
  select r.r, r.league_name, r.score, r.me, r.total
  from ranked r
  where r.r <= 50 or r.me
  order by r.r, r.league_name;
end;
$$;

revoke all on function public._random_league_name() from public, anon, authenticated;
revoke all on function public.join_league() from public, anon;
revoke all on function public.reroll_league_name() from public, anon;
revoke all on function public.leave_league() from public, anon;
revoke all on function public.get_league(text, date) from public, anon;
grant execute on function public.join_league() to authenticated;
grant execute on function public.reroll_league_name() to authenticated;
grant execute on function public.leave_league() to authenticated;
grant execute on function public.get_league(text, date) to authenticated;
