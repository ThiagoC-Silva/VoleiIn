-- Segurança da base.
-- Cenários B01 a B10 de docs/testes-referencia.md, seção 9.1.
-- Documento de referência das políticas e privilégios: docs/rls-matriz.md.
--
-- B03, B04, B06 e B10 comparam o banco com uma LISTA ESPERADA. Cada fatia
-- acrescenta aqui, no mesmo PR, as políticas, os privilégios e as funções que
-- concede (docs/rls-matriz.md, 5). Listas atuais: as da fatia 3 e as da etapa A
-- da fatia 4 (specs/003-jogo-etapa-a).

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(26);

-- B01. Nenhuma tabela de public sem RLS. É o teste "tabela sem RLS" do CI.
select is_empty(
  $$ select c.relname::text
     from pg_class c
     join pg_namespace n on n.oid = c.relnamespace
     where n.nspname = 'public'
       and c.relkind in ('r', 'p')
       and not c.relrowsecurity
       and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype = 'e') $$,
  'B01: toda tabela de public tem RLS ativado'
);

-- B02. Exatamente as 20 tabelas da seção 4 do modelo-dados.md.
select set_eq(
  $$ select c.relname::text
     from pg_class c
     join pg_namespace n on n.oid = c.relnamespace
     where n.nspname = 'public'
       and c.relkind in ('r', 'p')
       and not exists (select 1 from pg_depend d where d.objid = c.oid and d.deptype = 'e') $$,
  array[
    'profiles', 'profile_private', 'terms_acceptances',
    'groups', 'group_members', 'group_join_requests',
    'games', 'game_limit_history', 'game_admins', 'game_participants', 'game_waitlist',
    'receiver_changes', 'charges', 'charge_events', 'receipts',
    'device_tokens', 'notification_preferences', 'notifications',
    'scheduled_notifications_log', 'audit_log'
  ],
  'B02: public tem exatamente as 20 tabelas do modelo de dados'
);

-- B03. Políticas de public. Lista esperada: as seis da fatia 2, as seis da
-- fatia 3, as cinco da fatia 4, as três da fatia 5, etapa A, a da fatia 6,
-- etapa B, e as sete da fatia 7, etapa A (docs/rls-matriz.md).
select set_eq(
  $$ select tablename || '.' || policyname from pg_policies where schemaname = 'public' $$,
  array[
    'profiles.profiles_select_own',
    'profiles.profiles_update_own',
    'profile_private.profile_private_select_own',
    'profile_private.profile_private_update_own',
    'terms_acceptances.terms_acceptances_select_own',
    'terms_acceptances.terms_acceptances_insert_own',
    'groups.groups_select_member',
    'group_members.group_members_select_member',
    'group_join_requests.group_join_requests_select_own',
    'group_join_requests.group_join_requests_select_admin',
    'profiles.profiles_select_context',
    'profiles.profiles_select_join_requester',
    'games.games_select_viewer',
    'game_admins.game_admins_select_viewer',
    'game_participants.game_participants_select_viewer',
    'game_waitlist.game_waitlist_select_viewer',
    'game_limit_history.game_limit_history_select_admin',
    'charges.charges_select_party',
    'charge_events.charge_events_select_party',
    'receiver_changes.receiver_changes_select_admin',
    'receipts.receipts_select_party',
    'notifications.notifications_select_own',
    'notifications.notifications_update_own',
    'device_tokens.device_tokens_select_own',
    'device_tokens.device_tokens_delete_own',
    'notification_preferences.notification_preferences_select_own',
    'notification_preferences.notification_preferences_insert_own',
    'notification_preferences.notification_preferences_update_own'
  ],
  'B03: as políticas de public são exatamente as da lista esperada (fatia 7, etapa A)'
);

-- B04. Privilégios de tabela e de coluna de anon e authenticated em public.
-- Lista esperada: a da fatia 2, a da fatia 3, a da fatia 4, a da fatia 5, a da
-- fatia 6, etapa B, a da fatia 7, etapa A, e a da fatia 8, em que o select de
-- games passa a ser por coluna, sem invite_code. anon continua sem nenhum.
select set_eq(
  $$ select a.grantee::regrole::text || ' ' || c.relname || ' ' || a.privilege_type
     from pg_class c
     join pg_namespace n on n.oid = c.relnamespace
     cross join aclexplode(c.relacl) a
     where n.nspname = 'public'
       and a.grantee::regrole::text in ('anon', 'authenticated') $$,
  array[
    'authenticated profiles SELECT',
    'authenticated profile_private SELECT',
    'authenticated terms_acceptances SELECT',
    'authenticated groups SELECT',
    'authenticated group_members SELECT',
    'authenticated group_join_requests SELECT',
    'authenticated game_admins SELECT',
    'authenticated game_participants SELECT',
    'authenticated game_waitlist SELECT',
    'authenticated game_limit_history SELECT',
    'authenticated charges SELECT',
    'authenticated charge_events SELECT',
    'authenticated receiver_changes SELECT',
    'authenticated receipts SELECT',
    'authenticated notifications SELECT',
    'authenticated device_tokens SELECT',
    'authenticated device_tokens DELETE',
    'authenticated notification_preferences SELECT'
  ],
  'B04a: privilégios de tabela iguais à lista esperada (fatia 8)'
);

