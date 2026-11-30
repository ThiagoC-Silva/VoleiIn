-- RLS e Realtime das notificações (fatia 7, etapa A). Cenários NR01 a NR08 de
-- docs/testes-referencia.md, seção 15.4. Políticas e privilégios:
-- docs/rls-matriz.md, fatia 7.
--
-- Base: as pessoas da seção 15, uma notificação do Bruno e uma da Carla e a
-- preferência (charge_reminder, false) do Bruno. Cada cenário que escreve roda
-- entre um savepoint e o rollback para ele.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(23);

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
    ('00000000-0000-0000-0000-00000000000b'::uuid, 'bruno@voleiin.test', 'Bruno'),
    ('00000000-0000-0000-0000-00000000000c'::uuid, 'carla@voleiin.test', 'Carla')
) as u (id, email, name)
on conflict do nothing;
update public.profiles set deleted_at = null
where id in ('00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000c');

delete from public.notifications;
delete from public.device_tokens;
delete from public.notification_preferences;

insert into public.notifications (id, user_id, type, title, body, data)
values
  ('00000000-0000-0000-0000-000000000901', '00000000-0000-0000-0000-00000000000b',
   'game_confirmed', 'Quadra do Sesc · qui, 19/11', 'A lista encheu. O jogo está confirmado.', '{}'),
  ('00000000-0000-0000-0000-000000000902', '00000000-0000-0000-0000-00000000000c',
   'game_confirmed', 'Quadra do Sesc · qui, 19/11', 'A lista encheu. O jogo está confirmado.', '{}');
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000b', 'charge_reminder', false);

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

-- NR01. Cada um lê só as próprias notificações.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select results_eq(
  $$ select id from public.notifications $$,
  $$ values ('00000000-0000-0000-0000-000000000901'::uuid) $$,
  'NR01: o Bruno lê só a dele'
);

-- NR02. read_at na notificação de outra pessoa não muda nada.
update public.notifications set read_at = now() where id = '00000000-0000-0000-0000-000000000902';
reset role;
select is(
  (select read_at from public.notifications where id = '00000000-0000-0000-0000-000000000902'),
  null, 'NR02: o Bruno grava read_at na da Carla: 0 linhas afetadas'
);

-- NR03. Só read_at é gravável.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ update public.notifications set title = 'x' where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03a: title: 42501'
);
select throws_ok(
  $$ update public.notifications set body = 'x' where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03b: body: 42501'
);
select throws_ok(
  $$ update public.notifications set type = 'game_cancelled'
     where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03c: type: 42501'
);
select throws_ok(
  $$ update public.notifications set data = '{"x": 1}'
     where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03d: data: 42501'
);
select throws_ok(
  $$ update public.notifications set user_id = '00000000-0000-0000-0000-00000000000c'
     where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03e: user_id: 42501'
);
select throws_ok(
  $$ update public.notifications set push_sent_at = now()
     where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR03f: push_sent_at: 42501'
);

-- NR04. Notificação nenhuma é criada ou apagada pelo app.
select throws_ok(
  $$ insert into public.notifications (user_id, type, title, body)
     values ('00000000-0000-0000-0000-00000000000b', 'game_confirmed', 'x', 'x') $$,
  '42501', null, 'NR04a: inserir notificação: 42501'
);
select throws_ok(
  $$ delete from public.notifications where id = '00000000-0000-0000-0000-000000000901' $$,
  '42501', null, 'NR04b: apagar notificação: 42501'
);
reset role;

-- NR05. Preferências: cada um grava só as próprias.
savepoint nr05;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000b', 'groups', false)
on conflict (user_id, category) do update set enabled = excluded.enabled;
reset role;
select is(
  (select enabled from public.notification_preferences
   where user_id = '00000000-0000-0000-0000-00000000000b' and category = 'groups'),
  false, 'NR05a: o Bruno desliga Grupos por upsert'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000b', 'groups', true)
on conflict (user_id, category) do update set enabled = excluded.enabled;
reset role;
select is(
  (select enabled from public.notification_preferences
   where user_id = '00000000-0000-0000-0000-00000000000b' and category = 'groups'),
  true, 'NR05b: e religa'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select is_empty(
  $$ select 1 from public.notification_preferences
     where user_id = '00000000-0000-0000-0000-00000000000b' $$,
  'NR05c: a Carla não lê a preferência do Bruno'
);
update public.notification_preferences set enabled = true
where user_id = '00000000-0000-0000-0000-00000000000b';
reset role;
select is(
  (select enabled from public.notification_preferences
   where user_id = '00000000-0000-0000-0000-00000000000b' and category = 'charge_reminder'),
  false, 'NR05d: a Carla não muda a do Bruno (0 linhas)'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ insert into public.notification_preferences (user_id, category, enabled)
     values ('00000000-0000-0000-0000-00000000000c', 'games', false) $$,
  '42501', null, 'NR05e: o Bruno grava preferência em nome da Carla: 42501'
);
reset role;
rollback to nr05;

-- NR06. A conta excluída, com o JWT válido, não grava nada.
savepoint nr06;
update public.profiles set deleted_at = now() where id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
update public.notifications set read_at = now() where id = '00000000-0000-0000-0000-000000000901';
update public.notification_preferences set enabled = true
where user_id = '00000000-0000-0000-0000-00000000000b';
select throws_ok(
  $$ insert into public.notification_preferences (user_id, category, enabled)
     values ('00000000-0000-0000-0000-00000000000b', 'games', false) $$,
  '42501', null, 'NR06c: inserir preferência com a conta excluída: 42501'
);
reset role;
select is(
  (select read_at from public.notifications where id = '00000000-0000-0000-0000-000000000901'),
  null, 'NR06a: read_at com a conta excluída: 0 linhas afetadas'
);
select is(
  (select enabled from public.notification_preferences
   where user_id = '00000000-0000-0000-0000-00000000000b' and category = 'charge_reminder'),
  false, 'NR06b: preferência com a conta excluída: 0 linhas afetadas'
);
rollback to nr06;

-- NR07. anon não lê nada.
set local role anon;
select throws_ok(
  $$ select * from public.notifications $$, '42501', null, 'NR07a: anon lê notifications: 42501'
);
select throws_ok(
  $$ select * from public.device_tokens $$, '42501', null, 'NR07b: anon lê device_tokens: 42501'
);
select throws_ok(
  $$ select * from public.notification_preferences $$,
  '42501', null, 'NR07c: anon lê notification_preferences: 42501'
);
select throws_ok(
  $$ select * from public.scheduled_notifications_log $$,
  '42501', null, 'NR07d: anon lê scheduled_notifications_log: 42501'
);
reset role;

-- NR08. notifications no Realtime, além das tabelas da fatia 4.
select set_eq(
  $$ select tablename::text from pg_publication_tables
     where pubname = 'supabase_realtime' and schemaname = 'public' $$,
  array['games', 'game_participants', 'game_waitlist', 'notifications'],
  'NR08: a publicação supabase_realtime tem notifications e as tabelas da fatia 4'
);

select * from finish();
rollback;
