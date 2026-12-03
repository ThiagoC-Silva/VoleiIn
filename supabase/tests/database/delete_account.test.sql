-- Exclusão de conta (fatia 6, etapa C). Cenários EX01 a EX12 de
-- docs/testes-referencia.md, seção 14.6 (RN65, RN103, RN104). Contrato:
-- docs/contratos-api.md, seção 6 (delete_account).
--
-- Base própria, sem depender do seed. O Fábio é membro do Quinta, sem papel de
-- admin, com telefone, chave Pix, apelido, foto, um token, uma preferência,
-- uma identidade e uma sessão. Cada cenário roda entre um savepoint e o
-- rollback para ele, salvo o último.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(49);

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

-- Limpeza dos jogos e das linhas de grupo do seed (research R6 de
-- specs/003-jogo-etapa-a).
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
delete from public.device_tokens;
delete from public.notification_preferences;

-- Chaves Pix: Ana recebe, Bruno vira recebedor no EX11.
update public.profile_private set pix_key_type = 'cpf', pix_key = '52998224725'
where user_id = '00000000-0000-0000-0000-00000000000a';
update public.profile_private set pix_key_type = 'email', pix_key = 'bruno@voleiin.test'
where user_id = '00000000-0000-0000-0000-00000000000b';

-- O Fábio da seção 14.6.
update public.profiles
set name = 'Fábio Alves Pereira', nickname = 'Fabinho',
    photo_path = 'profiles/00000000-0000-0000-0000-00000000000f/00000000-0000-0000-0000-0000000000f9.jpg',
    deleted_at = null
where id = '00000000-0000-0000-0000-00000000000f';
update public.profile_private
set phone = '+5586999990000', phone_visible = true, pix_key_type = 'email',
    pix_key = 'fabio.pix@exemplo.com'
where user_id = '00000000-0000-0000-0000-00000000000f';
insert into public.device_tokens (user_id, token, platform)
values ('00000000-0000-0000-0000-00000000000f', 'token-do-fabio', 'android');
insert into public.notification_preferences (user_id, category, enabled)
values ('00000000-0000-0000-0000-00000000000f', 'charge_reminder', false);
insert into auth.identities (provider_id, user_id, identity_data, provider, created_at, updated_at)
values (
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000f',
  '{"sub": "00000000-0000-0000-0000-00000000000f", "email": "fabio@voleiin.test"}'::jsonb,
  'email', now(), now()
);
insert into auth.sessions (id, user_id, created_at, updated_at)
values ('00000000-0000-0000-0000-0000000005f1', '00000000-0000-0000-0000-00000000000f', now(), now());

-- Grupos: o Quinta, com a Ana admin e os outros membros; o Domingo, com o Edu
-- admin, onde o Fábio tem uma solicitação pendente.
insert into public.groups (id, name, invite_code, created_by)
values
  ('00000000-0000-0000-0000-000000000301', 'Vôlei de Quinta', 'VoleiQuinta1',
   '00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-000000000302', 'Vôlei de Domingo', 'VoleiDomin01',
   '00000000-0000-0000-0000-00000000000e');
insert into public.group_members (group_id, user_id, role)
select '00000000-0000-0000-0000-000000000301', u, 'member'
from unnest(array[
  '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000c',
  '00000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-00000000000f'
]::uuid[]) u;
insert into public.group_members (group_id, user_id, role)
values
  ('00000000-0000-0000-0000-000000000301', '00000000-0000-0000-0000-00000000000a', 'admin'),
  ('00000000-0000-0000-0000-000000000302', '00000000-0000-0000-0000-00000000000e', 'admin');
insert into public.group_join_requests (id, group_id, user_id)
values (
  '00000000-0000-0000-0000-0000000004f1', '00000000-0000-0000-0000-000000000302',
  '00000000-0000-0000-0000-00000000000f'
);

-- Chama como a pessoa, do jeito que a API faz, e devolve o retorno ou
-- { "error": código, "detail": detail }.
create function pg_temp.call_as(p_user uuid, p_sql text)
returns jsonb
language plpgsql
as $fn$
declare
  v_result jsonb;
  v_message text;
  v_detail text;
