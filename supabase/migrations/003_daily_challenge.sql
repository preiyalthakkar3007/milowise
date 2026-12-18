-- 003: daily challenges that are actually checked and paid out
--
-- The home screen showed a challenge with "+25 XP" but nothing ever checked
-- it. Now the server picks the day's challenge, checks it against what was
-- logged that day, and pays 25 XP once.
--
-- Challenge keys (the app has the matching text):
--   log_3           log 3 expenses
--   voice           log one by voice
--   receipt         scan a receipt
--   note            add a note to an expense
--   two_categories  log in 2 different categories

create or replace function public._challenge_for(p_day date)
returns text
language sql
immutable
as $$
  select (array['log_3', 'voice', 'receipt', 'note', 'two_categories'])
    [((p_day - date '2026-01-01') % 5 + 5) % 5 + 1];
$$;

create or replace function public._clamp_local_date(p_local_date date)
returns date
language sql
stable
as $$
  select case
    when p_local_date is null
      or abs(p_local_date - (now() at time zone 'utc')::date) > 1
    then (now() at time zone 'utc')::date
    else p_local_date
  end;
$$;

create or replace function public._challenge_done(p_uid uuid, p_key text, p_day date)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  -- Only count expenses that were actually added recently, so backdating
  -- old ones doesn't tick the box.
  with today as (
    select * from public.transactions t
    where t.user_id = p_uid
      and t.date = p_day
      and t.created_at > now() - interval '36 hours'
  )
  select case p_key
    when 'log_3'          then (select count(*) >= 3 from today)
    when 'voice'          then exists (select 1 from today where log_method = 'voice')
    when 'receipt'        then exists (select 1 from today where log_method = 'receipt')
    when 'note'           then exists (select 1 from today where coalesce(trim(note), '') <> '')
    when 'two_categories' then (select count(distinct category) >= 2 from today)
    else false
  end;
$$;

-- What's today's challenge, is it done, and has the XP been paid?
create or replace function public.get_daily_challenge(p_local_date date default null)
returns table (challenge text, completed boolean, claimed boolean, reward integer)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_day date := public._clamp_local_date(p_local_date);
  v_key text := public._challenge_for(v_day);
begin
  if v_uid is null then
    raise exception 'not signed in';
  end if;

  return query select
    v_key,
    public._challenge_done(v_uid, v_key, v_day),
    exists (
      select 1 from public.xp_events e
      where e.user_id = v_uid and e.reason = 'challenge' and e.local_date = v_day
    ),
    25;
end;
$$;

-- Pays 25 XP if today's challenge is done and hasn't been paid yet.
create or replace function public.claim_daily_challenge(p_local_date date default null)
returns table (xp integer, level integer, streak integer, leveled_up boolean)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_day date := public._clamp_local_date(p_local_date);
  v_key text := public._challenge_for(v_day);
  v_profile public.profiles%rowtype;
  v_new_xp integer;
  v_new_level integer;
begin
  if v_uid is null then
    raise exception 'not signed in';
  end if;

  select * into v_profile from public.profiles where id = v_uid for update;

  if not public._challenge_done(v_uid, v_key, v_day) then
    raise exception 'challenge not done yet';
  end if;

  if exists (
    select 1 from public.xp_events e
    where e.user_id = v_uid and e.reason = 'challenge' and e.local_date = v_day
  ) then
    return query select v_profile.xp, v_profile.level, v_profile.streak, false;
    return;
  end if;

  insert into public.xp_events (user_id, reason, amount, local_date)
  values (v_uid, 'challenge', 25, v_day);

  v_new_xp := v_profile.xp + 25;
  v_new_level := v_new_xp / 500 + 1;

  update public.profiles p set xp = v_new_xp, level = v_new_level where p.id = v_uid;

  return query select v_new_xp, v_new_level, v_profile.streak, v_new_level > v_profile.level;
end;
$$;

revoke all on function public._challenge_done(uuid, text, date) from public, anon, authenticated;
revoke all on function public.get_daily_challenge(date) from public, anon;
revoke all on function public.claim_daily_challenge(date) from public, anon;
grant execute on function public.get_daily_challenge(date) to authenticated;
grant execute on function public.claim_daily_challenge(date) to authenticated;
