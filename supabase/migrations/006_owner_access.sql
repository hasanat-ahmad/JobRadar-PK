begin;

-- Bootstrap explicitly from a trusted operator session. Signing up never
-- creates an owner, and revoking membership also removes owner authority.
create table radar.owners (
  user_id uuid primary key references radar.members(user_id) on delete cascade
);
revoke all on radar.owners from public, anon, authenticated, radar_ingest, radar_push;

create function public.is_feed_owner() returns boolean
language sql stable security definer set search_path='' as $$
  select exists(select from radar.owners where user_id = auth.uid())
$$;

create function public.pending_accounts()
returns table(account_id uuid, verified_email text)
language plpgsql stable security definer set search_path='' as $$
begin
  if not public.is_feed_owner() then
    raise insufficient_privilege;
  end if;
  return query
    select u.id, u.email::text from auth.users u
    where u.email_confirmed_at is not null and u.email is not null
      and not u.is_anonymous and u.deleted_at is null
      and not exists(select from radar.members m where m.user_id = u.id)
    order by u.email_confirmed_at, u.id limit 50;
end
$$;

create function public.approve_account(account_id uuid, verified_email text)
returns boolean language plpgsql security definer set search_path='' as $$
begin
  if not public.is_feed_owner() then
    raise insufficient_privilege;
  end if;
  -- Require the identity reviewed on the phone to still match at approval.
  insert into radar.members(user_id)
    select u.id from auth.users u
    where u.id = account_id and u.email = verified_email
      and u.email_confirmed_at is not null and not u.is_anonymous
      and u.deleted_at is null
    on conflict do nothing;
  return found;
end
$$;

revoke all on function public.is_feed_owner(), public.pending_accounts(),
  public.approve_account(uuid,text) from public, anon;
grant execute on function public.is_feed_owner(), public.pending_accounts(),
  public.approve_account(uuid,text) to authenticated;

commit;
