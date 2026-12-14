alter table public.properties drop constraint if exists properties_property_type_check;
alter table public.properties add constraint properties_property_type_check check (property_type in ('daire','dukkan'));
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant execute on all functions in schema public to authenticated;
