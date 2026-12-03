# Tasks: Convites por link (fatia 8)

**Input**: `specs/014-convites/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 16.

## Sessão 2 — Servidor

- [x] T001 [P] [US1, US2, US3] CV01 a CV16 em `game_invite.test.sql` (research R6)
- [x] T002 [P] [US1, US3] B04 e B06 em `base_security.test.sql`, e as colunas listadas nos testes antigos que leem `games` com `*` (research R1)
- [x] T003 [P] [US3] C20 em `_tests/concurrency/games_test.ts` (research R7)
- [x] T004 [P] [US4] Q05 atualizado e Q08 a Q13 em `preview-invite/index_test.ts` (research R7)
- [x] T005 [P] [US1] RT01 em `_tests/realtime_invite.test.ts` (research R7)
- [x] T006 Saída da falha e *commit* só de testes
- [x] T007 Migração `games_invite_code_privilege` (research R1)
- [x] T008 Migração `create_game_invite_functions` (research R2 a R4)
- [x] T009 `kind: game` na `preview-invite` (research R5)
- [x] T010 Comandos verdes, documentos e PR

**Sessão 2 concluída em 02/12/2026** no *branch* `fatia-8/servidor`, criado a partir do `fatia-8/docs` (PR #53): `supabase test db` (1.143 testes, também depois do `supabase db reset`), `supabase db lint`, `deno fmt --check`, `deno lint`, `deno check` e `deno test --allow-net --allow-env --allow-read` (41 testes, 72 passos; o SP06 fica ignorado sem o dublê do FCM, como nas sessões anteriores) verdes. O C20 passou em três rodadas seguidas de 50 repetições. Testes antes no *commit* "Testes da fatia 8 no servidor, antes do código", com a saída da falha. As referências visuais da fatia 8 entraram num *commit* à parte.

- **Migrações:** `games_invite_code_privilege` (o `select` de `games` por coluna, sem `invite_code`) e `create_game_invite_functions` (`private.lock_game_for_entry`, `join_game` e `join_waitlist` com a ordem de acesso do contrato, `regenerate_game_invite` e `get_game_invite`; `private.require_game_access` sai).
- **`preview-invite`:** `kind: game`, com a lista ordenada por entrada, as fotos em URL assinada e sem o código. `kind` fora de `group` e `game` continua `INVALID_INPUT`.
- **W01:** o teste da fatia 4 deixou de ler `invite_code`, que a decisão de 02/12/2026 tirou de `authenticated` (CV04). A linha do W01 em `docs/testes-referencia.md` registra a mudança, no *commit* dos testes.
- **Depois do *commit* dos testes**, dois ajustes sem mudar resultado esperado: `get_game_invite` deixou de ser `stable`, porque o `supabase db lint` apontou as chamadas voláteis (research R4), e o RT01 passou a esperar a mensagem de sistema de que a assinatura ficou pronta no banco, no lugar de 1 s fixo. Na primeira rodada depois de um `db reset`, o Realtime levou uns 10 s e o RT01 estourou o tempo (research R7).
- **Sem** tabela nova e sem seed novo. O app não lê `invite_code` em `games` (`games_repository.dart` lista as colunas), então nada quebra no app com a migração.
- **Para a sessão 3:** os PNGs obrigatórios já estão em `docs/ui/referencias/fatia-8/` (`inviteGame`, `gameInvite`, `web-convite-jogo` e `web-convite-grupo`), com os opcionais.
- **Para a sessão 4:** o ensaio, o `db push` das 2 migrações e o deploy da `preview-invite`, que precisam ir juntos com o build novo do app; o Cloudflare Pages e o domínio pelo responsável (`docs/setup.md`, 10.1).

## Sessão 3 — App e página de convite

- [x] T011 Testes antes: U18 a U20, S98 a S104, WP01 a WP05; L30 a L32 escritos
- [x] T012 `app_links`, rotas `/g/:code` e `/j/:code`, prévia, sheet do convite do jogo, retomada depois do login (`docs/ui/telas.md`, seção 11; `docs/copy.md`, seção 12)
- [x] T013 `web/` com `invite.js`, `_redirects` e `.well-known/assetlinks.json`
- [x] T014 `dart format`, `dart analyze`, `flutter test` e `deno test` verdes

**Sessão 3 concluída em 03/12/2026** no *branch* `fatia-8/app`: `dart format`, `dart analyze`, `flutter test` (844 testes), `deno test --allow-read web/invite_test.js` (WP01 a WP05), `deno test --allow-net --allow-env --allow-read` em `supabase/functions` (42 testes, 72 passos, com o `functions serve` dos dublês) e `supabase test db` (1.143 testes, logo depois do `db reset`) verdes. Testes antes no *commit* "Testes da fatia 8 no app e na página, antes do código", com a saída da falha. Decisões em research R8.

- **App:** `app_links`; o *intent filter* com `autoVerify` para `/g/` e `/j/` e o *deep linking* do Flutter desligado; `InviteLinkListener` e `pendingInviteProvider`; o aviso `inviteLoginNotice` no login; `/j/:code` (`InviteGameScreen`); `/g/:code` (`GroupJoinScreen` com `initialCode`); o botão Convidar e a sheet Convite do jogo; o link no `groupInviteShareText`; o texto novo de `gameNeedsInvite`.
- **Página:** `web/index.html`, `invite.js`, `invite_test.js`, `_redirects` e `.well-known/assetlinks.json`, com a impressão digital da chave de debug desta máquina. A CI passa a testar `web/`.
- **L30 a L32:** escritos em `app/integration_test/invite_flow_test.dart`, para a sessão 4. O L32 troca o código do Quinta Aberto: rode o `supabase db reset` antes de repeti-lo e antes do Q13.
- **Visto nesta sessão, fora do escopo:** o `supabase test db` falha se o `pg_cron` local rodar o lembrete entre o `db reset` e os testes (`docs/setup.md`, seção 11). A CI roda os dois em seguida e não é afetada.
- **Para a sessão 4:** o responsável cria o Cloudflare Pages e o domínio (`docs/setup.md`, 10.1) depois do *merge*, e a impressão digital da chave de debug da outra máquina entra no `assetlinks.json` antes do M13.

## Sessão 4 — Validação

- [x] T015 L30 a L32 nas APIs 29 e 36
- [x] T016 Cloudflare Pages e domínio (pelo responsável, `docs/setup.md`, 10.1)
- [x] T017 Ensaio, `supabase db push`, deploy da `preview-invite` e advisors
- [x] T018 M13

**Sessão 4 em 03/12/2026**, no *branch* `fatia-8/validacao`:

- **T016:** o projeto Pages `voleiin-convite` foi criado pelo agente, pelo MCP da Cloudflare, e o CNAME, pelo responsável, no Registro.br. O primeiro deploy recusou o `_redirects` com destino `/index.html` (laço, erro 100324): o WP05 passou a esperar o destino `/`, por decisão do responsável (PR #56). `convite.voleiin.com.br` ativo, com o certificado (`docs/setup.md`, 10.1).
- **T015:** L30 a L32 verdes nas APIs 29 e 36, depois de duas correções no teste: a limpeza do L31 lia `join_requests` (a tabela é `group_join_requests`), e o `ProviderScope` do teste não desligava a repetição automática do Riverpod, como o `main.dart` faz, e o L32 nunca via o Convite inválido. Os outros testes de integração também montam o `ProviderScope` sem isso, e passam porque não esperam tela de erro.
- **T017:** ensaio, as 2 migrações na produção, o deploy da `preview-invite` e os advisors (`docs/setup.md`, 9.17). O ensaio achou a base dos testes pgTAP sem a limpeza do log dos lembretes, corrigida nos quinze arquivos, o que resolve também a falha do `pg_cron` local da sessão 3.
- **T018:** **M13 em 03/12/2026**, pelo agente, com o build da produção feito nesta data nesta máquina (`flutter build apk --release --dart-define-from-file=env/prod.json`, *commit* `df1c099`), assinado com a chave de debug do `assetlinks.json` e instalado por cima no celular do responsável (motorola edge 60 pro, Android 16, depuração sem fio), sem perder a sessão da segunda conta de teste. `pm get-app-links br.com.voleiin` mostrou `convite.voleiin.com.br: verified` no celular e no emulador da API 36. O admin criou o avulso "Teste M13" (`0488de9a-…`, 15:30 às 15:40, R$ 20,00, 4 vagas) com `create_game`, pela sessão simulada no SQL, como no M11 e no M12. O link, mandado no WhatsApp do celular para a conversa do próprio responsável (com a prévia "Convite do VoleiIn" que o WhatsApp tirou da página), abriu o app direto na prévia, sem seletor; **Entrar na lista** pôs a conta em 2º, e o detalhe abriu com o botão Convidar. Depois do `regenerate_game_invite` do admin, o link antigo, tocado no WhatsApp, abriu o Convite inválido. No emulador, `am start -a android.intent.action.VIEW -d <link>`, sem o pacote, abriu o app, no login com o aviso do convite (sem sessão); sem o app, o Chrome mostrou a página do jogo com o botão da Play e a frase de tocar de novo, sem o código, e a do grupo com o código; o Firefox do computador, o aviso de Android. O admin concluiu o jogo às 15:41: a conta ficou com R$ 5,00 Pendentes (R$ 20,00 por 4 vagas, o recebedor cobre as vazias), e o push "Jogo concluído. Sua parte: R$ 5,00." chegou ao celular. O jogo e o valor ficam na produção, como os dos Mxx anteriores. **A fatia 8 está concluída.** A impressão digital da chave de debug da outra máquina ainda falta no `assetlinks.json`: um build feito nela abre o link pelo seletor do Android, sem a verificação, até ela entrar.
