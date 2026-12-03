-- Conclusão manual e automática e isenção (fatia 5). Etapa A: T11 a T15
-- (seção 3), F03 e F04 (seção 6) e Z01 a Z07 (seção 13.1). Etapa B: T16 (seção
-- 3), Z08 e Z09 (seção 13.2). Etapa C: Z10 a Z15 (seção 13.2). Fatia 7, etapa
-- A: Z01, Z05 e Z15 atualizados e CN01 a CN04 (seção 15.2) de
-- docs/testes-referencia.md. Contratos: docs/contratos-api.md, seções 5 e 7.
--
-- Base da seção 13, inserida aqui sem depender do seed: o Quinta, com Ana admin
-- e os outros membros; Diego sem grupo. Os jogos e as linhas de grupo do seed
-- são apagados dentro desta transação, e o rollback do fim devolve tudo. Cada
-- cenário roda entre um savepoint e o rollback para ele.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(78);

-- Personagens (docs/setup.md, seção 8), mais o Edu e o Fábio, que só existem
-- nos testes, e dez pessoas para completar as listas (P01 a P10).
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
  union all
  select ('00000000-0000-0000-0000-0000000005' || lpad(i::text, 2, '0'))::uuid,
         'p' || lpad(i::text, 2, '0') || '@voleiin.test', 'P' || lpad(i::text, 2, '0')
  from generate_series(1, 10) i
) as u (id, email, name)
on conflict do nothing;

-- Limpeza dos jogos e das linhas de grupo do seed (research R6 de
-- specs/003-jogo-etapa-a). Os jogos saem antes das chaves Pix, que a RN105
-- prende enquanto a pessoa é recebedora.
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
delete from public.audit_log;

update public.profile_private
set pix_key_type = 'cpf', pix_key = '12345678909'
where user_id = '00000000-0000-0000-0000-00000000000a';
-- Bruno e Carla, que viram recebedores na etapa C. Como no seed, para passar
-- também no banco do ensaio, que não tem seed (docs/setup.md, seção 9.2).
update public.profile_private set pix_key_type = 'email', pix_key = 'bruno@voleiin.test'
where user_id = '00000000-0000-0000-0000-00000000000b';
update public.profile_private set pix_key_type = 'email', pix_key = 'carla@voleiin.test'
where user_id = '00000000-0000-0000-0000-00000000000c';

-- Base: o Quinta, com Ana admin e os outros membros. Diego sem grupo.
insert into public.groups (id, name, invite_code, created_by)
values (
  '00000000-0000-0000-0000-000000000301', 'Vôlei de Quinta', 'VoleiQuinta1',
  '00000000-0000-0000-0000-00000000000a'
);
insert into public.group_members (group_id, user_id, role)
select '00000000-0000-0000-0000-000000000301', u, 'member'
from unnest(array[
  '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000c',
  '00000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-00000000000f'
]::uuid[] || array(
  select ('00000000-0000-0000-0000-0000000005' || lpad(i::text, 2, '0'))::uuid
  from generate_series(1, 10) i
)) u;
insert into public.group_members (group_id, user_id, role)
values ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a', 'admin');

-- Entra como a pessoa, do jeito que a API faz.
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

-- Valor guardado por um cenário (nulo se a chamada falhou).
create function pg_temp.saved(p_name text)
returns jsonb
language sql
as $fn$
  select nullif(current_setting('t.' || p_name, true), '')::jsonb;
$fn$;

-- P01 a P10.
create function pg_temp.p(p_n integer)
returns uuid
language sql
as $fn$
  select ('00000000-0000-0000-0000-0000000005' || lpad(p_n::text, 2, '0'))::uuid;
$fn$;

-- Jogo depois do fim (seção 13): prazo 4 h antes do fim, início 2 h antes, e o
-- fim em p_ends. Ana admin, recebedora e primeira da lista. O histórico de
-- limite nasce pela trigger, depois do prazo (research R3 de
-- specs/006-conclusao-etapa-a).
create function pg_temp.ended_game(
  p_id uuid,
  p_total integer,
  p_limit integer,
  p_ends timestamptz default now() - interval '10 minutes'
)
returns void
language plpgsql
as $fn$
begin
  insert into public.games (
    id, group_id, created_by, location_name, cancellation_deadline, starts_at, ends_at,
    total_cents, slot_limit, receiver_id, invite_code
  )
  values (
    p_id, '00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a',
    'Quadra do Sesc', p_ends - interval '4 hours', p_ends - interval '2 hours', p_ends,
    p_total, p_limit, '00000000-0000-0000-0000-00000000000a',
    'Jogo' || right(replace(p_id::text, '-', ''), 8)
  );
  insert into public.game_admins (game_id, user_id)
  values (p_id, '00000000-0000-0000-0000-00000000000a');
  insert into public.game_participants (game_id, user_id, joined_at)
  values (p_id, '00000000-0000-0000-0000-00000000000a', p_ends - interval '1 day');
end;
$fn$;

-- Passagem ativa, com o status do jogo acompanhando as vagas.
create function pg_temp.join(p_game uuid, p_user uuid)
returns void
language plpgsql
as $fn$
begin
  insert into public.game_participants (game_id, user_id, joined_at)
  values (p_game, p_user, now() - interval '20 hours');
  update public.games g
  set status = case
    when (select count(*) from public.game_participants p
          where p.game_id = g.id and p.status in ('active', 'left_after_start')) >= g.slot_limit
    then 'confirmed'::public.game_status else 'open'::public.game_status end
  where g.id = p_game;
end;
$fn$;

-- Completa a lista até p_count passagens, na ordem Bruno, Carla, Edu, P01 a P10.
create function pg_temp.fill(p_game uuid, p_count integer)
returns void
language plpgsql
as $fn$
declare
  v_people uuid[] := array[
    '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000c',
    '00000000-0000-0000-0000-00000000000e'
  ]::uuid[] || array(select pg_temp.p(i) from generate_series(1, 10) i);
  v_have integer;
  v_user uuid;
begin
  select count(*) into v_have from public.game_participants
  where game_id = p_game and status in ('active', 'left_after_start');
  foreach v_user in array v_people loop
    exit when v_have >= p_count;
    if not exists (select 1 from public.game_participants where game_id = p_game and user_id = v_user) then
      perform pg_temp.join(p_game, v_user);
      v_have := v_have + 1;
    end if;
  end loop;
