-- Fatia 6 - Pagamentos, comprovantes e exclusão de conta, etapa C. Limpeza do
-- Storage.
-- Documentos: docs/contratos-api.md (seções 7 e 8, storage-cleanup),
-- docs/modelo-dados.md (seção 7), research R7 e R9 de
-- specs/011-pagamentos-etapa-c, cenários SC01 a SC07 e RS09 de
-- docs/testes-referencia.md.

create extension if not exists pg_net with schema extensions;

-- list_storage_cleanup -------------------------------------------------------
-- RF87, RN91, RN92. Os arquivos a apagar, por motivo (R7). Só service_role
-- (ADR 0019).
create or replace function public.list_storage_cleanup()
returns table (reason text, bucket text, path text, receipt_id uuid)
language sql
stable
security definer
set search_path = ''
as $$
  -- Decididos há mais de 30 dias. Em análise não tem prazo (RN92).
  select 'receipt_expired', 'receipts', r.storage_path, r.id
  from public.receipts r
  where r.status <> 'under_review'
    and r.storage_path is not null
    and r.decided_at < now() - interval '30 days'
  union all
  -- Enviados há mais de 24 horas sem registro.
  select 'receipt_orphan', 'receipts', o.name, null::uuid
  from storage.objects o
  where o.bucket_id = 'receipts'
    and o.created_at < now() - interval '24 hours'
    and not exists (select 1 from public.receipts r where r.storage_path = o.name)
  union all
  -- Fotos que nenhum perfil ativo ou grupo não arquivado usa, enviadas há mais
  -- de 24 horas (troca de foto, grupo arquivado, conta anonimizada).
  select 'photo_orphan', 'avatars', o.name, null::uuid
  from storage.objects o
  where o.bucket_id = 'avatars'
    and o.created_at < now() - interval '24 hours'
    and not exists (
      select 1 from public.profiles p where p.photo_path = o.name and p.deleted_at is null
    )
    and not exists (
      select 1 from public.groups g where g.photo_path = o.name and g.archived_at is null
    );
$$;

revoke execute on function public.list_storage_cleanup() from public, anon, authenticated;
grant execute on function public.list_storage_cleanup() to service_role;

-- mark_receipts_file_deleted -------------------------------------------------
-- RN91. Só nos comprovantes do critério receipt_expired. Devolve quantos mudou.
create or replace function public.mark_receipts_file_deleted(p_receipt_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  update public.receipts
  set file_deleted_at = now(), storage_path = null
  where id = any(coalesce(p_receipt_ids, '{}'))
    and status <> 'under_review'
    and storage_path is not null
    and decided_at < now() - interval '30 days';
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

revoke execute on function public.mark_receipts_file_deleted(uuid[]) from public, anon, authenticated;
grant execute on function public.mark_receipts_file_deleted(uuid[]) to service_role;

-- Agendamento (R9) -----------------------------------------------------------
-- Chama a storage-cleanup pelo pg_net, com o endereço e a chave do Vault. Sem
-- um dos dois, só avisa.
create or replace function private.request_storage_cleanup()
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
    raise warning 'storage-cleanup: project_url or internal_function_key missing in the Vault';
    return null;
  end if;
  return net.http_post(
    url := rtrim(v_url, '/') || '/functions/v1/storage-cleanup',
    body := '{}'::jsonb,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-internal-key', v_key),
    timeout_milliseconds := 60000
  );
end;
$$;

revoke all on function private.request_storage_cleanup() from public, anon, authenticated;

-- Todo dia às 4h de America/Fortaleza (7h UTC). cron.schedule substitui a
-- tarefa de mesmo nome.
select cron.schedule(
  'storage-cleanup',
  '0 7 * * *',
  $$ select private.request_storage_cleanup() $$
);
