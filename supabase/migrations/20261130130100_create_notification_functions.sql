-- Fatia 7 - Notificações, etapa A. Textos finais, push e tokens.
-- Documentos: docs/contratos-api.md (seções 5, 7 e 11), docs/copy.md (11.1),
-- docs/modelo-dados.md (seção 3), ADR 0020, research R2 a R5, R7 e R8 de
-- specs/012-notificacoes-etapa-a, cenários FM01 a FM04, NT01 a NT19, NC01,
-- EN01 a EN05, TK01 a TK05, CN01 a CN04, Z01, Z05 e Z15 de
-- docs/testes-referencia.md.

-- Formatos (docs/copy.md, seção 3; research R2) -------------------------------

-- R$, espaço sem quebra (U+00A0), milhar com ponto e duas casas com vírgula.
create or replace function private.format_cents(p_cents bigint)
returns text
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_cents is null or p_cents < 0 then
    raise exception 'format_cents: % is not a non-negative amount', p_cents;
  end if;
  return 'R$' || chr(160)
    || regexp_replace((p_cents / 100)::text, '(\d)(?=(\d{3})+$)', '\1.', 'g')
    || ',' || lpad((p_cents % 100)::text, 2, '0');
end;
$$;

-- HH:mm, 24 horas, em America/Fortaleza.
create or replace function private.format_time(p_at timestamptz)
returns text
language sql
stable
set search_path = ''
as $$
  select to_char(p_at at time zone 'America/Fortaleza', 'HH24:MI');
$$;

-- "qui, 19/11": dia da semana por lista fixa, sem depender do lc_time.
create or replace function private.format_short_date(p_at timestamptz)
returns text
language sql
stable
set search_path = ''
as $$
  select (array['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'])[
           extract(dow from p_at at time zone 'America/Fortaleza')::integer + 1
         ]
         || ', ' || to_char(p_at at time zone 'America/Fortaleza', 'DD/MM');
$$;

-- Categoria de cada tipo (modelo-dados.md, seção 3; research R3) --------------
-- Sem else: um tipo novo devolve nulo, e o NC01 quebra.
create or replace function private.notification_category(p_type public.notification_type)
returns public.notification_category
language sql
immutable
set search_path = ''
as $$
  select case p_type
    when 'group_join_requested' then 'groups'
    when 'group_join_decided' then 'groups'
    when 'removed_from_group' then 'groups'
    when 'game_confirmed' then 'games'
    when 'game_updated' then 'games'
    when 'game_cancelled' then 'games'
    when 'waitlist_slot_opened' then 'games'
    when 'removed_from_game' then 'games'
    when 'reminder_cancellation_deadline' then 'game_reminders'
    when 'reminder_game_start' then 'game_reminders'
    when 'reminder_complete_game' then 'game_reminders'
    when 'game_completed' then 'completion'
    when 'charge_created' then 'completion'
    when 'penalty_waived' then 'completion'
    when 'receiver_changed' then 'completion'
    when 'charge_reminder' then 'charge_reminder'
    when 'receipt_needs_review' then 'payments'
    when 'payment_received' then 'payments'
    when 'charge_paid' then 'payments'
    when 'charge_back_to_pending' then 'payments'
  end::public.notification_category;
$$;

-- Textos (docs/copy.md, 11.1; research R4) ------------------------------------

-- {nome}: o display_name, já "Usuário removido" na conta anonimizada. Sem
-- linha, o mesmo texto, para a notificação não derrubar quem chama.
create or replace function private.notification_name(p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select p.display_name from public.profiles p where p.id = p_user_id),
    'Usuário removido'
  );
$$;

