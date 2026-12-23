begin;

-- Retire the approval API, including the ability to enumerate signup emails.
-- Keep historical role records private and inert for a non-destructive upgrade.
drop function public.approve_account(uuid,text);
drop function public.pending_accounts();
drop function public.is_feed_owner();

-- Membership is now a derived index of signed-in email and OAuth accounts.
-- auth.users remains the authority. Never trust editable user metadata.
create function radar.sync_account() returns trigger language plpgsql
security definer set search_path='' as $$
begin
  if new.deleted_at is null and not new.is_anonymous and new.email is not null
     and new.email_confirmed_at is not null then
    insert into radar.members(user_id) values(new.id) on conflict do nothing;
  else
    delete from radar.members where user_id=new.id;
  end if;
  return new;
end
$$;
revoke all on function radar.sync_account() from public, anon, authenticated;

create trigger jobradar_account after insert or update of email,email_confirmed_at,deleted_at,is_anonymous
on auth.users for each row execute function radar.sync_account();

insert into radar.members(user_id)
select id from auth.users where deleted_at is null and not is_anonymous
  and email is not null and email_confirmed_at is not null
on conflict do nothing;

-- Preserve the UUID-based policies on every user-owned table.
create or replace function radar.allowed() returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select from auth.users u where u.id=auth.uid() and u.deleted_at is null
   and not u.is_anonymous and u.email is not null and u.email_confirmed_at is not null)
$$;
revoke all on function radar.allowed() from public,anon;
grant execute on function radar.allowed() to authenticated;

commit;
