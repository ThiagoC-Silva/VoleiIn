# Research: Pagamentos, etapa C (fatia 6)

Escolhas de implementação que só interpretam os documentos. Nenhuma muda regra, contrato ou resultado esperado.

## R1. Bloqueios de `delete_account`

- **Decisão:** bloqueia primeiro as linhas de `groups` de que a pessoa é membro, em ordem de `id`, e depois os jogos `open` e `confirmed` em que ela tem passagem (qualquer status), espera, papel de admin ou é a recebedora, também em ordem de `id`. Só então valida.
- **Por quê:** o contrato pede os dois bloqueios antes da validação, sem fixar a ordem entre eles. `leave_group`, `remove_group_member` e `archive_group` bloqueiam o grupo e depois os jogos. Seguir a mesma ordem evita o *deadlock* entre a exclusão do Fábio e a remoção dele do grupo pela Ana.
- **C17:** `change_receiver` bloqueia o jogo antes de validar. Se a troca vence, a exclusão espera o bloqueio, lê o jogo já com o Fábio recebedor e recusa com `game_receiver`. Se a exclusão vence, o Fábio já saiu da lista quando a troca lê, e ela recusa com `RECEIVER_MUST_BE_PARTICIPANT`, que vem antes da chave Pix na ordem da `change_receiver`.

## R2. Validação

- **Decisão:** cada motivo é uma consulta. Os encontrados entram em `detail.reasons` na ordem do contrato, e a função levanta `ACCOUNT_DELETE_BLOCKED` com `raise_error_detail`.
  - `pending_charges`: valor com `payer_id` da pessoa, `pending` ou `under_review`;
  - `pending_receivables`: o mesmo com `receiver_id`;
  - `last_group_admin`: grupo não arquivado em que ela é admin e não há outro admin. Inclui o grupo em que ela é o único membro (EX05);
  - `game_sole_admin`: jogo `open` ou `confirmed` em que ela é admin e não há outro;
  - `game_receiver`: jogo `open` ou `confirmed` com `receiver_id` dela;
  - `unfinished_game`: a definição do contrato, sem mudança.

## R3. Efeitos

- **Decisão:** os efeitos valem para todos os jogos, de grupo ou avulsos, e não por grupo, como em `leave_group_games`.
  - Passagens `active` em jogos `open` ou `confirmed` com `starts_at > now()` viram `removed`, com `removal_reason = 'account_deleted'` e `left_at = now()`, sem `late_cancellation` (EX01, com o prazo vencido). Depois, `refresh_game_status` e `notify_waitlist(jogo, 'slot_freed')` em cada jogo de que ela saiu.
  - Esperas abertas dos mesmos jogos recebem `left_at = now()`.
  - Sai de `game_admins` dos jogos `open` e `confirmed`, iniciados ou não, e de `group_members`. Os gatilhos de admin não disparam, porque os bloqueios garantem outro admin.
  - Solicitações `pending` viram `cancelled`, com `decided_at = now()` e `decided_by` nulo.
  - Apaga `device_tokens` e `notification_preferences`. As linhas de `notifications` ficam: o contrato não as cita.
- **Auditoria:** `account_deleted`, com `actor_id` e `entity_id` da própria pessoa, `entity_type = 'profile'` e `data` com as contagens (jogos e esperas deixados, grupos, solicitações), sem dado pessoal.

## R4. Anonimização no Auth

- **Decisão:** em `auth.users`: e-mail `deleted-<id>@deleted.invalid`, `encrypted_password` vazio, `raw_user_meta_data` e `raw_app_meta_data` `{}`, telefone nulo, os campos de troca de e-mail e os *tokens* de confirmação limpos e `banned_until = '9999-12-31 23:59:59+00'`. Apaga `auth.identities`, `auth.sessions`, `auth.refresh_tokens` e `auth.one_time_tokens` da pessoa.
- **Por quê do `banned_until`:** o contrato pede "sem fim". `'infinity'` seria o literal, mas o Auth é escrito em Go, e o `time.Time` não representa `infinity`: a leitura da linha falharia em qualquer rota que carregue o usuário. O último instante de 9999 é o maior que o Go lê e escreve em JSON.
- **E-mail livre (EX12):** o índice único do Auth é por e-mail. Com o e-mail trocado e sem identidade, um cadastro novo com o mesmo e-mail ou o mesmo Google cria outra conta, e o gatilho da fatia 1 cria um perfil novo.

