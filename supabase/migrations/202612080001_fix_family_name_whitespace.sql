begin;

create or replace function public.rsvp_admin_rename_invitation(
  p_invitation_id uuid, p_group_name text, p_actor_user_id uuid
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_name text := regexp_replace(btrim(coalesce(p_group_name, '')), '[[:space:]]+', ' ', 'g');
  v_invitation public.invitations%rowtype;
begin
  perform private.assert_rsvp_admin(p_actor_user_id);
  if char_length(v_name) not between 1 and 160 then
    raise exception using errcode='P0001', message='ADMIN_INVITATION_ARGUMENT_INVALID';
  end if;
  select * into v_invitation from public.invitations where id=p_invitation_id for update;
  if not found then
    raise exception using errcode='P0001', message='ADMIN_INVITATION_NOT_FOUND';
  end if;
  update public.invitations set group_name=v_name, updated_at=clock_timestamp() where id=v_invitation.id;
  insert into public.rsvp_audit_log(invitation_id,actor_kind,actor_admin_id,action,metadata)
  values(v_invitation.id,'admin',p_actor_user_id,'invitation_renamed',jsonb_build_object('previousName',v_invitation.group_name));
  return jsonb_build_object('id',v_invitation.id,'groupName',v_name);
end;
$$;

revoke all on function public.rsvp_admin_rename_invitation(uuid,text,uuid) from public, anon, authenticated;
grant execute on function public.rsvp_admin_rename_invitation(uuid,text,uuid) to service_role;
commit;
