-- Fatia 7 - Notificações, etapa A. Preferência por categoria, RLS, read_at e
-- Realtime.
-- Documentos: docs/modelo-dados.md (seções 3 e 4.5), docs/rls-matriz.md
-- (fatia 7), research R1 e R6 de specs/012-notificacoes-etapa-a, cenários
-- EN06, NR01 a NR08, B03 e B04 de docs/testes-referencia.md.

-- Categorias (RF98, decisão de 30/11/2026) -------------------------------------
create type public.notification_category as enum (
  'groups',
  'games',
  'game_reminders',
  'completion',
  'charge_reminder',
  'payments'
);

-- notification_preferences passa a ser por categoria. A tabela nunca recebeu
-- linha (sem política de escrita até aqui): a troca não converte dados (R1).
alter table public.notification_preferences drop constraint notification_preferences_pkey;
alter table public.notification_preferences drop column type;
alter table public.notification_preferences
  add column category public.notification_category not null;
alter table public.notification_preferences add primary key (user_id, category);

comment on table public.notification_preferences is
  'Preferência de push por categoria. Sem linha = ativada (RF98, RN110).';

-- read_at vem do servidor e não volta a nulo (modelo-dados.md, 4.5; R6) --------
create or replace function private.notifications_read_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.read_at := coalesce(old.read_at, now());
  return new;
end;
$$;

revoke all on function private.notifications_read_at() from public, anon, authenticated;

create trigger notifications_read_at
before update of read_at on public.notifications
for each row execute function private.notifications_read_at();

-- Privilégios (rls-matriz.md, fatia 7) -----------------------------------------
grant select on public.notifications to authenticated;
grant update (read_at) on public.notifications to authenticated;
grant select, delete on public.device_tokens to authenticated;
grant select on public.notification_preferences to authenticated;
grant insert (user_id, category, enabled) on public.notification_preferences to authenticated;
grant update (enabled) on public.notification_preferences to authenticated;

-- Políticas --------------------------------------------------------------------
create policy notifications_select_own on public.notifications
for select to authenticated
using (user_id = (select auth.uid()));

create policy notifications_update_own on public.notifications
for update to authenticated
using (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())))
with check (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())));

create policy device_tokens_select_own on public.device_tokens
for select to authenticated
using (user_id = (select auth.uid()));

create policy device_tokens_delete_own on public.device_tokens
for delete to authenticated
using (user_id = (select auth.uid()));

create policy notification_preferences_select_own on public.notification_preferences
for select to authenticated
using (user_id = (select auth.uid()));

create policy notification_preferences_insert_own on public.notification_preferences
for insert to authenticated
with check (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())));

create policy notification_preferences_update_own on public.notification_preferences
for update to authenticated
using (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())))
with check (user_id = (select auth.uid()) and private.is_active_account((select auth.uid())));

-- Realtime: o sino recebe as próprias linhas (arquitetura-app.md, seção 6) ------
alter publication supabase_realtime add table public.notifications;