end;
$fn$;

-- Cancelamento fora do prazo, p_minutes depois do prazo.
create function pg_temp.late_cancel(p_game uuid, p_user uuid, p_minutes integer)
returns void
language sql
as $fn$
  insert into public.game_participants (game_id, user_id, joined_at, status, left_at, late_cancellation)
  select p_game, p_user, g.cancellation_deadline - interval '1 day', 'cancelled',
         g.cancellation_deadline + make_interval(mins => p_minutes), true
  from public.games g where g.id = p_game;
$fn$;

-- Saída após o início, p_minutes depois do início, com a falta (RN57).
create function pg_temp.left_after_start(p_game uuid, p_user uuid, p_minutes integer)
returns void
language sql
as $fn$
  update public.game_participants p
  set status = 'left_after_start', left_at = g.starts_at + make_interval(mins => p_minutes),
      absent = true, absence_source = 'left_after_start'
  from public.games g
  where g.id = p.game_id and p.game_id = p_game and p.user_id = p_user and p.status = 'active';
$fn$;

-- Ana conclui (ou pede o preview) e guarda o retorno em t.<p_name>.
create function pg_temp.ana_calls(
  p_fn text, p_name text, p_game uuid, p_total integer default null, p_absent uuid[] default '{}'
)
returns void
language plpgsql
as $fn$
begin
  perform pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
  set local role authenticated;
  execute format(
    'select set_config(%L, public.%I(%L, %L, %L)::text, true)',
    't.' || p_name, p_fn, p_game, p_total, p_absent
  );
  reset role;
end;
$fn$;

-- Retrato das tabelas que a conclusão grava, para conferir que nada mudou.
create function pg_temp.snapshot()
returns text
language sql
as $fn$
  select md5(concat_ws('|',
    (select string_agg(t::text, ',' order by t.id) from public.games t),
    (select string_agg(t::text, ',' order by t.id) from public.game_participants t),
    (select string_agg(t::text, ',' order by t.id) from public.charges t),
    (select string_agg(t::text, ',' order by t.id) from public.charge_events t),
    (select string_agg(t::text, ',' order by t.id) from public.notifications t),
    (select string_agg(t::text, ',' order by t.id) from public.audit_log t)
  ));
$fn$;

-- =========================================================================
-- Limites de tempo (seção 3)
-- =========================================================================

-- T11. Fim 1 µs depois de now().
savepoint t11;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000601', 10000, 10, now() + interval '1 microsecond');
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000601') $$,
  'P0001', 'GAME_NOT_ENDED', 'T11: GAME_NOT_ENDED antes do fim'
);
reset role;
rollback to savepoint t11;

-- T12. Fim = now().
savepoint t12;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000602', 10000, 10, now());
select pg_temp.ana_calls('complete_game', 't12', '00000000-0000-0000-0000-000000000602');
select results_eq(
  $$ select status::text, completion_mode::text from public.games
     where id = '00000000-0000-0000-0000-000000000602' $$,
  $$ values ('completed', 'manual') $$,
  'T12: conclui no fim, completion_mode = manual'
);
rollback to savepoint t12;

-- T13. Fim + 1 h, 1 µs depois de now().
savepoint t13;
select pg_temp.ended_game(
  '00000000-0000-0000-0000-000000000603', 10000, 10, now() - interval '1 hour' + interval '1 microsecond'
);
select public.auto_complete_due_games();
select is(
  (select status::text from public.games where id = '00000000-0000-0000-0000-000000000603'), 'open',
  'T13: a automática não mexe no jogo antes de fim + 1 h'
);
rollback to savepoint t13;

-- T14. Fim + 1 h = now().
savepoint t14;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000604', 10000, 10, now() - interval '1 hour');
select pg_temp.fill('00000000-0000-0000-0000-000000000604', 4);
select public.auto_complete_due_games();
select results_eq(
  $$ select status::text, completion_mode::text, completed_by from public.games
     where id = '00000000-0000-0000-0000-000000000604' $$,
  $$ values ('completed', 'automatic', null::uuid) $$,
  'T14: conclui em fim + 1 h, completion_mode = automatic, sem autor'
);
rollback to savepoint t14;

-- T15. Já concluído manualmente.
savepoint t15;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000605', 10000, 10, now() - interval '2 hours');
select pg_temp.fill('00000000-0000-0000-0000-000000000605', 4);
select pg_temp.ana_calls('complete_game', 't15', '00000000-0000-0000-0000-000000000605');
select public.auto_complete_due_games();
select results_eq(
  $$ select count(*)::integer, min(g.completion_mode::text)
     from public.charges c join public.games g on g.id = c.game_id
     where c.game_id = '00000000-0000-0000-0000-000000000605' $$,
  $$ values (3, 'manual') $$,
  'T15: a automática não cria valor novo nem muda a conclusão manual'
);
rollback to savepoint t15;

-- =========================================================================
-- Faltas na conclusão automática (seção 6)
-- =========================================================================

-- F03. Edu sai às 20h30 (30 min depois do início); conclusão automática.
savepoint f03;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000606', 10000, 10, now() - interval '1 hour');
select pg_temp.fill('00000000-0000-0000-0000-000000000606', 10);
select pg_temp.left_after_start('00000000-0000-0000-0000-000000000606', '00000000-0000-0000-0000-00000000000e', 30);
select public.auto_complete_due_games();
select results_eq(
  $$ select kind::text, amount_cents from public.charges
     where game_id = '00000000-0000-0000-0000-000000000606'
       and payer_id = '00000000-0000-0000-0000-00000000000e' $$,
  $$ values ('absence_penalty', 1000) $$,
  'F03: Edu mantém a falta, com absence_penalty de 1.000 (RN49)'
);
rollback to savepoint f03;

-- F04. Ninguém saiu; conclusão automática.
savepoint f04;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000607', 10000, 10, now() - interval '1 hour');
select pg_temp.fill('00000000-0000-0000-0000-000000000607', 10);
select public.auto_complete_due_games();
select results_eq(
  $$ select count(*)::integer, min(kind::text), max(kind::text),
            (select total_cents from public.games where id = '00000000-0000-0000-0000-000000000607'),
            (select count(*)::integer from public.game_participants
             where game_id = '00000000-0000-0000-0000-000000000607' and absent)
     from public.charges where game_id = '00000000-0000-0000-0000-000000000607' $$,
  $$ values (9, 'share', 'share', 10000, 0) $$,
  'F04: 9 valores share, ninguém com falta, total sem mudança'
);
rollback to savepoint f04;

