begin;
-- Leave historical registrations intact but reject new non-mobile devices.
alter table public.device_tokens
  add constraint mobile_device_platform
  check (platform is not null and platform in ('android','ios')) not valid;
commit;
