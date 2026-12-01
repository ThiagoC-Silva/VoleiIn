# Implementation Plan: Notificações, etapa B (fatia 7)

**Branch**: `fatia-7/servidor-b` e `fatia-7/app-b` | **Date**: 2026-12-01 | **Spec**: [spec.md](./spec.md)

## Summary

Uma migração, `create_scheduled_notifications`: `send_game_reminders()` e `send_charge_reminders()` em `public`, sem `execute` para o app, e as três tarefas do `pg_cron` (research R1 a R4). Sem tabela nova, sem Edge Function nova e sem seed novo. No app (sessão 3): o botão de compartilhar a lista no detalhe do jogo (`docs/ui/telas.md`, seção 10; `docs/copy.md`, 11.5).

## Technical Context

Igual ao da etapa A. Testes:
- pgTAP: LM01 a LM10 e CB01 a CB03 em `scheduled_notifications.test.sql`; B06d em `base_security.test.sql`.
- Deno: C19 em `_tests/concurrency/reminders_test.ts`.

## Constitution Check

| Princípio | Situação |
|-----------|----------|
| I. Documentos como fonte | Passa: R1 a R6 só interpretam os documentos, sem mudar resultado esperado |
| II. Uma fatia por vez | Passa: só os lembretes, a cobrança e a lista da etapa B |
| III. Testes antes | Passa: *commit* só de testes, com a saída da falha |
| IV. O servidor decide | Passa: janelas, destinatários e totais no SQL; o app só monta o texto da lista com o que já lê |
| V. Produção | Passa: com o ensaio, na sessão 4 |

## Complexity Tracking

Sem violações.
