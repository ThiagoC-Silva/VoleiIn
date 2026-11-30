-- Fatia 6 - Pagamentos, comprovantes e exclusão de conta, etapa C. Exclusão de
-- conta e a conta excluída com o token que sobra.
-- Documentos: docs/contratos-api.md (seção 6, delete_account), docs/rls-matriz.md
-- (fatia 6, linhas da etapa C), research R1 a R6 de specs/011-pagamentos-etapa-c,
-- cenários EX01 a EX12, RS10 e C17 de docs/testes-referencia.md.

-- require_uid ----------------------------------------------------------------
-- A conta excluída, com o token ainda válido, também é NOT_AUTHENTICATED (R6).
create or replace function private.require_uid()
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or not private.is_active_account(v_uid) then
    perform private.raise_error('NOT_AUTHENTICATED');
  end if;
  return v_uid;
end;
$$;

-- Escritas diretas da conta excluída (rls-matriz.md, fatia 6, etapa C) ---------
drop policy profile_private_update_own on public.profile_private;
create policy profile_private_update_own on public.profile_private
for update to authenticated
using (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())))
with check (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())));

drop policy terms_acceptances_insert_own on public.terms_acceptances;
create policy terms_acceptances_insert_own on public.terms_acceptances
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1
    from public.current_terms_versions() v
    where v.document = terms_acceptances.document
      and v.version = terms_acceptances.version
  )
  and private.is_active_account((select auth.uid()))
);

drop policy avatars_profile_insert_own on storage.objects;
create policy avatars_profile_insert_own on storage.objects
for insert to authenticated
with check (
  bucket_id = 'avatars'
  and (storage.foldername(name))[1] = 'profiles'
  and (storage.foldername(name))[2] = (select auth.uid())::text
  and private.is_active_account((select auth.uid()))
);

-- delete_account -------------------------------------------------------------
-- RF13, RN65, RN103, RN104. Bloqueia os grupos e depois os jogos (R1), junta
-- os motivos na ordem do contrato (R2), aplica os efeitos (R3) e anonimiza o
-- perfil e o Auth (R4).
create or replace function public.delete_account()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_reasons text[] := array[]::text[];
  v_freed uuid[];
  v_waitlists integer;
  v_groups integer;
  v_requests integer;
  v_game uuid;
