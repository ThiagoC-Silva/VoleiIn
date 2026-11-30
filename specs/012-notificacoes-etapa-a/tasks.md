# Tasks: Notificações, etapa A (fatia 7)

**Input**: `specs/012-notificacoes-etapa-a/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 15, linha A.

## Sessão 2 — Servidor

- [x] T001 [P] B03, B04 e B06 com as linhas da etapa A; B37 sai (research R1)
- [x] T002 [P] [US1, US2, US4] FM01 a FM04, NT01 a NT19, NC01, EN01 a EN06 e TK01 a TK05 em `notification_functions.test.sql`
- [x] T003 [P] [US5] NR01 a NR08 em `notification_rls.test.sql`
- [x] T004 [P] [US3] CN01 a CN04 e Z01, Z05 e Z15 atualizados em `completion_functions.test.sql`
- [x] T005 [P] [US4] SP01 a SP06 em `_tests/send_push.test.ts`, com o dublê `_tests/fcm_stub.ts`
- [x] T006 Saída da falha e *commit* só de testes
- [ ] T007 Migração `notifications_rls` (research R1 e R6)
- [ ] T008 Migração `create_notification_functions` (research R2 a R5, R7 e R8)
- [ ] T009 `send-push`: `fcm.ts`, `handler.ts` e `index.ts` (research R9); `config.toml`; `functions-serve-stub.sh` e o CI (research R10)
- [ ] T010 Seed da etapa A (research R11)
- [ ] T011 Comandos verdes, documentos e PR

## Sessão 3 — App

- [ ] T012 PNGs da etapa A em `docs/ui/referencias/fatia-7/`; `flutterfire configure` (`docs/setup.md`, seção 7)
- [ ] T013 Testes antes: U16, S90 a S94, L27, L28
- [ ] T014 Sino, preferências, permissão, registro do token e abertura da rota (`docs/ui/telas.md`, seção 10)
- [ ] T015 `dart format`, `dart analyze` e `flutter test` verdes

## Sessão 4 — Validação

- [ ] T016 L27 e L28 nas APIs 29 e 36
- [ ] T017 `FCM_SERVICE_ACCOUNT` na produção, ensaio, `supabase db push`, deploy da `send-push`; advisors
- [ ] T018 M11 no celular
