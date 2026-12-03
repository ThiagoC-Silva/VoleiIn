-- Notificações (fatia 7, etapa A). Cenários FM01 a FM04, NT01 a NT19 e NC01
-- (seção 15.1), EN01 a EN06 (15.2) e TK01 a TK05 (15.3) de
-- docs/testes-referencia.md (RN01, RN04, RN104, RN110). Contratos:
-- docs/contratos-api.md, seções 7 e 11; textos: docs/copy.md, 11.1.
--
-- Base da seção 15, inserida aqui sem depender do seed: a da seção 14, com o
-- Bruno como "Brunão" e um token para o Fábio e outro para a Ana. "Pede o push"
-- é uma linha em net.http_request_queue para a send-push, com a chave e o
-- endereço do Vault local (research R5 de specs/012-notificacoes-etapa-a).
--
-- Nos textos, o "~" marca o espaço sem quebra (U+00A0) depois do R$.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(54);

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

-- Limpeza dos jogos, das linhas de grupo e das notificações do seed.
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

update public.profiles set name = 'Ana Souza Lima', nickname = null, deleted_at = null
where id = '00000000-0000-0000-0000-00000000000a';
update public.profiles set name = 'Bruno', nickname = 'Brunão', deleted_at = null
where id = '00000000-0000-0000-0000-00000000000b';
update public.profiles set name = u.name, nickname = null, deleted_at = null
from (values ('00000000-0000-0000-0000-00000000000c'::uuid, 'Carla'),
             ('00000000-0000-0000-0000-00000000000d', 'Diego'),
             ('00000000-0000-0000-0000-00000000000e', 'Edu'),
             ('00000000-0000-0000-0000-00000000000f', 'Fábio')) u (id, name)
where profiles.id = u.id;
update public.profile_private set pix_key_type = 'cpf', pix_key = '52998224725'
where user_id = '00000000-0000-0000-0000-00000000000a';

-- Segredos do Vault local, se o seed não os gravou (research R5).
select vault.create_secret('local-internal-key-voleiin', 'internal_function_key')
where not exists (select 1 from vault.secrets where name = 'internal_function_key');
select vault.create_secret('http://kong:8000', 'project_url')
where not exists (select 1 from vault.secrets where name = 'project_url');

-- O Quinta, com Ana admin; o Domingo, com Bruno admin e a solicitação do Diego.
insert into public.groups (id, name, invite_code, created_by)
values
  ('00000000-0000-0000-0000-000000000301', 'Vôlei de Quinta', 'VoleiQuinta1',
   '00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-000000000302', 'Vôlei de Domingo', 'VoleiDomin01',
   '00000000-0000-0000-0000-00000000000b');
insert into public.group_members (group_id, user_id, role)
values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a', 'admin'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000b', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000c', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000e', 'member'),
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000f', 'member'),
  ('00000000-0000-0000-0000-000000000302', '00000000-0000-0000-0000-00000000000b', 'admin');
insert into public.group_join_requests (id, group_id, user_id)
values (
  '00000000-0000-0000-0000-000000000501', '00000000-0000-0000-0000-000000000302',
  '00000000-0000-0000-0000-00000000000d'
);

-- Jogo concluído da seção 14 (19/11/2026 às 20h em Fortaleza, parte 2.084).
insert into public.games (
  id, group_id, created_by, location_name, cancellation_deadline, starts_at, ends_at,
  total_cents, slot_limit, receiver_id, invite_code, status, share_cents, completed_at,
  completion_mode, completed_by
)
values (
  '00000000-0000-0000-0000-000000000a01', '00000000-0000-0000-0000-000000000301',
  '00000000-0000-0000-0000-00000000000a', 'Quadra do Sesc',
  '2026-11-19 18:00-03', '2026-11-19 20:00-03', '2026-11-19 22:00-03',
  25000, 12, '00000000-0000-0000-0000-00000000000a', 'JogoNotif001', 'completed', 2084,
  '2026-11-19 22:10-03', 'manual', '00000000-0000-0000-0000-00000000000a'
);
insert into public.game_admins (game_id, user_id, added_by)
values
  ('00000000-0000-0000-0000-000000000a01', '00000000-0000-0000-0000-00000000000a', null),
  ('00000000-0000-0000-0000-000000000a01', '00000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-00000000000a');
