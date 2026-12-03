-- Convites de jogo (fatia 8). Cenários CV01 a CV16 de docs/testes-referencia.md,
-- seção 16.1 (RN14, RN50, RN51, RN55). Contratos: join_game, join_waitlist,
-- regenerate_game_invite e get_game_invite, docs/contratos-api.md, seção 4;
-- docs/rls-matriz.md, fatia 8.
--
-- Base sem depender do seed (research R6 de specs/014-convites): os jogos, os
-- valores e as notificações do seed saem na transação, e entram o Quinta, com a
-- Ana admin e o Bruno e a Carla membros, o Diego e o Edu sem grupo, e dois jogos
-- Abertos que começam daqui a 2 dias: o Sesc, do Quinta, e o Praia, avulso da
-- Ana. Cada cenário roda num savepoint e volta à base no fim.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(56);

-- Personagens (docs/setup.md, seção 8), mais o Edu, que só existe nos testes.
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
    ('00000000-0000-0000-0000-00000000000e'::uuid, 'edu@voleiin.test', 'Edu')
) as u (id, email, name)
on conflict do nothing;

-- Limpeza dos jogos, dos valores, das notificações e das linhas de grupo do seed.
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

update public.profiles set name = u.name, nickname = null, deleted_at = null
from (values ('00000000-0000-0000-0000-00000000000a'::uuid, 'Ana'),
             ('00000000-0000-0000-0000-00000000000b', 'Bruno'),
             ('00000000-0000-0000-0000-00000000000c', 'Carla'),
             ('00000000-0000-0000-0000-00000000000d', 'Diego'),
             ('00000000-0000-0000-0000-00000000000e', 'Edu')) u (id, name)
where profiles.id = u.id;

update public.profile_private
set pix_key_type = 'cpf', pix_key = '12345678909'
where user_id = '00000000-0000-0000-0000-00000000000a';

-- O Quinta: Ana admin, Bruno e Carla membros. Diego e Edu sem grupo.
insert into public.groups (id, name, invite_code, created_by)
values ('00000000-0000-0000-0000-000000000301', 'Vôlei de Quinta', 'VoleiQuinta1',
        '00000000-0000-0000-0000-00000000000a');
insert into public.group_members (group_id, user_id, role)
values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a', 'admin'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000b', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000c', 'member');

-- Sesc (...0801): do Quinta, limite 3, Ana (admin e recebedora) e Bruno na lista.
-- Praia (...0802): avulso da Ana, R$ 40,00, limite 2, Ana na lista.
insert into public.games (
  id, group_id, created_by, receiver_id, invite_code, location_name,
  cancellation_deadline, starts_at, ends_at, total_cents, slot_limit, status
)
values
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-000000000301',
   '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a',
   'ConviteSesc1', 'Quadra do Sesc',
   now() + interval '46 hours', now() + interval '2 days', now() + interval '50 hours',
   9000, 3, 'open'),
  ('00000000-0000-0000-0000-000000000802', null,
   '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a',
   'ConvitePraia', 'Praia do Coqueiro',
   now() + interval '46 hours', now() + interval '2 days', now() + interval '50 hours',
   4000, 2, 'open');
insert into public.game_admins (game_id, user_id)
values
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-000000000802', '00000000-0000-0000-0000-00000000000a');
insert into public.game_participants (game_id, user_id, joined_at)
values
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000a',
   now() - interval '2 hours'),
  ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000b',
   now() - interval '1 hour'),
  ('00000000-0000-0000-0000-000000000802', '00000000-0000-0000-0000-00000000000a',
   now() - interval '2 hours');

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

-- Status da última passagem da pessoa no jogo.
create function pg_temp.passage(p_game uuid, p_user uuid)
returns text
language sql
as $fn$
  select status::text from public.game_participants
  where game_id = p_game and user_id = p_user
  order by joined_at desc limit 1;
$fn$;


-- =========================================================================
-- 16.1 Código (get_game_invite, RN55)
-- =========================================================================

