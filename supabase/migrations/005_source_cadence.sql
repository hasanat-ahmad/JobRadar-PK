-- A member can see when collection is due. Network settings remain private.
begin;
grant select(collection_interval) on public.sources to authenticated;
commit;
