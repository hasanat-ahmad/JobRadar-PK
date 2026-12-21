begin;
grant usage on schema public to radar_ingest,radar_push,authenticated;
alter table public.device_tokens add constraint single_device_format check(token ~ '^[A-Za-z0-9_.:-]+$');
alter policy member on public.job_sources using ((select radar.allowed()) and exists(select from public.jobs j where j.id=job_id));
create function radar.prune() returns void language plpgsql security definer set search_path='' as $$
begin
 delete from public.jobs j where j.status in ('EXPIRED','REMOVED') and
 (j.attribution like 'Himalayas%' or j.updated_at<now()-interval '90 days')
 and not exists(select from public.applications where job_id=j.id)
 and not exists(select from public.saved_jobs where job_id=j.id);
 update public.jobs set description=null,skills=null,salary_min=null,salary_max=null
 where status in ('EXPIRED','REMOVED') and description is not null
 and (attribution like 'Himalayas%' or updated_at<now()-interval '90 days');
 delete from public.notification_events where created_at<now()-interval '30 days';
 delete from public.device_tokens where last_seen_at<now()-interval '60 days';
end $$;
revoke all on function radar.prune() from public,anon,authenticated;
grant execute on function radar.prune() to radar_ingest;
commit;