-- CV01. Bruno, na lista, e Ana, admin, recebem o código.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select is(
  public.get_game_invite('00000000-0000-0000-0000-000000000801'),
  '{"invite_code": "ConviteSesc1"}'::jsonb,
  'CV01a: Bruno, na lista, recebe o código do Sesc'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select is(
  public.get_game_invite('00000000-0000-0000-0000-000000000801'),
  '{"invite_code": "ConviteSesc1"}'::jsonb,
  'CV01b: Ana, admin, recebe o código do Sesc'
);
reset role;

-- CV02. Membro fora da lista, quem saiu e quem não vê o jogo.
savepoint cv02;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select lives_ok(
  $$ select public.leave_game('00000000-0000-0000-0000-000000000801') $$,
  'CV02a: Bruno sai da lista do Sesc'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_PARTICIPANT', 'CV02b: Carla, membro fora da lista, recebe NOT_PARTICIPANT'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_PARTICIPANT', 'CV02c: Bruno, depois de sair, recebe NOT_PARTICIPANT'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_FOUND', 'CV02d: Diego, que não vê o Sesc, recebe NOT_FOUND'
);
reset role;
rollback to savepoint cv02;

-- CV03. Quem está só na espera não recebe o código.
savepoint cv03;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select is(
  public.join_game('00000000-0000-0000-0000-000000000801') ->> 'status',
  'confirmed',
  'CV03a: Carla entra no Sesc, que fica Confirmado'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000e');
set local role authenticated;
select lives_ok(
  $$ select public.join_waitlist('00000000-0000-0000-0000-000000000801', 'ConviteSesc1') $$,
  'CV03b: Edu entra na espera do Sesc pelo código'
);
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_PARTICIPANT', 'CV03c: Edu, só na espera, recebe NOT_PARTICIPANT'
);
reset role;
rollback to savepoint cv03;

-- CV04. Ninguém lê invite_code direto em games.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select invite_code from public.games $$,
  '42501', null, 'CV04a: select invite_code from games dá 42501'
);
select throws_ok(
  $$ select * from public.games $$,
  '42501', null, 'CV04b: select * from games dá 42501'
);
select results_eq(
  $$ select id, status::text from public.games $$,
  $$ values ('00000000-0000-0000-0000-000000000801'::uuid, 'open'::text) $$,
  'CV04c: select id, status from games devolve o Sesc'
);
reset role;

-- =========================================================================
-- 16.1 Entrada pelo código (join_game e join_waitlist, RN50)
-- =========================================================================

-- CV05. Diego entra no avulso pelo código.
savepoint cv05;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select lives_ok(
  $$ select set_config('t.cv05',
       public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia')::text, true) $$,
  'CV05a: Diego entra no Praia com ConvitePraia'
);
reset role;
select is(pg_temp.saved('cv05') ->> 'status', 'confirmed', 'CV05b: retorno com status = confirmed (2 de 2)');
select is(
  pg_temp.passage('00000000-0000-0000-0000-000000000802', '00000000-0000-0000-0000-00000000000d'),
  'active', 'CV05c: passagem active do Diego'
);
select results_eq(
  $$ select user_id from public.notifications
     where type = 'game_confirmed' and data ->> 'game_id' = '00000000-0000-0000-0000-000000000802' $$,
  $$ values ('00000000-0000-0000-0000-00000000000a'::uuid) $$,
  'CV05d: game_confirmed só para a Ana'
);
rollback to savepoint cv05;

-- CV06. Sem código, código inexistente, outra caixa e código de outro jogo.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802') $$,
  'P0001', 'NOT_FOUND', 'CV06a: sem código, Diego recebe NOT_FOUND'
);
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', 'ConviteXXXX1') $$,
  'P0001', 'INVITE_INVALID', 'CV06b: código inexistente dá INVITE_INVALID'
);
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', 'convitepraia') $$,
  'P0001', 'INVITE_INVALID', 'CV06c: a caixa conta: convitepraia dá INVITE_INVALID'
);
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', 'ConviteSesc1') $$,
  'P0001', 'INVITE_INVALID', 'CV06d: o código de outro jogo dá INVITE_INVALID'
);
reset role;

-- CV07. Diego, sem grupo, entra num jogo de grupo pelo código.
savepoint cv07;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select lives_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000801', 'ConviteSesc1') $$,
  'CV07a: Diego entra no Sesc com ConviteSesc1'
);
reset role;
select is(
  pg_temp.passage('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000d'),
  'active', 'CV07b: passagem active do Diego no Sesc (RN50)'
);
rollback to savepoint cv07;

-- CV08. Para o membro do grupo, o código é ignorado.
savepoint cv08;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select lives_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000801', 'ErradoErrad1') $$,
  'CV08a: Carla, membro, entra no Sesc com um código errado'
);
reset role;
select is(
  pg_temp.passage('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000c'),
  'active', 'CV08b: passagem active da Carla'
);
rollback to savepoint cv08;