begin
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
  begin
    set local role authenticated;
    execute p_sql into v_result;
    reset role;
    return v_result;
  exception when others then
    get stacked diagnostics v_message = message_text, v_detail = pg_exception_detail;
    return jsonb_build_object('error', v_message, 'detail', nullif(v_detail, '')::jsonb);
  end;
end;
$fn$;

create function pg_temp.delete_as(p_user uuid)
returns jsonb
language sql
as $fn$
  select pg_temp.call_as(p_user, 'select public.delete_account()');
$fn$;

-- O erro de bloqueio com os motivos, como o contrato o devolve.
create function pg_temp.blocked(variadic p_reasons text[])
returns jsonb
language sql
as $fn$
  select jsonb_build_object(
    'error', 'ACCOUNT_DELETE_BLOCKED',
    'detail', jsonb_build_object('reasons', to_jsonb(p_reasons))
  );
$fn$;

-- Jogo inserido direto. Início em now() + p_start, prazo 2 h antes, fim 2 h
-- depois. Os admins na ordem dada (o primeiro é o criador) e a lista ativa.
create function pg_temp.game(
  p_id uuid,
  p_status public.game_status,
  p_start interval,
  p_receiver uuid,
  p_admins uuid[],
  p_list uuid[],
  p_group uuid default '00000000-0000-0000-0000-000000000301'
)
returns uuid
language plpgsql
as $fn$
declare
  v_start timestamptz := now() + p_start;
begin
  insert into public.games (
    id, group_id, created_by, location_name, cancellation_deadline, starts_at, ends_at,
    total_cents, slot_limit, receiver_id, invite_code, status, share_cents, completed_at,
    completion_mode, completed_by, cancelled_at, cancelled_by
  )
  values (
    p_id, p_group, p_admins[1], 'Quadra do Sesc', v_start - interval '2 hours', v_start,
    v_start + interval '2 hours', 6000, 12, p_receiver,
    substr(replace(p_id::text, '-', ''), 21, 12), p_status,
    case when p_status = 'completed' then 2000 end,
    case when p_status = 'completed' then v_start + interval '3 hours' end,
    case when p_status = 'completed' then 'manual'::public.game_completion_mode end,
    case when p_status = 'completed' then p_admins[1] end,
    case when p_status = 'cancelled' then now() - interval '1 hour' end,
    case when p_status = 'cancelled' then p_admins[1] end
  );
  insert into public.game_admins (game_id, user_id, added_by)
  select p_id, a, case when a = p_admins[1] then null else p_admins[1] end
  from unnest(p_admins) a;
  insert into public.game_participants (game_id, user_id, joined_at)
  select p_id, u, v_start - interval '1 day'
  from unnest(p_list) u;
  return p_id;
end;
$fn$;

-- Valor de alguém no jogo, no status dado.
create function pg_temp.charge(
  p_id uuid,
  p_game uuid,
  p_payer uuid,
  p_receiver uuid,
  p_status public.charge_status default 'pending'
)
returns uuid
language plpgsql
as $fn$
begin
  insert into public.charges (
    id, game_id, participant_id, payer_id, receiver_id, kind, amount_cents, status, paid_at,
    paid_via
  )
  select
    p_id, p_game, p.id, p_payer, p_receiver, 'share', 2000, p_status,
    case when p_status = 'paid' then now() end,
    case when p_status = 'paid' then 'manual'::public.payment_method end
  from public.game_participants p
  where p.game_id = p_game and p.user_id = p_payer
  order by p.joined_at desc
  limit 1;
  insert into public.charge_events (charge_id, from_status, to_status, actor_id)
  values (p_id, null, 'pending', p_receiver);
  if p_status <> 'pending' then
    insert into public.charge_events (charge_id, from_status, to_status, actor_id)
    values (p_id, 'pending', p_status, p_receiver);
  end if;
  return p_id;
end;
$fn$;