select set_eq(
  $$ select a.grantee::regrole::text || ' ' || c.relname || '.' || att.attname || ' ' || a.privilege_type
     from pg_attribute att
     join pg_class c on c.oid = att.attrelid
     join pg_namespace n on n.oid = c.relnamespace
     cross join aclexplode(att.attacl) a
     where n.nspname = 'public'
       and a.grantee::regrole::text in ('anon', 'authenticated') $$,
  array[
    'authenticated profiles.name UPDATE',
    'authenticated profiles.nickname UPDATE',
    'authenticated profiles.photo_path UPDATE',
    'authenticated profile_private.phone UPDATE',
    'authenticated profile_private.phone_visible UPDATE',
    'authenticated profile_private.pix_key_type UPDATE',
    'authenticated profile_private.pix_key UPDATE',
    'authenticated games.id SELECT',
    'authenticated games.group_id SELECT',
    'authenticated games.created_by SELECT',
    'authenticated games.location_name SELECT',
    'authenticated games.maps_url SELECT',
    'authenticated games.cancellation_deadline SELECT',
    'authenticated games.starts_at SELECT',
    'authenticated games.ends_at SELECT',
    'authenticated games.total_cents SELECT',
    'authenticated games.slot_limit SELECT',
    'authenticated games.status SELECT',
    'authenticated games.receiver_id SELECT',
    'authenticated games.share_cents SELECT',
    'authenticated games.completed_at SELECT',
    'authenticated games.completion_mode SELECT',
    'authenticated games.completed_by SELECT',
    'authenticated games.cancelled_at SELECT',
    'authenticated games.cancelled_by SELECT',
    'authenticated games.created_at SELECT',
    'authenticated games.updated_at SELECT',
    'authenticated terms_acceptances.user_id INSERT',
    'authenticated terms_acceptances.document INSERT',
    'authenticated terms_acceptances.version INSERT',
    'authenticated notifications.read_at UPDATE',
    'authenticated notification_preferences.user_id INSERT',
    'authenticated notification_preferences.category INSERT',
    'authenticated notification_preferences.enabled INSERT',
    'authenticated notification_preferences.enabled UPDATE'
  ],
  'B04b: privilégios de coluna iguais à lista esperada (fatia 8)'
);

-- B06. Funções de public que anon ou authenticated podem executar, fora as de
-- extensões. Lista esperada: current_terms_versions() (fatia 2), as dez
-- funções de grupo (fatia 3), as sete da etapa A, as três da etapa B e as três
-- da etapa C da fatia 4, as duas da etapa A, a da etapa B e a da etapa C da fatia 5 e
-- as duas da etapa A, a da etapa B e a da etapa C da fatia 6, a da etapa A da
-- fatia 7 e as duas da fatia 8, só para authenticated.
-- auto_complete_due_games() é interna e fica fora (Y07). Este é o teste que cobra o `revoke execute ... from public, anon`
-- de toda função nova (docs/arquitetura-app.md, 14.3).
select set_eq(
  $$ select p.oid::regprocedure::text
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
       and has_function_privilege('authenticated', p.oid, 'execute') $$,
  array[
    'current_terms_versions()',
    'create_group(text)',
    'update_group(uuid,text,text)',
    'regenerate_group_invite(uuid)',
    'invalidate_group_invite(uuid)',
    'request_group_join(text)',
    'decide_join_request(uuid,boolean)',
    'set_group_role(uuid,uuid,group_role)',
    'leave_group(uuid)',
    'remove_group_member(uuid,uuid)',
    'archive_group(uuid)',
    'create_game(uuid,text,text,timestamp with time zone,timestamp with time zone,timestamp with time zone,integer,integer)',
    'update_game(uuid,text,text,timestamp with time zone,timestamp with time zone,timestamp with time zone,integer)',
    'join_game(uuid,text)',
    'join_waitlist(uuid,text)',
    'leave_game(uuid)',
    'remove_participant(uuid,uuid)',
    'leave_waitlist(uuid)',
    'set_slot_limit(uuid,integer)',
    'cancel_game(uuid)',
    'add_game_admin(uuid,uuid)',
    'remove_game_admin(uuid,uuid)',
    'get_profile_contact(uuid)',
    'get_game_groups(uuid[])',
    'preview_complete_game(uuid,integer,uuid[])',
    'complete_game(uuid,integer,uuid[])',
    'waive_penalty(uuid)',
    'change_receiver(uuid,uuid)',
    'mark_charge_paid(uuid)',
    'revert_charge(uuid)',
    'review_receipt(uuid,boolean,text)',
    'delete_account()',
    'register_device_token(text,device_platform)',
    'regenerate_game_invite(uuid)',
    'get_game_invite(uuid)'
  ],
  'B06a: authenticated executa só as funções da lista esperada (fatia 8)'
);

