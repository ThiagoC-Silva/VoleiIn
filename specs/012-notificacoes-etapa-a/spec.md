# Feature Specification: Notificações, etapa A (fatia 7)

**Feature Branch**: `fatia-7/servidor-a` (sessão 2) e `fatia-7/app-a` (sessão 3). O *branch* numérico do Spec Kit não é usado (`docs/trabalho-com-agente.md`, seção 3.1)

**Created**: 2026-11-30

**Status**: Draft

**Input**: "Fatia 7, etapa A: textos finais, push, tokens, preferências por categoria e sino."

> **Como ler.** Este documento **cita** os requisitos, as regras e as seções de `docs/`, sem copiar o texto. Escopo: `docs/plano-implementacao.md`, Fatia 7, etapa A. Cenários: linha **A** da tabela "Cenários por etapa" de `docs/testes-referencia.md`, seção 15.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Cada notificação nasce com o texto final (Priority: P1)

Toda notificação gravada por `emit_notification` traz o título e o corpo do `docs/copy.md` (11.1), com dinheiro, data e hora nos formatos do app, em `America/Fortaleza`.

**Regras:** RF89 a RF97, RF104, RN01, RN04, RN110. **Contratos:** `notification_content`, `notification_category` e os formatos (`docs/contratos-api.md`, seções 7 e 11). **Independent Test**: FM01 a FM04, NT01 a NT19, NC01.

### User Story 2 - O histórico vem antes do push, e a preferência tira só o push (Priority: P1)

`emit_notification` grava a linha e, com a categoria ativa e ao menos um aparelho, pede o push pelo `pg_net`, que só sai depois do *commit*. Conta excluída não recebe nada.

**Regras:** RF88, RF98, RN104, RN110, ADR 0020. **Contrato:** `emit_notification`, versão final (`docs/contratos-api.md`, seção 11). **Independent Test**: EN01 a EN06.

### User Story 3 - Um acontecimento, um aviso por pessoa (Priority: P1)

Na conclusão, quem ganha valor recebe só o `charge_created`; na troca de recebedor, o antigo recebedor que passa a dever também.

**Regras:** RN110, RN115. **Contratos:** `complete_game`, `auto_complete_due_games` e `change_receiver` (`docs/contratos-api.md`, seção 5). **Independent Test**: CN01 a CN04, Z01, Z05 e Z15 (atualizados).

### User Story 4 - O aparelho recebe o push (Priority: P1)

O app registra o token do aparelho; o `send-push` envia pela API HTTP v1 do FCM e apaga o token que o FCM recusa.

**Regras:** RF07, RF88. **Contratos:** `register_device_token` (seção 11) e `send-push` (seção 8). **Independent Test**: TK01 a TK05, SP01 a SP06, M11.

### User Story 5 - Cada pessoa vê e muda só o que é dela (Priority: P1)

Notificações (só `read_at`), tokens e preferências por categoria, com o RLS da fatia 7 e as notificações no Realtime.

**RLS:** `docs/rls-matriz.md`, fatia 7. **Independent Test**: NR01 a NR08, B03, B04, B06.

### User Story 6 - Sino, preferências e abertura da rota (Priority: P1, sessão 3)

**Telas:** `docs/ui/telas.md`, seção 10. **Independent Test**: U16, S90 a S94, L27, L28.

## Requirements *(mandatory)*

| ID | Requisito | História | Cenários |
|----|-----------|----------|----------|
| FR-001 | Formatos `format_cents`, `format_time` e `format_short_date` no esquema `private` (research R2) | 1 | FM01 a FM04 |
| FR-002 | `notification_category` e `notification_content` (research R3 e R4) | 1 | NT01 a NT19, NC01 |
| FR-003 | `notification_preferences` por categoria, com o enum `notification_category` (research R1) | 2, 5 | EN02, NR05 |
| FR-004 | `emit_notification` final e `request_send_push` (research R5) | 2 | EN01 a EN05 |
| FR-005 | *Trigger* `notifications_read_at` (research R6) | 5 | EN06 |
| FR-006 | `complete_game_core` e `change_receiver` com um aviso por pessoa e o `origin` do `charge_created` (research R7) | 3 | CN01 a CN04, Z01, Z05, Z15 |
| FR-007 | `register_device_token` (research R8) | 4 | TK01 a TK05 |
| FR-008 | Políticas, privilégios e Realtime da fatia 7 (research R1) | 5 | NR01 a NR08, B03, B04, B06 |
| FR-009 | Edge Function `send-push`, com o FCM simulado nos testes (research R9 e R10) | 4 | SP01 a SP06 |
| FR-010 | Seed da etapa A (research R11) | 6 | L27, L28 |
| FR-011 | Telas, textos e rota de abertura (sessão 3) | 6 | U16, S90 a S94, L27, L28, M11 |

## Success Criteria *(mandatory)*

- **SC-001**: Todos os cenários automáticos de servidor da linha A passam, sem resultado esperado alterado.
- **SC-002**: Nenhuma notificação de teste sai com `title` igual ao tipo ou `body` vazio.
- **SC-003**: No local, uma marcação de pagamento chega ao dublê do FCM em até 10 s (SP06).

## Assumptions

- As fatias 3 a 6 estão na `main` e na produção (`docs/setup.md`, 9.14).
- O projeto Firebase e a chave da conta de serviço existem e estão no `supabase/functions/.env` (`docs/setup.md`, seção 7). Os testes não a usam: falam com o dublê do FCM.
- **Fora da etapa:** lembretes, cobrança diária e lista em texto (etapa B). Novos tipos de notificação (fora da fatia).
