# Implementation Plan: Notificações, etapa A (fatia 7)

**Branch**: `fatia-7/servidor-a` e `fatia-7/app-a` | **Date**: 2026-11-30 | **Spec**: [spec.md](./spec.md)

## Summary

Duas migrações: `notifications_rls` (enum `notification_category`, preferência por categoria, políticas, privilégios, a *trigger* de `read_at` e o Realtime, research R1 e R6) e `create_notification_functions` (formatos, categoria, textos, `request_send_push`, `emit_notification` final, `register_device_token` e um aviso por pessoa em `complete_game_core` e `change_receiver`, research R2 a R5, R7 e R8). A Edge Function `send-push` (R9), o dublê do FCM (R10) e o seed (R11). No app (sessão 3): sino, preferências, permissão, token e abertura da rota (`docs/ui/telas.md`, seção 10).

## Technical Context

Igual ao das etapas anteriores, com o `pg_net` da fatia 6. Testes:
- pgTAP: FM01 a FM04, NT01 a NT19, NC01, EN01 a EN06 e TK01 a TK05 em `notification_functions.test.sql`; NR01 a NR08 em `notification_rls.test.sql`; CN01 a CN04 e Z01, Z05 e Z15 em `completion_functions.test.sql`; B03, B04 e B06 em `base_security.test.sql`.
- Deno: SP01 a SP06 em `_tests/send_push.test.ts`.

## Constitution Check

| Princípio | Situação |
|-----------|----------|
| I. Documentos como fonte | Passa: R1 a R11 só interpretam os documentos, sem mudar resultado esperado |
| II. Uma fatia por vez | Passa: lembretes e cobrança diária ficam na etapa B |
| III. Testes antes | Passa: *commit* só de testes, com a saída da falha |
| IV. O servidor decide | Passa: textos, preferência e destinatários no SQL; o app só lê |
| V. Produção | Passa: com o ensaio, na sessão 4 |

## Complexity Tracking

Sem violações.
