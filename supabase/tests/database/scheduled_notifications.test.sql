-- Lembretes e cobrança diária (fatia 7, etapa B). Cenários LM01 a LM10 e CB01
-- a CB03 de docs/testes-referencia.md, seção 15.5 (RN110 a RN113). Contratos:
-- send_game_reminders e send_charge_reminders, docs/contratos-api.md, seção 11.
--
-- Base sem depender do seed: os jogos, os valores e as notificações do seed
-- saem na transação, e cada cenário insere o próprio jogo do Quinta, com os
-- horários relativos a now(), que fica fixo na transação. Um jogo usado num
-- cenário que muda a lista é cancelado no fim dele, para não entrar nas
-- contagens dos seguintes (research R5 de specs/013-notificacoes-etapa-b).
--
-- Nos textos, o "~" marca o espaço sem quebra (U+00A0) depois do R$.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(38);

-- Personagens (docs/setup.md, seção 8), mais o Edu e o Fábio, que só existem
-- nos testes.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change, email_change_token_new
)
select
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
  'nao-usado-no-teste', now(),
  '{"provider": "email", "providers": ["email"]}'::jsonb, jsonb_build_object('name', u.name),
  now(), now(), '', '', '', ''
from (
  values
    ('00000000-0000-0000-0000-00000000000a'::uuid, 'ana@voleiin.test', 'Ana'),
    ('00000000-0000-0000-0000-00000000000b'::uuid, 'bruno@voleiin.test', 'Bruno'),
    ('00000000-0000-0000-0000-00000000000c'::uuid, 'carla@voleiin.test', 'Carla'),
    ('00000000-0000-0000-0000-00000000000d'::uuid, 'diego@voleiin.test', 'Diego'),
    ('00000000-0000-0000-0000-00000000000e'::uuid, 'edu@voleiin.test', 'Edu'),
    ('00000000-0000-0000-0000-00000000000f'::uuid, 'fabio@voleiin.test', 'Fábio')
) as u (id, email, name)
on conflict do nothing;

-- Limpeza dos jogos, dos valores, das notificações e do log do seed.
delete from public.charge_events;
delete from public.receipts;
delete from public.charges;
delete from public.receiver_changes;
delete from public.game_waitlist;
delete from public.game_participants;
delete from public.game_admins;
delete from public.game_limit_history;
delete from public.scheduled_notifications_log;
delete from public.games;
delete from public.group_join_requests;
delete from public.group_members;
update public.groups set invite_code = null where invite_code is not null;
delete from public.notifications;
delete from public.device_tokens;
delete from public.notification_preferences;
delete from public.audit_log;

update public.profiles set name = u.name, nickname = null, deleted_at = null
from (values ('00000000-0000-0000-0000-00000000000a'::uuid, 'Ana'),
             ('00000000-0000-0000-0000-00000000000b', 'Bruno'),
             ('00000000-0000-0000-0000-00000000000c', 'Carla'),
             ('00000000-0000-0000-0000-00000000000d', 'Diego'),
             ('00000000-0000-0000-0000-00000000000e', 'Edu'),
             ('00000000-0000-0000-0000-00000000000f', 'Fábio')) u (id, name)
where profiles.id = u.id;

-- Segredos do Vault local, se o seed não os gravou (research R5 de
-- specs/012-notificacoes-etapa-a).
select vault.create_secret('local-internal-key-voleiin', 'internal_function_key')
where not exists (select 1 from vault.secrets where name = 'internal_function_key');
select vault.create_secret('http://kong:8000', 'project_url')
where not exists (select 1 from vault.secrets where name = 'project_url');

-- O Quinta, com a Ana admin. Diego fica fora.
insert into public.groups (id, name, invite_code, created_by)
values ('00000000-0000-0000-0000-000000000301', 'Vôlei de Quinta', 'VoleiQuinta1',
        '00000000-0000-0000-0000-00000000000a');
insert into public.group_members (group_id, user_id, role)
values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a', 'admin'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000b', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000c', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000e', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000f', 'member');