-- EX01 e EX02 ---------------------------------------------------------------
-- Jogo Confirmado (cheio) não iniciado, com o prazo vencido e a Carla na
-- espera; o Fábio na espera de outro; a solicitação pendente no Domingo.
savepoint ex01;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e01', 'confirmed', interval '1 day',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
update public.games set slot_limit = 2, cancellation_deadline = now() - interval '1 hour'
where id = '00000000-0000-0000-0000-000000000e01';
insert into public.game_waitlist (game_id, user_id)
values ('00000000-0000-0000-0000-000000000e01', '00000000-0000-0000-0000-00000000000c');
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e02', 'confirmed', interval '2 days',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a']::uuid[]
);
update public.games set slot_limit = 1 where id = '00000000-0000-0000-0000-000000000e02';
insert into public.game_waitlist (game_id, user_id)
values ('00000000-0000-0000-0000-000000000e02', '00000000-0000-0000-0000-00000000000f');

select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX01a: delete_account devolve { deleted: true }'
);
select is(
  (select jsonb_build_object(
     'status', status, 'reason', removal_reason, 'absent', absent,
     'late', late_cancellation, 'left', left_at is not null)
   from public.game_participants
   where game_id = '00000000-0000-0000-0000-000000000e01'
     and user_id = '00000000-0000-0000-0000-00000000000f'),
  '{"status": "removed", "reason": "account_deleted", "absent": false, "late": null, "left": true}'::jsonb,
  'EX01b: passagem removed com account_deleted, sem falta e sem late_cancellation'
);
select is(
  (select status::text from public.games where id = '00000000-0000-0000-0000-000000000e01'),
  'open', 'EX01c: o jogo volta a open'
);
select is(
  (select count(*)::int from public.notifications
   where user_id = '00000000-0000-0000-0000-00000000000c' and type = 'waitlist_slot_opened'
     and data ->> 'game_id' = '00000000-0000-0000-0000-000000000e01'
     and data ->> 'reason' = 'slot_freed'),
  1, 'EX01d: a Carla recebe waitlist_slot_opened, com slot_freed'
);
select isnt(
  (select left_at from public.game_waitlist
   where game_id = '00000000-0000-0000-0000-000000000e02'
     and user_id = '00000000-0000-0000-0000-00000000000f'),
  null, 'EX01e: o Fábio sai da espera'
);
select is(
  (select count(*)::int from public.group_members
   where user_id = '00000000-0000-0000-0000-00000000000f'),
  0, 'EX01f: o Fábio sai do grupo'
);
select is(
  (select jsonb_build_object(
     'status', status, 'decided_by', decided_by, 'decided', decided_at is not null)
   from public.group_join_requests where id = '00000000-0000-0000-0000-0000000004f1'),
  '{"status": "cancelled", "decided_by": null, "decided": true}'::jsonb,
  'EX01g: a solicitação fica cancelled, com decided_by nulo'
);
select is(
  (select count(*)::int from public.audit_log
   where event = 'account_deleted' and entity_id = '00000000-0000-0000-0000-00000000000f'),
  1, 'EX01h: um account_deleted em audit_log'
);
select ok(
  (select bool_and(
     coalesce(data::text, '') !~* '(fábio|fabio|fabinho|8699999|exemplo\.com|voleiin\.test)')
   from public.audit_log where event = 'account_deleted'),
  'EX01i: o audit_log não tem nome, e-mail, telefone nem chave'
);

