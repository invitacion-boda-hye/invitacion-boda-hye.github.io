begin;
do $$
declare a uuid; i uuid; r uuid; h text := md5(gen_random_uuid()::text) || md5(gen_random_uuid()::text); denied boolean := false;
begin
 select user_id into a from public.rsvp_admins limit 1;
 if a is null then raise exception 'NO_ADMIN'; end if;
 insert into public.invitations(group_name,max_passes,token_hash) values ('Familia Prueba', 3, h) returning id into i;
 insert into public.rsvp_responses(invitation_id,is_attending,confirmed_count) values (i,true,1) returning id into r;
 insert into public.rsvp_attendees(response_id,full_name,attendee_type) values (r,'Ana Prueba','adult');
 perform public.rsvp_admin_rename_invitation(i,'  Familia de Francisco  ',a);
 if not exists(select 1 from public.invitations where id=i and group_name='Familia de Francisco' and max_passes=3 and token_hash=h) then raise exception 'RENAME_FAILED'; end if;
 if not exists(select 1 from public.rsvp_responses where id=r and confirmed_count=1) or not exists(select 1 from public.rsvp_attendees where response_id=r and full_name='Ana Prueba') then raise exception 'RSVP_CHANGED'; end if;
 begin perform public.rsvp_admin_rename_invitation(i,'Sin autorización',null); exception when others then denied := sqlerrm='ADMIN_UNAUTHORIZED'; end;
 if not denied then raise exception 'UNAUTHORIZED_ALLOWED'; end if;
end $$;
rollback;
select 'rename_test_ok' as result;