## R5. `change_receiver` e a conta excluída

- **Decisão:** nova migração recria a `change_receiver` com uma condição a mais no passo do antigo recebedor: só cria o valor se `private.is_active_account(v_old)`. O resto da função fica igual.
- **Por quê:** a RN31.5 e a RN104 (decisão de 24/11/2026) já pediam isso, mas a etapa C da fatia 5 não tinha como excluir conta. O EX11 cobra.

## R6. Conta excluída com o *token* que sobra

- **Decisão:** `private.require_uid()` passa a recusar `not private.is_active_account(uid)` com `NOT_AUTHENTICATED`. As políticas `profile_private_update_own`, `terms_acceptances_insert_own` e `avatars_profile_insert_own` são recriadas com `private.is_active_account((select auth.uid()))`, como na `rls-matriz.md`.
- **Efeito colateral:** um `sub` sem perfil também recebe `NOT_AUTHENTICATED`. Não há conta confirmada sem perfil (fatia 1), então isso só muda chamadas com um `sub` inventado.

## R7. `list_storage_cleanup` e `mark_receipts_file_deleted`

- **Decisão:** `list_storage_cleanup()` devolve `table (reason text, bucket text, path text, receipt_id uuid)`:
  - `receipt_expired`: comprovante não `under_review`, com `storage_path` e `decided_at < now() - interval '30 days'` (RN91, RN92);
  - `receipt_orphan`: objeto do bucket `receipts` criado há mais de 24 horas que nenhum `receipts.storage_path` cita;
  - `photo_orphan`: objeto do bucket `avatars` criado há mais de 24 horas que nenhum perfil não excluído e nenhum grupo não arquivado cita em `photo_path`.
- `mark_receipts_file_deleted(uuid[])` grava `file_deleted_at = now()` e `storage_path` nulo só nos comprovantes do critério `receipt_expired`, e devolve quantos mudou.
- As duas ficam em `public`, `security definer`, com `execute` só para `service_role` (ADR 0019).

## R8. Edge Function `storage-cleanup`

- **Decisão:** `handler.ts` recebe a URL, a chave de serviço e a chave interna prontas, como a `process-receipt` (research R7 da etapa B). Sem `INTERNAL_FUNCTION_KEY`, ou com o cabeçalho `x-internal-key` diferente (comparação em tempo constante), responde 401 `NOT_AUTHENTICATED` antes de tocar no banco. `verify_jwt = false` no `config.toml`: o JWT da Ana também precisa dar 401 no formato do contrato (SC06).
- Apaga os arquivos pela API do Storage, em lotes de até 1.000 por bucket, e só depois grava `mark_receipts_file_deleted`. O retorno conta os comprovantes gravados, os órfãos e as fotos apagados.
- **Testes:** em `storage-cleanup/index_test.ts`, com o handler no próprio processo do teste. As datas de `storage.objects.created_at` e de `receipts.decided_at` são gravadas direto pela conexão de `postgres`. Os testes conferem o estado de cada arquivo, e não as contagens totais, porque a função vê o banco inteiro.

## R9. Agendamento

- **Decisão:** a migração liga o `pg_net` e cria `private.request_storage_cleanup()`, que lê do Vault `project_url` e `internal_function_key` e chama `net.http_post` em `<project_url>/functions/v1/storage-cleanup`, com o cabeçalho `x-internal-key`. Sem um dos dois segredos, não chama. `cron.schedule('storage-cleanup', '0 7 * * *', ...)` (SC07).
- **Por quê do `project_url` no Vault:** o endereço muda entre o local e a produção, e a migração é a mesma nos dois. O contrato só cita a chave no Vault; o endereço vai junto pelo mesmo motivo.
- **Local:** o `seed.sql` grava os dois segredos no Vault, com a chave só do local, a mesma do `supabase/functions/.env.example`. **Produção:** a sessão 4 grava os dois no Vault e a chave em `supabase secrets set`, gerada na hora (`docs/setup.md`, 5.2).
