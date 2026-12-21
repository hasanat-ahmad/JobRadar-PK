begin;
create role radar_ingest nologin;
create role radar_push nologin;
create schema radar;
revoke create on schema public from public;
create table radar.members(user_id uuid primary key references auth.users on delete cascade);
create function radar.allowed() returns boolean stable security definer language sql set search_path='' as $$
 select exists(select from radar.members where user_id=auth.uid())
$$;
revoke all on function radar.allowed() from public,anon;
grant usage on schema radar to authenticated;
grant execute on function radar.allowed() to authenticated;

create table public.companies(
 id uuid primary key default gen_random_uuid(),name text not null,normalized_name text unique not null,
 official_website text,careers_url text,country text,city text,verification_status text default 'PENDING');
create table public.sources(
 id uuid primary key default gen_random_uuid(),company_id uuid references public.companies,name text unique not null,
 source_type text,base_url text,adapter_type text,enabled boolean default false,collection_interval int check(collection_interval>0),
 compliance_status text default 'PENDING',last_attempt_at timestamptz,last_success_at timestamptz,
 consecutive_failures int default 0,etag text,modified text,job_count int default 0,
 check(not enabled or compliance_status='APPROVED' and compliance_status is not null));
create table public.jobs(
 id uuid primary key default gen_random_uuid(),company_id uuid not null references public.companies,title text not null,
 normalized_title text not null,description text,category text check(category in ('MOBILE_DEVELOPMENT','AI_ML','BOTH','UNCERTAIN','IRRELEVANT')),
 classification_confidence real check(classification_confidence between 0 and 1),classification_reasons text[],
 location text,country text,work_mode text,employment_type text,experience_level text,minimum_experience int,maximum_experience int,
 skills text[],salary_min numeric,salary_max numeric,salary_currency text,salary_period text,
 apply_url text not null check(apply_url like 'https://%'),canonical_url text unique not null,fingerprint text,
 posted_at timestamptz,discovered_at timestamptz default now(),updated_at timestamptz default now(),
 last_seen_at timestamptz default now(),last_verified_at timestamptz,expires_at timestamptz,
 status text default 'ACTIVE' not null check(status in ('ACTIVE','UNVERIFIED','POSSIBLY_EXPIRED','EXPIRED','REMOVED')),
 priority int default 2, attribution text not null);
create index feed on public.jobs(status,priority,discovered_at desc,id);
create index fingerprints on public.jobs(company_id,fingerprint);
create table public.job_sources(
 job_id uuid references public.jobs on delete cascade,source_id uuid references public.sources,external_job_id text,
 original_url text,first_seen_at timestamptz default now(),last_seen_at timestamptz default now(),misses int default 0,
 primary key(source_id,external_job_id));
create index refs on public.job_sources(job_id);
create table public.scrape_runs(
 id uuid primary key default gen_random_uuid(),started_at timestamptz default now(),completed_at timestamptz,status text,
 sources_attempted int default 0,sources_succeeded int default 0,sources_failed int default 0,
 jobs_discovered int default 0,jobs_inserted int default 0,jobs_updated int default 0,duplicates_detected int default 0,sanitized_error_summary text);
create table public.source_run_logs(
 id bigint generated always as identity primary key,scrape_run_id uuid references public.scrape_runs on delete cascade,
 source_id uuid references public.sources,status text,duration_ms int,records_collected int,sanitized_error_message text);
create table public.user_preferences(
 user_id uuid primary key default auth.uid() references auth.users on delete cascade,
 preferred_categories text[] default '{}',preferred_locations text[] default '{}',preferred_work_modes text[] default '{}',
 preferred_experience_levels text[] default '{}',preferred_employment_types text[] default '{}',
 notification_enabled boolean default false,notification_frequency text default 'SYNC' check(notification_frequency in ('SYNC','DAILY')),
 theme text default 'system' check(theme in ('system','light','dark')));
create table public.saved_jobs(user_id uuid default auth.uid() references auth.users on delete cascade,
 job_id uuid references public.jobs on delete cascade,saved_at timestamptz default now(), primary key(user_id,job_id));
