-- 002: a single monthly spending budget per person
--
-- Home used to assume everyone had a $2,000 budget. This lets people set
-- their own. Null means they haven't set one yet.

alter table public.profiles
  add column if not exists monthly_budget numeric(10, 2)
    check (monthly_budget is null or monthly_budget > 0);

grant update (monthly_budget) on public.profiles to authenticated;
