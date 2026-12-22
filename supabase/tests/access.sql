insert into auth.users values ('00000000-0000-4000-8000-000000000001'),('00000000-0000-4000-8000-000000000002');
insert into radar.members select id from auth.users;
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

-- Signing up must grant no job access until an operator approves the UUID.
begin;
insert into auth.users values ('00000000-0000-4000-8000-000000000003');
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000003',true);
do $$begin
 if public.authorized() or exists(select from sources) or exists(select from listings)
    or exists(select from user_preferences) then raise exception 'Pending account access'; end if;
 begin insert into radar.members values(auth.uid()); raise exception 'Self approval';
 exception when insufficient_privilege then null; end;
 begin insert into saved_jobs(job_id) values(gen_random_uuid()); raise exception 'Pending write';
 exception when insufficient_privilege then null; end;
end$$;
reset role;
insert into radar.members values ('00000000-0000-4000-8000-000000000003');
set local role authenticated;
do $$begin
 if not public.authorized() then raise exception 'Approved user locked out'; end if;
 if exists(select from user_preferences) then raise exception 'Another user preferences exposed'; end if;
end$$;
rollback;

begin;
insert into radar.owners values ('00000000-0000-4000-8000-000000000001');
insert into auth.users(id,email,email_confirmed_at,deleted_at,is_anonymous) values
 ('00000000-0000-4000-8000-000000000003','candidate@example.org',now(),null,false),
 ('00000000-0000-4000-8000-000000000004','pending@example.org',null,null,false),
 ('00000000-0000-4000-8000-000000000005','deleted@example.org',now(),now(),false),
 ('00000000-0000-4000-8000-000000000006','anonymous@example.org',now(),null,true);
set local role anon;
do $$begin
 begin perform public.pending_accounts(); raise exception 'anonymous disclosure';
 exception when insufficient_privilege then null; end;
end$$;
set local role authenticated;
do $$
declare uid uuid;
begin
 foreach uid in array array['00000000-0000-4000-8000-000000000002'::uuid,'00000000-0000-4000-8000-000000000003'::uuid] loop
  perform set_config('request.jwt.claim.sub',uid::text,true);
  if public.is_feed_owner() then raise exception 'unexpected owner'; end if;
  begin perform public.pending_accounts(); raise exception 'member disclosure';
  exception when insufficient_privilege then null; end;
  begin perform public.approve_account('00000000-0000-4000-8000-000000000003','candidate@example.org'); raise exception 'unauthorized approval';
  exception when insufficient_privilege then null; end;
  begin insert into radar.owners values(uid); raise exception 'owner escalation';
  exception when insufficient_privilege then null; end;
 end loop;
 perform set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000001',true);
 if (select count(*) from public.pending_accounts())<>1 then raise exception 'wrong eligibility'; end if;
 if public.approve_account('00000000-0000-4000-8000-000000000003','changed@example.org')
 or public.approve_account('00000000-0000-4000-8000-000000000004','pending@example.org')
 or public.approve_account('00000000-0000-4000-8000-000000000005','deleted@example.org')
 or public.approve_account('00000000-0000-4000-8000-000000000006','anonymous@example.org')
 then raise exception 'wrong account approved'; end if;
 if not public.approve_account('00000000-0000-4000-8000-000000000003','candidate@example.org') then raise exception 'approval failed'; end if;
 if public.approve_account('00000000-0000-4000-8000-000000000003','candidate@example.org') then raise exception 'duplicate approval'; end if;
 if exists(select from public.pending_accounts()) then raise exception 'approved account still listed'; end if;
 perform set_config('request.jwt.claim.sub','00000000-0000-4000-8000-000000000003',true);
 if not public.authorized() or public.is_feed_owner() then raise exception 'incorrect approval scope'; end if;
end$$;
rollback;