insert into public.game_participants (game_id, user_id, joined_at)
select '00000000-0000-0000-0000-000000000a01', u, '2026-11-18 12:00-03'
from unnest(array[
  '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b',
  '00000000-0000-0000-0000-00000000000c', '00000000-0000-0000-0000-00000000000f'
]::uuid[]) u;
insert into public.charges (id, game_id, participant_id, payer_id, receiver_id, kind, amount_cents)
select v.id, p.game_id, p.id, p.user_id, '00000000-0000-0000-0000-00000000000a', v.kind, 2084
from (
  values
    ('00000000-0000-0000-0000-000000000c01'::uuid, '00000000-0000-0000-0000-00000000000f'::uuid, 'share'::public.charge_kind),
    ('00000000-0000-0000-0000-000000000c02', '00000000-0000-0000-0000-00000000000b', 'share'),
    ('00000000-0000-0000-0000-000000000c03', '00000000-0000-0000-0000-00000000000c', 'absence_penalty')
) v (id, payer, kind)
join public.game_participants p on p.game_id = '00000000-0000-0000-0000-000000000a01' and p.user_id = v.payer;

-- Tokens da base.
insert into public.device_tokens (user_id, token, platform)
values
  ('00000000-0000-0000-0000-00000000000f', 'tok-fabio', 'android'),
  ('00000000-0000-0000-0000-00000000000a', 'tok-ana', 'android');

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

-- O data de um evento do jogo da base, mais os campos do tipo.
create function pg_temp.d(p_extra jsonb default '{}')
returns jsonb
language sql
as $fn$
  select jsonb_build_object(
    'game_id', '00000000-0000-0000-0000-000000000a01',
    'group_name', 'Vôlei de Quinta',
    'location_name', 'Quadra do Sesc',
    'starts_at', '2026-11-19T23:00:00Z'
  ) || p_extra;
$fn$;

-- "título / corpo", com o "~" no lugar do U+00A0.
create function pg_temp.nt(p_type public.notification_type, p_user uuid, p_data jsonb)
returns text
language sql
as $fn$
  select c.title || ' / ' || replace(c.body, chr(160), '~')
  from private.notification_content(p_type, p_user, p_data) c;
$fn$;

-- Pedidos de push na fila do pg_net para a notificação.
create function pg_temp.push_requests(p_id uuid)
returns integer
language sql
as $fn$
  select count(*)::integer
  from net.http_request_queue q
  where q.method = 'POST'
    and q.url = (select rtrim(decrypted_secret, '/') from vault.decrypted_secrets
                 where name = 'project_url') || '/functions/v1/send-push'
    and q.headers ->> 'x-internal-key' = (select decrypted_secret from vault.decrypted_secrets
                                          where name = 'internal_function_key')
    and convert_from(q.body, 'utf8')::jsonb = jsonb_build_object('notification_id', p_id);
$fn$;

-- 15.1 Formatos -----------------------------------------------------------------

select is(
  array[
    private.format_cents(2084), private.format_cents(22924), private.format_cents(123456),
    private.format_cents(5), private.format_cents(0)
  ],
  array[
    'R$' || chr(160) || '20,84', 'R$' || chr(160) || '229,24', 'R$' || chr(160) || '1.234,56',
    'R$' || chr(160) || '0,05', 'R$' || chr(160) || '0,00'
  ],
  'FM01: format_cents com o espaço sem quebra depois do R$'
);