-- =========================================================================
-- Conclusão (seção 13.1)
-- =========================================================================

-- Z01. Jogo base do R01: 10 na lista; Carla e P09 com multa de cancelamento mantida.
savepoint z01;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000611', 25000, 12);
select pg_temp.join('00000000-0000-0000-0000-000000000611', '00000000-0000-0000-0000-00000000000b');
select pg_temp.join('00000000-0000-0000-0000-000000000611', '00000000-0000-0000-0000-00000000000e');
select pg_temp.join('00000000-0000-0000-0000-000000000611', pg_temp.p(i)) from generate_series(1, 7) i;
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000611', '00000000-0000-0000-0000-00000000000c', 20);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000611', pg_temp.p(9), 40);
select pg_temp.ana_calls('complete_game', 'z01', '00000000-0000-0000-0000-000000000611');
select results_eq(
  $$ select status::text, share_cents, completed_at, completion_mode::text, completed_by
     from public.games where id = '00000000-0000-0000-0000-000000000611' $$,
  $$ values ('completed', 2084, now(), 'manual', '00000000-0000-0000-0000-00000000000a'::uuid) $$,
  'Z01a: completed, share_cents 2.084, completed_at = now(), manual, por Ana'
);
select results_eq(
  $$ select count(*)::integer, count(*) filter (where status = 'pending')::integer,
            count(*) filter (where receiver_id = '00000000-0000-0000-0000-00000000000a')::integer
     from public.charges where game_id = '00000000-0000-0000-0000-000000000611' $$,
  $$ values (11, 11, 11) $$,
  'Z01b: 11 valores Pendentes, todos devidos a Ana'
);
select results_eq(
  $$ select count(*)::integer, count(distinct e.charge_id)::integer,
            count(*) filter (where e.from_status is null and e.to_status = 'pending'
                             and e.actor_id = '00000000-0000-0000-0000-00000000000a')::integer
     from public.charge_events e join public.charges c on c.id = e.charge_id
     where c.game_id = '00000000-0000-0000-0000-000000000611' $$,
  $$ values (11, 11, 11) $$,
  'Z01c: um charge_events por valor, de nulo para pending, com actor_id = Ana'
);
select results_eq(
  $$ select event, actor_id, entity_type from public.audit_log
     where entity_id = '00000000-0000-0000-0000-000000000611' $$,
  $$ values ('game_completed'::text, '00000000-0000-0000-0000-00000000000a'::uuid, 'game'::text) $$,
  'Z01d: uma linha game_completed em audit_log'
);
-- A partir da etapa A da fatia 7 (RN110): um aviso por pessoa (CN01).
select is_empty(
  $$ select 1 from public.notifications where type = 'game_completed' $$,
  'Z01e (CN01): nenhum game_completed, porque Ana concluiu e é a única sem valor'
);
select bag_eq(
  $$ select user_id, type::text from public.notifications $$,
  $$ select payer_id, 'charge_created' from public.charges
     where game_id = '00000000-0000-0000-0000-000000000611' $$,
  'Z01f (CN01): cada pagador tem exatamente uma notificação deste jogo, o charge_created'
);
select set_eq(
  $$ select n.user_id, n.data from public.notifications n where n.type = 'charge_created' $$,
  $$ select c.payer_id, jsonb_build_object(
       'game_id', c.game_id, 'group_name', 'Vôlei de Quinta', 'location_name', 'Quadra do Sesc',
       'starts_at', g.starts_at, 'charge_id', c.id, 'kind', c.kind, 'amount_cents', c.amount_cents,
       'origin', 'completion')
     from public.charges c join public.games g on g.id = c.game_id
     where c.game_id = '00000000-0000-0000-0000-000000000611' $$,
  'Z01g: charge_created a cada pagador, com o data da seção 5 do contrato e origin completion'
);
select is(
  (select count(*)::integer from public.notifications), 11,
  'Z01h (CN01): 11 notificações, uma por valor criado'
);
rollback to savepoint z01;

-- Z02. Jogo base do R06 (6 na lista).
savepoint z02;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000612', 25000, 12);
select pg_temp.fill('00000000-0000-0000-0000-000000000612', 6);
select pg_temp.ana_calls('complete_game', 'z02', '00000000-0000-0000-0000-000000000612');
select is(
  pg_temp.saved('z02'),
  jsonb_build_object(
    'game_id', '00000000-0000-0000-0000-000000000612', 'share_cents', 2084,
    'total_to_receive_cents', 10420, 'receiver_covered_cents', 14580, 'uncovered_slots', 6,
    'penalties_exempted', 0, 'charges_created', 5
  ),
  'Z02: o retorno de complete_game'
);
rollback to savepoint z02;

-- Z03. Preview igual à conclusão, sem gravar, nos jogos base do R01, R04, R06 e R07.
savepoint z03;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000613', 25000, 12);
select pg_temp.fill('00000000-0000-0000-0000-000000000613', 10);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000613', pg_temp.p(9), 20);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000613', pg_temp.p(10), 40);
select pg_temp.ended_game('00000000-0000-0000-0000-000000000614', 1, 10);
select pg_temp.fill('00000000-0000-0000-0000-000000000614', 10);
select pg_temp.ended_game('00000000-0000-0000-0000-000000000615', 25000, 12);
select pg_temp.fill('00000000-0000-0000-0000-000000000615', 6);
select pg_temp.ended_game('00000000-0000-0000-0000-000000000616', 25000, 12);
select pg_temp.fill('00000000-0000-0000-0000-000000000616', 12);
select set_config('t.z03_before', to_jsonb(pg_temp.snapshot())::text, true);
select pg_temp.ana_calls('preview_complete_game', 'z03p1', '00000000-0000-0000-0000-000000000613');
select pg_temp.ana_calls('preview_complete_game', 'z03p4', '00000000-0000-0000-0000-000000000614');
select pg_temp.ana_calls('preview_complete_game', 'z03p6', '00000000-0000-0000-0000-000000000615');
select pg_temp.ana_calls('preview_complete_game', 'z03p7', '00000000-0000-0000-0000-000000000616', 30000);
select is(
  to_jsonb(pg_temp.snapshot()), pg_temp.saved('z03_before'),
  'Z03a: o preview não grava nada em games, game_participants, charges, charge_events, notifications e audit_log'
);
select pg_temp.ana_calls('complete_game', 'z03c1', '00000000-0000-0000-0000-000000000613');
select pg_temp.ana_calls('complete_game', 'z03c4', '00000000-0000-0000-0000-000000000614');
select pg_temp.ana_calls('complete_game', 'z03c6', '00000000-0000-0000-0000-000000000615');
select pg_temp.ana_calls('complete_game', 'z03c7', '00000000-0000-0000-0000-000000000616', 30000);
select is(pg_temp.saved('z03p1'), pg_temp.saved('z03c1'), 'Z03b: preview do R01 igual à conclusão');
select is(pg_temp.saved('z03p4'), pg_temp.saved('z03c4'), 'Z03c: preview do R04 igual à conclusão');
select is(pg_temp.saved('z03p6'), pg_temp.saved('z03c6'), 'Z03d: preview do R06 igual à conclusão');
select is(pg_temp.saved('z03p7'), pg_temp.saved('z03c7'), 'Z03e: preview do R07 igual à conclusão');
rollback to savepoint z03;