select is(
  (select jsonb_build_object(
     'name', name, 'nickname', nickname, 'photo', photo_path, 'deleted', deleted_at is not null)
   from public.profiles where id = '00000000-0000-0000-0000-00000000000f'),
  '{"name": "Usuário removido", "nickname": null, "photo": null, "deleted": true}'::jsonb,
  'EX02a: perfil anônimo, com deleted_at'
);
select is(
  (select jsonb_build_object(
     'phone', phone, 'visible', phone_visible, 'type', pix_key_type, 'key', pix_key)
   from public.profile_private where user_id = '00000000-0000-0000-0000-00000000000f'),
  '{"phone": null, "visible": false, "type": null, "key": null}'::jsonb,
  'EX02b: telefone e chave nulos, phone_visible falso'
);
select is(
  (select email from auth.users where id = '00000000-0000-0000-0000-00000000000f'),
  'deleted-00000000-0000-0000-0000-00000000000f@deleted.invalid',
  'EX02c: e-mail deleted-<id>@deleted.invalid'
);
select ok(
  (select coalesce(encrypted_password, '') = ''
          and coalesce(raw_user_meta_data, '{}') = '{}'::jsonb
          and coalesce(raw_app_meta_data, '{}') = '{}'::jsonb
   from auth.users where id = '00000000-0000-0000-0000-00000000000f'),
  'EX02d: sem senha e sem metadados'
);
select ok(
  (select banned_until > now() + interval '1000 years'
   from auth.users where id = '00000000-0000-0000-0000-00000000000f'),
  'EX02e: banido sem fim'
);
select is(
  (select count(*)::int from auth.identities where user_id = '00000000-0000-0000-0000-00000000000f'),
  0, 'EX02f: nenhuma identidade'
);
select is(
  (select count(*)::int from auth.sessions where user_id = '00000000-0000-0000-0000-00000000000f'),
  0, 'EX02g: nenhuma sessão'
);
select is(
  (select count(*)::int from public.device_tokens
   where user_id = '00000000-0000-0000-0000-00000000000f'),
  0, 'EX02h: nenhum token'
);
select is(
  (select count(*)::int from public.notification_preferences
   where user_id = '00000000-0000-0000-0000-00000000000f'),
  0, 'EX02i: nenhuma preferência'
);
rollback to savepoint ex01;

-- EX03 ----------------------------------------------------------------------
-- Valor Pago e comprovante aprovado, num jogo concluído da Ana.
savepoint ex03;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e03', 'completed', interval '-2 days',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000c31', '00000000-0000-0000-0000-000000000e03',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a', 'paid'
);
update public.charges set paid_via = 'receipt' where id = '00000000-0000-0000-0000-000000000c31';
insert into public.receipts (
  id, charge_id, payer_id, receiver_id, storage_path, mime_type, size_bytes, status, auto_read,
  transaction_id, decided_at
)
values (
  '00000000-0000-0000-0000-0000000000d3', '00000000-0000-0000-0000-000000000c31',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a',
  '00000000-0000-0000-0000-000000000c31/00000000-0000-0000-0000-0000000000d3.jpg',
  'image/jpeg', 200000, 'approved', true, 'E11122233202611200115ABCDEFGHIJK', now()
);
create temp table ex03_before as
select
  (select to_jsonb(c) from public.charges c where c.id = '00000000-0000-0000-0000-000000000c31') as charge,
  (select to_jsonb(r) from public.receipts r where r.id = '00000000-0000-0000-0000-0000000000d3') as receipt,
  (select jsonb_agg(to_jsonb(e) order by e.id) from public.charge_events e
   where e.charge_id = '00000000-0000-0000-0000-000000000c31') as events;

select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX03a: com o valor Pago e o comprovante aprovado, a exclusão é aceita'
);
select is(
  (select jsonb_build_array(
     (select to_jsonb(c) from public.charges c where c.id = '00000000-0000-0000-0000-000000000c31'),
     (select to_jsonb(r) from public.receipts r where r.id = '00000000-0000-0000-0000-0000000000d3'),
     (select jsonb_agg(to_jsonb(e) order by e.id) from public.charge_events e
      where e.charge_id = '00000000-0000-0000-0000-000000000c31'))),
  (select jsonb_build_array(charge, receipt, events) from ex03_before),
  'EX03b: valor, comprovante e eventos iguais'
);
select is(
  pg_temp.call_as(
    '00000000-0000-0000-0000-00000000000a',
    $$ select to_jsonb(display_name) from public.profiles
       where id = '00000000-0000-0000-0000-00000000000f' $$
  ),
  '"Usuário removido"'::jsonb,
  'EX03c: a Ana vê "Usuário removido" no rateio'
);
rollback to savepoint ex03;

-- EX04 ----------------------------------------------------------------------
-- Jogo concluído da Ana com Fábio e Bruno: o Fábio deve ou recebe.
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e04', 'completed', interval '-2 days',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array[
    '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b',
    '00000000-0000-0000-0000-00000000000f'
  ]::uuid[]
);

