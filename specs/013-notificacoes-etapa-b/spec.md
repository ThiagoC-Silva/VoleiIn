# Feature Specification: Notificações, etapa B (fatia 7)

**Feature Branch**: `fatia-7/servidor-b` (sessão 2) e `fatia-7/app-b` (sessão 3). O *branch* numérico do Spec Kit não é usado (`docs/trabalho-com-agente.md`, seção 3.1)

**Created**: 2026-12-01

**Status**: Draft

**Input**: "Fatia 7, etapa B: lembretes de prazo, de início e de fim, cobrança das 9h e 20h e lista em texto."

> **Como ler.** Este documento **cita** os requisitos, as regras e as seções de `docs/`, sem copiar o texto. Escopo: `docs/plano-implementacao.md`, Fatia 7, etapa B. Cenários: linha **B** da tabela "Cenários por etapa" de `docs/testes-referencia.md`, seção 15.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lembretes de prazo e de início, sem repetir (Priority: P1)

A cada 5 minutos, quem está na lista de um jogo Aberto ou Confirmado recebe o lembrete do prazo de cancelamento e o do início, a partir de 2 horas antes de cada um. A lista de espera não recebe. Um lembrete não sai duas vezes, e um horário alterado gera um novo.

**Regras:** RF92, RF93, RN111, RN112. **Contrato:** `send_game_reminders` (`docs/contratos-api.md`, seção 11). **Independent Test**: LM01 a LM07, LM09.

### User Story 2 - Aviso de fim aos admins (Priority: P1)

Entre o fim do jogo e a conclusão automática (RN45), os admins do jogo recebem o aviso para concluir, uma vez.

**Regras:** RF94, RN45, RN111. **Contrato:** `send_game_reminders`. **Independent Test**: LM08.

### User Story 3 - Cobrança das 9h e das 20h (Priority: P1)

Às 9h e às 20h de `America/Fortaleza`, quem tem valor Pendente como pagador recebe uma notificação com o total e o número de jogos. Em análise, Pago e Isento não entram. A preferência **Cobrança diária** tira só o push.

**Regras:** RF96, RN01, RN110, RN113. **Contrato:** `send_charge_reminders` (`docs/contratos-api.md`, seção 11). **Independent Test**: CB01 a CB03.

### User Story 4 - Tarefas agendadas e concorrência (Priority: P1)

As duas funções rodam pelo `pg_cron`, em `public`, sem `execute` para o app. Duas rodadas simultâneas não mandam dois avisos.

**Regras:** RN111. **Contratos:** agendamento (`docs/contratos-api.md`, seção 11); `docs/rls-matriz.md`, fatia 7. **Independent Test**: LM10, C19, B06.

### User Story 5 - Lista em texto (Priority: P1, sessão 3)

Quem está na lista de um jogo Aberto ou Confirmado compartilha a lista no formato do RF100.

**Telas:** `docs/ui/telas.md`, seção 10; `docs/copy.md`, 11.5. **Independent Test**: U17, S95, L29, M12.

## Requirements *(mandatory)*

| ID | Requisito | História | Cenários |
|----|-----------|----------|----------|
| FR-001 | `send_game_reminders()` com o log e as três janelas (research R2) | 1, 2 | LM01 a LM09 |
| FR-002 | `send_charge_reminders()` com a hora cheia de Fortaleza (research R3) | 3 | CB01 a CB03 |
| FR-003 | Privilégios das duas funções e as três tarefas do `pg_cron` (research R1 e R4) | 4 | LM10, B06 |
| FR-004 | Concorrência das rodadas pelo índice único do log (research R2 e R6) | 4 | C19 |
| FR-005 | Botão e texto da lista compartilhada (sessão 3) | 5 | U17, S95, L29, M12 |

## Success Criteria *(mandatory)*

- **SC-001**: Todos os cenários automáticos de servidor da linha B passam, sem resultado esperado alterado.
- **SC-002**: Em 50 repetições do C19, cada participante tem um lembrete só.

## Assumptions

- A etapa A está na `main` e na produção (`docs/setup.md`, 9.15): `emit_notification` final, os textos dos lembretes e da cobrança (NT09 a NT11, NT16) e a preferência por categoria já existem.
- A tabela `scheduled_notifications_log`, com o índice único `nulls not distinct`, existe desde a fatia 1, sem privilégio e sem política.
- **Seed:** nada novo (`docs/setup.md`, seção 8).
- **Fora da etapa:** novos tipos de notificação (fora da fatia).