-- Z04. Erros, sem gravar nada.
savepoint z04;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000617', 10000, 10);
select pg_temp.fill('00000000-0000-0000-0000-000000000617', 4);
select pg_temp.ended_game('00000000-0000-0000-0000-000000000618', 10000, 10);
update public.games set status = 'cancelled', cancelled_at = now() - interval '1 day',
  cancelled_by = '00000000-0000-0000-0000-00000000000a'
where id = '00000000-0000-0000-0000-000000000618';
select pg_temp.ended_game('00000000-0000-0000-0000-000000000619', 10000, 10);
select pg_temp.ana_calls('complete_game', 'z04done', '00000000-0000-0000-0000-000000000619');
select set_config('t.z04_before', to_jsonb(pg_temp.snapshot())::text, true);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000617') $$,
  'P0001', 'NOT_GAME_ADMIN', 'Z04a: Bruno conclui: NOT_GAME_ADMIN'
);
select throws_ok(
  $$ select public.preview_complete_game('00000000-0000-0000-0000-000000000617') $$,
  'P0001', 'NOT_GAME_ADMIN', 'Z04b: Bruno pede o preview: NOT_GAME_ADMIN'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000618') $$,
  'P0001', 'GAME_NOT_OPEN', 'Z04c: jogo cancelado: GAME_NOT_OPEN'
);
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000619') $$,
  'P0001', 'GAME_NOT_OPEN', 'Z04d: jogo já concluído: GAME_NOT_OPEN'
);
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-0000000006ff') $$,
  'P0001', 'NOT_FOUND', 'Z04e: uuid qualquer: NOT_FOUND'
);
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000617', 0) $$,
  'P0001', 'INVALID_INPUT', 'Z04f: total 0: INVALID_INPUT'
);
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000617', -1) $$,
  'P0001', 'INVALID_INPUT', 'Z04g: total -1: INVALID_INPUT'
);
select throws_ok(
  $$ select public.preview_complete_game('00000000-0000-0000-0000-000000000617', 0) $$,
  'P0001', 'INVALID_INPUT', 'Z04h: preview com total 0: INVALID_INPUT'
);
reset role;
select is(
  to_jsonb(pg_temp.snapshot()), pg_temp.saved('z04_before'),
  'Z04i: nada é gravado em nenhum dos casos'
);
rollback to savepoint z04;

-- Z05. Automática com Edu left_after_start com falta.
savepoint z05;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000620', 10000, 10, now() - interval '61 minutes');
select pg_temp.fill('00000000-0000-0000-0000-000000000620', 5);
select pg_temp.left_after_start('00000000-0000-0000-0000-000000000620', '00000000-0000-0000-0000-00000000000e', 30);
select public.auto_complete_due_games();
select results_eq(
  $$ select completion_mode::text, total_cents from public.games
     where id = '00000000-0000-0000-0000-000000000620' $$,
  $$ values ('automatic', 10000) $$,
  'Z05a: automatic, o total não muda'
);
select is(
  (select kind::text from public.charges
   where game_id = '00000000-0000-0000-0000-000000000620'
     and payer_id = '00000000-0000-0000-0000-00000000000e'),
  'absence_penalty', 'Z05b: Edu tem absence_penalty (F03)'
);
select results_eq(
  $$ select count(*)::integer, count(e.actor_id)::integer
     from public.charge_events e join public.charges c on c.id = e.charge_id
     where c.game_id = '00000000-0000-0000-0000-000000000620' $$,
  $$ values (4, 0) $$,
  'Z05c: os charge_events têm actor_id nulo'
);
select results_eq(
  $$ select event, actor_id from public.audit_log
     where entity_id = '00000000-0000-0000-0000-000000000620' $$,
  $$ values ('game_completed'::text, null::uuid) $$,
  'Z05d: audit_log com actor_id nulo'
);
-- A partir da etapa A da fatia 7 (RN110): um aviso por pessoa (CN02).
select set_eq(
  $$ select user_id from public.notifications where type = 'game_completed' $$,
  array['00000000-0000-0000-0000-00000000000a']::uuid[],
  'Z05e (CN02): game_completed só a Ana, a recebedora'
);
select is(
  (select count(*)::integer from public.notifications
   where type = 'game_completed' and data ->> 'completion_mode' = 'automatic'),
  1, 'Z05f (CN02): um game_completed, com completion_mode automatic'
);
select bag_eq(
  $$ select user_id, type::text from public.notifications
     where user_id <> '00000000-0000-0000-0000-00000000000a' $$,
  $$ select payer_id, 'charge_created' from public.charges
     where game_id = '00000000-0000-0000-0000-000000000620' $$,
  'CN02a: cada pagador, inclusive o Edu com a falta, tem só o charge_created'
);
select is_empty(
  $$ select 1 from public.notifications
     where user_id = '00000000-0000-0000-0000-00000000000a' and type = 'charge_created' $$,
  'CN02b: Ana não tem charge_created'
);
rollback to savepoint z05;

