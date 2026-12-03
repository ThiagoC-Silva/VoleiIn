# Implementation Plan: Convites por link (fatia 8)

**Branch**: `fatia-8/servidor` e `fatia-8/app` | **Date**: 2026-12-02 | **Spec**: [spec.md](./spec.md)

## Summary

Duas migrações: `games_invite_code_privilege` (o `select` de `games` para `authenticated` passa a ser por coluna, sem `invite_code`, research R1) e `create_game_invite_functions` (a ordem de acesso de `join_game` e `join_waitlist`, `regenerate_game_invite` e `get_game_invite`, research R2 a R4). A `preview-invite` passa a aceitar `kind: game` (R5). Sem tabela nova e sem seed novo. No app e na página (sessão 3): o link, a prévia, a sheet do convite do jogo, a retomada depois do login e `web/` (`docs/ui/telas.md`, seção 11).

## Technical Context

Igual ao das fatias anteriores. Testes:
- pgTAP: CV01 a CV16 em `game_invite.test.sql`; B04 e B06 em `base_security.test.sql`; os testes antigos que leem `games` com `*` como `authenticated` passam a listar as colunas.
- Deno: C20 em `_tests/concurrency/games_test.ts`; Q05, Q08 a Q13 em `preview-invite/index_test.ts`; RT01 em `_tests/realtime_invite.test.ts`.

## Constitution Check

| Princípio | Situação |
|-----------|----------|
| I. Documentos como fonte | Passa: R1 a R7 só interpretam os documentos, sem mudar resultado esperado |
| II. Uma fatia por vez | Passa: só o convite de jogo e o link da fatia 8 |
| III. Testes antes | Passa: *commit* só de testes, com a saída da falha |
| IV. O servidor decide | Passa: acesso, código e prévia no servidor; o app só monta o link com a base fixa |
| V. Produção | Passa: com o ensaio, na sessão 4 |

## Complexity Tracking

Sem violações.
