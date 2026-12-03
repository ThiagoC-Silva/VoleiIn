# Feature Specification: Convites por link (fatia 8)

**Feature Branch**: `fatia-8/servidor` (sessão 2) e `fatia-8/app` (sessão 3). O *branch* numérico do Spec Kit não é usado (`docs/trabalho-com-agente.md`, seção 3.1)

**Created**: 2026-12-02

**Status**: Draft

**Input**: "Fatia 8: um link enviado no WhatsApp abre o app no grupo ou no jogo certo."

> **Como ler.** Este documento **cita** os requisitos, as regras e as seções de `docs/`, sem copiar o texto. Escopo: `docs/plano-implementacao.md`, Fatia 8 (uma etapa só). Cenários: tabela "Escopo" de `docs/testes-referencia.md`, seção 16.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Só a lista e os admins recebem o código do jogo (Priority: P1)

Quem está na lista de um jogo e os admins dele leem o código por `get_game_invite`. O membro do grupo fora da lista, quem está só na espera, quem saiu e quem foi removido não leem, nem pela função nem direto em `games`, nem pelo Realtime.

**Regras:** RF43, RN55. **Contratos:** `get_game_invite` (`docs/contratos-api.md`, seção 4); `docs/rls-matriz.md`, fatia 8. **Independent Test**: CV01 a CV04, CV13, CV16, RT01, B04.

### User Story 2 - Entrar no jogo pelo código (Priority: P1)

Quem tem o código entra na lista ou na espera de um jogo, mesmo sem ser do grupo ou sem ver o jogo antes. Para o membro do grupo, o código é ignorado, e quem está na espera passa à lista sem código. O código errado é `INVITE_INVALID`.

**Regras:** RF47, RF48, RF49, RN14, RN50, RN51. **Contratos:** `join_game` e `join_waitlist` (ordem de acesso, decisão de 02/12/2026). **Independent Test**: CV05 a CV08, CV11 a CV15.

### User Story 3 - Gerar novo link (Priority: P1)

O admin do jogo troca o código. O anterior deixa de valer na entrada e na prévia, e quem já entrou continua.

**Regras:** RF43, RN55. **Contrato:** `regenerate_game_invite`. **Independent Test**: CV09, CV10, CV12, CV13, C20.

### User Story 4 - Prévia do convite de jogo (Priority: P1)

Quem está logado e tem o código vê o jogo antes de entrar: dados, vagas, status, a lista com nome e foto e se já está na lista ou na espera, sem o código, telefone, chave Pix nem espera.

**Regras:** RF48, RN107 (exceção da prévia). **Contrato:** `preview-invite` (`docs/contratos-api.md`, seção 8). **Independent Test**: Q05 (atualizado), Q08 a Q13.

### User Story 5 - Link, página e retomada (Priority: P1, sessão 3)

O link abre o app na prévia, a página de convite cobre quem não tem o app, e o convite guardado em memória volta depois do login.

**Telas:** `docs/ui/telas.md`, seção 11; `docs/copy.md`, seção 12. **Independent Test**: U18 a U20, S98 a S104, WP01 a WP05, L30 a L32, M13.

## Requirements *(mandatory)*

| ID | Requisito | História | Cenários |
|----|-----------|----------|----------|
| FR-001 | `games.invite_code` fora do `select` de `authenticated` (research R1) | 1 | CV04, CV13, RT01, B04 |
| FR-002 | `get_game_invite(uuid)` (research R4) | 1 | CV01 a CV03, CV13, CV16, B06 |
| FR-003 | Ordem de acesso de `join_game` e `join_waitlist` (research R2) | 2 | CV05 a CV08, CV11 a CV15 |
| FR-004 | `regenerate_game_invite(uuid)` (research R3) | 3 | CV09, CV10, CV16, C20, B06 |
| FR-005 | `kind: game` na `preview-invite` (research R5) | 4 | Q05, Q08 a Q13 |
| FR-006 | App, página de convite e `assetlinks.json` (sessão 3) | 5 | U18 a U20, S98 a S104, WP01 a WP05, L30 a L32 |

## Success Criteria *(mandatory)*

- **SC-001**: Todos os cenários de servidor da seção 16 (CV01 a CV16, C20, Q05, Q08 a Q13, RT01) passam, sem resultado esperado alterado.
- **SC-002**: Em 50 repetições do C20, só aparecem a entrada aceita ou `INVITE_INVALID`, e o código final é sempre o novo.

## Assumptions

- A fatia 7 está na `main` e na produção (`docs/setup.md`, 9.16). A fatia 8 depende da fatia 4.
- `games.invite_code` existe desde a fatia 1, `not null`, único e com 12 caracteres base62, e `create_game` já o gera.
- **Seed:** nada novo. Os códigos `JogoAvulso01`, `JogoCheio001`, `JogoCancel01`, `JogoConclu01` e `JogoAberto01` já estão no seed (`docs/setup.md`, seção 8).
- **Fora da fatia:** *deferred deep link*, entrada por código de jogo digitado no app e convite guardado no aparelho (`docs/plano-implementacao.md`, fatia 8).
