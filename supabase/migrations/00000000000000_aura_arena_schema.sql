-- AURA ARENA — CONSOLIDATED SUPABASE BASELINE
-- Generated from the project's historical migrations in chronological order.
--
-- IMPORTANT:
-- This file is intended to reproduce the final schema/state represented by
-- the supplied migration chain on a fresh database.
-- It has NOT been executed against the live Supabase project.
-- Historical migration bodies are preserved in order; no application logic
-- was intentionally redesigned or removed.
--
-- Source migrations:
--   202608150001_create_custom_agents(2).sql--   202608150002_wallet_accounts(2).sql--   202608150003_fix_web3_wallet_claim(2).sql--   202608170001_upgrade_custom_agents(1).sql--   202608180001_align_custom_agents_schema.sql--   202608180002_profile_settings(1).sql--   202608180003_profile_avatar_upload.sql--   202608180004_market_watchlist(1).sql--   202608190001_username_unique_case_insensitive.sql--   202608190002_leaderboard_from_persisted_battles(1).sql--   202608200001_settlement_first_settlement_wins.sql--   202608210001_aura_withdrawals(1).sql--   202608210002_server_owned_withdrawal_mutations.sql--   202608220001_leveraged_battle_stake_reservation.sql--   202608230001_agent_decisions.sql--   202608230002_add_agent_decisions_thesis.sql

==============================================================================
-- BEGIN 202608150001_create_custom_agents(2).sql
==============================================================================

create table if not exists public.custom_agents (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  personality_mood text not null,
  trading_specialty text not null,
  risk_style text not null,
  description text not null,
  avatar_style text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint custom_agents_name_length check (char_length(name) between 2 and 32),
  constraint custom_agents_mood_length check (char_length(personality_mood) between 3 and 80),
  constraint custom_agents_description_length check (char_length(description) between 10 and 240),
  constraint custom_agents_specialty check (trading_specialty in ('MOMENTUM', 'NEWS_SENTIMENT', 'STATISTICAL', 'ONCHAIN', 'LIQUIDITY', 'ANOMALY')),
  constraint custom_agents_risk check (risk_style in ('CONSERVATIVE', 'BALANCED', 'AGGRESSIVE')),
  constraint custom_agents_avatar check (avatar_style is null or avatar_style in ('PULSE', 'ORBIT', 'PRISM', 'MONOLITH'))
);

create index if not exists custom_agents_owner_id_idx on public.custom_agents(owner_id);
create unique index if not exists custom_agents_owner_name_idx on public.custom_agents(owner_id, lower(name));

create or replace function public.set_custom_agents_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists custom_agents_set_updated_at on public.custom_agents;
create trigger custom_agents_set_updated_at
before update on public.custom_agents
for each row execute function public.set_custom_agents_updated_at();

alter table public.custom_agents enable row level security;

drop policy if exists "custom_agents_select_own" on public.custom_agents;
create policy "custom_agents_select_own"
on public.custom_agents for select
to authenticated
using ((select auth.uid()) = owner_id);

drop policy if exists "custom_agents_insert_own" on public.custom_agents;
create policy "custom_agents_insert_own"
on public.custom_agents for insert
to authenticated
with check ((select auth.uid()) = owner_id);

drop policy if exists "custom_agents_update_own" on public.custom_agents;
create policy "custom_agents_update_own"
on public.custom_agents for update
to authenticated
using ((select auth.uid()) = owner_id)
with check ((select auth.uid()) = owner_id);

drop policy if exists "custom_agents_delete_own" on public.custom_agents;
create policy "custom_agents_delete_own"
on public.custom_agents for delete
to authenticated
using ((select auth.uid()) = owner_id);

grant select, insert, update, delete on public.custom_agents to authenticated;

-- END 202608150001_create_custom_agents(2).sql

==============================================================================
-- BEGIN 202608150002_wallet_accounts(2).sql
==============================================================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  wallet_address text not null unique,
  display_name text not null,
  settings jsonb not null default '{}'::jsonb,
  reputation_score integer not null default 1000,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_wallet_address check (wallet_address ~ '^0x[0-9a-f]{40}$'),
  constraint profiles_display_name check (char_length(display_name) between 2 and 40)
);

