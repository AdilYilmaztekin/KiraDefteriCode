create extension if not exists "pgcrypto";

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  currency char(3) not null default 'TRY',
  timezone text not null default 'Europe/Istanbul',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin insert into public.profiles (id, full_name) values (new.id, coalesce(new.raw_user_meta_data->>'full_name','')); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create table public.properties (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null, property_type text not null check (property_type in ('daire','dukkan')),
  city text not null default '', district text not null default '', neighborhood text not null default '',
  address text not null default '', description text not null default '', photo_path text,
  archived_at timestamptz, created_at timestamptz not null default now()
);
create table public.units (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  property_id uuid not null references public.properties(id) on delete cascade, unit_number text not null,
  floor integer, room_info text, area_m2 numeric(10,2), status text not null default 'bos' check (status in ('kirada','bos','bakimda')),
  description text not null default '', created_at timestamptz not null default now(), unique(property_id, unit_number)
);
create table public.tenants (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  full_name text not null, phone text not null default '', email text, notes text not null default '',
  is_active boolean not null default true, created_at timestamptz not null default now()
);
create table public.bank_accounts (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null, bank_name text not null, iban text not null, account_holder text not null default '',
  description text not null default '', is_active boolean not null default true, created_at timestamptz not null default now()
);
create table public.leases (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  tenant_id uuid not null references public.tenants(id), unit_id uuid not null references public.units(id),
  bank_account_id uuid references public.bank_accounts(id), start_date date not null, end_date date,
  monthly_amount numeric(12,2) not null check (monthly_amount > 0), due_day smallint not null check (due_day between 1 and 31),
  currency char(3) not null default 'TRY', status text not null default 'aktif' check (status in ('taslak','aktif','sonlandirildi')),
  notes text not null default '', created_at timestamptz not null default now()
);
create unique index one_active_lease_per_unit on public.leases(unit_id) where status = 'aktif';
create table public.lease_rent_terms (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  lease_id uuid not null references public.leases(id) on delete cascade, effective_from date not null,
  monthly_amount numeric(12,2) not null check (monthly_amount > 0), created_at timestamptz not null default now(),
  unique(lease_id, effective_from)
);
create table public.rent_periods (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  lease_id uuid not null references public.leases(id) on delete cascade, period_year smallint not null,
  period_month smallint not null check (period_month between 1 and 12), expected_amount numeric(12,2) not null check (expected_amount > 0),
  due_date date not null, created_at timestamptz not null default now(), unique(lease_id, period_year, period_month)
);
create table public.payments (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  bank_account_id uuid references public.bank_accounts(id), payment_date date not null, amount numeric(12,2) not null check (amount > 0),
  method text not null default 'havale' check (method in ('havale','eft','fast','nakit','diger')),
  reference text not null default '', notes text not null default '', voided_at timestamptz, created_at timestamptz not null default now()
);
create table public.payment_allocations (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  payment_id uuid not null references public.payments(id) on delete cascade, rent_period_id uuid not null references public.rent_periods(id),
  amount numeric(12,2) not null check (amount > 0), unique(payment_id, rent_period_id)
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  rent_period_id uuid references public.rent_periods(id) on delete cascade, title text not null, body text not null,
  dedupe_key text not null, read_at timestamptz, created_at timestamptz not null default now(),
  unique(owner_id, dedupe_key)
);
create table public.notification_preferences (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  three_days_before boolean not null default true, one_day_before boolean not null default true,
  due_day boolean not null default true, overdue boolean not null default true, show_tenant_name boolean not null default true,
  send_hour smallint not null default 9 check (send_hour between 0 and 23)
);
create table public.device_push_tokens (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique, platform text not null, is_active boolean not null default true, updated_at timestamptz not null default now()
);
create table public.audit_logs (
  id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
  entity_type text not null, entity_id uuid not null, action text not null, before_data jsonb, after_data jsonb, created_at timestamptz not null default now()
);

create index rent_periods_owner_due on public.rent_periods(owner_id, due_date);
create index payments_owner_date on public.payments(owner_id, payment_date);
create index leases_owner_status on public.leases(owner_id, status);

create or replace function public.payment_allocation_guard() returns trigger language plpgsql as $$
declare payment_sum numeric; period_sum numeric; payment_amount numeric; expected numeric;
begin
  select amount into payment_amount from public.payments where id = new.payment_id and owner_id = auth.uid() and voided_at is null;
  if payment_amount is null then raise exception 'Ödeme bulunamadı veya geçersiz'; end if;
  select coalesce(sum(amount),0) into payment_sum from public.payment_allocations where payment_id = new.payment_id and id <> coalesce(new.id, gen_random_uuid());
  if payment_sum + new.amount > payment_amount then raise exception 'Tahsis toplamı ödeme tutarını aşamaz'; end if;
  select expected_amount into expected from public.rent_periods where id = new.rent_period_id and owner_id = auth.uid();
  select coalesce(sum(amount),0) into period_sum from public.payment_allocations where rent_period_id = new.rent_period_id and id <> coalesce(new.id, gen_random_uuid());
  if period_sum + new.amount > expected then raise exception 'Ödeme kira döneminin kalan borcunu aşamaz'; end if;
  return new;
end $$;
create trigger payment_allocation_guard before insert or update on public.payment_allocations for each row execute procedure public.payment_allocation_guard();

alter table public.profiles enable row level security;
do $$ declare t text; begin
  foreach t in array array['properties','units','tenants','bank_accounts','leases','lease_rent_terms','rent_periods','payments','payment_allocations','notifications','device_push_tokens','audit_logs'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy %I on public.%I for all using (owner_id = auth.uid()) with check (owner_id = auth.uid())', t||'_owner', t);
  end loop;
end $$;
create policy profiles_owner on public.profiles for all using (id = auth.uid()) with check (id = auth.uid());
alter table public.notification_preferences enable row level security;
create policy notification_preferences_owner on public.notification_preferences for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());

create or replace function public.generate_rent_periods(p_lease_id uuid, p_from date, p_to date) returns integer
language plpgsql security invoker as $$
declare l public.leases; d date; amount numeric; count integer := 0;
begin
 select * into l from public.leases where id=p_lease_id and owner_id=auth.uid() and status='aktif';
 if not found then raise exception 'Aktif sözleşme bulunamadı'; end if;
 d := date_trunc('month', p_from)::date;
 while d <= p_to loop
   select monthly_amount into amount from public.lease_rent_terms where lease_id=l.id and effective_from <= d order by effective_from desc limit 1;
   amount := coalesce(amount,l.monthly_amount);
   insert into public.rent_periods(owner_id,lease_id,period_year,period_month,expected_amount,due_date)
   values(l.owner_id,l.id,extract(year from d),extract(month from d),amount,
     make_date(extract(year from d)::int,extract(month from d)::int,least(l.due_day,extract(day from (date_trunc('month',d)+interval '1 month - 1 day'))::int)))
   on conflict (lease_id,period_year,period_month) do nothing;
   if found then count := count + 1; end if;
   d := (d + interval '1 month')::date;
 end loop; return count;
end $$;