select is_empty(
  $$ select p.oid::regprocedure::text
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
       and has_function_privilege('anon', p.oid, 'execute') $$,
  'B06b: nenhuma função de public é executável por anon'
);

-- B06c. As funções das Edge Functions (ADR 0019): service_role executa, anon e
-- authenticated não. Lista esperada: record_receipt (fatia 6, etapa B),
-- list_storage_cleanup e mark_receipts_file_deleted (etapa C).
select set_eq(
  $$ select p.oid::regprocedure::text
            || ' service_role=' || has_function_privilege('service_role', p.oid, 'execute')
            || ' authenticated=' || has_function_privilege('authenticated', p.oid, 'execute')
            || ' anon=' || has_function_privilege('anon', p.oid, 'execute')
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in ('record_receipt', 'list_storage_cleanup', 'mark_receipts_file_deleted') $$,
  array[
    'record_receipt(uuid,uuid,text,text,integer,jsonb) service_role=true authenticated=false anon=false',
    'list_storage_cleanup() service_role=true authenticated=false anon=false',
    'mark_receipts_file_deleted(uuid[]) service_role=true authenticated=false anon=false'
  ],
  'B06c: só service_role executa as funções das Edge Functions (ADR 0019)'
);

-- B06d. As tarefas agendadas da fatia 7, etapa B, ficam em public, como
-- auto_complete_due_games, sem execute para anon e authenticated
-- (docs/rls-matriz.md, fatia 7).
select set_eq(
  $$ select p.oid::regprocedure::text
            || ' authenticated=' || has_function_privilege('authenticated', p.oid, 'execute')
            || ' anon=' || has_function_privilege('anon', p.oid, 'execute')
     from pg_proc p
     join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname in ('send_game_reminders', 'send_charge_reminders') $$,
  array[
    'send_game_reminders() authenticated=false anon=false',
    'send_charge_reminders() authenticated=false anon=false'
  ],
  'B06d: as tarefas agendadas existem e o app não as executa'
);

-- B05. Tabela e função criadas depois da primeira migração nascem fechadas.
create table public.b05_probe_table (id integer);
create function public.b05_probe_function() returns integer language sql as $probe$ select 1 $probe$;

select is_empty(
  $$ select case when a.grantee = 0 then 'public' else a.grantee::regrole::text end
     from pg_class c
     cross join aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
     where c.oid = 'public.b05_probe_table'::regclass
       and (a.grantee = 0 or a.grantee::regrole::text in ('anon', 'authenticated')) $$,
  'B05a: tabela nova em public nasce sem privilégio para anon, authenticated e public'
);

-- B05b. Função nova em public nasce COM o `execute` que o Postgres dá ao papel
-- `public`, e nenhuma configuração remove essa concessão
-- (docs/rls-matriz.md, seção 1). É por isso que toda função de public leva o
-- `revoke execute ... from public, anon` logo depois do `create`
-- (docs/arquitetura-app.md, 14.3), cobrado pelo B06 acima.
--
-- Se esta asserção falhar, o Postgres mudou de comportamento: aí o documento
-- pode voltar a prometer que função nova nasce fechada.
select ok(
  has_function_privilege('authenticated', 'public.b05_probe_function()', 'execute'),
  'B05b: função nova em public é executável até levar o revoke explícito'
);

drop function public.b05_probe_function();
drop table public.b05_probe_table;