select is(
  array[
    private.format_time('2026-11-09T23:00:00Z'), private.format_time('2026-11-20T02:30:00Z')
  ],
  array['20:00', '23:30'],
  'FM02: format_time em America/Fortaleza'
);

select is(
  private.format_short_date('2026-11-20T02:30:00Z'), 'qui, 19/11',
  'FM03a: 23:30 de 19/11 em Fortaleza ainda é quinta, 19/11'
);
select is(
  array(
    select split_part(private.format_short_date(d), ',', 1)
    from generate_series(
      '2026-11-22T15:00:00Z'::timestamptz, '2026-11-28T15:00:00Z', interval '1 day'
    ) d
  ),
  array['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'],
  'FM03b: dias da semana em minúsculas e sem ponto'
);

select is(
  array[
    private.format_cents(2084), private.format_cents(22924), private.format_cents(123456),
    private.format_cents(0), private.format_cents(5), private.format_cents(100),
    private.format_cents(100000000), private.format_cents(2147483647)
  ],
  array(
    select 'R$' || chr(160) || v
    from unnest(array[
      '20,84', '229,24', '1.234,56', '0,00', '0,05', '1,00', '1.000.000,00', '21.474.836,47'
    ]) with ordinality u (v, i)
    order by i
  ),
  'FM04a: D01 a D08, como no app'
);
select is(
  array[
    private.format_time('2026-11-09T23:00:00Z'), private.format_time('2026-11-10T02:30:00Z'),
    private.format_time('2026-11-10T03:00:00Z')
  ],
  array['20:00', '23:30', '00:00'],
  'FM04b: D09 a D11 (hora), como no app'
);
select is(
  array[
    private.format_short_date('2026-10-22T23:00:00Z'),
    private.format_short_date('2026-10-25T02:59:00Z')
  ],
  array['qui, 22/10', 'sáb, 24/10'],
  'FM04c: D12 e D13 (data curta), como no app'
);

-- 15.1 Textos -------------------------------------------------------------------

select is(
  pg_temp.nt('group_join_requested', '00000000-0000-0000-0000-00000000000b',
    jsonb_build_object('group_id', '00000000-0000-0000-0000-000000000302',
                       'group_name', 'Vôlei de Domingo',
                       'request_id', '00000000-0000-0000-0000-000000000501')),
  'Vôlei de Domingo / Diego pediu para entrar no grupo.',
  'NT01: group_join_requested com o nome de quem pediu'
);

select is(
  array[
    pg_temp.nt('group_join_decided', '00000000-0000-0000-0000-00000000000d',
      jsonb_build_object('group_id', '00000000-0000-0000-0000-000000000301',
                         'group_name', 'Vôlei de Quinta',
                         'request_id', '00000000-0000-0000-0000-000000000501', 'approved', true)),
    pg_temp.nt('group_join_decided', '00000000-0000-0000-0000-00000000000d',
      jsonb_build_object('group_id', '00000000-0000-0000-0000-000000000301',
                         'group_name', 'Vôlei de Quinta',
                         'request_id', '00000000-0000-0000-0000-000000000501', 'approved', false))
  ],
  array[
    'Vôlei de Quinta / Sua entrada no grupo foi aprovada.',
    'Vôlei de Quinta / Sua solicitação para entrar no grupo foi recusada.'
  ],
  'NT02: group_join_decided, aprovada e recusada'
);

select is(
  array[
    pg_temp.nt('removed_from_group', '00000000-0000-0000-0000-00000000000b',
      jsonb_build_object('group_id', '00000000-0000-0000-0000-000000000301',
                         'group_name', 'Vôlei de Quinta', 'reason', 'removed')),
    pg_temp.nt('removed_from_group', '00000000-0000-0000-0000-00000000000b',
      jsonb_build_object('group_id', '00000000-0000-0000-0000-000000000301',
                         'group_name', 'Vôlei de Quinta', 'reason', 'archived'))
  ],
  array['Vôlei de Quinta / Você foi removido do grupo.', 'Vôlei de Quinta / O grupo foi excluído.'],
  'NT03: removed_from_group, removido e grupo excluído'
);