-- =========================================================================
-- 16.1 Regeneração (regenerate_game_invite, RN55)
-- =========================================================================

-- CV09. O código novo invalida o antigo.
savepoint cv09;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select lives_ok(
  $$ select set_config('t.cv09',
       public.regenerate_game_invite('00000000-0000-0000-0000-000000000802')::text, true) $$,
  'CV09a: Ana regenera o código do Praia'
);
select matches(
  pg_temp.saved('cv09') ->> 'invite_code', '^[0-9A-Za-z]{12}$',
  'CV09b: o código novo tem 12 caracteres base62'
);
select isnt(
  pg_temp.saved('cv09') ->> 'invite_code', 'ConvitePraia',
  'CV09c: o código novo é diferente de ConvitePraia'
);
select is(
  public.get_game_invite('00000000-0000-0000-0000-000000000802') ->> 'invite_code',
  pg_temp.saved('cv09') ->> 'invite_code',
  'CV09d: get_game_invite devolve o código novo'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia') $$,
  'P0001', 'INVITE_INVALID', 'CV09e: com o código antigo, INVITE_INVALID'
);
select lives_ok(
  format(
    $$ select public.join_game('00000000-0000-0000-0000-000000000802', %L) $$,
    pg_temp.saved('cv09') ->> 'invite_code'
  ),
  'CV09f: com o código novo, Diego entra'
);
reset role;
rollback to savepoint cv09;

-- CV10. Papel, acesso, estado e depois do início.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.regenerate_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_GAME_ADMIN', 'CV10a: Bruno, que não é admin, recebe NOT_GAME_ADMIN'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.regenerate_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'NOT_FOUND', 'CV10b: Diego, que não vê o Sesc, recebe NOT_FOUND'
);
reset role;
savepoint cv10;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select public.cancel_game('00000000-0000-0000-0000-000000000801');
select throws_ok(
  $$ select public.regenerate_game_invite('00000000-0000-0000-0000-000000000801') $$,
  'P0001', 'GAME_NOT_OPEN', 'CV10c: no Sesc cancelado, GAME_NOT_OPEN'
);
reset role;
rollback to savepoint cv10;
savepoint cv10d;
update public.games
set cancellation_deadline = now() - interval '2 hours', starts_at = now() - interval '1 minute',
    ends_at = now() + interval '2 hours'
where id = '00000000-0000-0000-0000-000000000802';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select lives_ok(
  $$ select public.regenerate_game_invite('00000000-0000-0000-0000-000000000802') $$,
  'CV10d: depois do início, a Ana regenera o Praia'
);
reset role;
rollback to savepoint cv10d;

-- =========================================================================
-- 16.1 Espera (RN50, RN51)
-- =========================================================================

-- CV11 e CV12. A espera pelo código, e de lá para a lista sem código.
savepoint cv11;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000e');
set local role authenticated;
select is(
  public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia') ->> 'status',
  'confirmed',
  'CV11a: Edu entra no Praia pelo código, e a lista enche'
);
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.join_waitlist('00000000-0000-0000-0000-000000000802') $$,
  'P0001', 'NOT_FOUND', 'CV11b: espera sem código, NOT_FOUND'
);
select throws_ok(
  $$ select public.join_waitlist('00000000-0000-0000-0000-000000000802', 'ConviteXXXX1') $$,
  'P0001', 'INVITE_INVALID', 'CV11c: espera com código inexistente, INVITE_INVALID'
);
select lives_ok(
  $$ select public.join_waitlist('00000000-0000-0000-0000-000000000802', 'ConvitePraia') $$,
  'CV11d: com ConvitePraia, Diego entra na espera'
);
reset role;

select pg_temp.login_as('00000000-0000-0000-0000-00000000000e');
set local role authenticated;
select public.leave_game('00000000-0000-0000-0000-000000000802');
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select public.regenerate_game_invite('00000000-0000-0000-0000-000000000802');
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select lives_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', null) $$,
  'CV12a: Diego, na espera, entra na lista sem código, depois do código novo'
);
reset role;
select is(
  pg_temp.passage('00000000-0000-0000-0000-000000000802', '00000000-0000-0000-0000-00000000000d'),
  'active', 'CV12b: passagem active do Diego'
);
select ok(
  (select left_at is not null from public.game_waitlist
   where game_id = '00000000-0000-0000-0000-000000000802'
     and user_id = '00000000-0000-0000-0000-00000000000d'),
  'CV12c: a linha da espera fica com left_at preenchido'
);
rollback to savepoint cv11;