begin
  perform 1 from public.groups g
  where exists (
    select 1 from public.group_members m where m.group_id = g.id and m.user_id = v_uid
  )
  order by g.id
  for update;

  perform 1 from public.games g
  where g.status in ('open', 'confirmed')
    and (
      g.receiver_id = v_uid
      or exists (select 1 from public.game_participants p where p.game_id = g.id and p.user_id = v_uid)
      or exists (select 1 from public.game_waitlist w where w.game_id = g.id and w.user_id = v_uid)
      or exists (select 1 from public.game_admins a where a.game_id = g.id and a.user_id = v_uid)
    )
  order by g.id
  for update;

  -- RN103, na ordem do contrato.
  if exists (
    select 1 from public.charges
    where payer_id = v_uid and status in ('pending', 'under_review')
  ) then
    v_reasons := v_reasons || 'pending_charges'::text;
  end if;
  if exists (
    select 1 from public.charges
    where receiver_id = v_uid and status in ('pending', 'under_review')
  ) then
    v_reasons := v_reasons || 'pending_receivables'::text;
  end if;
  if exists (
    select 1 from public.group_members m
    join public.groups g on g.id = m.group_id
    where m.user_id = v_uid and m.role = 'admin' and g.archived_at is null
      and not exists (
        select 1 from public.group_members o
        where o.group_id = m.group_id and o.role = 'admin' and o.user_id <> v_uid
      )
  ) then
    v_reasons := v_reasons || 'last_group_admin'::text;
  end if;
  if exists (
    select 1 from public.game_admins a
    join public.games g on g.id = a.game_id
    where a.user_id = v_uid and g.status in ('open', 'confirmed')
      and not exists (
        select 1 from public.game_admins o where o.game_id = a.game_id and o.user_id <> v_uid
      )
  ) then
    v_reasons := v_reasons || 'game_sole_admin'::text;
  end if;
  if exists (
    select 1 from public.games
    where receiver_id = v_uid and status in ('open', 'confirmed')
  ) then
    v_reasons := v_reasons || 'game_receiver'::text;
  end if;
  if exists (
    select 1 from public.game_participants p
    join public.games g on g.id = p.game_id
    where p.user_id = v_uid and g.status in ('open', 'confirmed')
      and (
        (p.status in ('active', 'left_after_start') and g.starts_at <= now())
        or (p.status = 'cancelled' and p.late_cancellation and p.cancellation_voided_at is null)
      )
  ) then
    v_reasons := v_reasons || 'unfinished_game'::text;
  end if;
  if cardinality(v_reasons) > 0 then
    perform private.raise_error_detail(
      'ACCOUNT_DELETE_BLOCKED', jsonb_build_object('reasons', to_jsonb(v_reasons))
    );
  end if;

  -- 1. Listas e esperas dos jogos não iniciados, sem multa.
  with removed as (
    update public.game_participants p
    set status = 'removed', left_at = now(), removal_reason = 'account_deleted'
    from public.games g
    where g.id = p.game_id and g.status in ('open', 'confirmed') and g.starts_at > now()
      and p.user_id = v_uid and p.status = 'active'
    returning p.game_id
  )
  select array_agg(distinct game_id order by game_id) into v_freed from removed;

  update public.game_waitlist w
  set left_at = now()
  from public.games g
  where g.id = w.game_id and g.status in ('open', 'confirmed') and g.starts_at > now()
    and w.user_id = v_uid and w.left_at is null;
  get diagnostics v_waitlists = row_count;

  -- 2. Grupos, admin dos jogos em aberto e solicitações pendentes.
  delete from public.game_admins a
  using public.games g
  where g.id = a.game_id and g.status in ('open', 'confirmed') and a.user_id = v_uid;

  delete from public.group_members where user_id = v_uid;
  get diagnostics v_groups = row_count;

  update public.group_join_requests
  set status = 'cancelled', decided_at = now(), decided_by = null
  where user_id = v_uid and status = 'pending';
  get diagnostics v_requests = row_count;

  -- 3. Tokens e preferências.
  delete from public.device_tokens where user_id = v_uid;
  delete from public.notification_preferences where user_id = v_uid;

  -- 4. Anonimização. As fotos saem pelo storage-cleanup.
  update public.profiles
  set name = 'Usuário removido', nickname = null, photo_path = null, deleted_at = now()
  where id = v_uid;
  update public.profile_private
  set phone = null, phone_visible = false, pix_key_type = null, pix_key = null
  where user_id = v_uid;

  update auth.users
  set email = 'deleted-' || v_uid::text || '@deleted.invalid',
      encrypted_password = '',
      phone = null,
      raw_user_meta_data = '{}'::jsonb,
      raw_app_meta_data = '{}'::jsonb,
      confirmation_token = '',
      recovery_token = '',
      email_change = '',
      email_change_token_new = '',
      email_change_token_current = '',
      phone_change = '',
      phone_change_token = '',
      reauthentication_token = '',
      banned_until = '9999-12-31 23:59:59+00',
      updated_at = now()
  where id = v_uid;
  delete from auth.identities where user_id = v_uid;
  delete from auth.refresh_tokens where user_id = v_uid::text;
  delete from auth.sessions where user_id = v_uid;
  delete from auth.one_time_tokens where user_id = v_uid;

  -- A espera dos jogos de que a pessoa saiu (contratos-api.md, seção 6).
  foreach v_game in array coalesce(v_freed, '{}') loop
    perform private.refresh_game_status(v_game);
    perform private.notify_waitlist(v_game, 'slot_freed');
  end loop;

  insert into public.audit_log (event, actor_id, entity_type, entity_id, data)
  values (
    'account_deleted', v_uid, 'profile', v_uid,
    jsonb_build_object(
      'games_left', coalesce(cardinality(v_freed), 0),
      'waitlists_left', v_waitlists,
      'groups_left', v_groups,
      'requests_cancelled', v_requests
    )
  );

  return jsonb_build_object('deleted', true);
end;
$$;

revoke execute on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;

