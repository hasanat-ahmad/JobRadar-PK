insert into auth.users(id,email,email_confirmed_at) values
 ('00000000-0000-4000-8000-000000000001','one@example.org',now()),
 ('00000000-0000-4000-8000-000000000002','two@example.org',now());
set role anon;
do $$begin
 begin perform * from jobs; raise exception 'anonymous read'; exception when insufficient_privilege then null; end;
end$$;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',false);
insert into user_preferences(notification_enabled) values(true);
do $$begin
 begin insert into jobs(title) values('x'); raise exception 'write'; exception when insufficient_privilege then null; end;
 begin insert into user_preferences(user_id) values('00000000-0000-4000-8000-000000000002'); raise exception 'spoof'; exception when insufficient_privilege then null; end;
end$$;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000002',false);
do $$begin if exists(select from user_preferences) then raise exception 'leak'; end if; end$$;
reset role;
set role authenticated;
do $$
declare target text;
begin
 foreach target in array array['macos','linux','windows','web',null] loop
  begin
   insert into device_tokens(token,platform) values(repeat('x',32),target);
   raise exception 'non-mobile registration accepted';
  exception when check_violation then null;
  end;
 end loop;
 insert into device_tokens(token,platform) values(repeat('i',32),'ios');
 delete from device_tokens where token=repeat('i',32);
end $$;
reset role;

set role authenticated;
do $$
begin
 perform collection_interval from public.sources;
 begin
  perform base_url from public.sources;
  raise exception 'endpoint configuration exposed';
 exception when insufficient_privilege then null;
 end;
end $$;
reset role;
set role anon;
do $$begin
 begin
  perform collection_interval from public.sources;
  raise exception 'anonymous access to schedule';
 exception when insufficient_privilege then null;
 end;
end $$;
reset role;

-- No privileged registration step, no approval API and no shared private data.
begin;
insert into auth.users(id,email,email_confirmed_at,deleted_at,is_anonymous) values
 ('00000000-0000-4000-8000-000000000003','signup@example.org',now(),null,false),
 ('00000000-0000-4000-8000-000000000004','pending@example.org',null,null,false),
 ('00000000-0000-4000-8000-000000000005','deleted@example.org',now(),now(),false),
 ('00000000-0000-4000-8000-000000000006','anonymous@example.org',now(),null,true);
do $$begin
 if to_regprocedure('public.pending_accounts()') is not null or
    to_regprocedure('public.approve_account(uuid,text)') is not null then
    raise exception 'obsolete approval functions still accessible';
 end if;
 if (select count(*) from radar.members)<>3 then raise exception 'incorrect auto enrollment'; end if;
end$$;
set local role authenticated;
do $$
declare uid uuid;
begin
 foreach uid in array array['00000000-0000-4000-8000-000000000004'::uuid,'00000000-0000-4000-8000-000000000005','00000000-0000-4000-8000-000000000006'] loop
  perform set_config('request.jwt.claim.sub',uid::text,true);
  if public.authorized() then raise exception 'invalid account'; end if;
  begin insert into user_preferences(user_id) values(uid); raise exception 'unauthorized write';
  exception when insufficient_privilege then null; end;
 end loop;
 perform set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000003',true);
 if not public.authorized() then raise exception 'signup blocked'; end if;
 if exists(select from user_preferences) then raise exception 'cross-user leak'; end if;
 insert into user_preferences(user_id) values(auth.uid());
 begin insert into radar.members values(auth.uid()); raise exception 'unauthorized grant';
 exception when insufficient_privilege then null; end;
end$$;
reset role;
update auth.users set email_confirmed_at=now() where email='pending@example.org';
update auth.users set deleted_at=now() where email='signup@example.org';
do $$begin
 if not exists(select from radar.members where user_id='00000000-0000-4000-8000-000000000004') or
 exists(select from radar.members where user_id='00000000-0000-4000-8000-000000000003')
 then raise exception 'account changes not propagated'; end if;
end$$;
rollback;

-- Approved hosts reach members only, without exposing source configuration.
begin;
insert into sources(name,base_url,enabled,compliance_status,apply_hosts) values
 ('hosts approved','https://api.example.org/jobs?q=x',true,'APPROVED','{apply.example.org}'),
 ('hosts pending','https://pending.example.org/',false,'PENDING','{}');
set local role authenticated;
do $$begin
 perform set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',true);
 if (select array_agg(h order by h) from approved_hosts() h)<>array['api.example.org','apply.example.org'] then
  raise exception 'wrong hosts';
 end if;
 begin perform apply_hosts from sources; raise exception 'source configuration exposed';
 exception when insufficient_privilege then null; end;
 perform set_config('request.jwt.claim.sub','00000000-0000-4000-8000-0000000000ff',true);
 if exists(select from approved_hosts()) then raise exception 'hosts visible to non-member'; end if;
end$$;
set local role anon;
do $$begin
 begin perform approved_hosts(); raise exception 'anonymous hosts';
 exception when insufficient_privilege then null; end;
end$$;
rollback;