savepoint ex04;
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000c41', '00000000-0000-0000-0000-000000000e04',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_charges'),
  'EX04a: valor a pagar Pendente: pending_charges'
);
select is(
  (select jsonb_build_object(
     'deleted', (select deleted_at is not null from public.profiles
                 where id = '00000000-0000-0000-0000-00000000000f'),
     'members', (select count(*) from public.group_members
                 where user_id = '00000000-0000-0000-0000-00000000000f'),
     'tokens', (select count(*) from public.device_tokens
                where user_id = '00000000-0000-0000-0000-00000000000f'),
     'email', (select email from auth.users where id = '00000000-0000-0000-0000-00000000000f'))),
  '{"deleted": false, "members": 1, "tokens": 1, "email": "fabio@voleiin.test"}'::jsonb,
  'EX04b: nada muda'
);
update public.charges set status = 'under_review' where id = '00000000-0000-0000-0000-000000000c41';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_charges'),
  'EX04c: valor a pagar Em análise: pending_charges'
);
rollback to savepoint ex04;

savepoint ex04r;
update public.games set receiver_id = '00000000-0000-0000-0000-00000000000f'
where id = '00000000-0000-0000-0000-000000000e04';
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000c42', '00000000-0000-0000-0000-000000000e04',
  '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000f'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_receivables'),
  'EX04d: valor a receber Pendente: pending_receivables'
);
update public.charges set status = 'under_review' where id = '00000000-0000-0000-0000-000000000c42';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_receivables'),
  'EX04e: valor a receber Em análise: pending_receivables'
);
rollback to savepoint ex04r;

-- EX05 ----------------------------------------------------------------------
savepoint ex05;
insert into public.groups (id, name, invite_code, created_by)
values ('00000000-0000-0000-0000-000000000305', 'Vôlei do Fábio', 'VoleiFabio01',
        '00000000-0000-0000-0000-00000000000f');
insert into public.group_members (group_id, user_id, role)
values
  ('00000000-0000-0000-0000-000000000305', '00000000-0000-0000-0000-00000000000f', 'admin'),
  ('00000000-0000-0000-0000-000000000305', '00000000-0000-0000-0000-00000000000b', 'member');
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('last_group_admin'),
  'EX05a: último admin de um grupo com outros membros: last_group_admin'
);
delete from public.group_members
where group_id = '00000000-0000-0000-0000-000000000305'
  and user_id = '00000000-0000-0000-0000-00000000000b';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('last_group_admin'),
  'EX05b: único membro de um grupo: last_group_admin'
);
rollback to savepoint ex05;

-- EX06 ----------------------------------------------------------------------
savepoint ex06;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e61', 'open', interval '1 day',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000f']::uuid[],
  array['00000000-0000-0000-0000-00000000000a']::uuid[]
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('game_sole_admin'),
  'EX06a: único admin de um jogo Aberto: game_sole_admin'
);
rollback to savepoint ex06;

savepoint ex06r;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e62', 'confirmed', interval '1 day',
  '00000000-0000-0000-0000-00000000000f', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('game_receiver'),
  'EX06b: recebedor de um jogo Confirmado: game_receiver'
);
rollback to savepoint ex06r;

savepoint ex06c;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e63', 'cancelled', interval '1 day',
  '00000000-0000-0000-0000-00000000000f', array['00000000-0000-0000-0000-00000000000f']::uuid[],
  array['00000000-0000-0000-0000-00000000000f']::uuid[]
);
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e64', 'completed', interval '-2 days',
  '00000000-0000-0000-0000-00000000000f', array['00000000-0000-0000-0000-00000000000f']::uuid[],
  array['00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000b']::uuid[]
);
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000c64', '00000000-0000-0000-0000-000000000e64',
  '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000f', 'paid'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX06c: único admin e recebedor só de jogos cancelados e concluídos: aceito'
);
rollback to savepoint ex06c;

-- EX07 ----------------------------------------------------------------------
savepoint ex07;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e71', 'confirmed', interval '-1 hour',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('unfinished_game'),
  'EX07a: na lista de um jogo em andamento: unfinished_game'
);
update public.games
set cancellation_deadline = now() - interval '5 hours', starts_at = now() - interval '3 hours',
    ends_at = now() - interval '1 hour'