-- CV13. O removido não volta pelo código novo (decisão de 02/12/2026).
savepoint cv13;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia');
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select public.remove_participant(
  '00000000-0000-0000-0000-000000000802', '00000000-0000-0000-0000-00000000000d'
);
select public.regenerate_game_invite('00000000-0000-0000-0000-000000000802');
reset role;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000802') $$,
  'P0001', 'NOT_PARTICIPANT', 'CV13a: o removido recebe NOT_PARTICIPANT'
);
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802') $$,
  'P0001', 'NO_GAME_ACCESS', 'CV13b: sem código, NO_GAME_ACCESS (vê o jogo pela passagem removed)'
);
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia') $$,
  'P0001', 'INVITE_INVALID', 'CV13c: com o código antigo, INVITE_INVALID'
);
select throws_ok(
  $$ select invite_code from public.games $$,
  '42501', null, 'CV13d: select invite_code from games dá 42501'
);
reset role;
rollback to savepoint cv13;

-- CV14. Quem saiu do grupo volta ao jogo pelo código (RN14, item 1).
savepoint cv14;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select lives_ok(
  $$ select public.leave_group('00000000-0000-0000-0000-000000000301') $$,
  'CV14a: Bruno sai do grupo'
);
reset role;
select is(
  pg_temp.passage('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-00000000000b'),
  'removed', 'CV14b: a passagem do Bruno no Sesc fica removed'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000801', null) $$,
  'P0001', 'NO_GAME_ACCESS', 'CV14c: sem código, NO_GAME_ACCESS'
);
select lives_ok(
  $$ select public.join_game('00000000-0000-0000-0000-000000000801', 'ConviteSesc1') $$,
  'CV14d: com ConviteSesc1, Bruno entra de novo'
);
reset role;
rollback to savepoint cv14;

-- CV15. O avulso recebe participante pelo link e chega à conclusão.
savepoint cv15;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000d');
set local role authenticated;
select public.join_game('00000000-0000-0000-0000-000000000802', 'ConvitePraia');
reset role;
update public.games
set cancellation_deadline = now() - interval '4 hours', starts_at = now() - interval '3 hours',
    ends_at = now() - interval '1 hour'
where id = '00000000-0000-0000-0000-000000000802';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000a');
set local role authenticated;
select lives_ok(
  $$ select set_config('t.cv15',
       public.complete_game('00000000-0000-0000-0000-000000000802', null, '{}')::text, true) $$,
  'CV15a: Ana conclui o Praia'
);
reset role;
select is((pg_temp.saved('cv15') ->> 'share_cents')::int, 2000, 'CV15b: share_cents = 2000');
select results_eq(
  $$ select payer_id, receiver_id, kind::text, amount_cents, status::text
     from public.charges where game_id = '00000000-0000-0000-0000-000000000802' $$,
  $$ values ('00000000-0000-0000-0000-00000000000d'::uuid,
             '00000000-0000-0000-0000-00000000000a'::uuid, 'share'::text, 2000, 'pending'::text) $$,
  'CV15c: o Diego ganha um share Pendente de R$ 20,00 para a Ana'
);
select is(
  (select count(*)::int from public.notifications
   where user_id = '00000000-0000-0000-0000-00000000000d' and type = 'charge_created'
     and data ->> 'game_id' = '00000000-0000-0000-0000-000000000802'),
  1, 'CV15d: o Diego recebe a notificação charge_created'
);
rollback to savepoint cv15;

-- CV16. anon não executa as duas funções novas.
select pg_temp.login_as(null);
set local role anon;
select throws_ok(
  $$ select public.get_game_invite('00000000-0000-0000-0000-000000000801') $$,
  '42501', null, 'CV16a: anon não executa get_game_invite'
);
select throws_ok(
  $$ select public.regenerate_game_invite('00000000-0000-0000-0000-000000000801') $$,
  '42501', null, 'CV16b: anon não executa regenerate_game_invite'
);
reset role;
select ok(
  has_function_privilege('authenticated', 'public.get_game_invite(uuid)', 'execute')
  and has_function_privilege('authenticated', 'public.regenerate_game_invite(uuid)', 'execute'),
  'CV16c: authenticated executa as duas'
);

select * from finish();
rollback;