select is(
  pg_temp.nt('game_confirmed', '00000000-0000-0000-0000-00000000000b', pg_temp.d()),
  'Quadra do Sesc · qui, 19/11 / A lista encheu. O jogo está confirmado.',
  'NT04: game_confirmed'
);

select is(
  pg_temp.nt('game_updated', '00000000-0000-0000-0000-00000000000b',
    pg_temp.d('{"location_name": "Arena Beira-Rio"}')),
  'Arena Beira-Rio · qui, 19/11 / O jogo mudou. Confira o local e os horários.',
  'NT05: game_updated, com o local novo no título'
);

select is(
  pg_temp.nt('game_cancelled', '00000000-0000-0000-0000-00000000000b',
    pg_temp.d('{"group_name": null}')),
  'Quadra do Sesc · qui, 19/11 / O jogo foi cancelado.',
  'NT06: game_cancelled de jogo avulso, com o mesmo título'
);

select is(
  array[
    pg_temp.nt('waitlist_slot_opened', '00000000-0000-0000-0000-00000000000d',
      pg_temp.d('{"reason": "slot_freed"}')),
    pg_temp.nt('waitlist_slot_opened', '00000000-0000-0000-0000-00000000000d',
      pg_temp.d('{"reason": "limit_increased"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Abriu uma vaga na lista. Quem entrar primeiro fica com ela.',
    'Quadra do Sesc · qui, 19/11 / O limite de vagas aumentou. Quem entrar primeiro fica com a vaga.'
  ],
  'NT07: waitlist_slot_opened, vaga liberada e limite aumentado'
);

select is(
  pg_temp.nt('removed_from_game', '00000000-0000-0000-0000-00000000000b', pg_temp.d()),
  'Quadra do Sesc · qui, 19/11 / Um admin tirou você da lista.',
  'NT08: removed_from_game'
);

select is(
  pg_temp.nt('reminder_cancellation_deadline', '00000000-0000-0000-0000-00000000000b',
    pg_temp.d('{"scheduled_for": "2026-11-19T21:00:00Z"}')),
  'Quadra do Sesc · qui, 19/11 / O prazo para cancelar sem multa termina às 18:00.',
  'NT09: reminder_cancellation_deadline com a hora do prazo'
);

select is(
  pg_temp.nt('reminder_game_start', '00000000-0000-0000-0000-00000000000b',
    pg_temp.d('{"scheduled_for": "2026-11-19T23:00:00Z"}')),
  'Quadra do Sesc · qui, 19/11 / O jogo começa às 20:00.',
  'NT10: reminder_game_start com a hora do início'
);

select is(
  pg_temp.nt('reminder_complete_game', '00000000-0000-0000-0000-00000000000a',
    pg_temp.d('{"scheduled_for": "2026-11-20T01:00:00Z"}')),
  'Quadra do Sesc · qui, 19/11 / O jogo terminou. Conclua para gerar o rateio. Se ninguém concluir, o app conclui às 23:00.',
  'NT11: reminder_complete_game com a hora da conclusão automática (fim + 1h)'
);

select is(
  array[
    pg_temp.nt('game_completed', '00000000-0000-0000-0000-00000000000a',
      pg_temp.d('{"completion_mode": "manual"}')),
    pg_temp.nt('game_completed', '00000000-0000-0000-0000-00000000000a',
      pg_temp.d('{"completion_mode": "automatic"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / O jogo foi concluído. Confira o rateio.',
    'Quadra do Sesc · qui, 19/11 / O app concluiu o jogo. Confira o rateio.'
  ],
  'NT12: game_completed, manual e automática'
);

savepoint nt13;
select is(
  array[
    pg_temp.nt('charge_created', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "kind": "share", "amount_cents": 2084, "origin": "completion"}')),
    pg_temp.nt('charge_created', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "kind": "absence_penalty", "amount_cents": 2084, "origin": "completion"}')),
    pg_temp.nt('charge_created', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "kind": "late_cancellation_penalty", "amount_cents": 2084, "origin": "completion"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Jogo concluído. Sua parte: R$~20,84.',
    'Quadra do Sesc · qui, 19/11 / Jogo concluído. Multa por falta: R$~20,84.',
    'Quadra do Sesc · qui, 19/11 / Jogo concluído. Multa por cancelamento: R$~20,84.'
  ],
  'NT13a: charge_created da conclusão, nos três tipos de valor'
);
update public.charges set receiver_id = '00000000-0000-0000-0000-00000000000b'
where id = '00000000-0000-0000-0000-000000000c01';
select is(
  pg_temp.nt('charge_created', '00000000-0000-0000-0000-00000000000f',
    pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "kind": "share", "amount_cents": 2084, "origin": "receiver_change"}')),
  'Quadra do Sesc · qui, 19/11 / Brunão passou a ser o recebedor. Sua parte: R$~20,84.',
  'NT13b: charge_created da troca, com o nome do recebedor do valor'
);
rollback to nt13;

select is(
  array[
    pg_temp.nt('penalty_waived', '00000000-0000-0000-0000-00000000000c',
      pg_temp.d('{"charge_id": null, "reason": "automatic"}')),
    pg_temp.nt('penalty_waived', '00000000-0000-0000-0000-00000000000c',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c03", "reason": "manual_waiver"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Sua multa por cancelamento foi isentada.',
    'Quadra do Sesc · qui, 19/11 / Um admin isentou a sua multa.'
  ],
  'NT14: penalty_waived, automática e manual'
);

select is(
  array[
    pg_temp.nt('receiver_changed', '00000000-0000-0000-0000-00000000000b',
      pg_temp.d('{"old_receiver_id": "00000000-0000-0000-0000-00000000000a", "new_receiver_id": "00000000-0000-0000-0000-00000000000b"}')),
    pg_temp.nt('receiver_changed', '00000000-0000-0000-0000-00000000000a',
      pg_temp.d('{"old_receiver_id": "00000000-0000-0000-0000-00000000000a", "new_receiver_id": "00000000-0000-0000-0000-00000000000b"}')),
    pg_temp.nt('receiver_changed', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"old_receiver_id": "00000000-0000-0000-0000-00000000000a", "new_receiver_id": "00000000-0000-0000-0000-00000000000b"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Agora você é o recebedor do jogo.',
    'Quadra do Sesc · qui, 19/11 / Brunão passou a ser o recebedor do jogo.',
    'Quadra do Sesc · qui, 19/11 / O recebedor mudou. Pague para Brunão.'
  ],
  'NT15: receiver_changed para o novo recebedor, o antigo e quem paga'
);

select is(
  array[
    pg_temp.nt('charge_reminder', '00000000-0000-0000-0000-00000000000f',
      '{"total_cents": 4168, "games_count": 2}'),
    pg_temp.nt('charge_reminder', '00000000-0000-0000-0000-00000000000f',
      '{"total_cents": 2084, "games_count": 1}')
  ],
  array[
    'Valores a pagar / Você tem R$~41,68 a pagar em 2 jogos.',
    'Valores a pagar / Você tem R$~20,84 a pagar em 1 jogo.'
  ],
  'NT16: charge_reminder no plural e no singular'
);

select is(
  array[
    pg_temp.nt('charge_paid', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')),
    pg_temp.nt('charge_paid', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "receipt", "receipt_id": "00000000-0000-0000-0000-000000000601"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Ana Souza Lima marcou o seu valor de R$~20,84 como pago.',
    'Quadra do Sesc · qui, 19/11 / Seu comprovante foi aprovado. O valor de R$~20,84 está Pago.'
  ],
  'NT17: charge_paid, manual e por comprovante'
);

select is(
  array[
    pg_temp.nt('charge_back_to_pending', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "reason": "reverted", "receipt_id": null}')),
    pg_temp.nt('charge_back_to_pending', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "reason": "receipt_rejected", "receipt_id": "00000000-0000-0000-0000-000000000601"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Ana Souza Lima reverteu o pagamento. O valor de R$~20,84 voltou para Pendente.',
    'Quadra do Sesc · qui, 19/11 / Ana Souza Lima recusou o seu comprovante. Veja a observação.'
  ],
  'NT18: charge_back_to_pending, revertido e comprovante recusado'
);

select is(
  array[
    pg_temp.nt('receipt_needs_review', '00000000-0000-0000-0000-00000000000a',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "receipt_id": "00000000-0000-0000-0000-000000000601", "payer_id": "00000000-0000-0000-0000-00000000000f"}')),
    pg_temp.nt('payment_received', '00000000-0000-0000-0000-00000000000a',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "receipt_id": "00000000-0000-0000-0000-000000000601", "payer_id": "00000000-0000-0000-0000-00000000000f"}'))
  ],
  array[
    'Quadra do Sesc · qui, 19/11 / Fábio enviou um comprovante de R$~20,84 para você conferir.',
    'Quadra do Sesc · qui, 19/11 / Fábio pagou R$~20,84. O app conferiu o comprovante.'
  ],
  'NT19: receipt_needs_review e payment_received, com o nome do pagador'
);

-- NC01. Todo tipo tem a categoria do modelo-dados.md, seção 3.
select set_eq(
  $$ select t::text, private.notification_category(t)::text
     from unnest(enum_range(null::public.notification_type)) t $$,
  $$ values
       ('group_join_requested', 'groups'), ('group_join_decided', 'groups'),
       ('removed_from_group', 'groups'),
       ('game_confirmed', 'games'), ('game_updated', 'games'), ('game_cancelled', 'games'),
       ('waitlist_slot_opened', 'games'), ('removed_from_game', 'games'),
       ('reminder_cancellation_deadline', 'game_reminders'),
       ('reminder_game_start', 'game_reminders'), ('reminder_complete_game', 'game_reminders'),
       ('game_completed', 'completion'), ('charge_created', 'completion'),
       ('penalty_waived', 'completion'), ('receiver_changed', 'completion'),
       ('charge_reminder', 'charge_reminder'),
       ('receipt_needs_review', 'payments'), ('payment_received', 'payments'),
       ('charge_paid', 'payments'), ('charge_back_to_pending', 'payments') $$,
  'NC01: cada notification_type na categoria do modelo de dados, sem nulo'
);

-- 15.2 emit_notification ----------------------------------------------------------

-- EN01. Fábio com token e sem preferência: grava com o texto final e pede o push.
create temporary table en01 (id uuid) on commit drop;
insert into en01
select private.emit_notification(
  'charge_paid', '00000000-0000-0000-0000-00000000000f',
  pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')
);
select set_config('t.en01', (select id::text from en01), true);
select isnt((select id from en01), null, 'EN01a: emit_notification devolve o id');
select results_eq(
  $$ select n.type::text, n.user_id, n.title, replace(n.body, chr(160), '~'), n.read_at, n.push_sent_at
     from public.notifications n where n.id = (select id from en01) $$,
  $$ values ('charge_paid'::text, '00000000-0000-0000-0000-00000000000f'::uuid,
             'Quadra do Sesc · qui, 19/11'::text,
             'Ana Souza Lima marcou o seu valor de R$~20,84 como pago.'::text,
             null::timestamptz, null::timestamptz) $$,
  'EN01b: a linha nasce com o tipo, o título e o corpo finais, não lida e sem push_sent_at'
);
select is(
  (select n.data from public.notifications n where n.id = (select id from en01)),
  pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}'),
  'EN01c: o data é gravado como veio'
);
select is(pg_temp.push_requests((select id from en01)), 1, 'EN01d: pede o push com esse id');

-- EN02. A categoria desligada tira só o push; outra categoria não interfere.
savepoint en02;
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000f', 'payments', false);
create temporary table en02 (step integer, id uuid) on commit drop;
insert into en02
select 1, private.emit_notification(
  'charge_paid', '00000000-0000-0000-0000-00000000000f',
  pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')
);
select is(
  (select count(*)::integer from public.notifications where id = (select id from en02 where step = 1)),
  1, 'EN02a: com Pagamentos desligada, a linha é gravada'
);
select is(
  pg_temp.push_requests((select id from en02 where step = 1)), 0,
  'EN02b: com Pagamentos desligada, o push não é pedido (RN110)'
);
delete from public.notification_preferences where user_id = '00000000-0000-0000-0000-00000000000f';
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000f', 'games', false);
insert into en02
select 2, private.emit_notification(
  'charge_paid', '00000000-0000-0000-0000-00000000000f',
  pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')
);
select is(
  pg_temp.push_requests((select id from en02 where step = 2)), 1,
  'EN02c: com só Jogos desligada, a linha e o pedido do charge_paid'
);
rollback to en02;

-- EN03. Bruno sem token.
create temporary table en03 (id uuid) on commit drop;
insert into en03
select private.emit_notification('game_cancelled', '00000000-0000-0000-0000-00000000000b', pg_temp.d());
select is(
  (select count(*)::integer from public.notifications where id = (select id from en03)),
  1, 'EN03a: sem token, a linha é gravada'
);
select is(pg_temp.push_requests((select id from en03)), 0, 'EN03b: sem token, o push não é pedido');

-- EN04. Conta excluída não recebe notificação (RN104).
savepoint en04;
update public.profiles set deleted_at = now() where id = '00000000-0000-0000-0000-00000000000f';
create temporary table en04 (id uuid, queue integer) on commit drop;
insert into en04
select private.emit_notification(
  'charge_paid', '00000000-0000-0000-0000-00000000000f',
  pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')
), (select count(*)::integer from net.http_request_queue);
select is((select id from en04), null, 'EN04a: com a conta excluída, devolve nulo');
select is(
  (select count(*)::integer from public.notifications
   where user_id = '00000000-0000-0000-0000-00000000000f'
     and id <> (select id from en01)),
  0, 'EN04b: nenhuma linha nova para a conta excluída'
);
rollback to en04;

-- EN05. A transação desfeita leva a linha e o pedido (ADR 0020).
create temporary table en05 (notifications integer, queue integer) on commit drop;
insert into en05
select (select count(*)::integer from public.notifications),
       (select count(*)::integer from net.http_request_queue);
do $en05$
begin
  begin
    perform private.emit_notification(
      'charge_paid', '00000000-0000-0000-0000-00000000000f',
      pg_temp.d('{"charge_id": "00000000-0000-0000-0000-000000000c01", "amount_cents": 2084, "paid_via": "manual", "receipt_id": null}')
    );
    raise exception 'EN05: falha depois da notificação';
  exception when others then
    null;
  end;
end;
$en05$;
select is(
  array[(select count(*)::integer from public.notifications),
        (select count(*)::integer from net.http_request_queue)],
  array[(select notifications from en05), (select queue from en05)],
  'EN05: sem linha e sem pedido depois do erro capturado'
);

-- EN06. A hora da leitura vem do servidor, e a notificação lida não volta.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000f');
set local role authenticated;
update public.notifications set read_at = '2000-01-01'
where id = current_setting('t.en01')::uuid;
reset role;
select is(
  (select read_at from public.notifications where id = (select id from en01)), now(),
  'EN06a: read_at enviado como 2000-01-01 fica now()'
);
select pg_temp.login_as('00000000-0000-0000-0000-00000000000f');
set local role authenticated;
update public.notifications set read_at = null
where id = current_setting('t.en01')::uuid;
reset role;
select is(
  (select read_at from public.notifications where id = (select id from en01)), now(),
  'EN06b: read_at nulo não desfaz a leitura'
);

-- 15.3 Tokens ---------------------------------------------------------------------

-- TK01 e TK02. O mesmo token duas vezes e depois por outra conta.
savepoint tk01;
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select public.register_device_token('tok-b', 'android');
reset role;
update public.device_tokens set updated_at = now() - interval '1 day' where token = 'tok-b';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select public.register_device_token('tok-b', 'android');
reset role;
select results_eq(
  $$ select user_id from public.device_tokens where token = 'tok-b' $$,
  $$ values ('00000000-0000-0000-0000-00000000000b'::uuid) $$,
  'TK01a: uma linha só, do Bruno'
);
select is(
  (select updated_at from public.device_tokens where token = 'tok-b'), now(),
  'TK01b: updated_at da segunda chamada'
);

select pg_temp.login_as('00000000-0000-0000-0000-00000000000c');
set local role authenticated;
select public.register_device_token('tok-b', 'android');
reset role;
select results_eq(
  $$ select user_id from public.device_tokens where token = 'tok-b' $$,
  $$ values ('00000000-0000-0000-0000-00000000000c'::uuid) $$,
  'TK02a: o token passa a ser da Carla'
);
select is(
  (select count(*)::integer from public.device_tokens
   where user_id = '00000000-0000-0000-0000-00000000000b'),
  0, 'TK02b: o Bruno não tem mais token'
);
rollback to tk01;

-- TK03. Cada um lê e apaga só os próprios tokens.
savepoint tk03;
insert into public.device_tokens (user_id, token, platform)
values
  ('00000000-0000-0000-0000-00000000000b', 'tok-b', 'android'),
  ('00000000-0000-0000-0000-00000000000c', 'tok-c', 'android');
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select results_eq(
  $$ select token from public.device_tokens $$,
  $$ values ('tok-b'::text) $$,
  'TK03a: o Bruno lê só o próprio token'
);
delete from public.device_tokens where token = 'tok-b';
delete from public.device_tokens where token = 'tok-c';
reset role;
select is(
  (select count(*)::integer from public.device_tokens where token = 'tok-b'), 0,
  'TK03b: o Bruno apaga o próprio token'
);
select is(
  (select count(*)::integer from public.device_tokens where token = 'tok-c'), 1,
  'TK03c: o token da Carla continua (0 linhas afetadas)'
);
rollback to tk03;

-- TK04. Token inválido e anon.
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.register_device_token('', 'android') $$,
  'P0001', 'INVALID_INPUT', 'TK04a: token vazio: INVALID_INPUT'
);
select throws_ok(
  $$ select public.register_device_token(repeat('x', 4097), 'android') $$,
  'P0001', 'INVALID_INPUT', 'TK04b: token com 4.097 caracteres: INVALID_INPUT'
);
reset role;
set local role anon;
select throws_ok(
  $$ select public.register_device_token('tok-anon', 'android') $$,
  '42501', null, 'TK04c: anon não executa register_device_token'
);
reset role;

-- TK05. Conta excluída com o JWT ainda válido. É o último cenário e fica fora
-- de savepoint: o rollback para ele apagaria a contagem do pgTAP.
update public.profiles set deleted_at = now() where id = '00000000-0000-0000-0000-00000000000b';
select pg_temp.login_as('00000000-0000-0000-0000-00000000000b');
set local role authenticated;
select throws_ok(
  $$ select public.register_device_token('tok-gone', 'android') $$,
  'P0001', 'NOT_AUTHENTICATED', 'TK05a: conta excluída: NOT_AUTHENTICATED'
);
reset role;
select is(
  (select count(*)::integer from public.device_tokens where token = 'tok-gone'), 0,
  'TK05b: nada é gravado'
);

select * from finish();
rollback;