where id = '00000000-0000-0000-0000-000000000e71';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('unfinished_game'),
  'EX07b: depois do fim, sem conclusão: unfinished_game'
);
update public.game_participants
set status = 'left_after_start', left_at = now() - interval '2 hours'
where game_id = '00000000-0000-0000-0000-000000000e71'
  and user_id = '00000000-0000-0000-0000-00000000000f';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('unfinished_game'),
  'EX07c: left_after_start num jogo não concluído: unfinished_game'
);
rollback to savepoint ex07;

-- EX08 ----------------------------------------------------------------------
-- Jogo não iniciado, com o prazo vencido: o Fábio cancelou depois do prazo.
savepoint ex08base;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e81', 'open', interval '1 day',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a']::uuid[]
);
update public.games set cancellation_deadline = now() - interval '2 hours'
where id = '00000000-0000-0000-0000-000000000e81';
insert into public.game_participants (
  id, game_id, user_id, joined_at, status, left_at, late_cancellation
)
values (
  '00000000-0000-0000-0000-0000000008f1', '00000000-0000-0000-0000-000000000e81',
  '00000000-0000-0000-0000-00000000000f', now() - interval '1 day', 'cancelled',
  now() - interval '1 hour', true
);

savepoint ex08;
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('unfinished_game'),
  'EX08a: cancelou fora do prazo num jogo não iniciado: unfinished_game'
);
rollback to savepoint ex08;

savepoint ex08b;
update public.game_participants set cancellation_voided_at = now() - interval '30 minutes'
where id = '00000000-0000-0000-0000-0000000008f1';
insert into public.game_participants (game_id, user_id, joined_at)
values ('00000000-0000-0000-0000-000000000e81', '00000000-0000-0000-0000-00000000000f',
        now() - interval '30 minutes');
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX08b: com o cancelamento anulado (voltou à lista): aceito'
);
rollback to savepoint ex08b;

savepoint ex08c;
update public.game_participants set late_cancellation = false
where id = '00000000-0000-0000-0000-0000000008f1';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX08c: cancelou no prazo: aceito'
);
rollback to savepoint ex08c;

savepoint ex08d;
update public.game_participants
set status = 'removed', late_cancellation = null, removal_reason = 'by_admin'
where id = '00000000-0000-0000-0000-0000000008f1';
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX08d: removido pelo admin: aceito'
);
rollback to savepoint ex08d;
rollback to savepoint ex08base;

-- EX09 ----------------------------------------------------------------------
-- O jogo em andamento do EX07 é concluído, com o valor do Fábio Pendente.
savepoint ex09;
select pg_temp.game(
  '00000000-0000-0000-0000-000000000e91', 'confirmed', interval '-1 hour',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('unfinished_game'),
  'EX09a: em andamento: unfinished_game'
);
update public.games
set status = 'completed', share_cents = 2000, completed_at = now(), completion_mode = 'manual',
    completed_by = '00000000-0000-0000-0000-00000000000a'
where id = '00000000-0000-0000-0000-000000000e91';
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000c91', '00000000-0000-0000-0000-000000000e91',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_charges'),
  'EX09b: concluído, com o valor Pendente: pending_charges'
);
select is(
  pg_temp.call_as(
    '00000000-0000-0000-0000-00000000000a',
    $$ select public.mark_charge_paid('00000000-0000-0000-0000-000000000c91') -> 'status' $$
  ),
  '"paid"'::jsonb,
  'EX09c: a Ana marca o valor como pago'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX09d: depois do pagamento: aceito'
);
rollback to savepoint ex09;

-- EX10 ----------------------------------------------------------------------
savepoint ex10;
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000ca1', '00000000-0000-0000-0000-000000000e04',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a'
);
insert into public.groups (id, name, invite_code, created_by)
values ('00000000-0000-0000-0000-000000000310', 'Vôlei do Fábio', 'VoleiFabio10',
        '00000000-0000-0000-0000-00000000000f');