-- change_receiver ------------------------------------------------------------
-- Igual à da fatia 5, etapa C, mais a conta ativa do antigo recebedor (R5).
create or replace function public.change_receiver(p_game_id uuid, p_new_receiver_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_game public.games := private.lock_game(p_game_id, v_uid);
  v_old uuid := v_game.receiver_id;
  v_after boolean := v_game.status = 'completed';
  v_waived uuid;
  v_transferred integer := 0;
  v_new_charge uuid;
  v_data jsonb;
  v_row record;
begin
  perform private.require_game_admin(p_game_id, v_uid);
  if v_game.status = 'cancelled' then
    perform private.raise_error('GAME_CANCELLED');
  end if;
  if v_after then
    perform 1 from public.charges where game_id = p_game_id order by id for update;
    if exists (
      select 1 from public.charges where game_id = p_game_id and status = 'under_review'
    ) then
      perform private.raise_error('RECEIVER_CHANGE_BLOCKED');
    end if;
  end if;

  if p_new_receiver_id = v_old then
    perform private.raise_error('RECEIVER_UNCHANGED');
  end if;
  -- Na lista: passagem active (R2). Quem saiu após o início não está mais.
  if p_new_receiver_id is null or not exists (
    select 1 from public.game_participants
    where game_id = p_game_id and user_id = p_new_receiver_id and status = 'active'
  ) then
    perform private.raise_error('RECEIVER_MUST_BE_PARTICIPANT');
  end if;
  if not exists (
    select 1 from public.profile_private
    where user_id = p_new_receiver_id and pix_key is not null
  ) then
    perform private.raise_error('RECEIVER_NEEDS_PIX_KEY');
  end if;

  update public.games set receiver_id = p_new_receiver_id where id = p_game_id;

  -- Depois da conclusão (RN31), na ordem do contrato (R3).
  if v_after then
    -- O valor Pendente do novo recebedor fica Isento (RN94).
    update public.charges
    set status = 'waived',
        waived_at = now(),
        waive_reason = 'receiver_change',
        waived_by = v_uid
    where game_id = p_game_id and payer_id = p_new_receiver_id and status = 'pending'
    returning id into v_waived;
    if v_waived is not null then
      insert into public.charge_events (charge_id, from_status, to_status, actor_id, note)
      values (v_waived, 'pending', 'waived', v_uid, 'receiver_change');
    end if;

    -- Os Pendentes passam ao novo recebedor; os Pagos ficam com o antigo.
    update public.charges set receiver_id = p_new_receiver_id
    where game_id = p_game_id and status = 'pending';
    get diagnostics v_transferred = row_count;

    -- O antigo recebedor sem valor ativo no jogo paga a parte dele, salvo se
    -- excluiu a conta (RN31.5, RN104; research R5 de specs/011-pagamentos-etapa-c).
    if private.is_active_account(v_old) and not exists (
      select 1 from public.charges
      where game_id = p_game_id and payer_id = v_old and status <> 'waived'
    ) then
      insert into public.charges (game_id, participant_id, payer_id, receiver_id, kind, amount_cents)
      select p_game_id, p.id, v_old, p_new_receiver_id, 'share', v_game.share_cents
      from public.game_participants p
      where p.game_id = p_game_id and p.user_id = v_old and p.status in ('active', 'left_after_start')
      order by p.joined_at desc, p.id desc
      limit 1
      returning id into v_new_charge;
      insert into public.charge_events (charge_id, from_status, to_status, actor_id, note)
      values (v_new_charge, null, 'pending', v_uid, 'receiver_change');
    end if;
  end if;

  insert into public.receiver_changes (
    game_id, old_receiver_id, new_receiver_id, changed_by, after_completion
  )
  values (p_game_id, v_old, p_new_receiver_id, v_uid, v_after);

  -- Notificações (R5; contratos-api.md, seção 5).
  v_data := private.game_notification_data(p_game_id);
  for v_row in
    select v_old as user_id
    union
    select p_new_receiver_id
    union
    select c.payer_id from public.charges c where c.game_id = p_game_id and c.status = 'pending'
  loop
    if v_row.user_id <> v_uid then
      perform private.emit_notification(
        'receiver_changed', v_row.user_id,
        v_data || jsonb_build_object('old_receiver_id', v_old, 'new_receiver_id', p_new_receiver_id)
      );
    end if;
  end loop;
  if v_new_charge is not null then
    perform private.emit_notification(
      'charge_created', v_old,
      v_data || jsonb_build_object(
        'charge_id', v_new_charge, 'kind', 'share', 'amount_cents', v_game.share_cents
      )
    );
  end if;

  insert into public.audit_log (event, actor_id, entity_type, entity_id, data)
  values (
    'receiver_changed', v_uid, 'game', p_game_id,
    jsonb_build_object(
      'after_completion', v_after,
      'charges_transferred', v_transferred,
      'charge_created', v_new_charge is not null
    )
  );

  return jsonb_build_object(
    'game_id', p_game_id,
    'receiver_id', p_new_receiver_id,
    'charges_transferred', v_transferred,
    'charge_created', v_new_charge is not null
  );
end;
$$;

revoke execute on function public.change_receiver(uuid, uuid) from public, anon;
grant execute on function public.change_receiver(uuid, uuid) to authenticated;
