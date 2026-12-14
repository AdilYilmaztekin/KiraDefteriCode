create or replace function public.assert_same_owner() returns trigger language plpgsql as $$
declare parent_owner uuid;
begin
  if tg_table_name = 'units' then
    select owner_id into parent_owner from public.properties where id = new.property_id;
  elsif tg_table_name = 'leases' then
    select owner_id into parent_owner from public.units where id = new.unit_id;
    if parent_owner is distinct from new.owner_id then raise exception 'Daire bu hesaba ait değil'; end if;
    select owner_id into parent_owner from public.tenants where id = new.tenant_id;
  elsif tg_table_name = 'lease_rent_terms' then
    select owner_id into parent_owner from public.leases where id = new.lease_id;
  elsif tg_table_name = 'rent_periods' then
    select owner_id into parent_owner from public.leases where id = new.lease_id;
  elsif tg_table_name = 'payment_allocations' then
    select owner_id into parent_owner from public.payments where id = new.payment_id;
    if parent_owner is distinct from new.owner_id then raise exception 'Ödeme bu hesaba ait değil'; end if;
    select owner_id into parent_owner from public.rent_periods where id = new.rent_period_id;
  end if;
  if parent_owner is distinct from new.owner_id then raise exception 'İlişkili kayıt bu hesaba ait değil'; end if;
  return new;
end $$;
drop trigger if exists units_owner_integrity on public.units;
create trigger units_owner_integrity before insert or update on public.units for each row execute procedure public.assert_same_owner();
drop trigger if exists leases_owner_integrity on public.leases;
create trigger leases_owner_integrity before insert or update on public.leases for each row execute procedure public.assert_same_owner();
drop trigger if exists lease_terms_owner_integrity on public.lease_rent_terms;
create trigger lease_terms_owner_integrity before insert or update on public.lease_rent_terms for each row execute procedure public.assert_same_owner();
drop trigger if exists periods_owner_integrity on public.rent_periods;
create trigger periods_owner_integrity before insert or update on public.rent_periods for each row execute procedure public.assert_same_owner();
drop trigger if exists allocations_owner_integrity on public.payment_allocations;
create trigger allocations_owner_integrity before insert or update on public.payment_allocations for each row execute procedure public.assert_same_owner();