create or replace function private.notification_content(
  p_type public.notification_type,
  p_user_id uuid,
  p_data jsonb,
  out title text,
  out body text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_data jsonb := coalesce(p_data, '{}'::jsonb);
  v_value text;
  v_charge_receiver text;
begin
  if p_type in ('group_join_requested', 'group_join_decided', 'removed_from_group') then
    title := v_data ->> 'group_name';
  elsif p_type = 'charge_reminder' then
    title := 'Valores a pagar';
  else
    title := (v_data ->> 'location_name') || ' · '
      || private.format_short_date((v_data ->> 'starts_at')::timestamptz);
  end if;

  if v_data ? 'amount_cents' then
    v_value := private.format_cents((v_data ->> 'amount_cents')::bigint);
  elsif v_data ? 'total_cents' then
    v_value := private.format_cents((v_data ->> 'total_cents')::bigint);
  end if;

  -- Recebedor do valor, no momento da gravação.
  if p_type in ('charge_created', 'charge_paid', 'charge_back_to_pending') then
    v_charge_receiver := private.notification_name(
      (select c.receiver_id from public.charges c where c.id = (v_data ->> 'charge_id')::uuid)
    );
  end if;

  body := case p_type
    when 'group_join_requested' then
      private.notification_name(
        (select r.user_id from public.group_join_requests r
         where r.id = (v_data ->> 'request_id')::uuid)
      ) || ' pediu para entrar no grupo.'
    when 'group_join_decided' then
      case when (v_data ->> 'approved')::boolean
        then 'Sua entrada no grupo foi aprovada.'
        else 'Sua solicitação para entrar no grupo foi recusada.'
      end
    when 'removed_from_group' then
      case when v_data ->> 'reason' = 'archived'
        then 'O grupo foi excluído.'
        else 'Você foi removido do grupo.'
      end
    when 'game_confirmed' then 'A lista encheu. O jogo está confirmado.'
    when 'game_updated' then 'O jogo mudou. Confira o local e os horários.'
    when 'game_cancelled' then 'O jogo foi cancelado.'
    when 'waitlist_slot_opened' then
      case when v_data ->> 'reason' = 'limit_increased'
        then 'O limite de vagas aumentou. Quem entrar primeiro fica com a vaga.'
        else 'Abriu uma vaga na lista. Quem entrar primeiro fica com ela.'
      end
    when 'removed_from_game' then 'Um admin tirou você da lista.'
    when 'reminder_cancellation_deadline' then
      'O prazo para cancelar sem multa termina às '
        || private.format_time((v_data ->> 'scheduled_for')::timestamptz) || '.'
    when 'reminder_game_start' then
      'O jogo começa às ' || private.format_time((v_data ->> 'scheduled_for')::timestamptz) || '.'
    when 'reminder_complete_game' then
      'O jogo terminou. Conclua para gerar o rateio. Se ninguém concluir, o app conclui às '
        || private.format_time((v_data ->> 'scheduled_for')::timestamptz + interval '1 hour')
        || '.'
    when 'game_completed' then
      case when v_data ->> 'completion_mode' = 'automatic'
        then 'O app concluiu o jogo. Confira o rateio.'
        else 'O jogo foi concluído. Confira o rateio.'
      end
    when 'charge_created' then
      case
        when v_data ->> 'origin' = 'receiver_change' then
          v_charge_receiver || ' passou a ser o recebedor. Sua parte: ' || v_value || '.'
        when v_data ->> 'kind' = 'absence_penalty' then
          'Jogo concluído. Multa por falta: ' || v_value || '.'
        when v_data ->> 'kind' = 'late_cancellation_penalty' then
          'Jogo concluído. Multa por cancelamento: ' || v_value || '.'
        else 'Jogo concluído. Sua parte: ' || v_value || '.'
      end
    when 'penalty_waived' then
      case when v_data ->> 'reason' = 'manual_waiver'
        then 'Um admin isentou a sua multa.'
        else 'Sua multa por cancelamento foi isentada.'
      end
    when 'receiver_changed' then
      case
        when p_user_id = (v_data ->> 'new_receiver_id')::uuid then
          'Agora você é o recebedor do jogo.'
        when p_user_id = (v_data ->> 'old_receiver_id')::uuid then
          private.notification_name((v_data ->> 'new_receiver_id')::uuid)
            || ' passou a ser o recebedor do jogo.'
        else
          'O recebedor mudou. Pague para '
            || private.notification_name((v_data ->> 'new_receiver_id')::uuid) || '.'
      end
    when 'charge_reminder' then
      case when (v_data ->> 'games_count')::integer = 1
        then 'Você tem ' || v_value || ' a pagar em 1 jogo.'
        else 'Você tem ' || v_value || ' a pagar em ' || (v_data ->> 'games_count') || ' jogos.'
      end
    when 'charge_paid' then
      case when v_data ->> 'paid_via' = 'receipt'
        then 'Seu comprovante foi aprovado. O valor de ' || v_value || ' está Pago.'
        else v_charge_receiver || ' marcou o seu valor de ' || v_value || ' como pago.'
      end
    when 'charge_back_to_pending' then
      case when v_data ->> 'reason' = 'receipt_rejected'
        then v_charge_receiver || ' recusou o seu comprovante. Veja a observação.'
        else v_charge_receiver || ' reverteu o pagamento. O valor de ' || v_value
          || ' voltou para Pendente.'
      end
    when 'receipt_needs_review' then
      private.notification_name((v_data ->> 'payer_id')::uuid) || ' enviou um comprovante de '
        || v_value || ' para você conferir.'
    when 'payment_received' then
      private.notification_name((v_data ->> 'payer_id')::uuid) || ' pagou ' || v_value
        || '. O app conferiu o comprovante.'
  end;
end;
$$;

-- Push (ADR 0020; research R5) ------------------------------------------------

-- Põe na fila do pg_net a chamada à send-push, com o endereço e a chave do
-- Vault. Sem um dos dois, só avisa: o histórico fica.
create or replace function private.request_send_push(p_notification_id uuid)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_key text;
begin
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'project_url';
  select decrypted_secret into v_key
  from vault.decrypted_secrets where name = 'internal_function_key';
  if v_url is null or v_key is null then
    raise warning 'send-push: project_url or internal_function_key missing in the Vault';
    return null;
  end if;
  return net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/send-push',
    body := jsonb_build_object('notification_id', p_notification_id),
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-internal-key', v_key),
    timeout_milliseconds := 30000
  );