-- Jogo dos lembretes (seção 15.5): Ana admin, recebedora e na lista; Bruno e
-- Carla na lista; Edu na espera; Diego fora.
create function pg_temp.new_game(
  p_id uuid, p_code text, p_deadline timestamptz, p_starts timestamptz, p_ends timestamptz,
  p_status public.game_status default 'open'
)
returns void
language plpgsql
as $fn$
begin
  insert into public.games (
    id, group_id, created_by, location_name, cancellation_deadline, starts_at, ends_at,
    total_cents, slot_limit, receiver_id, invite_code, status, share_cents, completed_at,
    completion_mode, completed_by, cancelled_at, cancelled_by
  )
  values (
    p_id, '00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a',
    'Quadra do Sesc', p_deadline, p_starts, p_ends, 12000, 12,
    '00000000-0000-0000-0000-00000000000a', p_code, p_status,
    case when p_status = 'completed' then 1000 end,
    case when p_status = 'completed' then now() end,
    case when p_status = 'completed' then 'manual'::public.game_completion_mode end,
    case when p_status = 'completed' then '00000000-0000-0000-0000-00000000000a'::uuid end,
    case when p_status = 'cancelled' then now() end,
    case when p_status = 'cancelled' then '00000000-0000-0000-0000-00000000000a'::uuid end
  );
  insert into public.game_admins (game_id, user_id, added_by)
  values (p_id, '00000000-0000-0000-0000-00000000000a', null);
  insert into public.game_participants (game_id, user_id, joined_at)
  select p_id, u, now() - interval '1 day'
  from unnest(array[
    '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b',
    '00000000-0000-0000-0000-00000000000c'
  ]::uuid[]) u;
  insert into public.game_waitlist (game_id, user_id)
  values (p_id, '00000000-0000-0000-0000-00000000000e');
end;
$fn$;

create function pg_temp.cancel(p_id uuid)
returns void
language sql
as $fn$
  update public.games
  set status = 'cancelled', cancelled_at = now(),
      cancelled_by = '00000000-0000-0000-0000-00000000000a'
  where id = p_id;
$fn$;

-- Nomes de quem recebeu o tipo para o jogo, em ordem, com repetição.
create function pg_temp.got(p_game uuid, p_type public.notification_type)
returns text[]
language sql
as $fn$
  select coalesce(array_agg(p.name order by p.name), '{}')
  from public.notifications n
  join public.profiles p on p.id = n.user_id
  where n.type = p_type and n.data ->> 'game_id' = p_game::text;
$fn$;

create function pg_temp.login_as(p_user uuid)
returns void
language plpgsql
as $fn$
begin
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
end;
$fn$;

-- Pedidos de push na fila do pg_net para a notificação.
create function pg_temp.push_requests(p_id uuid)
returns integer
language sql
as $fn$
  select count(*)::integer
  from net.http_request_queue q
  where q.url = (select rtrim(decrypted_secret, '/') from vault.decrypted_secrets
                 where name = 'project_url') || '/functions/v1/send-push'
    and convert_from(q.body, 'utf8')::jsonb = jsonb_build_object('notification_id', p_id);
$fn$;

-- LM01 e LM02 -----------------------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b01', 'Lembrete0001',
  now() + interval '1 hour 59 minutes', now() + interval '3 hours', now() + interval '5 hours'
);

select is(public.send_game_reminders(), 3, 'LM01: devolve 3');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b01', 'reminder_cancellation_deadline'),
  array['Ana', 'Bruno', 'Carla'],
  'LM01: prazo à Ana, ao Bruno e à Carla; não ao Edu, na espera (RN112), nem ao Diego'
);
select results_eq(
  $$ select l.type::text, count(*)::integer, bool_and(l.scheduled_for = g.cancellation_deadline)
     from public.scheduled_notifications_log l
     join public.games g on g.id = l.game_id
     where l.game_id = '00000000-0000-0000-0000-000000000b01'
     group by l.type $$,
  $$ values ('reminder_cancellation_deadline', 3, true) $$,
  'LM01: três linhas no log, com scheduled_for = o prazo'
);
select is(
  (select jsonb_build_object(
     'game_id', n.data ->> 'game_id',
     'group_name', n.data ->> 'group_name',
     'location_name', n.data ->> 'location_name',
     'starts_at', (n.data ->> 'starts_at')::timestamptz = g.starts_at,
     'scheduled_for', (n.data ->> 'scheduled_for')::timestamptz = g.cancellation_deadline,
     'body', n.body = 'O prazo para cancelar sem multa termina às '
                      || private.format_time(g.cancellation_deadline) || '.')
   from public.notifications n
   join public.games g on g.id = (n.data ->> 'game_id')::uuid
   where n.user_id = '00000000-0000-0000-0000-00000000000b'
     and n.type = 'reminder_cancellation_deadline'),
  jsonb_build_object(
    'game_id', '00000000-0000-0000-0000-000000000b01', 'group_name', 'Vôlei de Quinta',
    'location_name', 'Quadra do Sesc', 'starts_at', true, 'scheduled_for', true, 'body', true
  ),
  'LM01: o data do contrato e o texto do copy.md (11.1)'
);

