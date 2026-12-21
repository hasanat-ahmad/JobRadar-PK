begin;
alter policy member on public.jobs using ((select radar.allowed()) and (attribution not like 'Himalayas%' or (status not in ('EXPIRED','REMOVED') and expires_at>now())));
create view public.listings with(security_invoker=true) as
select j.id,j.title,j.category,j.location,j.work_mode,j.experience_level,j.employment_type,j.skills,j.salary_min,j.salary_max,j.salary_currency,
j.posted_at,j.discovered_at,j.last_verified_at,j.expires_at,j.status,j.priority,j.attribution,j.apply_url,
c.name company,c.verification_status employer_status,s.job_id is not null saved,a.application_status,a.notes,a.applied_at,a.updated_at tracked_at,
lower(concat_ws(' ',j.title,c.name,j.location,array_to_string(j.skills,' '))) search_text
from public.jobs j join public.companies c on j.company_id=c.id
left join public.saved_jobs s on s.job_id=j.id and s.user_id=auth.uid()
left join public.applications a on a.job_id=j.id and a.user_id=auth.uid();
create view public.overview with(security_invoker=true) as
select count(*) active,count(*) filter(where discovered_at>=date_trunc('day',now(),'Asia/Karachi')) today,
count(*) filter(where category in ('MOBILE_DEVELOPMENT','BOTH')) mobile,
count(*) filter(where category in ('AI_ML','BOTH')) ai,
count(*) filter(where experience_level='Internship') internships,
count(*) filter(where work_mode='Remote') remote from public.jobs where status='ACTIVE';
revoke all on public.listings,public.overview from public,anon,authenticated;
grant select on public.listings,public.overview to authenticated;
create function public.authorized() returns boolean language sql stable set search_path='' as $$select radar.allowed()$$;
revoke all on function public.authorized() from public,anon;
grant execute on function public.authorized() to authenticated;
commit;
