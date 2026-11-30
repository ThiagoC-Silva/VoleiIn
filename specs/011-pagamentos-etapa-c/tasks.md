# Tasks: Pagamentos, etapa C (fatia 6)

**Input**: `specs/011-pagamentos-etapa-c/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 14, linha C.

## Sessão 2 — Servidor

- [ ] T001 [P] B03, B06a e B06c com as linhas da etapa C
- [ ] T002 [P] [US1] EX01 a EX12 em `delete_account.test.sql`
- [ ] T003 [P] [US2, US3] RS09 com as funções da etapa C e RS10 em `receipt_security.test.sql`
- [ ] T004 [P] [US3] SC07 em `storage_cleanup.test.sql`
- [ ] T005 [P] [US3] SC01 a SC06 em `storage-cleanup/index_test.ts`
- [ ] T006 [P] [US1] C17 em `concurrency/payments_test.ts`
- [ ] T007 Saída da falha e *commit* só de testes
- [ ] T008 Migração `create_delete_account` (research R1 a R6)
- [ ] T009 Migração `create_storage_cleanup` (research R7 e R9)
- [ ] T010 `storage-cleanup`: handler e `index.ts` (research R8); segredos do Vault no `seed.sql`
- [ ] T011 Comandos verdes, documentos e PR

## Sessão 3 — App

Os PNGs da exclusão já estão em `docs/ui/referencias/fatia-6/` (`profileDelete*`).

- [ ] T012 Testes antes: S86, S87, S88, S89, E15, E17, L26
- [ ] T013 Tela Excluir conta (`docs/ui/telas.md`, seção 9)
- [ ] T014 `dart format`, `dart analyze` e `flutter test` verdes

## Sessão 4 — Validação

- [ ] T015 L26 nas APIs 29 e 36
- [ ] T016 Vault e `INTERNAL_FUNCTION_KEY` da produção, ensaio, `supabase db push`, deploy da `storage-cleanup`; advisors
- [ ] T017 M10 no celular
- [ ] T018 Fechar a fatia 6 (`docs/trabalho-com-agente.md`, seção 11)