-- CN03. Edu, admin e na lista, conclui: ele paga e recebe só o charge_created;
-- Ana, recebedora, recebe o game_completed (RN110).
savepoint cn03;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000622', 10000, 10);
select pg_temp.fill('00000000-0000-0000-0000-000000000622', 4);
insert into public.game_admins (game_id, user_id, added_by)
values ('00000000-0000-0000-0000-000000000622', '00000000-0000-0000-0000-00000000000e',
        '00000000-0000-0000-0000-00000000000a');
select pg_temp.login_as('00000000-0000-0000-0000-00000000000e');
set local role authenticated;
select public.complete_game('00000000-0000-0000-0000-000000000622');
reset role;
select bag_eq(
  $$ select user_id, type::text from public.notifications $$,
  $$ values ('00000000-0000-0000-0000-00000000000a'::uuid, 'game_completed'),
            ('00000000-0000-0000-0000-00000000000b', 'charge_created'),
            ('00000000-0000-0000-0000-00000000000c', 'charge_created'),
            ('00000000-0000-0000-0000-00000000000e', 'charge_created') $$,
  'CN03a: Ana tem o game_completed; Edu, que concluiu e paga, só o charge_created'
);
select is(
  (select data from public.notifications
   where type = 'game_completed' and user_id = '00000000-0000-0000-0000-00000000000a'),
  (select jsonb_build_object(
     'game_id', id, 'group_name', 'Vôlei de Quinta', 'location_name', 'Quadra do Sesc',
     'starts_at', starts_at, 'completion_mode', 'manual')
   from public.games where id = '00000000-0000-0000-0000-000000000622'),
  'CN03b: data de game_completed como na seção 5 do contrato, manual'
);
rollback to savepoint cn03;

-- Z06. Jogo concluído: cancelar e concluir de novo.
savepoint z06;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000621', 10000, 10);
select pg_temp.fill('00000000-0000-0000-0000-000000000621', 4);
select pg_temp.ana_calls('complete_game', 'z06', '00000000-0000-0000-0000-000000000621');
select set_config('t.z06_before', to_jsonb(pg_temp.snapshot())::text, true);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select throws_ok(
  $$ select public.cancel_game('00000000-0000-0000-0000-000000000621') $$,
  'P0001', 'GAME_NOT_OPEN', 'Z06a: cancelar o jogo concluído: GAME_NOT_OPEN'
);
select throws_ok(
  $$ select public.complete_game('00000000-0000-0000-0000-000000000621', 20000) $$,
  'P0001', 'GAME_NOT_OPEN', 'Z06b: concluir de novo: GAME_NOT_OPEN'
);
reset role;
select is(
  to_jsonb(pg_temp.snapshot()), pg_temp.saved('z06_before'),
  'Z06c: share_cents, total_cents e os valores não mudam (RN36)'
);
rollback to savepoint z06;

-- =========================================================================
-- Etapa B: T16 (seção 3), Z08 e Z09 (seção 13.2)
-- =========================================================================

-- T16. Prazo mudou de 18h para 19h depois de um cancelamento às 18h30, já
-- classificado como fora do prazo: continua fora do prazo na conclusão (RN35).
savepoint t16;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000630', 10000, 10);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000630', '00000000-0000-0000-0000-00000000000c', 30);
update public.games set cancellation_deadline = cancellation_deadline + interval '1 hour'
where id = '00000000-0000-0000-0000-000000000630';
select pg_temp.fill('00000000-0000-0000-0000-000000000630', 4);
select pg_temp.ana_calls('complete_game', 't16', '00000000-0000-0000-0000-000000000630');
select results_eq(
  $$ select p.late_cancellation, p.late_cancellation_exempt, c.kind::text
     from public.game_participants p join public.charges c on c.participant_id = p.id
     where p.game_id = '00000000-0000-0000-0000-000000000630'
       and p.user_id = '00000000-0000-0000-0000-00000000000c' $$,
  $$ values (true, false, 'late_cancellation_penalty') $$,
  'T16: o cancelamento continua fora do prazo, com a multa mantida'
);
rollback to savepoint t16;