create table if not exists public.demo_accounts (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  starting_balance numeric(18, 4) not null default 1000,
  current_balance numeric(18, 4) not null default 1000,
  realized_pnl numeric(18, 4) not null default 0,
  unrealized_pnl numeric(18, 4) not null default 0,
  total_battles integer not null default 0,
  wins integer not null default 0,
  losses integer not null default 0,
  valid_challenges integer not null default 0,
  invalid_challenges integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.user_battles (
  id text primary key,
  owner_id uuid not null references public.profiles(id) on delete cascade,
  battle jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists user_battles_owner_created_idx
on public.user_battles(owner_id, created_at desc);

create or replace function public.set_aura_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_aura_updated_at();

drop trigger if exists demo_accounts_set_updated_at on public.demo_accounts;
create trigger demo_accounts_set_updated_at
before update on public.demo_accounts
for each row execute function public.set_aura_updated_at();

drop trigger if exists user_battles_set_updated_at on public.user_battles;
create trigger user_battles_set_updated_at
before update on public.user_battles
for each row execute function public.set_aura_updated_at();

alter table public.profiles enable row level security;
alter table public.demo_accounts enable row level security;
alter table public.user_battles enable row level security;

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own" on public.profiles
for select to authenticated using ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
for update to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

drop policy if exists "demo_accounts_select_own" on public.demo_accounts;
create policy "demo_accounts_select_own" on public.demo_accounts
for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "demo_accounts_update_own" on public.demo_accounts;
create policy "demo_accounts_update_own" on public.demo_accounts
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "user_battles_select_own" on public.user_battles;
create policy "user_battles_select_own" on public.user_battles
for select to authenticated using ((select auth.uid()) = owner_id);

drop policy if exists "user_battles_insert_own" on public.user_battles;
create policy "user_battles_insert_own" on public.user_battles
for insert to authenticated with check ((select auth.uid()) = owner_id);

drop policy if exists "user_battles_update_own" on public.user_battles;
create policy "user_battles_update_own" on public.user_battles
for update to authenticated
using ((select auth.uid()) = owner_id)
with check ((select auth.uid()) = owner_id);

drop policy if exists "user_battles_delete_own" on public.user_battles;
create policy "user_battles_delete_own" on public.user_battles
for delete to authenticated using ((select auth.uid()) = owner_id);

create or replace function public.create_wallet_account(
  p_wallet_address text,
  p_display_name text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_wallet text := lower(trim(p_wallet_address));
  v_name text := trim(p_display_name);
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if v_wallet !~ '^0x[0-9a-f]{40}$' then
    raise exception 'Invalid wallet address';
  end if;
  if lower(coalesce(auth.jwt() -> 'user_metadata' ->> 'address', auth.jwt() -> 'user_metadata' ->> 'wallet_address', '')) <> v_wallet then
    raise exception 'Wallet address does not match the authenticated wallet';
  end if;
  if char_length(v_name) < 2 or char_length(v_name) > 40 then
    raise exception 'Invalid display name';
  end if;

  insert into public.profiles (id, wallet_address, display_name)
  values (v_user_id, v_wallet, v_name)
  on conflict (id) do nothing;

  insert into public.demo_accounts (user_id)
  values (v_user_id)
  on conflict (user_id) do nothing;
end;
$$;

revoke all on function public.create_wallet_account(text, text) from public;
grant execute on function public.create_wallet_account(text, text) to authenticated;

create or replace function public.settle_wallet_battle(
  p_battle jsonb,
  p_human_pnl numeric,
  p_winner text,
  p_valid_challenges integer,
  p_invalid_challenges integer
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle_id text := p_battle->>'id';
  v_existing jsonb;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select battle into v_existing
  from public.user_battles
  where id = v_battle_id and owner_id = v_user_id
  for update;

  if v_existing is null then
    raise exception 'Battle not found';
  end if;

  if coalesce((v_existing->>'settlement_applied')::boolean, false) then
    update public.user_battles set battle = p_battle where id = v_battle_id and owner_id = v_user_id;
    return;
  end if;

  update public.demo_accounts
  set
    realized_pnl = realized_pnl + p_human_pnl,
    current_balance = current_balance + p_human_pnl,
    total_battles = total_battles + 1,
    wins = wins + case when p_winner = 'HUMAN' then 1 else 0 end,
    losses = losses + case when p_winner = 'AI' then 1 else 0 end,
    valid_challenges = valid_challenges + p_valid_challenges,
    invalid_challenges = invalid_challenges + p_invalid_challenges
  where user_id = v_user_id;

  update public.profiles
  set reputation_score = round(
    1000
    + (select realized_pnl * 4 from public.demo_accounts where user_id = v_user_id)
    + (select wins * 25 from public.demo_accounts where user_id = v_user_id)
    + (select valid_challenges * 15 from public.demo_accounts where user_id = v_user_id)
  )
  where id = v_user_id;

  update public.user_battles
  set battle = p_battle
  where id = v_battle_id and owner_id = v_user_id;
end;
$$;

revoke all on function public.settle_wallet_battle(jsonb, numeric, text, integer, integer) from public;
grant execute on function public.settle_wallet_battle(jsonb, numeric, text, integer, integer) to authenticated;

grant select, update on public.profiles to authenticated;
grant select, update on public.demo_accounts to authenticated;
grant select, insert, update, delete on public.user_battles to authenticated;

-- END 202608150002_wallet_accounts(2).sql

==============================================================================
-- BEGIN 202608150003_fix_web3_wallet_claim(2).sql
==============================================================================

create or replace function public.create_wallet_account(
  p_wallet_address text,
  p_display_name text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_wallet text := lower(trim(p_wallet_address));
  v_name text := trim(p_display_name);
  v_authenticated_wallet text;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select lower(coalesce(
    identity_data -> 'custom_claims' ->> 'address',
    identity_data ->> 'address',
    identity_data ->> 'wallet_address'
  ))
  into v_authenticated_wallet
  from auth.identities
  where user_id = v_user_id and provider in ('web3', 'ethereum')
  order by created_at asc
  limit 1;

  if v_wallet !~ '^0x[0-9a-f]{40}$' then
    raise exception 'Invalid wallet address';
  end if;
  if coalesce(v_authenticated_wallet, '') <> v_wallet then
    raise exception 'Wallet address does not match the authenticated wallet';
  end if;
  if char_length(v_name) < 2 or char_length(v_name) > 40 then
    raise exception 'Invalid display name';
  end if;

  insert into public.profiles (id, wallet_address, display_name)
  values (v_user_id, v_wallet, v_name)
  on conflict (id) do nothing;

  insert into public.demo_accounts (user_id)
  values (v_user_id)
  on conflict (user_id) do nothing;
end;
$$;

revoke all on function public.create_wallet_account(text, text) from public;
grant execute on function public.create_wallet_account(text, text) to authenticated;

-- END 202608150003_fix_web3_wallet_claim(2).sql

==============================================================================
-- BEGIN 202608170001_upgrade_custom_agents(1).sql
==============================================================================

alter table public.custom_agents
  add column if not exists trading_focus text[] not null default array['MOMENTUM'],
  add column if not exists information_focus text[] not null default array['PRICE_ACTION', 'MOMENTUM', 'VOLUME'],
  add column if not exists news_preference text not null default 'CONSIDER',
  add column if not exists social_sentiment boolean not null default true,
  add column if not exists onchain_activity boolean not null default false,
  add column if not exists whale_movements boolean not null default false,
  add column if not exists decision_behaviors text[] not null default array['TRADE_SELECTIVELY', 'WAIT_CONFIRMATION'],
  add column if not exists custom_instructions text not null default '';

alter table public.custom_agents
  drop constraint if exists custom_agents_focus_values,
  drop constraint if exists custom_agents_information_focus_values,
  drop constraint if exists custom_agents_news_preference,
  drop constraint if exists custom_agents_behavior_values,
  drop constraint if exists custom_agents_instructions_length;

alter table public.custom_agents
  add constraint custom_agents_focus_values check (trading_focus <@ array[
    'MOMENTUM', 'TREND_FOLLOWING', 'BREAKOUT', 'MEAN_REVERSION', 'SCALPING',
    'SWING_TRADING', 'VOLATILITY', 'VOLUME', 'LIQUIDITY', 'ORDER_FLOW', 'WHALE_ACTIVITY'
  ]),
  add constraint custom_agents_information_focus_values check (information_focus <@ array[
    'PRICE_ACTION', 'MOMENTUM', 'VOLUME', 'VOLATILITY', 'LIQUIDITY', 'ORDER_BOOK',
    'WHALE_ACTIVITY', 'SOCIAL_SENTIMENT', 'NEWS', 'MACRO_EVENTS', 'TECHNICAL_INDICATORS', 'MARKET_STRUCTURE'
  ]),
  add constraint custom_agents_news_preference check (news_preference in ('IGNORE', 'CONSIDER', 'PRIORITIZE')),
  add constraint custom_agents_behavior_values check (decision_behaviors <@ array[
    'HIGH_CONFIDENCE', 'TRADE_FREQUENTLY', 'TRADE_SELECTIVELY', 'WAIT_CONFIRMATION', 'REACT_QUICKLY'
  ]),
  add constraint custom_agents_instructions_length check (char_length(custom_instructions) <= 600);

-- END 202608170001_upgrade_custom_agents(1).sql

==============================================================================
-- BEGIN 202608180001_align_custom_agents_schema.sql
==============================================================================

-- ============================================================================
-- Align public.custom_agents with the schema the application expects.
-- ============================================================================
--
-- WHY: POST /api/custom-agents passes Zod validation and reaches Supabase, but
-- the INSERT built by customAgentToRow() (src/lib/custom-agents.ts) writes 16
-- columns while the live table only has the 8 from 202608150001. PostgREST
-- rejects the unknown columns with PGRST204 ("column not found in schema
-- cache"), so the create never reaches the database.
--
-- Column names, types, defaults and constraints below are taken verbatim from
-- supabase/migrations/202608170001_upgrade_custom_agents.sql, which declares
-- exactly these columns but was never applied to the live project.
--
-- SAFE TO RUN REPEATEDLY, and safe when some columns were added by hand:
--   * add column if not exists  -> never duplicates an existing column
--   * the normalize block       -> attaches the declared default/NOT NULL to
--                                  columns that already exist without them
--                                  (add column if not exists SKIPS its own
--                                  NOT NULL/DEFAULT when the column is there)
--   * NULLs are backfilled before SET NOT NULL, so existing rows cannot break
--
-- HOW TO APPLY: Supabase Dashboard -> SQL Editor -> New query -> paste -> Run.
-- ============================================================================


-- 1. Add every column the application writes but the live table lacks. -------

alter table public.custom_agents
  add column if not exists trading_focus       text[]  not null default array['MOMENTUM']::text[],
  add column if not exists information_focus   text[]  not null default array['PRICE_ACTION', 'MOMENTUM', 'VOLUME']::text[],
  add column if not exists news_preference     text    not null default 'CONSIDER',
  add column if not exists social_sentiment    boolean not null default true,
  add column if not exists onchain_activity    boolean not null default false,
  add column if not exists whale_movements     boolean not null default false,
  add column if not exists decision_behaviors  text[]  not null default array['TRADE_SELECTIVELY', 'WAIT_CONFIRMATION']::text[],
  add column if not exists custom_instructions text    not null default '';


-- 2. Normalize columns that already existed (e.g. added manually) so they -----
--    carry the declared default and NOT NULL. Backfill first: SET NOT NULL
--    fails if any row holds a NULL.

update public.custom_agents set trading_focus       = array['MOMENTUM']::text[]                            where trading_focus       is null;
update public.custom_agents set information_focus   = array['PRICE_ACTION', 'MOMENTUM', 'VOLUME']::text[]  where information_focus   is null;
update public.custom_agents set news_preference     = 'CONSIDER'                                           where news_preference     is null;
update public.custom_agents set social_sentiment    = true                                                 where social_sentiment    is null;
update public.custom_agents set onchain_activity    = false                                                where onchain_activity    is null;
update public.custom_agents set whale_movements     = false                                                where whale_movements     is null;
update public.custom_agents set decision_behaviors  = array['TRADE_SELECTIVELY', 'WAIT_CONFIRMATION']::text[] where decision_behaviors is null;
update public.custom_agents set custom_instructions = ''                                                   where custom_instructions is null;

alter table public.custom_agents
  alter column trading_focus       set default array['MOMENTUM']::text[],
  alter column information_focus   set default array['PRICE_ACTION', 'MOMENTUM', 'VOLUME']::text[],
  alter column news_preference     set default 'CONSIDER',
  alter column social_sentiment    set default true,
  alter column onchain_activity    set default false,
  alter column whale_movements     set default false,
  alter column decision_behaviors  set default array['TRADE_SELECTIVELY', 'WAIT_CONFIRMATION']::text[],
  alter column custom_instructions set default '';

alter table public.custom_agents
  alter column trading_focus       set not null,
  alter column information_focus   set not null,
  alter column news_preference     set not null,
  alter column social_sentiment    set not null,
  alter column onchain_activity    set not null,
  alter column whale_movements     set not null,
  alter column decision_behaviors  set not null,
  alter column custom_instructions set not null;


-- 3. Value constraints, matching the Zod enums in src/lib/custom-agents.ts. ---
--    Dropped first so re-running cannot fail on an existing constraint.

alter table public.custom_agents
  drop constraint if exists custom_agents_focus_values,
  drop constraint if exists custom_agents_information_focus_values,
  drop constraint if exists custom_agents_news_preference,
  drop constraint if exists custom_agents_behavior_values,
  drop constraint if exists custom_agents_instructions_length;

alter table public.custom_agents
  add constraint custom_agents_focus_values check (trading_focus <@ array[
    'MOMENTUM', 'TREND_FOLLOWING', 'BREAKOUT', 'MEAN_REVERSION', 'SCALPING',
    'SWING_TRADING', 'VOLATILITY', 'VOLUME', 'LIQUIDITY', 'ORDER_FLOW', 'WHALE_ACTIVITY'
  ]),
  add constraint custom_agents_information_focus_values check (information_focus <@ array[
    'PRICE_ACTION', 'MOMENTUM', 'VOLUME', 'VOLATILITY', 'LIQUIDITY', 'ORDER_BOOK',
    'WHALE_ACTIVITY', 'SOCIAL_SENTIMENT', 'NEWS', 'MACRO_EVENTS', 'TECHNICAL_INDICATORS', 'MARKET_STRUCTURE'
  ]),
  add constraint custom_agents_news_preference check (news_preference in ('IGNORE', 'CONSIDER', 'PRIORITIZE')),
  add constraint custom_agents_behavior_values check (decision_behaviors <@ array[
    'HIGH_CONFIDENCE', 'TRADE_FREQUENTLY', 'TRADE_SELECTIVELY', 'WAIT_CONFIRMATION', 'REACT_QUICKLY'
  ]),
  add constraint custom_agents_instructions_length check (char_length(custom_instructions) <= 600);


-- 4. Drop the PostgREST schema cache that produced PGRST204. ------------------

notify pgrst, 'reload schema';


-- Verify (expects 16 rows, no NULL is_nullable surprises):
--   select column_name, data_type, is_nullable, column_default
--   from information_schema.columns
--   where table_schema = 'public' and table_name = 'custom_agents'
--   order by ordinal_position;

-- END 202608180001_align_custom_agents_schema.sql

==============================================================================
-- BEGIN 202608180002_profile_settings(1).sql
==============================================================================

-- ============================================================================
-- Profile identity fields + user_settings workspace preferences
-- ============================================================================
--
-- Extends public.profiles with the editable identity fields the profile editor
-- needs, and adds public.user_settings for workspace preferences. Both are
-- owned by the authenticated auth.uid() and protected by RLS.
--
-- Reuses the existing conventions:
--   * public.set_aura_updated_at() trigger (202608150002_wallet_accounts.sql)
--   * avatar styles match CUSTOM_AGENT_AVATAR_STYLES in src/lib/custom-agents.ts
--   * strategy / behavior values match the Zod enums in src/lib/custom-agents.ts
--
-- Idempotent: safe to run more than once.
-- ============================================================================


-- 1. profiles: editable identity fields ---------------------------------------

alter table public.profiles
  add column if not exists username     text,
  add column if not exists bio          text not null default '',
  add column if not exists avatar_style text,
  add column if not exists timezone     text not null default 'UTC',
  add column if not exists language     text not null default 'en';

-- Converge columns that may already exist without the declared default/NOT NULL.
update public.profiles set bio      = ''    where bio      is null;
update public.profiles set timezone = 'UTC' where timezone is null;
update public.profiles set language = 'en'  where language is null;

alter table public.profiles
  alter column bio      set default '',
  alter column timezone set default 'UTC',
  alter column language set default 'en';

alter table public.profiles
  alter column bio      set not null,
  alter column timezone set not null,
  alter column language set not null;

alter table public.profiles
  drop constraint if exists profiles_username_format,
  drop constraint if exists profiles_bio_length,
  drop constraint if exists profiles_avatar_style,
  drop constraint if exists profiles_timezone_length,
  drop constraint if exists profiles_language_format;

alter table public.profiles
  add constraint profiles_username_format check (username is null or username ~ '^[a-z0-9_]{3,20}$'),
  add constraint profiles_bio_length check (char_length(bio) <= 240),
  add constraint profiles_avatar_style check (avatar_style is null or avatar_style in ('PULSE', 'ORBIT', 'PRISM', 'MONOLITH')),
  add constraint profiles_timezone_length check (char_length(timezone) between 1 and 64),
  add constraint profiles_language_format check (language ~ '^[a-z]{2}(-[A-Z]{2})?$');

-- Usernames are stored lower-cased by the API, so a plain unique index is
-- already case-insensitive. Partial: NULL usernames stay unconstrained.
create unique index if not exists profiles_username_key
on public.profiles (username) where username is not null;


-- 2. user_settings: workspace preferences -------------------------------------

create table if not exists public.user_settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles(id) on delete cascade,
  trading_mode          text    not null default 'DEMO',
  risk_preference       text    not null default 'BALANCED',
  default_strategy      text    not null default 'MOMENTUM',
  decision_behavior     text    not null default 'TRADE_SELECTIVELY',
  notify_battle_results boolean not null default true,
  notify_battle_started boolean not null default true,
  notify_agent_events   boolean not null default true,
  notify_pnl            boolean not null default true,
  notify_system         boolean not null default true,
  timezone              text    not null default 'UTC',
  language              text    not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_settings_trading_mode check (trading_mode in ('DEMO', 'REAL')),
  constraint user_settings_risk check (risk_preference in ('CONSERVATIVE', 'BALANCED', 'AGGRESSIVE')),
  constraint user_settings_strategy check (default_strategy in (
    'MOMENTUM', 'NEWS_SENTIMENT', 'STATISTICAL', 'ONCHAIN', 'LIQUIDITY', 'ANOMALY'
  )),
  constraint user_settings_behavior check (decision_behavior in (
    'HIGH_CONFIDENCE', 'TRADE_FREQUENTLY', 'TRADE_SELECTIVELY', 'WAIT_CONFIRMATION', 'REACT_QUICKLY'
  )),
  constraint user_settings_timezone_length check (char_length(timezone) between 1 and 64),
  constraint user_settings_language_format check (language ~ '^[a-z]{2}(-[A-Z]{2})?$')
);

create index if not exists user_settings_user_id_idx on public.user_settings(user_id);

drop trigger if exists user_settings_set_updated_at on public.user_settings;
create trigger user_settings_set_updated_at
before update on public.user_settings
for each row execute function public.set_aura_updated_at();


-- 3. RLS: a user may only ever touch their own settings row -------------------

alter table public.user_settings enable row level security;

drop policy if exists "user_settings_select_own" on public.user_settings;
create policy "user_settings_select_own" on public.user_settings
for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "user_settings_insert_own" on public.user_settings;
create policy "user_settings_insert_own" on public.user_settings
for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "user_settings_update_own" on public.user_settings;
create policy "user_settings_update_own" on public.user_settings
for update to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "user_settings_delete_own" on public.user_settings;
create policy "user_settings_delete_own" on public.user_settings
for delete to authenticated using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.user_settings to authenticated;


-- 4. Demo balance reset, scoped to the caller ---------------------------------
--
-- security definer so it can write demo_accounts, but it derives the target row
-- from auth.uid() only: it is not possible to reset another user's balance.
-- Resets virtual capital and P&L; the competitive record (battles/wins/losses)
-- and battle history are intentionally preserved.

create or replace function public.reset_demo_balance()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  update public.demo_accounts
  set current_balance = starting_balance,
      realized_pnl = 0,
      unrealized_pnl = 0
  where user_id = v_user_id;

  if not found then
    raise exception 'Demo account not found';
  end if;
end;
$$;

revoke all on function public.reset_demo_balance() from public;
grant execute on function public.reset_demo_balance() to authenticated;


-- 5. Backfill a settings row for existing accounts ----------------------------

insert into public.user_settings (user_id)
select id from public.profiles
on conflict (user_id) do nothing;


notify pgrst, 'reload schema';

-- END 202608180002_profile_settings(1).sql

==============================================================================
-- BEGIN 202608180003_profile_avatar_upload.sql
==============================================================================

-- ============================================================================
-- Profile photo upload: profiles.avatar_url + profile-avatars storage policies
-- ============================================================================
--
-- Adds the column the profile editor writes after uploading an image to the
-- profile-avatars storage bucket, and scopes that bucket so an authenticated
-- user can only manage files inside their own <auth.uid()>/ folder.
--
-- avatar_url stays nullable on purpose: a null value keeps the existing AURA
-- avatar_style fallback (CUSTOM_AGENT_AVATAR_STYLES in src/lib/custom-agents.ts).
--
-- Reuses the existing conventions from 202608150002_wallet_accounts.sql and
-- 202608180002_profile_settings.sql: named "<table>_<action>_own" policies that
-- compare (select auth.uid()) against the owning column.
--
-- Idempotent: safe to run more than once.
-- ============================================================================


-- 1. profiles.avatar_url -------------------------------------------------------

alter table public.profiles
  add column if not exists avatar_url text;

alter table public.profiles
  drop constraint if exists profiles_avatar_url_length;

alter table public.profiles
  add constraint profiles_avatar_url_length
  check (avatar_url is null or char_length(avatar_url) between 1 and 512);


-- 2. profile-avatars bucket ----------------------------------------------------
--
-- Public read so every avatar surface can render the stored public URL directly.
-- The size limit and mime list mirror src/lib/profile-avatar.ts, so the database
-- rejects exactly what the client-side validation rejects.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-avatars',
  'profile-avatars',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do update
set public             = true,
    file_size_limit    = 5242880,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'image/gif'];


-- 3. Storage RLS: a user may only manage their own <auth.uid()>/ folder --------
--
-- The first path segment must equal the authenticated user id, so an upload,
-- overwrite or delete aimed at another user's folder is refused by Postgres
-- regardless of what the client sends.

drop policy if exists "profile_avatars_read_public" on storage.objects;
create policy "profile_avatars_read_public" on storage.objects
for select using (bucket_id = 'profile-avatars');

drop policy if exists "profile_avatars_insert_own" on storage.objects;
create policy "profile_avatars_insert_own" on storage.objects
for insert to authenticated
with check (
  bucket_id = 'profile-avatars'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "profile_avatars_update_own" on storage.objects;
create policy "profile_avatars_update_own" on storage.objects
for update to authenticated
using (
  bucket_id = 'profile-avatars'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'profile-avatars'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "profile_avatars_delete_own" on storage.objects;
create policy "profile_avatars_delete_own" on storage.objects
for delete to authenticated
using (
  bucket_id = 'profile-avatars'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);


notify pgrst, 'reload schema';

-- END 202608180003_profile_avatar_upload.sql

==============================================================================
-- BEGIN 202608180004_market_watchlist(1).sql
==============================================================================

-- ============================================================================
-- market_watchlist — per-user saved OKX SPOT instruments
-- ============================================================================
--
-- Stores ONLY the instrument id a user chose to follow. It deliberately stores
-- no price, no 24h change and no volume: live quotes always come from the OKX
-- Exchange API at read time, so this table can never become a source of stale
-- or fabricated market data.
--
-- Reuses the existing conventions:
--   * ownership via auth.uid() against public.profiles(id)
--   * RLS policies shaped like user_settings (202608180002_profile_settings.sql)
--
-- Idempotent: safe to run more than once.
-- ============================================================================


create table if not exists public.market_watchlist (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  -- OKX SPOT instrument id, e.g. 'BTC-USDT'. Uppercase, base-quote.
  inst_id text not null,
  created_at timestamptz not null default now(),
  constraint market_watchlist_inst_id_format
    check (inst_id ~ '^[A-Z0-9]{1,20}-[A-Z0-9]{1,20}$'),
  constraint market_watchlist_unique_per_user unique (user_id, inst_id)
);

comment on table public.market_watchlist is
  'User-selected OKX SPOT instruments. Ids only — live prices are never stored here.';

create index if not exists market_watchlist_user_id_idx
  on public.market_watchlist(user_id);


-- RLS: a user may only ever see or change their own rows ----------------------

alter table public.market_watchlist enable row level security;

drop policy if exists "market_watchlist_select_own" on public.market_watchlist;
create policy "market_watchlist_select_own" on public.market_watchlist
for select to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "market_watchlist_insert_own" on public.market_watchlist;
create policy "market_watchlist_insert_own" on public.market_watchlist
for insert to authenticated with check ((select auth.uid()) = user_id);

drop policy if exists "market_watchlist_delete_own" on public.market_watchlist;
create policy "market_watchlist_delete_own" on public.market_watchlist
for delete to authenticated using ((select auth.uid()) = user_id);

-- No update policy: a watchlist entry is added or removed, never edited.

grant select, insert, delete on public.market_watchlist to authenticated;


notify pgrst, 'reload schema';

-- END 202608180004_market_watchlist(1).sql

==============================================================================
-- BEGIN 202608190001_username_unique_case_insensitive.sql
==============================================================================

-- ============================================================================
-- Usernames: one canonical form, globally unique, enforced by the database
-- ============================================================================
--
-- 202608180002_profile_settings.sql made usernames unique with a plain index on
-- (username) and relied on the API lower-casing every value first. That holds
-- only for as long as every writer remembers to normalize, so this migration
-- moves both halves of the guarantee into the database. The rules below apply
-- uniformly to every row in public.profiles; no name is treated specially.
--
--   * normalize_username() defines the canonical form -- trim, drop a leading
--     @, lower-case, blank becomes NULL -- and a BEFORE trigger applies it to
--     every insert and update, so the API, the SQL console and any service-role
--     script all store the same thing.
--   * profiles_username_lower_key is unique on lower(username), so no two
--     profiles can hold names that differ only by case, even if a writer skips
--     the normalization. This is what makes the guarantee authoritative rather
--     than advisory, and what turns a lost race into a plain 23505 for the API
--     instead of a duplicate.
--   * is_username_available() lets the profile editor probe any name. The
--     profiles_select_own policy hides other users' rows, so a normal query can
--     never see that a name is taken; this function checks every profile but
--     returns only a boolean, and ignores the caller's own row so a user editing
--     their profile keeps the username they already own.
--
-- Existing usernames are left exactly as they are: profiles_username_format has
-- restricted the column to ^[a-z0-9_]{3,20}$ since it was added, so every stored
-- value is already canonical and lower(username) = username for every row. No
-- row is rewritten by this migration.
--
-- Idempotent: safe to run more than once.
-- ============================================================================


-- 1. The canonical form, defined once -----------------------------------------

create or replace function public.normalize_username(p_username text)
returns text
language sql
immutable
as $$
  select nullif(lower(btrim(ltrim(btrim(coalesce(p_username, '')), '@'))), '');
$$;

comment on function public.normalize_username(text) is
  'Canonical username form: trim, strip leading @, lower-case, blank -> NULL. '
  'Mirrored by normalizeUsername() in src/lib/account.ts.';

create or replace function public.apply_username_normalization()
returns trigger
language plpgsql
as $$
begin
  new.username := public.normalize_username(new.username);
  return new;
end;
$$;

drop trigger if exists profiles_normalize_username on public.profiles;
create trigger profiles_normalize_username
before insert or update on public.profiles
for each row execute function public.apply_username_normalization();


-- 2. Case-insensitive uniqueness, for every username --------------------------

-- Report any pre-existing collision by name instead of failing with a bare
-- index error. Cannot trigger on a database that already has
-- profiles_username_format, but a partially migrated one could hold two rows
-- that differ only by case.
do $$
declare
  v_conflicts text;
begin
  select string_agg(handle, ', ' order by handle)
  into v_conflicts
  from (
    select public.normalize_username(username) as handle
    from public.profiles
    where username is not null
    group by public.normalize_username(username)
    having count(*) > 1
  ) collisions;

  if v_conflicts is not null then
    raise exception
      'Cannot enforce case-insensitive usernames: held by more than one profile: %. Resolve these rows, then re-run this migration.',
      v_conflicts;
  end if;
end;
$$;

create unique index if not exists profiles_username_lower_key
on public.profiles (lower(username)) where username is not null;

-- Redundant now: identical usernames necessarily share a lower(username), so
-- the index above rejects everything this one did.
drop index if exists public.profiles_username_key;


-- 3. Availability probe, readable without exposing other profiles -------------
--
-- security definer so it can see rows that profiles_select_own hides, but it
-- returns a single boolean and takes the excluded row from auth.uid() only, so
-- it cannot be used to read another user's profile or to hide a taken name.

create or replace function public.is_username_available(p_username text)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select not exists (
    select 1
    from public.profiles
    where username is not null
      and lower(username) = public.normalize_username(p_username)
      -- The caller already owns their own username: keeping it while editing the
      -- rest of the profile, or reclaiming it after clearing the field, is not a
      -- collision.
      and id is distinct from auth.uid()
  );
$$;

comment on function public.is_username_available(text) is
  'True when the normalized username is free for the calling user. Advisory: '
  'profiles_username_lower_key is the authority.';

revoke all on function public.is_username_available(text) from public;
grant execute on function public.is_username_available(text) to authenticated;


notify pgrst, 'reload schema';

-- END 202608190001_username_unique_case_insensitive.sql

==============================================================================
-- BEGIN 202608190002_leaderboard_from_persisted_battles(1).sql
==============================================================================

-- ============================================================================
-- Leaderboard from persisted battles instead of process memory
-- ============================================================================
--
-- /api/leaderboard was built from lib/store.ts, a module-level in-memory Map.
-- That made every ranking disappear on restart and, on serverless, differ per
-- instance: the league a user saw depended on which process answered. Battles
-- were already persisted to public.user_battles and settlement counters to
-- public.demo_accounts, so the durable data existed -- the route just never read
-- it.
--
-- Both functions below are security definer because a league is inherently
-- cross-user and every relevant table is owner-scoped by RLS
-- (user_battles_select_own, demo_accounts_select_own, profiles_select_own). A
-- caller's own token can therefore never see anyone else's row, and aggregating
-- in the API with the caller's client would always return a league of one.
--
-- What they expose is deliberately narrow:
--   * leaderboard_humans returns an ANONYMIZED identity -- 'wallet_' plus the
--     last 8 characters of the uuid, the same shape the previous route emitted
--     (src/components/landing-live.tsx matches on it with endsWith). No wallet
--     address, no display name, no username, no raw uuid.
--   * leaderboard_agents returns only per-agent totals for the six built-in
--     specialists. Private custom agents are excluded, matching the existing
--     rule that they derive performance from their owner's own history.
--
-- Neither function invents a number. An agent or user with no settled battle
-- simply does not appear, and the API reports zeros rather than a sample record.
--
-- Idempotent: safe to run more than once.
-- ============================================================================


-- 1. Only settled battles count toward a league ---------------------------------
--
-- settlement_applied is the flag the finish route sets exactly once, under the
-- row lock taken by settle_wallet_battle, after a real OKX exit price produced a
-- real result. It is the precise marker for "this battle counted".

create index if not exists user_battles_settled_agent_idx
on public.user_battles ((battle->>'agentId'))
where (battle->>'settlement_applied') = 'true';


-- 2. Human league ---------------------------------------------------------------
--
-- Reads the counters settle_wallet_battle maintains transactionally, and the
-- reputation_score it derives, rather than recomputing them from the battle
-- JSONB. Those counters ARE the record of completed battles: nothing else
-- increments them, and they move in the same transaction as the settlement that
-- caused them.
--
-- Rates are intentionally left to the caller so the existing formulas in
-- src/app/api/leaderboard/route.ts remain the single definition.

create or replace function public.leaderboard_humans(p_limit integer default 50)
returns table (
  user_id            text,
  realized_pnl       numeric,
  wins               integer,
  losses             integer,
  valid_challenges   integer,
  invalid_challenges integer,
  reputation_score   integer
)
language sql
security definer
set search_path = public
stable
as $$
  select
    'wallet_' || right(account.user_id::text, 8),
    account.realized_pnl,
    account.wins,
    account.losses,
    account.valid_challenges,
    account.invalid_challenges,
    profile.reputation_score
  from public.demo_accounts account
  join public.profiles profile on profile.id = account.user_id
  where account.total_battles > 0 or account.wins > 0 or account.losses > 0
  order by profile.reputation_score desc, account.realized_pnl desc
  limit greatest(1, least(coalesce(p_limit, 50), 200));
$$;

comment on function public.leaderboard_humans(integer) is
  'Cross-user human league from persisted settlement counters. Identity is '
  'anonymized to wallet_<last 8 of uuid>; no address, name or raw id is exposed.';

revoke all on function public.leaderboard_humans(integer) from public;
grant execute on function public.leaderboard_humans(integer) to anon, authenticated;


-- 3. Built-in agent league ------------------------------------------------------
--
-- Derived by aggregating every owner's settled battles, because no counter table
-- for public agent records has ever existed. Deriving also means the totals
-- cannot drift from the battles that produced them.
--
-- Winner semantics match src/lib/battle/engine.ts computeWinner(): 'AI' is an
-- agent win, 'HUMAN' an agent loss, 'DRAW' neither. Challenge accounting matches
-- the finish route: a challenge counts as valid when its recalculation says so,
-- and every other challenge counts as successfully defended.

create or replace function public.leaderboard_agents()
returns table (
  agent_id            text,
  wins                integer,
  losses              integer,
  realized_pnl        numeric,
  valid_challenges    integer,
  defended_challenges integer
)
language sql
security definer
set search_path = public
stable
as $$
  with settled as (
    select
      record.battle->>'agentId' as agent_id,
      record.battle->>'winner'  as winner,
      coalesce((record.battle->>'ai_pnl')::numeric, 0) as ai_pnl,
      (
        select count(*)
        from jsonb_array_elements(coalesce(record.battle->'challenges', '[]'::jsonb)) as challenge
        where (challenge->'recalculation'->>'materiallyValid')::boolean is true
      ) as valid_challenges,
      (
        select count(*)
        from jsonb_array_elements(coalesce(record.battle->'challenges', '[]'::jsonb)) as challenge
        where (challenge->'recalculation'->>'materiallyValid')::boolean is not true
      ) as defended_challenges
    from public.user_battles record
    where coalesce((record.battle->>'settlement_applied')::boolean, false)
      -- Private custom agents stay out of the public league.
      and coalesce(record.battle->>'agentId', 'custom') <> 'custom'
  )
  select
    settled.agent_id,
    sum(case when settled.winner = 'AI' then 1 else 0 end)::integer,
    sum(case when settled.winner = 'HUMAN' then 1 else 0 end)::integer,
    round(sum(settled.ai_pnl), 4),
    sum(settled.valid_challenges)::integer,
    sum(settled.defended_challenges)::integer
  from settled
  group by settled.agent_id;
$$;

comment on function public.leaderboard_agents() is
  'Public per-agent totals aggregated from every owner''s settled battles. '
  'Built-in specialists only; private custom agents are excluded.';

revoke all on function public.leaderboard_agents() from public;
grant execute on function public.leaderboard_agents() to anon, authenticated;


notify pgrst, 'reload schema';

-- END 202608190002_leaderboard_from_persisted_battles(1).sql

==============================================================================
-- BEGIN 202608200001_settlement_first_settlement_wins.sql
==============================================================================

-- First settlement wins.
--
-- 202608150002_wallet_accounts.sql made settle_wallet_battle idempotent for the
-- MONEY (the row lock plus the settlement_applied check meant an account could
-- never be credited twice), but its already-settled branch still ran
--   update public.user_battles set battle = p_battle
-- so a second request rewrote the stored exit price, P&L, direction and winner
-- while the balance, win/loss counters and reputation stayed with the FIRST
-- settlement. Two browser tabs auto-settling the same battle was enough to
-- publish a result the account had never been credited against.
--
-- This migration makes the stored result canonical from the first settlement on:
--   * the already-settled branch returns the stored battle untouched
--   * settlement_applied is stamped by this function, inside the same
--     transaction that credits the account, so the flag cannot be true without
--     the credit having happened
--   * the function returns { applied, battle } so the caller publishes the
--     canonical stored battle rather than its own draft
--
-- The return type changes from void to jsonb, so the old signature is dropped
-- first. The argument list is unchanged.

drop function if exists public.settle_wallet_battle(jsonb, numeric, text, integer, integer);

create function public.settle_wallet_battle(
  p_battle jsonb,
  p_human_pnl numeric,
  p_winner text,
  p_valid_challenges integer,
  p_invalid_challenges integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle_id text := p_battle->>'id';
  v_existing jsonb;
  v_settled jsonb;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select battle into v_existing
  from public.user_battles
  where id = v_battle_id and owner_id = v_user_id
  for update;

  if v_existing is null then
    raise exception 'Battle not found';
  end if;

  -- Already settled: the first settlement is canonical. The stored exit price,
  -- P&L, winner, direction and settlement flag are returned untouched so a
  -- concurrent or retried request cannot rewrite a credited result.
  if coalesce((v_existing->>'settlement_applied')::boolean, false) then
    return jsonb_build_object('applied', false, 'battle', v_existing);
  end if;

  -- The flag is stamped here, not by the caller, so it is written by the same
  -- transaction that credits the account.
  v_settled := jsonb_set(p_battle, '{settlement_applied}', 'true'::jsonb, true);

  update public.demo_accounts
  set
    realized_pnl = realized_pnl + p_human_pnl,
    current_balance = current_balance + p_human_pnl,
    total_battles = total_battles + 1,
    wins = wins + case when p_winner = 'HUMAN' then 1 else 0 end,
    losses = losses + case when p_winner = 'AI' then 1 else 0 end,
    valid_challenges = valid_challenges + p_valid_challenges,
    invalid_challenges = invalid_challenges + p_invalid_challenges
  where user_id = v_user_id;

  update public.profiles
  set reputation_score = round(
    1000
    + (select realized_pnl * 4 from public.demo_accounts where user_id = v_user_id)
    + (select wins * 25 from public.demo_accounts where user_id = v_user_id)
    + (select valid_challenges * 15 from public.demo_accounts where user_id = v_user_id)
  )
  where id = v_user_id;

  update public.user_battles
  set battle = v_settled
  where id = v_battle_id and owner_id = v_user_id;

  return jsonb_build_object('applied', true, 'battle', v_settled);
end;
$$;

revoke all on function public.settle_wallet_battle(jsonb, numeric, text, integer, integer) from public;
grant execute on function public.settle_wallet_battle(jsonb, numeric, text, integer, integer) to authenticated;

-- END 202608200001_settlement_first_settlement_wins.sql

==============================================================================
-- BEGIN 202608210001_aura_withdrawals(1).sql
==============================================================================

-- AURA rewards -> X Layer Testnet USDT redemption.
--
-- The demo economy is denominated in AURA. `demo_accounts.current_balance` IS
-- the persisted AURA balance: it starts at the 1,000 AURA grant and is credited
-- or debited by public.settle_wallet_battle on every battle settlement, so
-- battle rewards already feed it and no second balance is introduced here.
--
-- This migration adds the redemption side of that economy:
--   * public.withdrawals  — the durable record of every redemption attempt
--   * request_aura_withdrawal  — reserves (debits) AURA and opens a PENDING row
--   * mark_aura_withdrawal_sending / record tx hash
--   * complete_aura_withdrawal  — COMPLETED with the real transaction hash
--   * fail_aura_withdrawal      — FAILED and restores the reserved AURA
--
-- Money rules enforced HERE rather than in the route, so they hold even if a
-- caller misbehaves:
--   1. ownership comes from auth.uid(); the user id is never an argument
--   2. the destination must equal the profile's verified wallet address
--   3. the AURA is debited inside the same transaction that opens the row, under
--      a row lock, so a balance can never be spent twice
--   4. at most one PENDING/SENDING withdrawal per account (partial unique index
--      plus an explicit check), so a double-submit cannot pay out twice
--   5. a refund is only ever applied to a row that is still PENDING/SENDING, so
--      a retried failure cannot credit the same AURA twice
--
-- The USDT transfer itself is signed server-side outside the database. The
-- treasury key is never stored in, or reachable from, Postgres or the browser.

-- 1. Lifetime redemption counter -------------------------------------------

alter table public.demo_accounts
  add column if not exists aura_withdrawn_total numeric(18, 4) not null default 0;

comment on column public.demo_accounts.aura_withdrawn_total is
  'Lifetime AURA redeemed for X Layer Testnet USDT. Only decreases when a failed payout is refunded.';


-- 2. Withdrawal records ----------------------------------------------------

create table if not exists public.withdrawals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  -- AURA debited from demo_accounts.current_balance for this redemption.
  aura_amount numeric(18, 4) not null,
  -- USDT (testnet) the treasury was asked to send: aura_amount / 1000.
  usdt_amount numeric(18, 6) not null,
  destination_address text not null,
  chain_id integer not null,
  token_address text not null,
  status text not null default 'PENDING',
  tx_hash text,
  explorer_url text,
  error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sent_at timestamptz,
  completed_at timestamptz,
  failed_at timestamptz,
  constraint withdrawals_aura_minimum check (aura_amount >= 1000),
  constraint withdrawals_usdt_positive check (usdt_amount > 0),
  constraint withdrawals_destination_format check (destination_address ~ '^0x[0-9a-f]{40}$'),
  constraint withdrawals_token_format check (token_address ~ '^0x[0-9a-f]{40}$'),
  constraint withdrawals_status_values check (status in ('PENDING', 'SENDING', 'COMPLETED', 'FAILED')),
  -- A completed redemption must carry the real transaction hash. There is no
  -- state in which this table can claim success without one.
  constraint withdrawals_completed_needs_tx check (status <> 'COMPLETED' or tx_hash is not null)
);

create index if not exists withdrawals_user_created_idx
on public.withdrawals(user_id, created_at desc);

-- One in-flight redemption per account. This is the database-level guarantee
-- behind "prevent duplicate/concurrent withdrawals".
create unique index if not exists withdrawals_one_in_flight_per_user
on public.withdrawals(user_id)
where status in ('PENDING', 'SENDING');

-- A broadcast transaction can only ever be recorded against one withdrawal, so
-- the same payout cannot be replayed into a second completed record.
create unique index if not exists withdrawals_tx_hash_key
on public.withdrawals(tx_hash)
where tx_hash is not null;

drop trigger if exists withdrawals_set_updated_at on public.withdrawals;
create trigger withdrawals_set_updated_at
before update on public.withdrawals
for each row execute function public.set_aura_updated_at();

alter table public.withdrawals enable row level security;

-- Read-only for the owner. Every write goes through the security-definer
-- functions below, so a browser token cannot invent, edit or delete a record.
drop policy if exists "withdrawals_select_own" on public.withdrawals;
create policy "withdrawals_select_own" on public.withdrawals
for select to authenticated using ((select auth.uid()) = user_id);

grant select on public.withdrawals to authenticated;


-- 3. Reserve AURA and open the record -------------------------------------

create or replace function public.request_aura_withdrawal(
  p_aura_amount numeric,
  p_destination text,
  p_chain_id integer,
  p_token_address text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_destination text := lower(trim(p_destination));
  v_token text := lower(trim(p_token_address));
  v_wallet text;
  v_balance numeric;
  v_usdt numeric;
  v_in_flight uuid;
  v_row public.withdrawals;
begin
  if v_user_id is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if p_aura_amount is null or p_aura_amount <> trunc(p_aura_amount) then
    raise exception 'AMOUNT_NOT_WHOLE';
  end if;
  if p_aura_amount < 1000 then
    raise exception 'AMOUNT_BELOW_MINIMUM';
  end if;
  if v_destination !~ '^0x[0-9a-f]{40}$' then
    raise exception 'DESTINATION_INVALID';
  end if;
  if v_token !~ '^0x[0-9a-f]{40}$' then
    raise exception 'TOKEN_INVALID';
  end if;
  if p_chain_id is null or p_chain_id <= 0 then
    raise exception 'CHAIN_INVALID';
  end if;

  -- The destination is the wallet this account was created from and verified
  -- against, read from the server side. A request can never redirect a payout.
  select wallet_address into v_wallet from public.profiles where id = v_user_id;
  if v_wallet is null then
    raise exception 'PROFILE_REQUIRED';
  end if;
  if v_destination <> lower(v_wallet) then
    raise exception 'DESTINATION_MISMATCH';
  end if;

  -- Row lock first: balance check and debit have to be one indivisible step or
  -- two concurrent requests could both pass the check.
  select current_balance into v_balance
  from public.demo_accounts
  where user_id = v_user_id
  for update;
  if v_balance is null then
    raise exception 'ACCOUNT_REQUIRED';
  end if;

  select id into v_in_flight
  from public.withdrawals
  where user_id = v_user_id and status in ('PENDING', 'SENDING')
  limit 1;
  if v_in_flight is not null then
    raise exception 'WITHDRAWAL_IN_FLIGHT';
  end if;

  if v_balance < p_aura_amount then
    raise exception 'INSUFFICIENT_AURA';
  end if;

  -- Truncated, never rounded up: the payout can never exceed the AURA debited.
  v_usdt := trunc(p_aura_amount / 1000.0, 6);
  if v_usdt <= 0 then
    raise exception 'AMOUNT_BELOW_MINIMUM';
  end if;

  update public.demo_accounts
  set current_balance = current_balance - p_aura_amount,
      aura_withdrawn_total = aura_withdrawn_total + p_aura_amount
  where user_id = v_user_id;

  insert into public.withdrawals (
    user_id, aura_amount, usdt_amount, destination_address, chain_id, token_address, status
  )
  values (
    v_user_id, p_aura_amount, v_usdt, v_destination, p_chain_id, v_token, 'PENDING'
  )
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke all on function public.request_aura_withdrawal(numeric, text, integer, text) from public;
grant execute on function public.request_aura_withdrawal(numeric, text, integer, text) to authenticated;


-- 4. Mark as sending / record the broadcast hash ---------------------------

create or replace function public.mark_aura_withdrawal_sending(
  p_id uuid,
  p_tx_hash text default null,
  p_explorer_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_status text;
  v_row public.withdrawals;
begin
  if v_user_id is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  select status into v_status
  from public.withdrawals
  where id = p_id and user_id = v_user_id
  for update;
  if v_status is null then
    raise exception 'WITHDRAWAL_NOT_FOUND';
  end if;
  if v_status not in ('PENDING', 'SENDING') then
    raise exception 'WITHDRAWAL_NOT_IN_FLIGHT';
  end if;
  if p_tx_hash is not null and p_tx_hash !~ '^0x[0-9a-fA-F]{64}$' then
    raise exception 'TX_HASH_INVALID';
  end if;

  update public.withdrawals
  set status = 'SENDING',
      tx_hash = coalesce(p_tx_hash, tx_hash),
      explorer_url = coalesce(p_explorer_url, explorer_url),
      sent_at = coalesce(sent_at, now())
  where id = p_id and user_id = v_user_id
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke all on function public.mark_aura_withdrawal_sending(uuid, text, text) from public;
grant execute on function public.mark_aura_withdrawal_sending(uuid, text, text) to authenticated;


-- 5. Complete with the real transaction hash ------------------------------

create or replace function public.complete_aura_withdrawal(
  p_id uuid,
  p_tx_hash text,
  p_explorer_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_existing public.withdrawals;
  v_row public.withdrawals;
begin
  if v_user_id is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if p_tx_hash is null or p_tx_hash !~ '^0x[0-9a-fA-F]{64}$' then
    raise exception 'TX_HASH_INVALID';
  end if;

  select * into v_existing
  from public.withdrawals
  where id = p_id and user_id = v_user_id
  for update;
  if v_existing.id is null then
    raise exception 'WITHDRAWAL_NOT_FOUND';
  end if;

  -- Idempotent for the same transaction: a retried confirmation returns the
  -- stored record instead of writing a second completion.
  if v_existing.status = 'COMPLETED' then
    if lower(v_existing.tx_hash) <> lower(p_tx_hash) then
      raise exception 'WITHDRAWAL_ALREADY_COMPLETED';
    end if;
    return to_jsonb(v_existing);
  end if;
  if v_existing.status = 'FAILED' then
    raise exception 'WITHDRAWAL_ALREADY_FAILED';
  end if;

  update public.withdrawals
  set status = 'COMPLETED',
      tx_hash = p_tx_hash,
      explorer_url = coalesce(p_explorer_url, explorer_url),
      error = null,
      sent_at = coalesce(sent_at, now()),
      completed_at = now()
  where id = p_id and user_id = v_user_id
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke all on function public.complete_aura_withdrawal(uuid, text, text) from public;
grant execute on function public.complete_aura_withdrawal(uuid, text, text) to authenticated;


-- 6. Fail and restore the reserved AURA -----------------------------------

create or replace function public.fail_aura_withdrawal(
  p_id uuid,
  p_error text,
  p_tx_hash text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_existing public.withdrawals;
  v_row public.withdrawals;
begin
  if v_user_id is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  select * into v_existing
  from public.withdrawals
  where id = p_id and user_id = v_user_id
  for update;
  if v_existing.id is null then
    raise exception 'WITHDRAWAL_NOT_FOUND';
  end if;
  if v_existing.status = 'COMPLETED' then
    raise exception 'WITHDRAWAL_ALREADY_COMPLETED';
  end if;

  -- Already refunded once. Returning the stored row keeps a retry harmless
  -- rather than crediting the same AURA a second time.
  if v_existing.status = 'FAILED' then
    return to_jsonb(v_existing);
  end if;

  update public.demo_accounts
  set current_balance = current_balance + v_existing.aura_amount,
      aura_withdrawn_total = greatest(aura_withdrawn_total - v_existing.aura_amount, 0)
  where user_id = v_user_id;

  update public.withdrawals
  set status = 'FAILED',
      error = left(coalesce(p_error, 'The USDT transfer failed.'), 400),
      tx_hash = coalesce(p_tx_hash, tx_hash),
      failed_at = now()
  where id = p_id and user_id = v_user_id
  returning * into v_row;

  return to_jsonb(v_row);
end;
$$;

revoke all on function public.fail_aura_withdrawal(uuid, text, text) from public;
grant execute on function public.fail_aura_withdrawal(uuid, text, text) to authenticated;


-- 7. Reset must not re-grant redeemed AURA --------------------------------
--
-- reset_demo_balance (202608180002) restored the full starting grant. Once AURA
-- can be redeemed for testnet USDT, that made the reset button an unlimited
-- faucet: redeem 1,000 AURA, reset, redeem again. The restored grant is now
-- reduced by whatever has already been redeemed, so a reset can return trading
-- capital but can never re-create value that was already paid out.

create or replace function public.reset_demo_balance()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  update public.demo_accounts
  set current_balance = greatest(starting_balance - aura_withdrawn_total, 0),
      realized_pnl = 0,
      unrealized_pnl = 0
  where user_id = v_user_id;

  if not found then
    raise exception 'Demo account not found';
  end if;
end;
$$;

revoke all on function public.reset_demo_balance() from public;
grant execute on function public.reset_demo_balance() to authenticated;

notify pgrst, 'reload schema';

-- END 202608210001_aura_withdrawals(1).sql

==============================================================================
-- BEGIN 202608210002_server_owned_withdrawal_mutations.sql
==============================================================================

-- Withdrawal writes are server-owned.
--
-- The browser may SELECT its own rows through RLS, but it must never be able to
-- reserve, complete, fail or refund a payout by calling an RPC directly. The
-- Next.js route authenticates the wallet and invokes these functions with the
-- service role, passing the authenticated user id explicitly.

drop function if exists public.request_aura_withdrawal(numeric, text, integer, text);
drop function if exists public.mark_aura_withdrawal_sending(uuid, text, text);
drop function if exists public.complete_aura_withdrawal(uuid, text, text);
drop function if exists public.fail_aura_withdrawal(uuid, text, text);

create function public.request_aura_withdrawal(
  p_user_id uuid,
  p_aura_amount numeric,
  p_destination text,
  p_chain_id integer,
  p_token_address text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_destination text := lower(trim(p_destination));
  v_token text := lower(trim(p_token_address));
  v_wallet text;
  v_balance numeric;
  v_usdt numeric;
  v_in_flight uuid;
  v_row public.withdrawals;
begin
  if p_user_id is null then raise exception 'AUTH_REQUIRED'; end if;
  if p_aura_amount is null or p_aura_amount <> trunc(p_aura_amount) then raise exception 'AMOUNT_NOT_WHOLE'; end if;
  if p_aura_amount < 1000 then raise exception 'AMOUNT_BELOW_MINIMUM'; end if;
  if v_destination !~ '^0x[0-9a-f]{40}$' then raise exception 'DESTINATION_INVALID'; end if;
  if v_token !~ '^0x[0-9a-f]{40}$' then raise exception 'TOKEN_INVALID'; end if;
  if p_chain_id is null or p_chain_id <= 0 then raise exception 'CHAIN_INVALID'; end if;

  select wallet_address into v_wallet from public.profiles where id = p_user_id;
  if v_wallet is null then raise exception 'PROFILE_REQUIRED'; end if;
  if v_destination <> lower(v_wallet) then raise exception 'DESTINATION_MISMATCH'; end if;

  select current_balance into v_balance
  from public.demo_accounts
  where user_id = p_user_id
  for update;
  if v_balance is null then raise exception 'ACCOUNT_REQUIRED'; end if;

  select id into v_in_flight
  from public.withdrawals
  where user_id = p_user_id and status in ('PENDING', 'SENDING')
  limit 1;
  if v_in_flight is not null then raise exception 'WITHDRAWAL_IN_FLIGHT'; end if;
  if v_balance < p_aura_amount then raise exception 'INSUFFICIENT_AURA'; end if;

  v_usdt := trunc(p_aura_amount / 1000.0, 6);
  update public.demo_accounts
  set current_balance = current_balance - p_aura_amount,
      aura_withdrawn_total = aura_withdrawn_total + p_aura_amount
  where user_id = p_user_id;

  insert into public.withdrawals (
    user_id, aura_amount, usdt_amount, destination_address, chain_id, token_address, status
  ) values (
    p_user_id, p_aura_amount, v_usdt, v_destination, p_chain_id, v_token, 'PENDING'
  ) returning * into v_row;
  return to_jsonb(v_row);
end;
$$;

create function public.mark_aura_withdrawal_sending(
  p_user_id uuid,
  p_id uuid,
  p_tx_hash text default null,
  p_explorer_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare v_status text; v_row public.withdrawals;
begin
  select status into v_status from public.withdrawals
  where id = p_id and user_id = p_user_id for update;
  if v_status is null then raise exception 'WITHDRAWAL_NOT_FOUND'; end if;
  if v_status not in ('PENDING', 'SENDING') then raise exception 'WITHDRAWAL_NOT_IN_FLIGHT'; end if;
  if p_tx_hash is not null and p_tx_hash !~ '^0x[0-9a-fA-F]{64}$' then raise exception 'TX_HASH_INVALID'; end if;
  update public.withdrawals set status = 'SENDING',
    tx_hash = coalesce(p_tx_hash, tx_hash), explorer_url = coalesce(p_explorer_url, explorer_url),
    sent_at = coalesce(sent_at, now())
  where id = p_id and user_id = p_user_id returning * into v_row;
  return to_jsonb(v_row);
end;
$$;

create function public.complete_aura_withdrawal(
  p_user_id uuid,
  p_id uuid,
  p_tx_hash text,
  p_explorer_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare v_existing public.withdrawals; v_row public.withdrawals;
begin
  if p_tx_hash is null or p_tx_hash !~ '^0x[0-9a-fA-F]{64}$' then raise exception 'TX_HASH_INVALID'; end if;
  select * into v_existing from public.withdrawals
  where id = p_id and user_id = p_user_id for update;
  if v_existing.id is null then raise exception 'WITHDRAWAL_NOT_FOUND'; end if;
  if v_existing.status = 'COMPLETED' then
    if lower(v_existing.tx_hash) <> lower(p_tx_hash) then raise exception 'WITHDRAWAL_ALREADY_COMPLETED'; end if;
    return to_jsonb(v_existing);
  end if;
  if v_existing.status = 'FAILED' then raise exception 'WITHDRAWAL_ALREADY_FAILED'; end if;
  update public.withdrawals set status = 'COMPLETED', tx_hash = p_tx_hash,
    explorer_url = coalesce(p_explorer_url, explorer_url), error = null,
    sent_at = coalesce(sent_at, now()), completed_at = now()
  where id = p_id and user_id = p_user_id returning * into v_row;
  return to_jsonb(v_row);
end;
$$;

create function public.fail_aura_withdrawal(
  p_user_id uuid,
  p_id uuid,
  p_error text,
  p_tx_hash text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare v_existing public.withdrawals; v_row public.withdrawals;
begin
  select * into v_existing from public.withdrawals
  where id = p_id and user_id = p_user_id for update;
  if v_existing.id is null then raise exception 'WITHDRAWAL_NOT_FOUND'; end if;
  if v_existing.status = 'COMPLETED' then raise exception 'WITHDRAWAL_ALREADY_COMPLETED'; end if;
  if v_existing.status = 'FAILED' then return to_jsonb(v_existing); end if;
  update public.demo_accounts set
    current_balance = current_balance + v_existing.aura_amount,
    aura_withdrawn_total = greatest(aura_withdrawn_total - v_existing.aura_amount, 0)
  where user_id = p_user_id;
  update public.withdrawals set status = 'FAILED',
    error = left(coalesce(p_error, 'The USDT transfer failed.'), 400),
    tx_hash = coalesce(p_tx_hash, tx_hash), failed_at = now()
  where id = p_id and user_id = p_user_id returning * into v_row;
  return to_jsonb(v_row);
end;
$$;

revoke all on function public.request_aura_withdrawal(uuid, numeric, text, integer, text) from public, authenticated;
revoke all on function public.mark_aura_withdrawal_sending(uuid, uuid, text, text) from public, authenticated;
revoke all on function public.complete_aura_withdrawal(uuid, uuid, text, text) from public, authenticated;
revoke all on function public.fail_aura_withdrawal(uuid, uuid, text, text) from public, authenticated;
grant execute on function public.request_aura_withdrawal(uuid, numeric, text, integer, text) to service_role;
grant execute on function public.mark_aura_withdrawal_sending(uuid, uuid, text, text) to service_role;
grant execute on function public.complete_aura_withdrawal(uuid, uuid, text, text) to service_role;
grant execute on function public.fail_aura_withdrawal(uuid, uuid, text, text) to service_role;

notify pgrst, 'reload schema';

-- END 202608210002_server_owned_withdrawal_mutations.sql

==============================================================================
-- BEGIN 202608220001_leveraged_battle_stake_reservation.sql
==============================================================================

-- Leveraged battles: atomic stake reservation and first-settlement-wins release.

-- Make older JSONB battle records compatible with the new canonical fields.
update public.user_battles
set battle = battle
  || jsonb_build_object(
    'leverage', coalesce((battle->>'leverage')::numeric, 1),
    'stake_reserved', coalesce((battle->>'stake_reserved')::boolean, false),
    'duration_seconds', coalesce(
      (battle->>'duration_seconds')::integer,
      ((battle->>'duration_minutes')::integer * 60),
      300
    ),
    'expires_at', coalesce(
      battle->>'expires_at',
      case
        when battle->>'started_at' is not null then
          to_char(
            ((battle->>'started_at')::timestamptz
              + make_interval(secs => coalesce(
                (battle->>'duration_seconds')::integer,
                ((battle->>'duration_minutes')::integer * 60),
                300
              ))),
            'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'
          )
        else null
      end
    )
  );

create or replace function public.start_wallet_battle(p_user_id uuid, p_battle jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_battle_id text := p_battle->>'id';
  v_existing jsonb;
  v_started jsonb;
  v_account public.demo_accounts%rowtype;
  v_stake numeric;
begin
  select battle into v_existing
  from public.user_battles
  where id = v_battle_id and owner_id = p_user_id
  for update;

  if v_existing is null then raise exception 'Battle not found'; end if;

  select * into v_account
  from public.demo_accounts
  where user_id = p_user_id
  for update;

  if v_account.user_id is null then raise exception 'AURA account not found'; end if;

  if v_existing->>'status' <> 'WAITING' then
    return jsonb_build_object('applied', false, 'battle', v_existing, 'account', to_jsonb(v_account));
  end if;

  if p_battle->>'human_direction' <> v_existing->>'human_direction'
    or p_battle->>'ai_direction' <> v_existing->>'ai_direction'
    or p_battle->>'human_amount' <> v_existing->>'human_amount'
    or p_battle->>'ai_amount' <> v_existing->>'ai_amount'
    or p_battle->>'leverage' <> v_existing->>'leverage'
    or p_battle->>'duration_seconds' <> v_existing->>'duration_seconds'
  then
    raise exception 'Battle parameters changed after creation';
  end if;

  v_stake := (v_existing->>'human_amount')::numeric;
  if v_stake < 0 or v_account.current_balance < v_stake then
    raise exception 'Insufficient AURA balance';
  end if;

  v_started := jsonb_set(p_battle, '{stake_reserved}', 'true'::jsonb, true);

  update public.demo_accounts
  set current_balance = current_balance - v_stake
  where user_id = p_user_id
  returning * into v_account;

  update public.user_battles
  set battle = v_started
  where id = v_battle_id and owner_id = p_user_id;

  return jsonb_build_object('applied', true, 'battle', v_started, 'account', to_jsonb(v_account));
end;
$$;

revoke all on function public.start_wallet_battle(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.start_wallet_battle(uuid, jsonb) to service_role;

drop function if exists public.settle_wallet_battle(jsonb, numeric, text, integer, integer);

create function public.settle_wallet_battle(
  p_user_id uuid,
  p_battle jsonb,
  p_human_pnl numeric,
  p_winner text,
  p_valid_challenges integer,
  p_invalid_challenges integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_battle_id text := p_battle->>'id';
  v_existing jsonb;
  v_settled jsonb;
  v_stake numeric;
  v_release numeric;
begin
  select battle into v_existing
  from public.user_battles
  where id = v_battle_id and owner_id = p_user_id
  for update;

  if v_existing is null then raise exception 'Battle not found'; end if;
  if coalesce((v_existing->>'settlement_applied')::boolean, false) then
    return jsonb_build_object('applied', false, 'battle', v_existing);
  end if;

  if p_battle->>'human_direction' <> v_existing->>'human_direction'
    or p_battle->>'ai_direction' <> v_existing->>'ai_direction'
    or p_battle->>'human_amount' <> v_existing->>'human_amount'
    or p_battle->>'ai_amount' <> v_existing->>'ai_amount'
    or p_battle->>'leverage' <> v_existing->>'leverage'
    or p_battle->>'entry_price' <> v_existing->>'entry_price'
    or p_battle->>'started_at' <> v_existing->>'started_at'
    or p_battle->>'expires_at' <> v_existing->>'expires_at'
  then
    raise exception 'Canonical battle parameters do not match';
  end if;

  v_stake := (v_existing->>'human_amount')::numeric;
  if p_human_pnl <> (p_battle->>'human_pnl')::numeric or p_human_pnl < -v_stake then
    raise exception 'Invalid battle P&L';
  end if;

  v_release := case when coalesce((v_existing->>'stake_reserved')::boolean, false) then v_stake else 0 end;
  v_settled := jsonb_set(p_battle, '{settlement_applied}', 'true'::jsonb, true);

  update public.demo_accounts
  set
    realized_pnl = realized_pnl + p_human_pnl,
    current_balance = greatest(current_balance + v_release + p_human_pnl, 0),
    total_battles = total_battles + 1,
    wins = wins + case when p_winner = 'HUMAN' then 1 else 0 end,
    losses = losses + case when p_winner = 'AI' then 1 else 0 end,
    valid_challenges = valid_challenges + p_valid_challenges,
    invalid_challenges = invalid_challenges + p_invalid_challenges
  where user_id = p_user_id;

  update public.profiles
  set reputation_score = round(
    1000
    + (select realized_pnl * 4 from public.demo_accounts where user_id = p_user_id)
    + (select wins * 25 from public.demo_accounts where user_id = p_user_id)
    + (select valid_challenges * 15 from public.demo_accounts where user_id = p_user_id)
  )
  where id = p_user_id;

  update public.user_battles set battle = v_settled
  where id = v_battle_id and owner_id = p_user_id;

  return jsonb_build_object('applied', true, 'battle', v_settled);
end;
$$;

revoke all on function public.settle_wallet_battle(uuid, jsonb, numeric, text, integer, integer) from public, anon, authenticated;
grant execute on function public.settle_wallet_battle(uuid, jsonb, numeric, text, integer, integer) to service_role;

notify pgrst, 'reload schema';

-- Do not reset an account while a reserved stake is active.
create or replace function public.reset_demo_balance()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then raise exception 'Authentication required'; end if;
  if exists (
    select 1 from public.user_battles
    where owner_id = v_user_id
      and coalesce((battle->>'stake_reserved')::boolean, false)
      and coalesce(battle->>'settlement_applied', 'false') <> 'true'
  ) then
    raise exception 'Cannot reset AURA while a battle stake is reserved';
  end if;
  update public.demo_accounts
  set current_balance = starting_balance,
      realized_pnl = 0,
      unrealized_pnl = 0
  where user_id = v_user_id;
  if not found then raise exception 'Demo account not found'; end if;
end;
$$;

revoke all on function public.reset_demo_balance() from public;
grant execute on function public.reset_demo_balance() to authenticated;
notify pgrst, 'reload schema';

-- END 202608220001_leveraged_battle_stake_reservation.sql

==============================================================================
-- BEGIN 202608230001_agent_decisions.sql
==============================================================================

-- ============================================================================
-- agent_decisions — the canonical current decision for each built-in AURA agent
-- ============================================================================
--
-- ONE source of truth for "what does NOVA think right now". The agent cards read
-- it, and battle creation snapshots it into the battle record, so the decision a
-- user sees on the card is provably the decision their battle is settled against.
-- Before this table each surface asked the model again and got a different
-- answer.
--
-- Exactly one row per (agent_id, symbol, horizon_minutes): the unique constraint
-- makes the write an upsert, so "the current decision" is a row rather than a
-- query over history. The horizon is part of the key because a 5-minute call and
-- a 1-minute call are different judgements about different questions — collapsing
-- them would let a battle be settled against a decision made for another horizon.
--   * created_at — when this agent/market/horizon combination was first tracked
--   * updated_at — when the CURRENT decision was produced. This is the value the
--     UI ages ("UPDATED 12s AGO") and the value a TTL is measured against, so it
--     must always be the model's decision time, never a bookkeeping touch.
--
-- Only LONG / SHORT / WAIT can ever be stored. The CHECK makes that a database
-- guarantee rather than a code convention: the normalization in
-- src/lib/ai/decision.ts maps the model's vocabulary onto these three, and a
-- failed or unusable model response must write NOTHING here. There is
-- deliberately no 'UNAVAILABLE' decision value — an absent or stale row is how
-- "no decision" is represented, because a fabricated WAIT would be
-- indistinguishable to the user from an agent that genuinely chose to wait.
--
-- Built-in agents only. Custom agents are private to their owner, so publishing
-- their stance in a world-readable table would leak a user's private strategy;
-- their decisions live in the per-user battle record instead.
--
-- Reuses the existing conventions:
--   * public.set_aura_updated_at() trigger (202608150002_wallet_accounts.sql)
--   * RLS enabled with an explicit read audience and no client write path
--
-- Idempotent: safe to run more than once.
-- ============================================================================


create table if not exists public.agent_decisions (
  id uuid primary key default gen_random_uuid(),
  -- Built-in roster id, e.g. 'nova'. Never 'custom'.
  agent_id text not null,
  -- OKX SPOT instrument id, e.g. 'BTC-USDT'. Uppercase, base-quote.
  symbol text not null,
  decision text not null,
  confidence integer not null,
  horizon_minutes integer not null,
  -- The live price the decision was made from, so a stored decision is always
  -- attributable to a market state rather than floating free of one.
  market_price numeric(24, 8) not null,
  -- The agent's own words. Shown as the agent's reasoning, never invented.
  reasoning text not null,
  -- The full analysis this decision came from: factors, evidence and the news
  -- context the model actually received. Stored so a battle snapshots exactly
  -- what the agent decided from, instead of rebuilding an approximation of it —
  -- that is what makes the card and the battle provably the same decision.
  thesis jsonb not null,
  -- Which model produced it. Internal provenance for debugging; the product
  -- never presents the provider as the decision-maker.
  model text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  constraint agent_decisions_agent_id_format
    check (agent_id ~ '^[a-z][a-z0-9_]{1,30}$'),
  -- This table is for the public built-in roster only.
  constraint agent_decisions_not_custom
    check (agent_id <> 'custom'),
  constraint agent_decisions_symbol_format
    check (symbol ~ '^[A-Z0-9]{1,20}-[A-Z0-9]{1,20}$'),
  -- The three decisions AURA persists, and nothing else.
  constraint agent_decisions_decision_values
    check (decision in ('LONG', 'SHORT', 'WAIT')),
  constraint agent_decisions_confidence_range
    check (confidence >= 0 and confidence <= 100),
  constraint agent_decisions_horizon_positive
    check (horizon_minutes > 0),
  constraint agent_decisions_market_price_positive
    check (market_price > 0),
  constraint agent_decisions_reasoning_present
    check (length(btrim(reasoning)) > 0),

  constraint agent_decisions_unique_agent_symbol_horizon
    unique (agent_id, symbol, horizon_minutes)
);

comment on table public.agent_decisions is
  'Canonical current decision per built-in agent, market and horizon. One row '
  'per (agent_id, symbol, horizon_minutes), upserted on refresh. updated_at is '
  'the decision time. An absent row means no decision — never a fabricated WAIT.';

comment on column public.agent_decisions.updated_at is
  'When the current decision was produced by the model. The UI ages this value '
  'and the TTL is measured against it.';

create index if not exists agent_decisions_symbol_updated_at_idx
  on public.agent_decisions(symbol, updated_at desc);

-- updated_at is maintained by the database, never supplied by a caller, so the
-- decision time is real server time and cannot be backdated to make a stale
-- decision look fresh. Writes only happen when a model has just produced a
-- valid decision, so the write time IS the decision time.
drop trigger if exists agent_decisions_set_updated_at on public.agent_decisions;
create trigger agent_decisions_set_updated_at
before update on public.agent_decisions
for each row execute function public.set_aura_updated_at();


-- RLS: world-readable, server-written ----------------------------------------
--
-- An agent's published stance is product data, not user data, so both anon and
-- authenticated may read it. There is NO client write policy: decisions are
-- generated server-side after authentication and rate limiting, using the
-- service role, so a client can never insert a decision an agent did not make.

alter table public.agent_decisions enable row level security;

drop policy if exists "agent_decisions_select_all" on public.agent_decisions;
create policy "agent_decisions_select_all" on public.agent_decisions
for select to anon, authenticated using (true);

grant select on public.agent_decisions to anon, authenticated;
-- Writes are service_role only, which bypasses RLS by design.
revoke insert, update, delete on public.agent_decisions from anon, authenticated;


notify pgrst, 'reload schema';

-- END 202608230001_agent_decisions.sql

==============================================================================
-- BEGIN 202608230002_add_agent_decisions_thesis.sql
==============================================================================

-- Restore the repository-required analysis payload on the existing table.
-- Idempotent: safe to apply after a partial or complete schema rollout.
alter table if exists public.agent_decisions
  add column if not exists thesis jsonb;

notify pgrst, 'reload schema';

-- END 202608230002_add_agent_decisions_thesis.sql
