create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '自律冒险者',
  title text not null default '初心者',
  total_xp integer not null default 0,
  level integer not null default 1,
  coin_balance integer not null default 0,
  redeemed_yuan integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_id text not null,
  name text not null,
  type text not null check (type in ('vocab', 'count', 'duration', 'completion')),
  unit text not null default '',
  active boolean not null default true,
  target_value integer not null default 0,
  target_new_count integer not null default 0,
  target_review_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, client_id)
);

create table if not exists daily_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid references habits(id) on delete cascade,
  client_id text not null,
  log_date date not null,
  new_count integer not null default 0,
  review_count integer not null default 0,
  amount integer not null default 0,
  completion text not null default 'none' check (completion in ('none', 'done', 'rest')),
  note text not null default '',
  xp integer not null default 0,
  coins integer not null default 0,
  target_met boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, client_id),
  unique (user_id, habit_id, log_date)
);

create table if not exists habit_skills (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  habit_id uuid references habits(id) on delete cascade,
  skill_xp integer not null default 0,
  level integer not null default 1,
  unlocked_node_ids text[] not null default '{}',
  updated_at timestamptz not null default now(),
  unique (user_id, habit_id)
);

create table if not exists weekly_tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  week_start date not null,
  client_id text not null,
  title text not null,
  habit_client_id text not null,
  target integer not null,
  progress integer not null default 0,
  reward_xp integer not null default 0,
  reward_coins integer not null default 0,
  completed boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (user_id, client_id)
);

create table if not exists coin_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_id text not null,
  tx_date date not null,
  label text not null,
  amount integer not null,
  created_at timestamptz not null default now(),
  unique (user_id, client_id)
);

create table if not exists reward_redemptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_id text not null,
  redemption_date date not null,
  yuan integer not null,
  coins_spent integer not null,
  created_at timestamptz not null default now(),
  unique (user_id, client_id)
);

alter table profiles enable row level security;
alter table habits enable row level security;
alter table daily_logs enable row level security;
alter table habit_skills enable row level security;
alter table weekly_tasks enable row level security;
alter table coin_transactions enable row level security;
alter table reward_redemptions enable row level security;

create policy "profiles owner access" on profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

create policy "habits owner access" on habits
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "daily_logs owner access" on daily_logs
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "habit_skills owner access" on habit_skills
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "weekly_tasks owner access" on weekly_tasks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "coin_transactions owner access" on coin_transactions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "reward_redemptions owner access" on reward_redemptions
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
