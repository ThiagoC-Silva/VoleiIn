# Tasks: Convites por link (fatia 8)

**Input**: `specs/014-convites/`. **Tests**: antes do código, com os resultados de `docs/testes-referencia.md`, seção 16.

## Sessão 2 — Servidor

- [ ] T001 [P] [US1, US2, US3] CV01 a CV16 em `game_invite.test.sql` (research R6)
- [ ] T002 [P] [US1, US3] B04 e B06 em `base_security.test.sql`, e as colunas listadas nos testes antigos que leem `games` com `*` (research R1)
- [ ] T003 [P] [US3] C20 em `_tests/concurrency/games_test.ts` (research R7)
- [ ] T004 [P] [US4] Q05 atualizado e Q08 a Q13 em `preview-invite/index_test.ts` (research R7)
- [ ] T005 [P] [US1] RT01 em `_tests/realtime_invite.test.ts` (research R7)
- [ ] T006 Saída da falha e *commit* só de testes
- [ ] T007 Migração `games_invite_code_privilege` (research R1)
- [ ] T008 Migração `create_game_invite_functions` (research R2 a R4)
- [ ] T009 `kind: game` na `preview-invite` (research R5)
- [ ] T010 Comandos verdes, documentos e PR

## Sessão 3 — App e página de convite

- [ ] T011 Testes antes: U18 a U20, S98 a S104, WP01 a WP05; L30 a L32 escritos
- [ ] T012 `app_links`, rotas `/g/:code` e `/j/:code`, prévia, sheet do convite do jogo, retomada depois do login (`docs/ui/telas.md`, seção 11; `docs/copy.md`, seção 12)
- [ ] T013 `web/` com `invite.js`, `_redirects` e `.well-known/assetlinks.json`
- [ ] T014 `dart format`, `dart analyze`, `flutter test` e `deno test` verdes

## Sessão 4 — Validação

- [ ] T015 L30 a L32 nas APIs 29 e 36
- [ ] T016 Cloudflare Pages e domínio (pelo responsável, `docs/setup.md`, 10.1)
- [ ] T017 Ensaio, `supabase db push`, deploy da `preview-invite` e advisors
- [ ] T018 M13