create table public.applications(user_id uuid default auth.uid() references auth.users on delete cascade,
 job_id uuid references public.jobs on delete cascade,application_status text not null check(application_status in
 ('INTERESTED','SAVED','APPLIED','ASSESSMENT','INTERVIEW','OFFER','REJECTED','WITHDRAWN')),
 applied_at timestamptz,notes text check(length(notes)<=4000),updated_at timestamptz default now(),primary key(user_id,job_id));
create table public.device_tokens(user_id uuid default auth.uid() references auth.users on delete cascade,
 token text check(length(token) between 20 and 4096),platform text check(platform in ('android','ios','macos')),
 last_seen_at timestamptz default now(),primary key(user_id,token));
create table public.notification_events(id uuid primary key default gen_random_uuid(),user_id uuid references auth.users on delete cascade,
 job_id uuid references public.jobs on delete cascade, notification_type text default 'NEW',delivery_status text default 'PENDING',
 attempt_count int default 0,sent_at timestamptz,due_at timestamptz default now(),created_at timestamptz default now(),
 unique(user_id,job_id,notification_type));
create table radar.pending(url text primary key,created_at timestamptz default now());
grant usage on schema radar to radar_ingest;
grant select,insert,delete on radar.pending to radar_ingest;
do $$
declare t text;
begin
 foreach t in array array['jobs','companies','sources','job_sources','scrape_runs','source_run_logs','notification_events','saved_jobs','applications','device_tokens','user_preferences'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from public, anon, authenticated',t);
 if t in ('saved_jobs','applications','device_tokens','user_preferences') then
 execute format('grant select,insert,update,delete on public.%I to authenticated',t);
 execute format('create policy own on public.%I for all to authenticated using ((select radar.allowed()) and user_id=(select auth.uid())) with check ((select radar.allowed()) and user_id=(select auth.uid()))',t);
 elsif t<>'notification_events' then
 execute format('grant select,insert,update on public.%I to radar_ingest',t);
 execute format('create policy ingest on public.%I to radar_ingest using (true) with check(true)',t);
 if t in ('companies','jobs','sources','job_sources') then
 execute format('create policy member on public.%I for select to authenticated using ((select radar.allowed()))',t);
 if t<>'sources' then execute format('grant select on public.%I to authenticated',t); end if;
 end if;
 end if;
 end loop;
end $$;
grant select(id,name,source_type,enabled,compliance_status,last_attempt_at,last_success_at,consecutive_failures,job_count) on public.sources to authenticated;
grant delete on public.scrape_runs to radar_ingest;
grant select,update,delete on public.notification_events to radar_push;
grant select,delete on public.device_tokens to radar_push;
grant select on public.user_preferences,public.jobs to radar_push;
grant usage on schema radar to radar_push;
grant select on radar.members to radar_push;
create policy sender on public.notification_events to radar_push using(true);
create policy sender on public.device_tokens to radar_push using(true);
create policy sender on public.user_preferences for select to radar_push using(true);
create policy sender on public.jobs for select to radar_push using(true);
create function radar.enqueue() returns trigger security definer language plpgsql set search_path='' as $$
begin
 insert into public.notification_events(user_id,job_id,due_at)
 select user_id,new.id,case when notification_frequency='DAILY' then date_trunc('day',now())+interval '1 day' else now() end
 from public.user_preferences join radar.members using(user_id)
 where notification_enabled and new.status='ACTIVE'
 and (preferred_categories='{}' or new.category=any(preferred_categories) or (new.category='BOTH' and preferred_categories && array['AI_ML','MOBILE_DEVELOPMENT']))
 and (preferred_locations='{}' or exists(select from unnest(preferred_locations) city where strpos(lower(new.location),lower(city))>0))
 and (preferred_work_modes='{}' or new.work_mode=any(preferred_work_modes))
 and (preferred_experience_levels='{}' or new.experience_level=any(preferred_experience_levels))
 and (preferred_employment_types='{}' or new.employment_type=any(preferred_employment_types))
 on conflict do nothing;
 return new;
end $$;
revoke all on function radar.enqueue() from public,anon,authenticated;
create trigger enqueue after insert on public.jobs for each row execute function radar.enqueue();
create function public.delete_self() returns void language sql security definer set search_path='' as $$
 delete from auth.users where id=auth.uid() and radar.allowed()
$$;
revoke all on function public.delete_self() from public,anon;
grant execute on function public.delete_self() to authenticated;
commit;
