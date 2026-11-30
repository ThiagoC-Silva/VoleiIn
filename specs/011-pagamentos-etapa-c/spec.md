# Feature Specification: Pagamentos, etapa C (fatia 6)

**Feature Branch**: `fatia-6/servidor-c` (sessão 2) e `fatia-6/app-c` (sessão 3). O *branch* numérico do Spec Kit não é usado (`docs/trabalho-com-agente.md`, seção 3.1)

**Created**: 2026-11-30

**Status**: Draft

**Input**: "Fatia 6, etapa C: limpeza do Storage e exclusão de conta."

> **Como ler.** Este documento **cita** os requisitos, as regras e as seções de `docs/`, sem copiar o texto. Escopo: `docs/plano-implementacao.md`, Fatia 6, etapa C. Cenários: linha **C** da tabela "Cenários por etapa" de `docs/testes-referencia.md`, seção 14.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Excluir a própria conta (Priority: P1)

O Fábio, sem pendências, exclui a conta pelo Perfil. Ele sai das listas dos jogos não iniciados, das esperas e dos grupos, os dados pessoais são anonimizados e o histórico de jogos, valores e comprovantes fica com o perfil "Usuário removido". Com pendências, a exclusão é recusada com os motivos, na ordem do contrato.

**Regras:** RF13, RN65, RN103, RN104, `docs/stacks.md` (13.2). **Contrato:** `delete_account` (`docs/contratos-api.md`, seção 6). **Independent Test**: EX01 a EX12, C17.

### User Story 2 - A conta excluída não escreve mais nada (Priority: P1)

Com o *token* que sobra depois da exclusão (até 1 h), nenhuma função aceita a chamada e nenhuma escrita direta passa.

**Regras:** RN104. **RLS:** `docs/rls-matriz.md`, fatia 6, linhas da etapa C. **Independent Test**: RS10, B03, B06.

### User Story 3 - Arquivos que não servem mais saem do Storage (Priority: P1)

Uma vez por dia, a `storage-cleanup` apaga o arquivo dos comprovantes decididos há mais de 30 dias (o registro fica), os arquivos de comprovante sem registro e as fotos que ninguém usa.

**Regras:** RF87, RN91, RN92, `docs/modelo-dados.md` (seção 7). **Contratos:** `storage-cleanup` (`docs/contratos-api.md`, seção 8), `list_storage_cleanup` e `mark_receipts_file_deleted` (seção 7). **Independent Test**: SC01 a SC07, RS09.

### User Story 4 - Tela Excluir conta (Priority: P1, sessão 3)

Excluir conta no Perfil, com a confirmação destrutiva e o estado bloqueado. **Telas:** `docs/ui/telas.md`, seção 9. **Independent Test**: S86, S87, S88, S89, E15, E17, L26, M10.

## Requirements *(mandatory)*

| ID | Requisito | História | Cenários |
|----|-----------|----------|----------|
| FR-001 | `delete_account` com o contrato da seção 6: bloqueios, validação na ordem dos motivos e os efeitos (research R1 a R4) | 1 | EX01 a EX10, EX12, C17 |
| FR-002 | `change_receiver` não cria valor para o antigo recebedor com a conta excluída (RN31.5, RN104; research R5) | 1 | EX11 |
| FR-003 | `private.require_uid` recusa a conta excluída, e as políticas da etapa C exigem conta ativa (research R6) | 2 | RS10, B03 |
| FR-004 | `list_storage_cleanup` e `mark_receipts_file_deleted`, só para `service_role` (research R7) | 3 | SC01 a SC04, RS09, B06c |
| FR-005 | Edge Function `storage-cleanup`, com a chave interna (research R8) | 3 | SC01 a SC06 |
| FR-006 | Agendamento diário no `pg_cron`, pelo `pg_net`, com a chave e o endereço lidos do Vault (research R9) | 3 | SC07 |
| FR-007 | Telas, textos e erros da etapa (sessão 3) | 4 | S86 a S89, E15, E17, L26, M10 |

## Success Criteria *(mandatory)*

- **SC-001**: Todos os cenários automáticos de servidor da linha C passam, sem resultado esperado alterado.
- **SC-002**: Em 50 repetições do C17, nenhuma conta excluída fica como recebedora.
- **SC-003**: Uma segunda execução seguida da `storage-cleanup` não apaga nada e não falha (SC05).

## Assumptions

- As etapas A e B estão na `main` e na produção (`docs/setup.md`, 9.12 e 9.13).
- O seed não muda: cada fluxo cria a conta que exclui (`docs/setup.md`, seção 8).
- **Fora da etapa:** push dos eventos (fatia 7). A remoção do *token* de push no logout é da fatia 7; aqui, só a exclusão apaga os *tokens*.
