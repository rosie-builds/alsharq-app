-- ============================================================================
--  مطعم الشرق — Al-Sharq Grill House
--  Supabase schema: tables, row level security, storage, realtime
--  Run once in the Supabase SQL editor (Dashboard → SQL → New query).
-- ============================================================================

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------- helpers
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------- catalogue
create table if not exists public.categories (
  id          uuid primary key default gen_random_uuid(),
  slug        text not null unique,
  name_ar     text not null,
  name_en     text not null,
  sort        int  not null default 0,
  created_at  timestamptz not null default now()
);

create table if not exists public.menu_items (
  id                uuid primary key default gen_random_uuid(),
  category_id       uuid not null references public.categories(id) on delete cascade,
  name_ar           text not null,
  name_en           text not null,
  description_ar    text not null default '',
  description_en    text not null default '',
  price             numeric(10,2) not null check (price >= 0),
  compare_at_price  numeric(10,2) check (compare_at_price is null or compare_at_price >= 0),
  image_url         text,
  is_available      boolean not null default true,
  is_popular        boolean not null default false,
  is_spicy          boolean not null default false,
  is_vegetarian     boolean not null default false,
  is_new            boolean not null default false,
  calories          int check (calories is null or calories >= 0),
  sort              int not null default 0,
  created_at        timestamptz not null default now()
);

create index if not exists menu_items_category_idx on public.menu_items (category_id, sort);

create table if not exists public.offers (
  id                uuid primary key default gen_random_uuid(),
  title_ar          text not null,
  title_en          text not null,
  subtitle_ar       text not null default '',
  subtitle_en       text not null default '',
  image_url         text,
  discount_percent  int not null default 0 check (discount_percent between 0 and 100),
  is_active         boolean not null default true,
  starts_at         timestamptz,
  ends_at           timestamptz,
  sort              int not null default 0,
  created_at        timestamptz not null default now()
);

create table if not exists public.settings (
  id                text primary key default 'main',
  restaurant_open   boolean not null default true,
  delivery_fee      numeric(10,2) not null default 20,
  min_order         numeric(10,2) not null default 80,
  delivery_minutes  int not null default 35,
  phone             text not null default '',
  address_ar        text not null default '',
  address_en        text not null default '',
  hours_ar          text not null default '',
  hours_en          text not null default '',
  -- Where the kitchen is; the order tracker needs it to draw the route.
  restaurant_lat    double precision,
  restaurant_lng    double precision,
  updated_at        timestamptz not null default now()
);

