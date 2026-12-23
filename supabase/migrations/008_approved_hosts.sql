-- Let the app open links for newly approved sources without an app update.
begin;

-- Extra application domains reviewed in config/sources.yaml. Stays private.
alter table public.sources add column apply_hosts text[] not null default '{}';

-- Members learn host names only, never endpoints or network settings.
create function public.approved_hosts() returns setof text
language sql stable security definer set search_path='' as $$
  select distinct h.host
  from public.sources s
  cross join lateral unnest(
    array_append(s.apply_hosts, substring(s.base_url from '^https://([^/?#]+)'))
  ) as h(host)
  where s.enabled and s.compliance_status = 'APPROVED'
    and h.host is not null and radar.allowed()
$$;
revoke all on function public.approved_hosts() from public, anon;
grant execute on function public.approved_hosts() to authenticated;

commit;