insert into public.group_members (group_id, user_id, role)
values ('00000000-0000-0000-0000-000000000310', '00000000-0000-0000-0000-00000000000f', 'admin');
select pg_temp.game(
  '00000000-0000-0000-0000-000000000ea1', 'confirmed', interval '-1 hour',
  '00000000-0000-0000-0000-00000000000a', array['00000000-0000-0000-0000-00000000000a']::uuid[],
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000f']::uuid[]
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  pg_temp.blocked('pending_charges', 'last_group_admin', 'unfinished_game'),
  'EX10: os três motivos, na ordem do contrato'
);
rollback to savepoint ex10;

-- EX11 ----------------------------------------------------------------------
-- A Ana, recebedora de um jogo concluído com todos os valores Pagos, exclui a
-- conta. O Edu, admin do jogo, troca o recebedor para o Bruno.
savepoint ex11;
update public.group_members set role = 'admin'
where group_id = '00000000-0000-0000-0000-000000000301'
  and user_id = '00000000-0000-0000-0000-00000000000e';
select pg_temp.game(
  '00000000-0000-0000-0000-000000000eb1', 'completed', interval '-2 days',
  '00000000-0000-0000-0000-00000000000a',
  array['00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000e']::uuid[],
  array[
    '00000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b',
    '00000000-0000-0000-0000-00000000000f'
  ]::uuid[]
);
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000cb1', '00000000-0000-0000-0000-000000000eb1',
  '00000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000a', 'paid'
);
select pg_temp.charge(
  '00000000-0000-0000-0000-000000000cb2', '00000000-0000-0000-0000-000000000eb1',
  '00000000-0000-0000-0000-00000000000f', '00000000-0000-0000-0000-00000000000a', 'paid'
);
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000a'),
  '{"deleted": true}'::jsonb,
  'EX11a: a Ana exclui a conta'
);
select is(
  pg_temp.call_as(
    '00000000-0000-0000-0000-00000000000e',
    $$ select public.change_receiver(
         '00000000-0000-0000-0000-000000000eb1', '00000000-0000-0000-0000-00000000000b'
       ) -> 'charge_created' $$
  ),
  'false'::jsonb,
  'EX11b: o Edu troca o recebedor para o Bruno, com charge_created falso'
);
select is(
  (select count(*)::int from public.charges
   where game_id = '00000000-0000-0000-0000-000000000eb1'
     and payer_id = '00000000-0000-0000-0000-00000000000a'),
  0, 'EX11c: nenhum valor novo para a Ana (RN31.5, RN104)'
);
rollback to savepoint ex11;

-- EX12 ----------------------------------------------------------------------
-- É o último e fica fora de savepoint: o rollback para ele apagaria a contagem
-- do pgTAP.
select is(
  pg_temp.delete_as('00000000-0000-0000-0000-00000000000f'),
  '{"deleted": true}'::jsonb,
  'EX12a: o Fábio exclui a conta'
);
select lives_ok(
  $$ insert into auth.users (
       instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
       raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
       confirmation_token, recovery_token, email_change, email_change_token_new
     )
     values (
       '00000000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000f2',
       'authenticated', 'authenticated', 'fabio@voleiin.test', 'nao-usado-no-teste', now(),
       '{"provider": "email", "providers": ["email"]}'::jsonb, '{"name": "Fábio Novo"}'::jsonb,
       now(), now(), '', '', '', ''
     ) $$,
  'EX12b: uma conta nova com o mesmo e-mail é criada'
);
select is(
  (select jsonb_build_object(
     'name', p.name, 'deleted', p.deleted_at is not null,
     'groups', (select count(*) from public.group_members m where m.user_id = p.id),
     'games', (select count(*) from public.game_participants g where g.user_id = p.id),
     'charges', (select count(*) from public.charges c where c.payer_id = p.id))
   from public.profiles p where p.id = '00000000-0000-0000-0000-0000000000f2'),
  '{"name": "Fábio Novo", "deleted": false, "groups": 0, "games": 0, "charges": 0}'::jsonb,
  'EX12c: perfil novo, sem grupos, jogos nem valores do antigo'
);

select * from finish();
rollback;
