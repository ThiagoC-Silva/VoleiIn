# Tasks: Pagamentos, etapa C (fatia 6)

**Input**: `specs/011-pagamentos-etapa-c/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 14, linha C.

## Sessão 2 — Servidor

- [x] T001 [P] B03, B06a e B06c com as linhas da etapa C
- [x] T002 [P] [US1] EX01 a EX12 em `delete_account.test.sql`
- [x] T003 [P] [US2, US3] RS09 com as funções da etapa C e RS10 em `receipt_security.test.sql`
- [x] T004 [P] [US3] SC07 em `storage_cleanup.test.sql`
- [x] T005 [P] [US3] SC01 a SC06 em `storage-cleanup/index_test.ts`
- [x] T006 [P] [US1] C17 em `concurrency/payments_test.ts`
- [x] T007 Saída da falha e *commit* só de testes
- [x] T008 Migração `create_delete_account` (research R1 a R6)
- [x] T009 Migração `create_storage_cleanup` (research R7 e R9)
- [x] T010 `storage-cleanup`: handler e `index.ts` (research R8); segredos do Vault no `seed.sql`
- [x] T011 Comandos verdes, documentos e PR

**Sessão 2 concluída em 30/11/2026** no *branch* `fatia-6/servidor-c`: `supabase test db` (968 testes), `supabase db lint`, `deno fmt --check`, `deno lint`, `deno check` e `deno test --allow-net --allow-env --allow-read` (31 testes, 66 passos) verdes. Testes antes no *commit* "Testes da etapa C da fatia 6 no servidor, antes do código", com a saída da falha. Depois dele, sem resultado esperado alterado, três ajustes de montagem: a base do EX08 ganhou um savepoint próprio, porque o jogo com o cancelamento fora do prazo ficava para o EX09 a EX12; o EX12, o último, saiu do savepoint, porque o rollback para ele apagava a contagem do pgTAP; e o C17 alterna a ordem de disparo das duas chamadas, porque, com a troca sempre disparada primeiro, ela venceu nas 100 repetições, e o caminho em que a exclusão vence não era exercitado (agora, 49 × 1).

- **Migrações:** `create_delete_account` (`require_uid` com conta ativa, as três políticas da etapa C, `delete_account` e a `change_receiver` sem valor para conta excluída, research R1 a R6) e `create_storage_cleanup` (`pg_net`, `list_storage_cleanup`, `mark_receipts_file_deleted`, `private.request_storage_cleanup` e a tarefa `storage-cleanup` às `0 7 * * *`, research R7 e R9).
- **Edge Function** `storage-cleanup`, com `handler.ts` e `index.ts`, `verify_jwt = false` no `config.toml` e a checagem de tipos no CI.
- **Seed:** os segredos `internal_function_key` e `project_url` (`http://kong:8000`) no Vault local. Conferido no local, com o `supabase functions serve`: `private.request_storage_cleanup()` chega à função pelo `pg_net` e recebe 200.
- **Para a sessão 4:** gerar a `INTERNAL_FUNCTION_KEY` da produção, gravá-la com `supabase secrets set` e no Vault (`internal_function_key`), gravar `project_url` = `https://zmokpmovphikmobynssy.supabase.co` no Vault, o ensaio, o `db push` das 2 migrações (a `create_storage_cleanup` liga o `pg_net` na produção) e o deploy da `storage-cleanup`. Sem os dois segredos no Vault, a tarefa diária só registra um aviso.

## Sessão 3 — App

Os PNGs da exclusão já estão em `docs/ui/referencias/fatia-6/` (`profileDelete*`).

- [x] T012 Testes antes: S86, S87, S88, S89, E15, E17, L26
- [x] T013 Tela Excluir conta (`docs/ui/telas.md`, seção 9)
- [x] T014 `dart format`, `dart analyze` e `flutter test` verdes

**Sessão 3 concluída em 30/11/2026** no *branch* `fatia-6/app-c`: `dart format`, `dart analyze` e `flutter test` (691 testes) verdes. Testes antes no *commit* "Testes da etapa C da fatia 6 no app, antes do código", com a saída da falha. Depois dele, sem resultado esperado alterado, um ajuste de montagem: o S86 e o S87 bombeiam um quadro depois do `ensureVisible`, porque o toque na última linha do bloqueio caía fora da tela de 760 dp antes de a rolagem ser desenhada.

- **App:** a tela Excluir conta (`/profile/delete`), com os dois cards, o aviso, o pé fixo, a confirmação destrutiva e o bloco de bloqueios com uma linha por motivo, que leva a Cobranças, Grupos ou Jogos; a linha destrutiva **Excluir conta** no Perfil, depois de **Sair** (`ArrowRow` ganhou o tom destrutivo); `ProfileRepository.deleteAccount`; `AuthRepository.signOutAfterDeletion`, que limpa só a sessão do aparelho (`SignOutScope.local`) e a do Google, porque o servidor já apagou as sessões; `AppException.reasons`, lido de `detail.reasons` (E17); `DeleteBlockReason`.
- **Do PNG:** com o bloqueio na tela, o botão fica desativado (`profileDelete-bloqueada.png`), e volta ao sair para resolver. Registrado no `telas.md` (9.6).
- **L26** escrito em `app/integration_test/account_flow_test.dart`: a conta nasce pelo Supabase, com o código do Mailpit, os termos e a entrada no Quinta aprovada pela Ana, e o fluxo a exclui pelo Perfil.

## Sessão 4 — Validação

- [x] T015 L26 nas APIs 29 e 36
- [x] T016 Vault e `INTERNAL_FUNCTION_KEY` da produção, ensaio, `supabase db push`, deploy da `storage-cleanup`; advisors
- [x] T017 M10 no celular
- [x] T018 Fechar a fatia 6 (`docs/trabalho-com-agente.md`, seção 11)

**Sessão 4 concluída em 30/11/2026** no *branch* `fatia-6/validacao-c`. Sem mudança de código.

- **L26** verde nas APIs 29 e 36, com o arquivo `account_flow_test.dart` inteiro (L08 a L11 e L26), cada API depois de um `supabase db reset`.
- **Produção** (`docs/setup.md`, 9.14): ensaio com a cópia nova (968 testes pgTAP, contagens iguais, as 2 contas ativas), `supabase db push` das 2 migrações, a `INTERNAL_FUNCTION_KEY` gerada no shell e gravada no `secrets` e no Vault, o `project_url` no Vault e o deploy da `storage-cleanup`. O caminho `private.request_storage_cleanup()` → `pg_net` → função respondeu 200, sem nada a apagar. Advisors: a `delete_account` entra no WARN de `SECURITY DEFINER`, por desenho; o resto igual.
- **M10** no celular do responsável, com o build da produção: a segunda conta de teste, só com Google, quitou o valor do M09 (o responsável aprovou o comprovante pelo app), foi excluída pelo Perfil, ficou anonimizada e barrada, e o mesmo Google criou uma conta nova e vazia.
- **Fechamento da fatia 6:** os itens de "Pronto quando" de `docs/plano-implementacao.md` conferidos (o conjunto fixo e a leitura em até 30 s na etapa B, com o M09; a limpeza do Storage pelos SC01 a SC07 e o caminho na produção; a exclusão pelos EX01 a EX12, o L26 e o M10), os 12 RFs concluídos em `docs/rastreabilidade.md` e o `CLAUDE.md` atualizado. Os seeds da fatia vieram nas sessões 2 de cada etapa.