select is(public.send_game_reminders(), 0, 'LM02: a segunda rodada devolve 0');
select is(
  cardinality(pg_temp.got('00000000-0000-0000-0000-000000000b01', 'reminder_cancellation_deadline')),
  3,
  'LM02: nada novo (RN111)'
);

-- LM04: depois do LM01, o Fábio entra na lista e a Carla cancela ----------------
insert into public.game_participants (game_id, user_id)
values ('00000000-0000-0000-0000-000000000b01', '00000000-0000-0000-0000-00000000000f');
update public.game_participants
set status = 'cancelled', left_at = now(), late_cancellation = false
where game_id = '00000000-0000-0000-0000-000000000b01'
  and user_id = '00000000-0000-0000-0000-00000000000c';

select is(public.send_game_reminders(), 1, 'LM04: devolve 1');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b01', 'reminder_cancellation_deadline'),
  array['Ana', 'Bruno', 'Carla', 'Fábio'],
  'LM04: só o Fábio recebe; a Carla não recebe de novo'
);
select pg_temp.cancel('00000000-0000-0000-0000-000000000b01');

-- LM05: depois do LM01, a Ana muda o prazo ------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b02', 'Lembrete0002',
  now() + interval '1 hour 59 minutes', now() + interval '3 hours', now() + interval '5 hours'
);
select is(public.send_game_reminders(), 3, 'LM05: o primeiro lembrete, como no LM01');

select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select public.update_game(
  '00000000-0000-0000-0000-000000000b02', 'Quadra do Sesc', null,
  now() + interval '1 hour 30 minutes', now() + interval '3 hours', now() + interval '5 hours',
  12000
);
reset role;

select is(public.send_game_reminders(), 3, 'LM05: o prazo novo gera três lembretes');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b02', 'reminder_cancellation_deadline'),
  array['Ana', 'Ana', 'Bruno', 'Bruno', 'Carla', 'Carla'],
  'LM05: os três recebem de novo (RN111)'
);
select is(
  (select count(*)::integer from public.notifications n
   where n.type = 'reminder_cancellation_deadline'
     and n.data ->> 'game_id' = '00000000-0000-0000-0000-000000000b02'
     and (n.data ->> 'scheduled_for')::timestamptz = now() + interval '1 hour 30 minutes')
  + (select count(*)::integer from public.scheduled_notifications_log l
     where l.game_id = '00000000-0000-0000-0000-000000000b02'
       and l.scheduled_for = now() + interval '1 hour 30 minutes'),
  6,
  'LM05: as três notificações e as três linhas do log com scheduled_for = o prazo novo'
);
select pg_temp.cancel('00000000-0000-0000-0000-000000000b02');

-- LM03: fora da janela ---------------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b03', 'Lembrete0003',
  now() + interval '2 hours 1 minute', now() + interval '3 hours', now() + interval '5 hours'
);
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b04', 'Lembrete0004',
  now(), now() + interval '3 hours', now() + interval '5 hours'
);
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b05', 'Lembrete0005',
  now() - interval '1 minute', now() + interval '3 hours', now() + interval '5 hours'
);
select is(public.send_game_reminders(), 0, 'LM03: prazo em 2h01, em now() e já passado: nada');

-- LM06: Cancelado e Concluído --------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b06', 'Lembrete0006',
  now() + interval '1 hour', now() + interval '3 hours', now() + interval '5 hours', 'cancelled'
);
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b07', 'Lembrete0007',
  now() + interval '1 hour', now() + interval '3 hours', now() + interval '5 hours', 'completed'
);
select is(public.send_game_reminders(), 0, 'LM06: jogo Cancelado ou Concluído não gera lembrete');

-- LM07: lembrete de início -----------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b08', 'Lembrete0008',
  now() - interval '30 minutes', now() + interval '1 hour', now() + interval '3 hours'
);
select is(public.send_game_reminders(), 3, 'LM07: devolve 3');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b08', 'reminder_game_start'),
  array['Ana', 'Bruno', 'Carla'],
  'LM07: início à Ana, ao Bruno e à Carla, não ao Edu'
);
select is(public.send_game_reminders(), 0, 'LM07: na segunda vez, nada');

