-- Fatia 7 - Notificações e tarefas agendadas, etapa B. Lembretes de prazo, de
-- início e de fim e cobrança das 9h e das 20h.
-- Documentos: docs/contratos-api.md (seção 11), docs/modelo-dados.md (4.5,
-- scheduled_notifications_log), docs/rls-matriz.md (fatia 7), research R1 a R4
-- de specs/013-notificacoes-etapa-b, cenários LM01 a LM10, CB01 a CB03 e C19
-- de docs/testes-referencia.md (seção 15.5).

-- send_game_reminders --------------------------------------------------------
-- RF92 a RF94, RN111, RN112. Interna, chamada pelo pg_cron. O índice único do
-- log decide quem já recebeu: só as linhas inseridas viram notificação, e duas
-- rodadas simultâneas não mandam dois avisos (R2).
create or replace function public.send_game_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row record;
  v_count integer := 0;
begin
  for v_row in
    with candidates as (
      select 'reminder_cancellation_deadline'::public.notification_type as type,
             p.user_id, g.id as game_id, g.cancellation_deadline as scheduled_for
      from public.games g
      join public.game_participants p on p.game_id = g.id and p.status = 'active'
      where g.status in ('open', 'confirmed')
        and g.cancellation_deadline - interval '2 hours' <= now()
        and now() < g.cancellation_deadline
      union all
      select 'reminder_game_start', p.user_id, g.id, g.starts_at
      from public.games g
      join public.game_participants p on p.game_id = g.id and p.status = 'active'
      where g.status in ('open', 'confirmed')
        and g.starts_at - interval '2 hours' <= now()
        and now() < g.starts_at
      union all
      select 'reminder_complete_game', a.user_id, g.id, g.ends_at
      from public.games g
      join public.game_admins a on a.game_id = g.id
      where g.status in ('open', 'confirmed')
        and g.ends_at <= now()
        and now() < g.ends_at + interval '1 hour'
    ),
    inserted as (
      insert into public.scheduled_notifications_log (type, user_id, game_id, scheduled_for)
      select c.type, c.user_id, c.game_id, c.scheduled_for from candidates c
      on conflict do nothing
      returning type, user_id, game_id, scheduled_for
    )
    select i.type, i.user_id, i.game_id, i.scheduled_for,
           g.location_name, g.starts_at, gr.name as group_name
    from inserted i
    join public.games g on g.id = i.game_id
    left join public.groups gr on gr.id = g.group_id
    order by i.game_id, i.type, i.user_id
  loop
    if private.emit_notification(
      v_row.type,
      v_row.user_id,
      jsonb_build_object(
        'game_id', v_row.game_id,
        'group_name', v_row.group_name,
        'location_name', v_row.location_name,
        'starts_at', v_row.starts_at,
        'scheduled_for', v_row.scheduled_for
      )
    ) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

revoke execute on function public.send_game_reminders() from public, anon, authenticated;

-- send_charge_reminders ------------------------------------------------------
-- RF96, RN01, RN113. Interna, chamada pelo pg_cron às 9h e às 20h de
-- America/Fortaleza. Uma cobrança por usuário e horário, com a soma dos
-- valores Pendentes e o número de jogos (R3).
create or replace function public.send_charge_reminders()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_slot timestamptz :=
    date_trunc('hour', now() at time zone 'America/Fortaleza') at time zone 'America/Fortaleza';
  v_row record;
  v_count integer := 0;
begin
  for v_row in
    with totals as (
      select c.payer_id as user_id,
             sum(c.amount_cents)::bigint as total_cents,
             count(distinct c.game_id)::integer as games_count
      from public.charges c
      join public.profiles pr on pr.id = c.payer_id and pr.deleted_at is null
      where c.status = 'pending'
      group by c.payer_id
    ),
    inserted as (
      insert into public.scheduled_notifications_log (type, user_id, game_id, scheduled_for)
      select 'charge_reminder', t.user_id, null, v_slot from totals t
      on conflict do nothing
      returning user_id
    )
    select t.user_id, t.total_cents, t.games_count
    from inserted i
    join totals t on t.user_id = i.user_id
    order by t.user_id
  loop
    if private.emit_notification(
      'charge_reminder',
      v_row.user_id,
      jsonb_build_object('total_cents', v_row.total_cents, 'games_count', v_row.games_count)
    ) is not null then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

revoke execute on function public.send_charge_reminders() from public, anon, authenticated;

-- Agendamento (R4). cron.schedule substitui a tarefa de mesmo nome. Fortaleza
-- não tem horário de verão (ADR 0007): 9h e 20h são 12:00 e 23:00 UTC.
select cron.schedule(
  'send-game-reminders', '*/5 * * * *', 'select public.send_game_reminders()'
);
select cron.schedule(
  'send-charge-reminders-morning', '0 12 * * *', 'select public.send_charge_reminders()'
);
select cron.schedule(
  'send-charge-reminders-evening', '0 23 * * *', 'select public.send_charge_reminders()'
);