-- ---------------------------------------------------------------- customers
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null default '',
  phone       text not null default '',
  address     text not null default '',
  locale      text not null default 'ar' check (locale in ('ar','en')),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.orders (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid references auth.users(id) on delete set null,
  customer_name   text not null,
  phone           text not null,
  address         text not null,
  notes           text,
  payment_method  text not null default 'cash',
  status          text not null default 'pending'
                  check (status in ('pending','confirmed','preparing','on_the_way','delivered','cancelled')),
  subtotal        numeric(10,2) not null default 0 check (subtotal >= 0),
  delivery_fee    numeric(10,2) not null default 0 check (delivery_fee >= 0),
  total           numeric(10,2) not null default 0 check (total >= 0),
  -- Snapshot of the lines as they were ordered (what the app reads).
  items           jsonb not null default '[]'::jsonb,
  -- Geocoded delivery point and, when a routing service supplied one, the
  -- route as [[lat,lng], …].
  delivery_lat    double precision,
  delivery_lng    double precision,
  route           jsonb,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index if not exists orders_user_idx on public.orders (user_id, created_at desc);
create index if not exists orders_status_idx on public.orders (status, created_at desc);

create table if not exists public.order_items (
  id            uuid primary key default gen_random_uuid(),
  order_id      uuid not null references public.orders(id) on delete cascade,
  menu_item_id  text,
  name_ar       text not null,
  name_en       text not null,
  unit_price    numeric(10,2) not null check (unit_price >= 0),
  quantity      int not null check (quantity > 0),
  line_total    numeric(10,2) not null check (line_total >= 0),
  created_at    timestamptz not null default now()
);

create index if not exists order_items_order_idx on public.order_items (order_id);

-- Existing projects: add the tracker columns without dropping data.
alter table public.settings add column if not exists restaurant_lat double precision;
alter table public.settings add column if not exists restaurant_lng double precision;
alter table public.orders   add column if not exists delivery_lat double precision;
alter table public.orders   add column if not exists delivery_lng double precision;
alter table public.orders   add column if not exists route jsonb;

-- ---------------------------------------------------------------- triggers
drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

drop trigger if exists orders_updated_at on public.orders;
create trigger orders_updated_at before update on public.orders
  for each row execute function public.set_updated_at();

drop trigger if exists settings_updated_at on public.settings;
create trigger settings_updated_at before update on public.settings
  for each row execute function public.set_updated_at();

-- Create the profile row as soon as someone signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(new.raw_user_meta_data->>'phone', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------- RLS
alter table public.categories  enable row level security;
alter table public.menu_items  enable row level security;
alter table public.offers      enable row level security;
alter table public.settings    enable row level security;
alter table public.profiles    enable row level security;
alter table public.orders      enable row level security;
alter table public.order_items enable row level security;

-- The menu is public: anyone with the publishable key can read it.
drop policy if exists "categories are public" on public.categories;
create policy "categories are public" on public.categories for select using (true);

drop policy if exists "menu items are public" on public.menu_items;
create policy "menu items are public" on public.menu_items for select using (true);

drop policy if exists "offers are public" on public.offers;
create policy "offers are public" on public.offers for select using (true);

drop policy if exists "settings are public" on public.settings;
create policy "settings are public" on public.settings for select using (true);

-- A customer sees and edits only their own profile.
drop policy if exists "own profile read" on public.profiles;
create policy "own profile read" on public.profiles for select using (auth.uid() = id);

drop policy if exists "own profile insert" on public.profiles;
create policy "own profile insert" on public.profiles for insert with check (auth.uid() = id);

drop policy if exists "own profile update" on public.profiles;
create policy "own profile update" on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

-- Orders belong to the customer who placed them.
drop policy if exists "own orders read" on public.orders;
create policy "own orders read" on public.orders for select using (auth.uid() = user_id);

drop policy if exists "own orders insert" on public.orders;
create policy "own orders insert" on public.orders for insert with check (auth.uid() = user_id);

drop policy if exists "own order items read" on public.order_items;
create policy "own order items read" on public.order_items for select using (
  exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);

drop policy if exists "own order items insert" on public.order_items;
create policy "own order items insert" on public.order_items for insert with check (
  exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);

-- Staff use the service_role key, which bypasses RLS, so the restaurant can
-- read every order from the dashboard or its own admin tool.

-- ---------------------------------------------------------------- storage
insert into storage.buckets (id, name, public)
values ('menu', 'menu', true)
on conflict (id) do nothing;

drop policy if exists "menu images are public" on storage.objects;
create policy "menu images are public" on storage.objects
  for select using (bucket_id = 'menu');

drop policy if exists "authenticated upload menu images" on storage.objects;
create policy "authenticated upload menu images" on storage.objects
  for insert to authenticated with check (bucket_id = 'menu');

drop policy if exists "authenticated update menu images" on storage.objects;
create policy "authenticated update menu images" on storage.objects
  for update to authenticated using (bucket_id = 'menu');

-- ---------------------------------------------------------------- realtime
-- The app uses Supabase streams (postgres_changes) for the menu and orders.
do $$
begin
  begin
    alter publication supabase_realtime add table public.categories;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.menu_items;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.offers;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.settings;
  exception when duplicate_object then null;
  end;
  begin
    alter publication supabase_realtime add table public.orders;
  exception when duplicate_object then null;
  end;
end;
$$;
