# Tasks: Notificações, etapa B (fatia 7)

**Input**: `specs/013-notificacoes-etapa-b/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 15, linha B.

## Sessão 2 — Servidor

- [x] T001 [P] [US1, US2, US3, US4] LM01 a LM10 e CB01 a CB03 em `scheduled_notifications.test.sql` (research R5)
- [x] T002 [P] [US4] B06d em `base_security.test.sql` (research R1)
- [x] T003 [P] [US4] C19 em `_tests/concurrency/reminders_test.ts` (research R6)
- [x] T004 Saída da falha e *commit* só de testes
- [x] T005 Migração `create_scheduled_notifications` (research R1 a R4)
- [x] T006 Comandos verdes, documentos e PR

**Sessão 2 concluída em 01/12/2026** no *branch* `fatia-7/servidor-b`: `supabase test db` (1.087 testes, também depois do `supabase db reset`), `supabase db lint`, `deno fmt --check`, `deno lint`, `deno check` e `deno test --allow-net --allow-env --allow-read` (39 testes, 66 passos, com o SP06 contra o `functions serve` dos dublês) verdes. O C19 passou em três rodadas seguidas de 50 repetições. Testes antes no *commit* "Testes da etapa B da fatia 7 no servidor, antes do código", com a saída da falha. Depois dele, nenhum teste mudou.

- **Migração** `create_scheduled_notifications`: `send_game_reminders()` e `send_charge_reminders()` em `public`, sem `execute` para o app, e as tarefas `send-game-reminders` (`*/5 * * * *`), `send-charge-reminders-morning` (`0 12 * * *`) e `send-charge-reminders-evening` (`0 23 * * *`) no `pg_cron`.
- **Sem** tabela nova, Edge Function nova ou seed novo. O `pg_cron` local passa a gerar lembretes para os jogos do seed (`docs/setup.md`, seção 8).
- **Para a sessão 3:** o PNG do botão de compartilhar já está em `docs/ui/referencias/fatia-7/game-compartilhar.png` (briefing, seção 5).
- **Para a sessão 4:** o ensaio e o `db push` da migração. Assim que ela entrar na produção, as três tarefas passam a rodar: o primeiro lembrete ou a primeira cobrança da produção já é o M12.

## Sessão 3 — App

- [ ] T007 Testes antes: U17, S95, L29
- [ ] T008 `buildShareListText` e o botão `gameShareList` no detalhe do jogo (`docs/ui/telas.md`, seção 10; `docs/copy.md`, 11.5)
- [ ] T009 `dart format`, `dart analyze` e `flutter test` verdes

## Sessão 4 — Validação

- [ ] T010 L29 nas APIs 29 e 36
- [ ] T011 Ensaio, `supabase db push` e advisors
- [ ] T012 M12 na produção