-- Z08. Jogo concluído do F09: multas Pendentes do Edu (saiu às 20h30) e do P01
-- (marcado pela Ana). Carla na lista, sem ser admin.
savepoint z08;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000631', 10000, 10);
select pg_temp.fill('00000000-0000-0000-0000-000000000631', 10);
select pg_temp.left_after_start('00000000-0000-0000-0000-000000000631', '00000000-0000-0000-0000-00000000000e', 30);
select pg_temp.ana_calls(
  'complete_game', 'z08c', '00000000-0000-0000-0000-000000000631', null,
  array['00000000-0000-0000-0000-00000000000e'::uuid, pg_temp.p(1)]
);
select set_config(
  't.z08_edu',
  (select id::text from public.charges
   where game_id = '00000000-0000-0000-0000-000000000631'
     and payer_id = '00000000-0000-0000-0000-00000000000e'),
  true
);
select set_config(
  't.z08_p01',
  (select id::text from public.charges
   where game_id = '00000000-0000-0000-0000-000000000631' and payer_id = pg_temp.p(1)),
  true
);
delete from public.notifications;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select set_config(
  't.z08', public.waive_penalty(current_setting('t.z08_edu')::uuid)::text, true
);
reset role;
select is(
  pg_temp.saved('z08'),
  jsonb_build_object('charge_id', current_setting('t.z08_edu'), 'status', 'waived'),
  'Z08a: devolve charge_id e status waived'
);
select results_eq(
  format(
    $q$ select status::text, waive_reason::text, waived_by, waived_at = now()
        from public.charges where id = %L $q$,
    current_setting('t.z08_edu')
  ),
  $$ values ('waived', 'manual_waiver', '00000000-0000-0000-0000-00000000000a'::uuid, true) $$,
  'Z08b: waived, manual_waiver, waived_by Ana, waived_at = now()'
);
select results_eq(
  format(
    $q$ select from_status::text, to_status::text, actor_id from public.charge_events
        where charge_id = %L order by from_status nulls first $q$,
    current_setting('t.z08_edu')
  ),
  $$ values (null::text, 'pending', '00000000-0000-0000-0000-00000000000a'::uuid),
            ('pending', 'waived', '00000000-0000-0000-0000-00000000000a'::uuid) $$,
  'Z08c: um charge_events de pending para waived, com actor_id = Ana'
);
select results_eq(
  $$ select type::text, user_id, data from public.notifications $$,
  format(
    $q$ values ('penalty_waived', '00000000-0000-0000-0000-00000000000e'::uuid,
          private.game_notification_data('00000000-0000-0000-0000-000000000631')
          || jsonb_build_object('charge_id', %L, 'reason', 'manual_waiver')) $q$,
    current_setting('t.z08_edu')
  ),
  'Z08d: notifica penalty_waived ao Edu, com reason manual_waiver'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select throws_ok(
  format('select public.waive_penalty(%L)', current_setting('t.z08_p01')),
  'P0001', 'NOT_GAME_ADMIN', 'Z08e: Carla isenta a multa do P01: NOT_GAME_ADMIN'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select throws_ok(
  $$ select public.waive_penalty('00000000-0000-0000-0000-0000000006ff') $$,
  'P0001', 'NOT_FOUND', 'Z08f: uuid qualquer: NOT_FOUND'
);
reset role;
rollback to savepoint z08;

-- Z09. Jogo base do I01, com os papéis da research R5 de
-- specs/007-conclusao-etapa-b: Carla (18h10), Edu (18h30) e P01 (19h20)
-- cancelam; 8 no início. Ana, recebedora e admin, conclui.
savepoint z09;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000632', 10000, 10);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000632', '00000000-0000-0000-0000-00000000000c', 10);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000632', '00000000-0000-0000-0000-00000000000e', 30);
select pg_temp.late_cancel('00000000-0000-0000-0000-000000000632', pg_temp.p(1), 80);
select pg_temp.fill('00000000-0000-0000-0000-000000000632', 8);
select pg_temp.ana_calls('complete_game', 'z09', '00000000-0000-0000-0000-000000000632');
select set_eq(
  $$ select user_id, late_cancellation_exempt from public.game_participants
     where game_id = '00000000-0000-0000-0000-000000000632' and status = 'cancelled' $$,
  format(
    $q$ values ('00000000-0000-0000-0000-00000000000c'::uuid, true),
               ('00000000-0000-0000-0000-00000000000e'::uuid, false),
               (%L::uuid, false) $q$,
    pg_temp.p(1)
  ),
  'Z09a: late_cancellation_exempt true na Carla e false nas mantidas'
);
select results_eq(
  $$ select user_id, data from public.notifications where type = 'penalty_waived' $$,
  $$ values ('00000000-0000-0000-0000-00000000000c'::uuid,
       private.game_notification_data('00000000-0000-0000-0000-000000000632')
       || jsonb_build_object('charge_id', null, 'reason', 'automatic')) $$,
  'Z09b: penalty_waived só à Carla, com charge_id nulo e reason automatic'
);
rollback to savepoint z09;

-- =========================================================================
-- Etapa C: Z10 a Z15 (seção 13.2)
-- =========================================================================

-- A pessoa chama change_receiver e guarda o retorno em t.<p_name>.
create function pg_temp.change_as(p_user uuid, p_game uuid, p_new uuid, p_name text)
returns void
language plpgsql
as $fn$
begin
  perform pg_temp.login_as(p_user);
  set local role authenticated;
  perform set_config('t.' || p_name, public.change_receiver(p_game, p_new)::text, true);
  reset role;
end;
$fn$;

-- Z10. Jogo base antes do início, com Carla na lista: Ana passa o recebimento.
savepoint z10;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000641', 9000, 10, now() + interval '3 hours');
select pg_temp.join('00000000-0000-0000-0000-000000000641', '00000000-0000-0000-0000-00000000000c');
select pg_temp.change_as(
  '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000641',
  '00000000-0000-0000-0000-00000000000c', 'z10'
);
select is(
  pg_temp.saved('z10'),
  jsonb_build_object(
    'game_id', '00000000-0000-0000-0000-000000000641',
    'receiver_id', '00000000-0000-0000-0000-00000000000c',
    'charges_transferred', 0, 'charge_created', false
  ),
  'Z10a: devolve o novo recebedor, 0 transferidos e charge_created falso'
);
select is(
  (select receiver_id from public.games where id = '00000000-0000-0000-0000-000000000641'),
  '00000000-0000-0000-0000-00000000000c'::uuid,
  'Z10b: games.receiver_id = Carla'
);
select results_eq(
  $$ select old_receiver_id, new_receiver_id, changed_by, after_completion, changed_at = now()
     from public.receiver_changes where game_id = '00000000-0000-0000-0000-000000000641' $$,
  $$ values ('00000000-0000-0000-0000-00000000000a'::uuid, '00000000-0000-0000-0000-00000000000c'::uuid,
             '00000000-0000-0000-0000-00000000000a'::uuid, false, true) $$,
  'Z10c: uma linha em receiver_changes com o antigo, o novo, o autor e o instante'
);
select is(
  (select count(*)::integer from public.charges where game_id = '00000000-0000-0000-0000-000000000641'),
  0, 'Z10d: nenhum valor'
);
select results_eq(
  $$ select type::text, user_id, data from public.notifications $$,
  $$ values ('receiver_changed', '00000000-0000-0000-0000-00000000000c'::uuid,
       private.game_notification_data('00000000-0000-0000-0000-000000000641')
       || jsonb_build_object(
            'old_receiver_id', '00000000-0000-0000-0000-00000000000a',
            'new_receiver_id', '00000000-0000-0000-0000-00000000000c')) $$,
  'Z10e: notifica receiver_changed só à Carla (Ana trocou)'
);
select results_eq(
  $$ select event, actor_id, entity_type, entity_id from public.audit_log $$,
  $$ values ('receiver_changed', '00000000-0000-0000-0000-00000000000a'::uuid, 'game',
             '00000000-0000-0000-0000-000000000641'::uuid) $$,
  'Z10f: audit_log com receiver_changed'
);

-- Z11. Depois do Z10: Ana sai da lista; Carla, agora recebedora, não (RN29).
savepoint z11;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select lives_ok(
  $$ select public.leave_game('00000000-0000-0000-0000-000000000641') $$,
  'Z11a: Ana sai da lista'
);
reset role;
select is(
  (select status::text from public.game_participants
   where game_id = '00000000-0000-0000-0000-000000000641'
     and user_id = '00000000-0000-0000-0000-00000000000a'),
  'cancelled', 'Z11b: a passagem da Ana fica cancelled'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select throws_ok(
  $$ select public.leave_game('00000000-0000-0000-0000-000000000641') $$,
  'P0001', 'RECEIVER_LOCKED', 'Z11c: Carla tenta sair: RECEIVER_LOCKED'
);
reset role;
rollback to savepoint z11;

-- Z12. Depois do Z10, com Carla também admin do jogo: Ana sai do Quinta. O
-- Bruno vira admin do grupo para a Ana não ser a última (research R6).
savepoint z12;
insert into public.game_admins (game_id, user_id, added_by)
values (
  '00000000-0000-0000-0000-000000000641', '00000000-0000-0000-0000-00000000000c',
  '00000000-0000-0000-0000-00000000000a'
);
update public.group_members set role = 'admin'
where group_id = '00000000-0000-0000-0000-000000000301'
  and user_id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select lives_ok(
  $$ select public.leave_group('00000000-0000-0000-0000-000000000301') $$,
  'Z12a: o jogo não bloqueia a saída da Ana como recebedora (RN16)'
);
reset role;
select results_eq(
  $$ select status::text, removal_reason::text from public.game_participants
     where game_id = '00000000-0000-0000-0000-000000000641'
       and user_id = '00000000-0000-0000-0000-00000000000a' $$,
  $$ values ('removed', 'left_group') $$,
  'Z12b: a saída segue a seção 12.3: a passagem da Ana fica removed por left_group'
);
select results_eq(
  $$ select user_id from public.game_admins where game_id = '00000000-0000-0000-0000-000000000641' $$,
  $$ values ('00000000-0000-0000-0000-00000000000c'::uuid) $$,
  'Z12c: Ana deixa de ser admin do jogo, e a Carla continua'
);
rollback to savepoint z12;
rollback to savepoint z10;

-- Z13. Jogo base antes do início: Bruno não é admin; Edu não tem chave Pix.
savepoint z13;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000643', 9000, 10, now() + interval '3 hours');
select pg_temp.join('00000000-0000-0000-0000-000000000643', '00000000-0000-0000-0000-00000000000b');
select pg_temp.join('00000000-0000-0000-0000-000000000643', '00000000-0000-0000-0000-00000000000c');
select pg_temp.join('00000000-0000-0000-0000-000000000643', '00000000-0000-0000-0000-00000000000e');
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.change_receiver('00000000-0000-0000-0000-000000000643',
       '00000000-0000-0000-0000-00000000000c') $$,
  'P0001', 'NOT_GAME_ADMIN', 'Z13a: Bruno troca: NOT_GAME_ADMIN'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select throws_ok(
  $$ select public.change_receiver('00000000-0000-0000-0000-000000000643',
       '00000000-0000-0000-0000-00000000000e') $$,
  'P0001', 'RECEIVER_NEEDS_PIX_KEY', 'Z13b: Ana troca para o Edu, sem chave Pix: RECEIVER_NEEDS_PIX_KEY'
);
reset role;
rollback to savepoint z13;

-- Z14. Troca antes da conclusão (jogo depois do fim) e depois a conclusão: os
-- valores são devidos à Carla, e a Ana paga a parte dela (seção 7).
savepoint z14;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000644', 9000, 3);
select pg_temp.join('00000000-0000-0000-0000-000000000644', '00000000-0000-0000-0000-00000000000b');
select pg_temp.join('00000000-0000-0000-0000-000000000644', '00000000-0000-0000-0000-00000000000c');
select pg_temp.change_as(
  '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000644',
  '00000000-0000-0000-0000-00000000000c', 'z14c'
);
select pg_temp.ana_calls('complete_game', 'z14', '00000000-0000-0000-0000-000000000644');
select set_eq(
  $$ select payer_id, receiver_id, kind::text, amount_cents, status::text from public.charges
     where game_id = '00000000-0000-0000-0000-000000000644' $$,
  $$ values ('00000000-0000-0000-0000-00000000000a'::uuid, '00000000-0000-0000-0000-00000000000c'::uuid,
             'share', 3000, 'pending'),
            ('00000000-0000-0000-0000-00000000000b'::uuid, '00000000-0000-0000-0000-00000000000c'::uuid,
             'share', 3000, 'pending') $$,
  'Z14a: Ana e Bruno devem a parte à Carla; a Carla não tem valor'
);
select is(
  (pg_temp.saved('z14') ->> 'total_to_receive_cents')::integer, 6000,
  'Z14b: a Carla recebe R$ 60,00'
);
rollback to savepoint z14;

-- Z15. Base do V02 (seção 7): R$ 100,00, limite 5; Bruno Pago, Carla e P01
-- ("Davi") Pendentes, Edu com multa por falta. Ana troca para a Carla.
savepoint z15;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000645', 10000, 5);
select pg_temp.join('00000000-0000-0000-0000-000000000645', '00000000-0000-0000-0000-00000000000b');
select pg_temp.join('00000000-0000-0000-0000-000000000645', '00000000-0000-0000-0000-00000000000c');
select pg_temp.join('00000000-0000-0000-0000-000000000645', pg_temp.p(1));
select pg_temp.join('00000000-0000-0000-0000-000000000645', '00000000-0000-0000-0000-00000000000e');
select pg_temp.ana_calls(
  'complete_game', 'z15c', '00000000-0000-0000-0000-000000000645', null,
  array['00000000-0000-0000-0000-00000000000e'::uuid]
);
update public.charges set status = 'paid', paid_at = now(), paid_via = 'manual'
where game_id = '00000000-0000-0000-0000-000000000645'
  and payer_id = '00000000-0000-0000-0000-00000000000b';
delete from public.notifications;
delete from public.audit_log;
select pg_temp.change_as(
  '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000645',
  '00000000-0000-0000-0000-00000000000c', 'z15'
);
select is(
  pg_temp.saved('z15'),
  jsonb_build_object(
    'game_id', '00000000-0000-0000-0000-000000000645',
    'receiver_id', '00000000-0000-0000-0000-00000000000c',
    'charges_transferred', 2, 'charge_created', true
  ),
  'Z15a: devolve charges_transferred 2 e charge_created verdadeiro'
);
select results_eq(
  $$ select c.status::text, c.waive_reason::text, c.waived_by, c.waived_at = now(),
            e.from_status::text, e.to_status::text, e.actor_id, e.note
     from public.charges c
     join public.charge_events e on e.charge_id = c.id and e.from_status is not null
     where c.game_id = '00000000-0000-0000-0000-000000000645'
       and c.payer_id = '00000000-0000-0000-0000-00000000000c' $$,
  $$ values ('waived', 'receiver_change', '00000000-0000-0000-0000-00000000000a'::uuid, true,
             'pending', 'waived', '00000000-0000-0000-0000-00000000000a'::uuid, 'receiver_change') $$,
  'Z15b: o valor da Carla fica Isento por receiver_change, com o charge_events de pending para waived'
);
select results_eq(
  $$ select c.kind::text, c.amount_cents, c.status::text, c.receiver_id, p.user_id, p.status::text,
            e.from_status::text, e.to_status::text, e.actor_id
     from public.charges c
     join public.game_participants p on p.id = c.participant_id
     join public.charge_events e on e.charge_id = c.id
     where c.game_id = '00000000-0000-0000-0000-000000000645'
       and c.payer_id = '00000000-0000-0000-0000-00000000000a' $$,
  $$ values ('share', 2000, 'pending', '00000000-0000-0000-0000-00000000000c'::uuid,
             '00000000-0000-0000-0000-00000000000a'::uuid, 'active',
             null::text, 'pending', '00000000-0000-0000-0000-00000000000a'::uuid) $$,
  'Z15c: Ana ganha um share de 2.000 devido à Carla, ligado à passagem dela, com o charge_events da criação'
);
select set_eq(
  $$ select type::text as type, user_id, data - 'charge_id' as data from public.notifications $$,
  $$ select 'receiver_changed' as type, u as user_id,
            private.game_notification_data('00000000-0000-0000-0000-000000000645')
            || jsonb_build_object(
                 'old_receiver_id', '00000000-0000-0000-0000-00000000000a',
                 'new_receiver_id', '00000000-0000-0000-0000-00000000000c') as data
     from unnest(array['00000000-0000-0000-0000-00000000000c'::uuid,
                       '00000000-0000-0000-0000-000000000501',
                       '00000000-0000-0000-0000-00000000000e']) u
     union all
     select 'charge_created', '00000000-0000-0000-0000-00000000000a'::uuid,
            private.game_notification_data('00000000-0000-0000-0000-000000000645')
            || jsonb_build_object('kind', 'share', 'amount_cents', 2000,
                                  'origin', 'receiver_change') $$,
  'Z15d: receiver_changed a Carla, Davi e Edu e charge_created à Ana, com origin receiver_change'
);
select is(
  (select data ->> 'charge_id' from public.notifications where type = 'charge_created'),
  (select id::text from public.charges
   where game_id = '00000000-0000-0000-0000-000000000645'
     and payer_id = '00000000-0000-0000-0000-00000000000a'),
  'Z15e: o charge_created traz o id do novo share'
);
select results_eq(
  $$ select r.after_completion, a.event, a.actor_id, a.data
     from public.receiver_changes r
     cross join public.audit_log a
     where r.game_id = '00000000-0000-0000-0000-000000000645' $$,
  $$ values (true, 'receiver_changed', '00000000-0000-0000-0000-00000000000a'::uuid,
             '{"after_completion": true, "charges_transferred": 2, "charge_created": true}'::jsonb) $$,
  'Z15f: receiver_changes com after_completion e audit_log com receiver_changed'
);
select results_eq(
  $$ select share_cents, total_cents from public.games where id = '00000000-0000-0000-0000-000000000645' $$,
  $$ values (2000, 10000) $$,
  'Z15g: share_cents e total_cents não mudam (RN36)'
);
rollback to savepoint z15;

-- CN04. Base do V02, com Edu admin: Edu troca para a Carla. Ana, antiga
-- recebedora que passa a dever, recebe só o charge_created (RN110, RN115).
savepoint cn04;
select pg_temp.ended_game('00000000-0000-0000-0000-000000000646', 10000, 5);
select pg_temp.join('00000000-0000-0000-0000-000000000646', '00000000-0000-0000-0000-00000000000b');
select pg_temp.join('00000000-0000-0000-0000-000000000646', '00000000-0000-0000-0000-00000000000c');
select pg_temp.join('00000000-0000-0000-0000-000000000646', pg_temp.p(1));
select pg_temp.join('00000000-0000-0000-0000-000000000646', '00000000-0000-0000-0000-00000000000e');
insert into public.game_admins (game_id, user_id, added_by)
values ('00000000-0000-0000-0000-000000000646', '00000000-0000-0000-0000-00000000000e',
        '00000000-0000-0000-0000-00000000000a');
select pg_temp.ana_calls(
  'complete_game', 'cn04c', '00000000-0000-0000-0000-000000000646', null,
  array['00000000-0000-0000-0000-00000000000e'::uuid]
);
update public.charges set status = 'paid', paid_at = now(), paid_via = 'manual'
where game_id = '00000000-0000-0000-0000-000000000646'
  and payer_id = '00000000-0000-0000-0000-00000000000b';
delete from public.notifications;
select pg_temp.change_as(
  '00000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-000000000646',
  '00000000-0000-0000-0000-00000000000c', 'cn04'
);
select bag_eq(
  $$ select user_id, type::text from public.notifications $$,
  $$ values ('00000000-0000-0000-0000-00000000000a'::uuid, 'charge_created'),
            ('00000000-0000-0000-0000-00000000000c', 'receiver_changed'),
            ('00000000-0000-0000-0000-000000000501', 'receiver_changed') $$,
  'CN04a: Ana só com charge_created; Carla e Davi com receiver_changed; Edu, que trocou, sem nada'
);
select is(
  (select data ->> 'origin' from public.notifications
   where user_id = '00000000-0000-0000-0000-00000000000a' and type = 'charge_created'),
  'receiver_change', 'CN04b: o charge_created da Ana tem origin receiver_change'
);
rollback to savepoint cn04;

-- Z07. O agendamento.
select results_eq(
  $$ select schedule, command from cron.job where command like '%auto_complete_due_games%' $$,
  $$ values ('*/5 * * * *'::text, 'select public.auto_complete_due_games()'::text) $$,
  'Z07: uma tarefa do pg_cron chama auto_complete_due_games() a cada 5 minutos'
);

select * from finish();
rollback;
