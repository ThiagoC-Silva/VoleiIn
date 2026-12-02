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

- [x] T007 Testes antes: U17, S95, L29 (com o botão também no S96 e no S97)
- [x] T008 `buildShareListText` e o botão `gameShareList` no detalhe do jogo (`docs/ui/telas.md`, seção 10; `docs/copy.md`, 11.5)
- [x] T009 `dart format`, `dart analyze` e `flutter test` verdes

**Sessão 3 concluída em 01/12/2026** no *branch* `fatia-7/app-b`: `dart format`, `dart analyze` (só os avisos antigos de depreciação do `material.dart` no Flutter 3.50) e `flutter test` (779 testes) verdes. Testes antes no *commit* "Testes da etapa B da fatia 7 no app, antes do código", que falhava porque `buildShareListText` e a chave `gameShareList` ainda não existiam. Depois dele, duas asserções do próprio teste mudaram, sem mudar resultado esperado: o Edu aparece como "Edu (você)" na espera, e o rótulo do botão chega ao TalkBack pelo *tooltip*, como o do Maps (research R7).

- **App:** `share_list_text.dart`, as chaves `gameShareList` e `shareList*` no ARB e o botão no topo do detalhe (research R7).
- **L29:** dois na lista e um na espera, porque o Vôlei de Quinta tem três membros no seed (decisão de 01/12/2026, research R8). Escrito em `app/integration_test/share_list_flow_test.dart`, ainda sem rodar no emulador.
- **Para a sessão 4:** o L29 nas APIs 29 e 36, o ensaio e o `db push` da `create_scheduled_notifications` e o M12, que confere também o texto colado no WhatsApp.

## Sessão 4 — Validação

- [x] T010 L29 nas APIs 29 e 36
- [x] T011 Ensaio, `supabase db push` e advisors
- [x] T012 M12 na produção

**T010 e T011 feitos em 01/12/2026** no *branch* `fatia-7/validacao-b`, pelo agente, sem o responsável por perto (pedido de 01/12/2026: rodar sozinho o que fosse possível).

- **L29** verde na API 36 e na API 29 (`scripts/integration-test.sh integration_test/share_list_flow_test.dart`), cada um com o banco local recriado pelo seed.
- **Ensaio, `db push` e advisors:** `docs/setup.md`, seção 9.16. Desta vez, o modo automático deixou o agente rodar os dois `supabase db dump --linked`.
- **T012 (M12) fica para depois:** pede o celular pareado (lembrete de início de um jogo de teste, cobrança das 20h e a lista colada no WhatsApp), e o responsável estava dormindo. Para rodar: criar na produção um jogo de teste que comece mais de 2 horas depois, com a conta de teste do celular na lista e com o login feito (o token saiu de `device_tokens` no Sair do M11), e um valor Pendente dessa conta antes das 20h. A fatia 7 só fecha depois do M12.

**T012 (M12) em 02/12/2026**, no *branch* `fatia-7/m12`, pelo agente, no celular do responsável (motorola edge 60 pro, por depuração sem fio), com o build da produção feito nesta data na máquina do Flutter 3.47.7 (`flutter build apk --release --dart-define-from-file=env/prod.json`, instalado por cima às 09:20). A segunda conta de teste (Thiago Carvalho da Silva, membro do "Vôlei Fox") fez o login, e o token voltou a `device_tokens` às 09:20:51. Os jogos foram criados pelo admin com `create_game`, e a conta entrou com `join_game`, com as sessões simuladas no SQL, como no M11. Horas em Fortaleza.

| Jogo | Prazo | Início | Fim | Valor | Vagas |
|------|-------|--------|-----|-------|-------|
| Teste M12 lembrete (`b6364588-…`) | 12:00 | 12:30 | 13:30 | R$ 40,00 | 2 |
| Teste M12 cobrança (`0b65d20d-…`) | 09:00 | 09:45 | 10:00 | R$ 30,00 | 2 |

- **Lista no WhatsApp:** o compartilhar do "Teste M12 lembrete", colado na conversa do próprio responsável, mostrou o título em negrito, "Vôlei Fox · qua, 02/12 · 12:30 às 13:30", "2 de 2 vagas" e a lista numerada, sem espera (ninguém nela). A conta de teste saiu antes do criador, porque os dois ficaram com o mesmo `joined_at`: o jogo e a entrada foram feitos numa transação só, e o `now()` é o da transação. A RN52 não define desempate, e no uso real cada entrada é uma chamada à parte. Nada mudou.
- **Lembrete do prazo:** gravado às 10:00:00 (prazo menos 2 horas), push às 10:00:03, com "Teste M12 lembrete · qua, 02/12" e "O prazo para cancelar sem multa termina às 12:00." no canal `voleiin`.
- **Lembrete de início:** gravado às 10:30:00, exatamente 2 horas antes, push às 10:30:04, com "O jogo começa às 12:30.". O admin recebeu os dois no sino, sem push (nenhum aparelho dele).
- O lembrete de início do "Teste M12 cobrança" rodou às 09:20:00, logo depois da criação (o início já estava a menos de 2 horas), 51 s antes do login: ficou só no sino, com `push_sent_at` nulo. O "Conclua para gerar o rateio" chegou ao admin às 10:00, no sino.
- **Conclusões à mão pelo admin:** o "Teste M12 cobrança" às 10:01 (parte de R$ 15,00) e o "Teste M12 lembrete" às 13:31 (parte de R$ 20,00), cada uma com um aviso só no celular, "Jogo concluído. Sua parte: R$ 15,00." e "… R$ 20,00.". A conta ficou com 2 valores Pendentes, devidos ao responsável.
- **Cobrança das 20h:** conferida em 02/12/2026, numa nova sessão na outra máquina, com o celular de volta pela depuração sem fio (o `adb mdns services` não achou o serviço de conexão, e a porta veio de uma varredura das portas altas do celular). A `send-charge-reminders-evening` rodou às 20:00:00 (`succeeded`, `1 row`) e gravou a linha `charge_reminder` em `notifications` e em `scheduled_notifications_log` (`scheduled_for` 23:00 UTC), com "Valores a pagar" e "Você tem R$ 35,00 a pagar em 2 jogos." (`copy.md`, 11.1). `push_sent_at` às 20:00:05, e a `send-push` respondeu 200 com `{"sent":1,"failed":0,"tokens_removed":0}` em `net._http_response`. No celular, o `dumpsys notification --noredact`, filtrado nas linhas `android.title` e `android.text` do VoleiIn, mostrou o mesmo título e o mesmo texto. Sem captura de tela, e nada foi gravado na produção nesta conferência. A cobrança das 09:00 do mesmo dia rodou antes das conclusões, sem valor Pendente, e não gravou nada.
- **M12 conferido.** A fatia 7 está concluída. Fica em aberto o ícone do app e da notificação, ainda o padrão do Flutter, que nenhum documento define.
