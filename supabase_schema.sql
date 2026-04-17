-- Milowise Supabase Schema
-- Run this in the Supabase SQL editor after creating your project.

create table profiles (
  id uuid primary key references auth.users,
  name text,
  skin_id integer default 0,
  xp integer default 0,
  level integer default 1,
  streak integer default 0,
  last_log_date date,
  created_at timestamp default now()
);

create table transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id),
  amount decimal(10,2),
  category text,
  merchant text,
  note text,
  date date,
  log_method text,
  receipt_url text,
  created_at timestamp default now()
);

create table budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id),
  category text,
  monthly_limit decimal(10,2)
);

-- Enable Row Level Security
alter table profiles enable row level security;
alter table transactions enable row level security;
alter table budgets enable row level security;

-- RLS Policies
create policy "Users can view own profile"
  on profiles for select using (auth.uid() = id);

create policy "Users can update own profile"
  on profiles for update using (auth.uid() = id);

create policy "Users can insert own profile"
  on profiles for insert with check (auth.uid() = id);

create policy "Users can view own transactions"
  on transactions for select using (auth.uid() = user_id);

create policy "Users can insert own transactions"
  on transactions for insert with check (auth.uid() = user_id);

create policy "Users can update own transactions"
  on transactions for update using (auth.uid() = user_id);

create policy "Users can delete own transactions"
  on transactions for delete using (auth.uid() = user_id);

create policy "Users can view own budgets"
  on budgets for select using (auth.uid() = user_id);

create policy "Users can upsert own budgets"
  on budgets for all using (auth.uid() = user_id);