end;
$$;

-- emit_notification, versão final (contratos-api.md, seção 11). Na transação
-- de quem chama: o pg_net só envia depois do commit, e um rollback leva a linha
-- e o pedido.
create or replace function private.emit_notification(
  p_type public.notification_type,
  p_user_id uuid,
  p_data jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_data jsonb := coalesce(p_data, '{}'::jsonb);
  v_content record;
  v_id uuid;
begin
  -- Conta excluída não recebe notificação (RN104, RN110).
  if not private.is_active_account(p_user_id) then
    return null;
  end if;

  select * into v_content from private.notification_content(p_type, p_user_id, v_data);
  insert into public.notifications (user_id, type, title, body, data)
  values (p_user_id, p_type, v_content.title, v_content.body, v_data)
  returning id into v_id;

  -- A preferência tira só o push (RN110). Sem aparelho, nada a enviar.
  if not exists (
    select 1 from public.notification_preferences np
    where np.user_id = p_user_id
      and np.category = private.notification_category(p_type)
      and not np.enabled
  ) and exists (
    select 1 from public.device_tokens t where t.user_id = p_user_id
  ) then
    perform private.request_send_push(v_id);
  end if;

  return v_id;
end;
$$;

comment on function private.emit_notification(public.notification_type, uuid, jsonb) is
  'Grava a notificação com o texto final e, com a categoria ativa e um aparelho, pede o push (RN110, ADR 0020).';

-- Funções internas: nunca expostas ao app (ADR 0015).
revoke all on function private.format_cents(bigint) from public, anon, authenticated;
revoke all on function private.format_time(timestamptz) from public, anon, authenticated;
revoke all on function private.format_short_date(timestamptz) from public, anon, authenticated;
revoke all on function private.notification_category(public.notification_type)
  from public, anon, authenticated;
revoke all on function private.notification_name(uuid) from public, anon, authenticated;
revoke all on function private.notification_content(public.notification_type, uuid, jsonb)
  from public, anon, authenticated;
revoke all on function private.request_send_push(uuid) from public, anon, authenticated;
revoke all on function private.emit_notification(public.notification_type, uuid, jsonb)
  from public, anon, authenticated;

-- register_device_token (contratos-api.md, seção 11; research R8) -------------
-- RF07, RF88. O mesmo aparelho com outra pessoa logada passa a ser dela.
create or replace function public.register_device_token(
  p_token text,
  p_platform public.device_platform
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
begin
  if p_token is null or btrim(p_token) = '' or char_length(p_token) > 4096
     or p_platform is null then
    perform private.raise_error('INVALID_INPUT');
  end if;

  insert into public.device_tokens (user_id, token, platform)
  values (v_uid, p_token, p_platform)
  on conflict (token) do update
  set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
end;
$$;

revoke execute on function public.register_device_token(text, public.device_platform)
  from public, anon;
grant execute on function public.register_device_token(text, public.device_platform)
  to authenticated;

-- Um aviso por pessoa na conclusão (RN110; research R7) -----------------------
-- Igual à da fatia 5, etapa A, salvo as notificações.
create or replace function private.complete_game_core(
  p_game public.games,
  p_actor uuid,
  p_total_cents integer,
  p_absent_user_ids uuid[],
  p_mode public.game_completion_mode,
  p_dry_run boolean
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total integer := coalesce(p_total_cents, p_game.total_cents);
  v_absent uuid[] := coalesce(p_absent_user_ids, '{}');
  v_occupied integer;
  v_payers integer;
  v_at_deadline integer;
  v_between integer;
  v_l integer;
  v_late uuid[];
  v_kept uuid[];
  v_kept_count integer;
  v_share bigint;
  v_charges integer;
  v_to_receive bigint;
  v_data jsonb;
  v_row record;
begin
  -- P: passagens com vaga ocupada (modelo-dados.md, seção 5).
  select count(*), count(*) filter (where user_id <> p_game.receiver_id)
  into v_occupied, v_payers
  from public.game_participants
  where game_id = p_game.id and status in ('active', 'left_after_start');

  -- L da RN62 (research R3).
  select h.slot_limit into v_at_deadline
  from public.game_limit_history h
  where h.game_id = p_game.id and h.effective_from <= p_game.cancellation_deadline
  order by h.effective_from desc, h.id desc
  limit 1;
  if v_at_deadline is null then
    select h.slot_limit into v_at_deadline
    from public.game_limit_history h
    where h.game_id = p_game.id
    order by h.effective_from, h.id
    limit 1;
  end if;
  select min(h.slot_limit) into v_between
  from public.game_limit_history h
  where h.game_id = p_game.id
    and h.effective_from > p_game.cancellation_deadline
    and h.effective_from < p_game.starts_at;
  v_l := coalesce(least(v_at_deadline, v_between), v_at_deadline, v_between, p_game.slot_limit);

  -- Isenção automática: mantém as multas dos últimos a cancelar (research R4).
  select coalesce(array_agg(p.id order by p.left_at desc, p.id desc), '{}') into v_late
  from public.game_participants p
  where p.game_id = p_game.id and p.status = 'cancelled' and p.late_cancellation
    and p.cancellation_voided_at is null and p.user_id <> p_game.receiver_id;
  v_kept_count := least(cardinality(v_late), greatest(0, v_l - v_occupied));
  v_kept := v_late[1:v_kept_count];

  -- Parte por vaga com o limite final, em bigint (RN71, R09).
  v_share := (v_total::bigint + p_game.slot_limit - 1) / p_game.slot_limit;
  v_charges := v_payers + v_kept_count;
  v_to_receive := v_share * v_charges;

  if not p_dry_run then
    if p_mode = 'manual' then
      update public.game_participants p
      set absent = p.user_id = any(v_absent),
          absence_source = case
            when not p.user_id = any(v_absent) then null
            when p.status = 'left_after_start' then 'left_after_start'::public.absence_source
            else 'marked_by_admin'::public.absence_source
          end
      where p.game_id = p_game.id and p.status in ('active', 'left_after_start');
    end if;

    update public.game_participants
    set late_cancellation_exempt = not (id = any(v_kept))
    where id = any(v_late);

    update public.games
    set status = 'completed',
        total_cents = v_total,
        share_cents = v_share,
        completed_at = now(),
        completion_mode = p_mode,
        completed_by = p_actor
    where id = p_game.id;

    with created as (
      insert into public.charges (game_id, participant_id, payer_id, receiver_id, kind, amount_cents)
      select p_game.id, p.id, p.user_id, p_game.receiver_id,
             case when p.absent then 'absence_penalty' else 'share' end::public.charge_kind,
             v_share
      from public.game_participants p
      where p.game_id = p_game.id and p.status in ('active', 'left_after_start')
        and p.user_id <> p_game.receiver_id
      union all
      select p_game.id, p.id, p.user_id, p_game.receiver_id, 'late_cancellation_penalty', v_share
      from public.game_participants p
      where p.id = any(v_kept)
      returning id
    )
    insert into public.charge_events (charge_id, from_status, to_status, actor_id)
    select id, null, 'pending', p_actor from created;

    -- Notificações (contratos-api.md, seção 5). Um aviso por pessoa (RN110;
    -- research R7 de specs/012-notificacoes-etapa-a): quem ganha valor recebe
    -- só o charge_created, que já diz que o jogo foi concluído.
    v_data := private.game_notification_data(p_game.id);
    for v_row in
      select p.user_id from public.game_participants p
      where p.game_id = p_game.id and p.status in ('active', 'left_after_start')
      union
      select p_game.receiver_id
      except
      select c.payer_id from public.charges c where c.game_id = p_game.id
    loop
      if p_actor is null or v_row.user_id <> p_actor then
        perform private.emit_notification(
          'game_completed', v_row.user_id, v_data || jsonb_build_object('completion_mode', p_mode)
        );
      end if;
    end loop;

    for v_row in
      select c.id, c.payer_id, c.kind, c.amount_cents from public.charges c
      where c.game_id = p_game.id
    loop
      perform private.emit_notification(
        'charge_created', v_row.payer_id,
        v_data || jsonb_build_object(
          'charge_id', v_row.id, 'kind', v_row.kind, 'amount_cents', v_row.amount_cents,
          'origin', 'completion'
        )
      );
    end loop;

    for v_row in
      select p.user_id from public.game_participants p
      where p.id = any(v_late) and not p.id = any(v_kept)
    loop
      perform private.emit_notification(
        'penalty_waived', v_row.user_id,
        v_data || jsonb_build_object('charge_id', null, 'reason', 'automatic')
      );
    end loop;

    insert into public.audit_log (event, actor_id, entity_type, entity_id, data)
    values (
      'game_completed', p_actor, 'game', p_game.id,
      jsonb_build_object('completion_mode', p_mode, 'share_cents', v_share, 'charges_created', v_charges)
    );
  end if;

  return jsonb_build_object(
    'game_id', p_game.id,
    'share_cents', v_share,
    'total_to_receive_cents', v_to_receive,
    'receiver_covered_cents', v_total - v_to_receive,
    'uncovered_slots', greatest(0, p_game.slot_limit - (v_occupied + v_kept_count)),
    'penalties_exempted', cardinality(v_late) - v_kept_count,
    'charges_created', v_charges
  );
end;
$$;

revoke all on function private.complete_game_core(
  public.games, uuid, integer, uuid[], public.game_completion_mode, boolean
) from public, anon, authenticated;

-- Um aviso por pessoa na troca de recebedor (RN110, RN115; research R7) -------
-- Igual à da fatia 6, etapa C, salvo as notificações.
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

  -- Notificações (contratos-api.md, seção 5). O antigo recebedor que ganha
  -- valor recebe só o charge_created (RN110, RN115; research R7).
  v_data := private.game_notification_data(p_game_id);
  for v_row in
    select v_old as user_id
    union
    select p_new_receiver_id
    union
    select c.payer_id from public.charges c where c.game_id = p_game_id and c.status = 'pending'
  loop
    if v_row.user_id <> v_uid and not (v_new_charge is not null and v_row.user_id = v_old) then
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
        'charge_id', v_new_charge, 'kind', 'share', 'amount_cents', v_game.share_cents,
        'origin', 'receiver_change'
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