-- LM08: aviso de fim aos admins ------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b09', 'Lembrete0009',
  now() - interval '4 hours 10 minutes', now() - interval '2 hours 10 minutes',
  now() - interval '10 minutes'
);
insert into public.game_admins (game_id, user_id, added_by)
values ('00000000-0000-0000-0000-000000000b09', '00000000-0000-0000-0000-00000000000e',
        '00000000-0000-0000-0000-00000000000a');
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b10', 'Lembrete0010',
  now() - interval '5 hours 1 minute', now() - interval '3 hours 1 minute',
  now() - interval '61 minutes'
);
select is(public.send_game_reminders(), 2, 'LM08: devolve 2');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b09', 'reminder_complete_game'),
  array['Ana', 'Edu'],
  'LM08: uma vez à Ana e uma ao Edu, admins; a nenhum participante que não é admin'
);
select is(
  (select bool_and((n.data ->> 'scheduled_for')::timestamptz = g.ends_at)
   from public.notifications n
   join public.games g on g.id = (n.data ->> 'game_id')::uuid
   where n.type = 'reminder_complete_game'),
  true,
  'LM08: scheduled_for = o fim do jogo'
);
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b10', 'reminder_complete_game'),
  '{}'::text[],
  'LM08: nada no jogo que passou da janela da RN45'
);
select is(public.send_game_reminders(), 0, 'LM08: a segunda rodada não repete');

-- LM09: prazo e início iguais --------------------------------------------------
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000b11', 'Lembrete0011',
  now() + interval '1 hour', now() + interval '1 hour', now() + interval '3 hours'
);
select is(public.send_game_reminders(), 6, 'LM09: devolve 6');
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b11', 'reminder_cancellation_deadline'),
  array['Ana', 'Bruno', 'Carla'],
  'LM09: um lembrete de prazo para cada participante'
);
select is(
  pg_temp.got('00000000-0000-0000-0000-000000000b11', 'reminder_game_start'),
  array['Ana', 'Bruno', 'Carla'],
  'LM09: um lembrete de início para cada participante'
);

-- LM10: agendamento ------------------------------------------------------------
select is(
  (select count(*)::integer from cron.job
   where command like '%send_game_reminders()%' and schedule = '*/5 * * * *'),
  1,
  'LM10: uma tarefa de send_game_reminders() a cada 5 minutos'
);
select is(
  (select array_agg(schedule order by schedule) from cron.job
   where command like '%send_charge_reminders()%'),
  array['0 12 * * *', '0 23 * * *'],
  'LM10: duas tarefas de send_charge_reminders(), às 9h e às 20h de Fortaleza'
);

-- CB01 a CB03: cobrança diária -------------------------------------------------
-- Dois jogos concluídos do Quinta, com a Ana recebedora. Fábio: dois Pendentes
-- de 2.084, um em cada jogo. Bruno: um Pendente e um Em análise. Carla: um
-- Isento e um Pago. Diego sem valor.
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000c01', 'Cobranca0001',
  now() - interval '3 days 4 hours', now() - interval '3 days 2 hours', now() - interval '3 days',
  'completed'
);
select pg_temp.new_game(
  '00000000-0000-0000-0000-000000000c02', 'Cobranca0002',
  now() - interval '2 days 4 hours', now() - interval '2 days 2 hours', now() - interval '2 days',
  'completed'
);
insert into public.game_participants (game_id, user_id, joined_at)
select g, '00000000-0000-0000-0000-00000000000f', now() - interval '4 days'
from unnest(array['00000000-0000-0000-0000-000000000c01',
                  '00000000-0000-0000-0000-000000000c02']::uuid[]) g;
insert into public.charges (
  game_id, participant_id, payer_id, receiver_id, kind, amount_cents, status,
  paid_at, paid_via, waived_at, waive_reason, waived_by
)
select p.game_id, p.id, p.user_id, '00000000-0000-0000-0000-00000000000a', v.kind, 2084,
       v.status, v.paid_at, v.paid_via, v.waived_at, v.waive_reason, v.waived_by
from (
  values
    ('00000000-0000-0000-0000-000000000c01'::uuid, '00000000-0000-0000-0000-00000000000f'::uuid,
     'share'::public.charge_kind, 'pending'::public.charge_status, null::timestamptz,
     null::public.payment_method, null::timestamptz, null::public.charge_waive_reason, null::uuid),
    ('00000000-0000-0000-0000-000000000c02', '00000000-0000-0000-0000-00000000000f',
     'share', 'pending', null, null, null, null, null),
    ('00000000-0000-0000-0000-000000000c01', '00000000-0000-0000-0000-00000000000b',
     'share', 'pending', null, null, null, null, null),
    ('00000000-0000-0000-0000-000000000c02', '00000000-0000-0000-0000-00000000000b',
     'share', 'under_review', null, null, null, null, null),
    ('00000000-0000-0000-0000-000000000c01', '00000000-0000-0000-0000-00000000000c',
     'absence_penalty', 'waived', null, null, now(), 'manual_waiver',
     '00000000-0000-0000-0000-00000000000a'),
    ('00000000-0000-0000-0000-000000000c02', '00000000-0000-0000-0000-00000000000c',
     'share', 'paid', now(), 'manual', null, null, null)
) v (game_id, payer, kind, status, paid_at, paid_via, waived_at, waive_reason, waived_by)
join public.game_participants p on p.game_id = v.game_id and p.user_id = v.payer;

