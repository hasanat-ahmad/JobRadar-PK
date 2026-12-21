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