-- B07. O esquema private não é alcançável pelo app.
select ok(not has_schema_privilege('anon', 'private', 'usage'), 'B07a: anon sem usage em private');
select ok(
  not has_schema_privilege('authenticated', 'private', 'usage'),
  'B07b: authenticated sem usage em private'
);
select ok(
  not has_function_privilege(
    'anon', 'private.emit_notification(public.notification_type, uuid, jsonb)', 'execute'
  ),
  'B07c: anon sem execute em private.emit_notification'
);
select ok(
  not has_function_privilege(
    'authenticated', 'private.emit_notification(public.notification_type, uuid, jsonb)', 'execute'
  ),
  'B07d: authenticated sem execute em private.emit_notification'
);

-- B08. Usuário autenticado não lê nem escreve o que nenhuma fatia liberou.
-- Até a fatia 1, o select era em profiles, que a fatia 2 libera para a própria
-- linha (cenários P01 a P16); até a fatia 2, um select em groups, que a fatia 3
-- libera aos membros (K01) e agora devolve zero linhas a quem não é membro. Simulação do usuário como a API faz
-- (docs/arquitetura-app.md, 14.4).
select set_config(
  'request.jwt.claims',
  json_build_object('sub', '00000000-0000-0000-0000-00000000000a', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select throws_ok(
  $$ insert into public.groups (name, created_by)
     values ('Intruso', '00000000-0000-0000-0000-00000000000a') $$,
  '42501',
  null,
  'B08a: insert em groups como authenticated devolve 42501'
);

select throws_ok(
  $$ insert into public.notifications (user_id, type, title, body)
     values ('00000000-0000-0000-0000-00000000000a', 'game_confirmed', 'x', '') $$,
  '42501',
  null,
  'B08b: insert em notifications como authenticated devolve 42501'
);

reset role;

-- B09. Buckets privados, com os limites da rls-matriz.md (seção 3).
select is(
  (select count(*) from storage.buckets where id in ('avatars', 'receipts')),
  2::bigint,
  'B09a: os buckets avatars e receipts existem'
);
select is(
  (select bool_or(public) from storage.buckets where id in ('avatars', 'receipts')),
  false,
  'B09b: os dois buckets são privados'
);
select is(
  (select file_size_limit from storage.buckets where id = 'avatars'),
  2097152::bigint,
  'B09c: avatars aceita até 2 MB (RN106)'
);
select is(
  (select allowed_mime_types from storage.buckets where id = 'avatars'),
  array['image/jpeg', 'image/png', 'image/webp'],
  'B09d: avatars aceita JPEG, PNG e WebP (RN106)'
);
select is(
  (select file_size_limit from storage.buckets where id = 'receipts'),
  10485760::bigint,
  'B09e: receipts aceita até 10 MB (RN87)'
);
select is(
  (select allowed_mime_types from storage.buckets where id = 'receipts'),
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'application/pdf'],
  'B09f: receipts aceita imagem e PDF (RN87)'
);

-- B10. Fora do formato {charge_id}/{uuid}.{ext}, ninguém envia comprovante. Na
-- fatia 1, o caminho testado era avatars/profiles/<uid>/x.png, que a fatia 2
-- libera ao próprio usuário (P15). A fatia 6, etapa B, abre o bucket receipts ao
-- pagador de um valor Pendente (RS06).
set local role authenticated;

select throws_ok(
  $$ insert into storage.objects (bucket_id, name)
     values ('receipts', '00000000-0000-0000-0000-0000000000c1/x.png') $$,
  '42501',
  null,
  'B10a: insert em storage.objects, bucket receipts, é recusado pelo RLS'
);

reset role;

select set_eq(
  $$ select policyname::text
     from pg_policies
     where schemaname = 'storage'
       and tablename = 'objects'
       and (coalesce(qual, '') || coalesce(with_check, '')) like any (array['%avatars%', '%receipts%']) $$,
  array[
    'avatars_profile_select_own',
    'avatars_profile_insert_own',
    'avatars_profile_delete_own',
    'avatars_profile_select_context',
    'avatars_group_select_member',
    'avatars_group_insert_admin',
    'avatars_group_delete_admin',
    'receipts_insert_payer',
    'receipts_select_party'
  ],
  'B10b: as políticas de storage.objects são as sete de avatars e as duas de receipts'
);

select is_empty(
  $$ select policyname::text
     from pg_policies
     where schemaname = 'storage'
       and tablename = 'objects'
       and policyname not in (
         'avatars_profile_select_own', 'avatars_profile_insert_own', 'avatars_profile_delete_own',
         'avatars_profile_select_context', 'avatars_group_select_member',
         'avatars_group_insert_admin', 'avatars_group_delete_admin',
         'receipts_insert_payer', 'receipts_select_party'
       ) $$,
  'B10c: não há outra política em storage.objects'
);

select * from finish();
rollback;