-- A hora cheia da execução em America/Fortaleza, em UTC.
create function pg_temp.slot()
returns timestamptz
language sql
stable
as $fn$
  select date_trunc('hour', now() at time zone 'America/Fortaleza') at time zone 'America/Fortaleza';
$fn$;

select is(public.send_charge_reminders(), 2, 'CB01: devolve 2');
select is(
  (select n.data from public.notifications n
   where n.type = 'charge_reminder' and n.user_id = '00000000-0000-0000-0000-00000000000f'),
  '{"total_cents": 4168, "games_count": 2}'::jsonb,
  'CB01: Fábio com 4.168 em 2 jogos'
);
select is(
  (select n.title || ' / ' || replace(n.body, chr(160), '~') from public.notifications n
   where n.type = 'charge_reminder' and n.user_id = '00000000-0000-0000-0000-00000000000f'),
  'Valores a pagar / Você tem R$~41,68 a pagar em 2 jogos.',
  'CB01: o texto do Fábio'
);
select is(
  (select n.data from public.notifications n
   where n.type = 'charge_reminder' and n.user_id = '00000000-0000-0000-0000-00000000000b'),
  '{"total_cents": 2084, "games_count": 1}'::jsonb,
  'CB01: Bruno só com o Pendente; o Em análise não entra'
);
select is(
  (select count(*)::integer from public.notifications where type = 'charge_reminder'),
  2,
  'CB01: ninguém mais (Carla com Isento e Pago, Diego sem valor)'
);
select results_eq(
  $$ select user_id, game_id, scheduled_for from public.scheduled_notifications_log
     where type = 'charge_reminder' order by user_id $$,
  $$ values ('00000000-0000-0000-0000-00000000000b'::uuid, null::uuid, pg_temp.slot()),
            ('00000000-0000-0000-0000-00000000000f', null, pg_temp.slot()) $$,
  'CB01: scheduled_for = a hora cheia da execução em Fortaleza, sem jogo'
);

select is(public.send_charge_reminders(), 0, 'CB02: a segunda execução no mesmo horário não cobra');

delete from public.scheduled_notifications_log where type = 'charge_reminder';
delete from public.notifications where type = 'charge_reminder';
insert into public.scheduled_notifications_log (type, user_id, game_id, scheduled_for)
values ('charge_reminder', '00000000-0000-0000-0000-00000000000f', null,
        pg_temp.slot() - interval '11 hours');
select is(public.send_charge_reminders(), 2, 'CB02: o horário anterior não bloqueia o atual');
select is(
  (select count(*)::integer from public.notifications
   where type = 'charge_reminder' and user_id = '00000000-0000-0000-0000-00000000000f'),
  1,
  'CB02: a cobrança do Fábio sai (RN113)'
);

-- CB03: Fábio com a Cobrança diária desligada. Os dois têm token: o Bruno
-- mostra que o pedido de push existe para quem não desligou.
delete from public.scheduled_notifications_log where type = 'charge_reminder';
delete from public.notifications where type = 'charge_reminder';
insert into public.device_tokens (user_id, token, platform)
values ('00000000-0000-0000-0000-00000000000f', 'tok-fabio', 'android'),
       ('00000000-0000-0000-0000-00000000000b', 'tok-bruno', 'android');
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000f', 'charge_reminder', false);
select public.send_charge_reminders();

select is(
  (select array[count(*)::integer, sum(pg_temp.push_requests(n.id))::integer]
   from public.notifications n
   where n.type = 'charge_reminder' and n.user_id = '00000000-0000-0000-0000-00000000000f'),
  array[1, 0],
  'CB03: a cobrança do Fábio é gravada, e o push não é pedido (RN110)'
);
select is(
  (select pg_temp.push_requests(n.id) from public.notifications n
   where n.type = 'charge_reminder' and n.user_id = '00000000-0000-0000-0000-00000000000b'),
  1,
  'CB03: a do Bruno, com a categoria ativa, pede o push'
);

select * from finish();
rollback;
