# Tasks: Notificações, etapa A (fatia 7)

**Input**: `specs/012-notificacoes-etapa-a/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 15, linha A.

## Sessão 2 — Servidor

- [x] T001 [P] B03, B04 e B06 com as linhas da etapa A; B37 sai (research R1)
- [x] T002 [P] [US1, US2, US4] FM01 a FM04, NT01 a NT19, NC01, EN01 a EN06 e TK01 a TK05 em `notification_functions.test.sql`
- [x] T003 [P] [US5] NR01 a NR08 em `notification_rls.test.sql`
- [x] T004 [P] [US3] CN01 a CN04 e Z01, Z05 e Z15 atualizados em `completion_functions.test.sql`
- [x] T005 [P] [US4] SP01 a SP06 em `_tests/send_push.test.ts`, com o dublê `_tests/fcm_stub.ts`
- [x] T006 Saída da falha e *commit* só de testes
- [x] T007 Migração `notifications_rls` (research R1 e R6)
- [x] T008 Migração `create_notification_functions` (research R2 a R5, R7 e R8)
- [x] T009 `send-push`: `fcm.ts`, `handler.ts` e `index.ts` (research R9); `config.toml`; `functions-serve-stub.sh` e o CI (research R10)
- [x] T010 Seed da etapa A (research R11)
- [x] T011 Comandos verdes, documentos e PR

**Sessão 2 concluída em 30/11/2026** no *branch* `fatia-7/servidor-a`: `supabase test db` (1.048 testes), `supabase db lint`, `deno fmt --check`, `deno lint`, `deno check` e `deno test --allow-net --allow-env --allow-read` (38 testes, 66 passos, com o SP06 contra o `functions serve` dos dublês) verdes. Testes antes no *commit* "Testes da etapa A da fatia 7 no servidor, antes do código", com a saída da falha. Depois dele, sem resultado esperado alterado:

- **Montagem:** o CN04b filtra o `charge_created`, porque, antes do código, a Ana tinha dois avisos e a subconsulta derrubava o arquivo; o EN06 guarda o id num `set_config`, porque a tabela temporária não é legível por `authenticated`; o TK05, o último cenário, saiu do *savepoint*, porque o *rollback* para ele apagava a contagem do pgTAP (como o EX12 na fatia 6); `delete_account.test.sql` grava a preferência pela coluna nova `category`.
- **Regra nova aplicada a testes antigos:** o auxiliar `g` dos V01 a V11 (`completion_split.test.sql`) deixa de esperar `receiver_changed` para o antigo recebedor que ganha valor na troca (RN110, RN115, decisão de 30/11/2026: o V05 falhava com a Carla); o W15 passa a esperar `notifications` na publicação, como o NR08, com a nota no `testes-referencia.md`.

- **Migrações:** `notifications_rls` (enum `notification_category`, `notification_preferences` por categoria, as sete políticas, os privilégios, a *trigger* `notifications_read_at` e `notifications` no Realtime) e `create_notification_functions` (`format_cents`, `format_time`, `format_short_date`, `notification_category`, `notification_name`, `notification_content`, `request_send_push`, `emit_notification` final, `register_device_token` e um aviso por pessoa em `complete_game_core` e `change_receiver`).
- **Edge Function** `send-push` (`fcm.ts`, `handler.ts`, `index.ts`), `verify_jwt = false` no `config.toml`, a checagem de tipos no CI. O dublê `_tests/fcm_stub.ts` entra no `scripts/functions-serve-stub.sh`, e o CI sobe o script antes do `deno test`, com `FCM_STUB_URL`.
- **Seed:** oito notificações da Ana e do Bruno das quatro primeiras categorias, parte lida, e `(charge_reminder, false)` para o Bruno. As que as funções do seed emitem já saem com o texto final.
- **Para a sessão 3:** os PNGs da etapa A em `docs/ui/referencias/fatia-7/` (ainda só o briefing) e o `flutterfire configure` (`docs/setup.md`, seção 7).
- **Para a sessão 4:** o responsável grava a `FCM_SERVICE_ACCOUNT` na produção (`! supabase secrets set ...`, `docs/setup.md`, seção 7); o agente roda o ensaio, o `db push` das 2 migrações e o deploy da `send-push`. O `project_url` e a `internal_function_key` já estão no Vault da produção desde a fatia 6: assim que a migração entrar, cada evento com aparelho registrado pede o push, e sem o deploy a chamada só falha no log do `pg_net`, sem desfazer o histórico (ADR 0020). Por isso, deploy e `db push` na mesma sessão.

## Sessão 3 — App

- [x] T012 PNGs da etapa A em `docs/ui/referencias/fatia-7/`; `flutterfire configure` (`docs/setup.md`, seção 7)
- [x] T013 Testes antes: U16, S90 a S94, S96, S97, L27, L28
- [x] T014 Sino, preferências, permissão, registro do token e abertura da rota (`docs/ui/telas.md`, seção 10)
- [x] T015 `dart format`, `dart analyze` e `flutter test` verdes

**Sessão 3 concluída em 30/11/2026** no *branch* `fatia-7/app-a`: `dart format`, `dart analyze` e `flutter test` (766 testes) verdes, e L27 e L28 verdes no emulador da API 36. Os PNGs entraram na `main` antes (*commit* "PNGs da fatia 7"); o Firebase, num *commit* próprio ("Configura o Firebase no app"); os testes, antes do código, no *commit* "Testes da etapa A da fatia 7 no app, antes do código", com a saída da falha. Depois dele, sem resultado esperado alterado:

- **Montagem dos testes:** o S92 procura o nome e a linha de apoio dentro de cada linha, porque "Grupos" e "Jogos" também estão na barra inferior; o S92 e o S93 dão um `pumpAndSettle` depois do `ensureVisible`, sem o qual o toque caía fora da tela; o L27 toca na linha mais nova, porque uma rodada anterior deixa outra notificação do jogo `L27`; o L28 volta pelo botão de voltar do app (`commonBack`), e não pelo `pageBack`, que procura o botão padrão.
- **Fundo da não lida:** `surfaceHigh`, como pedem o `telas.md` (10.2) e o design system, e não o tom do `notifications.png` (decisão do responsável de 30/11/2026). O quadrado de ícone neutro (Grupos) fica em `surface` sobre ela.
- **Achados:** o `upsert` documentado da preferência é recusado pelo PostgREST (research R12; `contratos-api.md`, seção 9); a notificação que chega antes da assinatura do Realtime ficar pronta não acendia o ponto (research R13; `arquitetura-app.md`, seção 6).
- **App:** a feature `notifications` (modelos, `notificationRoute`, repositório, providers, sino, Notificações, Preferências e o `PushListener`), a camada `core/push/` com o Firebase, as notificações locais e o canal nativo do `MainActivity` (research R13), o sino em `RootTabScaffold`, o pedido automático de permissão em `AppShell`, a linha Notificações e o Sair com o token em Meu perfil, o `deleteToken` em Excluir conta e no Sair dos termos, e os textos de 11.2 a 11.4 no ARB.
- **Documentos:** `telas.md` (10.2, 10.4 e 10.6), `contratos-api.md` (seção 9), `arquitetura-app.md` (seções 3 e 6), `setup.md` (seção 7), `rastreabilidade.md` e `CLAUDE.md`.
- **Para a sessão 4:** L27 e L28 também na API 29 (na 29, o pedido de permissão não existe); o canal `voleiin` e a abertura pelo push só aparecem no M11, com o build da produção e a `FCM_SERVICE_ACCOUNT` na produção.

## Sessão 4 — Validação

- [x] T016 L27 e L28 nas APIs 29 e 36
- [x] T017 `FCM_SERVICE_ACCOUNT` na produção, ensaio, `supabase db push`, deploy da `send-push`; advisors
- [x] T018 M11 no celular

**Sessão 4 concluída em 01/12/2026** (começou em 30/11/2026), no *branch* `fatia-7/validacao-a`:

- **T016 feito:** L27 e L28 verdes nas APIs 36 (3 rodadas seguidas) e 29 (3 rodadas, a primeira logo depois do `supabase db reset`), depois de duas correções. `dart analyze` e `flutter test` (768 testes) verdes.
  - **Build nesta máquina:** o `compileSdk = 37` fazia o AGP 9.1.0 procurar o `android-37`, mas o pacote da API 37 é o `platforms;android-37.0`, e o build parava em `Failed to find target with hash string 'android-37'`. O `build.gradle.kts` passa a pedir `release(37) { minorApiLevel = 0 }` (`setup.md`, seção 11).
  - **Preferências fora de ordem (research R14):** o L28 falhou uma vez em 5 rodadas. Cada toque grava em dois passos, e dois toques seguidos podiam chegar ao servidor fora de ordem, com a tela ligada e o servidor desligado. As gravações passam a sair uma de cada vez. O S92 ganhou o caso "dois toques seguidos, o servidor fica com o último", que falhou antes da correção.
  - **L27:** falhou uma vez, na primeira rodada da sessão (o ponto do sino não acendeu em 20 s), e passou nas 9 seguintes, inclusive logo depois de um `db reset`. A causa não apareceu; fica registrado como falha isolada.
- **T017 feito em 01/12/2026**, no *branch* `fatia-7/producao-a`: a `FCM_SERVICE_ACCOUNT` foi gravada pelo responsável em 30/11/2026 (`setup.md`, seção 7). Em 01/12/2026, o responsável rodou os dois dumps da seção 9.2 com `!`, porque o modo automático barrou o comando para o agente (a cópia tem dados pessoais). O agente fez o ensaio, o deploy da `send-push`, o `supabase db push` das 2 migrações (`20261130130000` e `20261130130100`), a conferência e os advisors (`setup.md`, seção 9.15).
- **T018 feito em 01/12/2026:** M11 no celular do responsável, com o build da produção, nos 4 passos (`setup.md`, seção 9.15). **A etapa A está concluída.**
