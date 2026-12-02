# Contratos das Funções do Servidor

> Decisões de 06/11/2026. Base: `requisitos.md`, `regras-negocio.md`, `modelo-dados.md`, `stacks.md`, `requisitos-nao-funcionais.md` e `plano-implementacao.md`.
> Este documento define a fronteira entre o app e o backend. As regras continuam nos documentos de origem. Tabelas, enums e o passo a passo de `complete_game` estão no `modelo-dados.md`.

## 1. Convenções

**Chamada**
- Funções SQL são chamadas por `supabase.rpc(nome, parâmetros)`. Edge Functions, por `supabase.functions.invoke(nome, body)`.
- Parâmetros começam com `p_`. Dinheiro é `integer` em centavos. Instantes são `timestamptz`, trafegados em ISO 8601 UTC.
- O retorno de sucesso é `jsonb` em `snake_case`.
- Toda função pública de app é `security definer` com `search_path` vazio, usa `auth.uid()` para saber quem chama, usa `now()` do servidor (RN02) e roda em uma transação. A permissão de execução vai só para `authenticated`.
- Ao tocar em um jogo, a função bloqueia primeiro a linha do jogo (`for update`), para que operações simultâneas fiquem em fila.

**Erros**
- Funções SQL usam `raise exception using errcode = 'P0001', message = '<CODIGO>', detail = '<json opcional>'`. O app lê o código em `message`, e o HTTP é 400.
- Edge Functions respondem `{ "error": { "code": "<CODIGO>", "details": { } } }`, com o HTTP indicado no catálogo.
- O app converte o código no texto da seção 2, sem depender de mensagens do Postgres. Erro desconhecido vira `INTERNAL_ERROR`.
- Violação de índice único em corrida é capturada e convertida no código de negócio correspondente.
- Quando a função valida vários itens, a ordem é: autenticação, existência, papel, estado do recurso e tempo, e por último os dados de entrada. O primeiro que falhar é o devolvido.
- **Sem acesso, sem pista:** quem não pode ver um recurso recebe `NOT_FOUND`. Os códigos de papel, como `NOT_GAME_ADMIN`, só aparecem para quem pode ver o recurso.

**Notificações e auditoria**
- "Notifica" significa chamar `emit_notification` (seção 7), dentro da mesma transação.
- `charge_events` recebe toda transição de status de um valor a pagar, mesmo quando isso não é citado.

## 2. Catálogo de erros

A mensagem é a versão inicial. O texto final fica no catálogo de textos (`plan-docs.md`, seção 4.3).

### Gerais

| Código | HTTP (Edge) | Mensagem |
|--------|-------------|----------|
| `NOT_AUTHENTICATED` | 401 | Entre na sua conta para continuar. |
| `NOT_FOUND` | 404 | Não encontramos o que você procura. |
| `INVALID_INPUT` | 422 | Confira os dados informados. |
| `INTERNAL_ERROR` | 500 | Algo deu errado. Tente de novo. |

### Papéis

| Código | HTTP (Edge) | Mensagem |
|--------|-------------|----------|
| `NOT_A_MEMBER` | — | Você não é membro deste grupo. |
| `NOT_GROUP_ADMIN` | — | Só um admin do grupo pode fazer isso. |
| `NOT_GAME_ADMIN` | — | Só um admin do jogo pode fazer isso. |
| `NOT_CHARGE_PAYER` | 403 | Este valor a pagar não é seu. |
| `NOT_CHARGE_RECEIVER` | — | Só o recebedor deste valor pode fazer isso. |

### Grupos e convites

| Código | Regra | Mensagem |
|--------|-------|----------|
| `INVITE_INVALID` | RN11, RN55 | Este convite não é mais válido. |
| `ALREADY_MEMBER` | RF16 | Você já é membro deste grupo. |
| `JOIN_REQUEST_PENDING` | RN12 | Você já tem uma solicitação pendente neste grupo. |
| `REQUEST_NOT_PENDING` | RF17 | Esta solicitação já foi decidida. |
| `TARGET_NOT_MEMBER` | RF20, RF23 | Esta pessoa não é membro do grupo. |
| `CANNOT_REMOVE_SELF` | RN58 | Para sair, use a opção de saída. |
| `LAST_ADMIN` | RN13 | Promova outro admin antes. O grupo precisa de ao menos um. |
| `MEMBER_IS_RECEIVER` | RN16 | Indique outro recebedor nos jogos em aberto antes. |
| `MEMBER_IS_ONLY_GAME_ADMIN` | RN16 | Indique outro admin nos jogos em aberto antes. |
| `GROUP_HAS_ACTIVE_GAMES` | RN17 | O grupo ainda tem jogos Abertos ou Confirmados. |

### Jogo e lista

| Código | Regra | Mensagem |
|--------|-------|----------|
| `INVALID_GAME_DATES` | RN23 | O prazo não pode passar do início, e o início precisa ser antes do fim. |
| `START_IN_PAST` | RN23, RN33 | O início precisa estar no futuro. |
| `RECEIVER_NEEDS_PIX_KEY` | RN22, RN28 | O recebedor precisa ter uma chave Pix. |
| `NO_GAME_ACCESS` | RN50 | Você precisa ser membro do grupo ou ter o convite do jogo. |
| `GAME_CANCELLED` | RN43 | Este jogo foi cancelado. |
| `GAME_NOT_OPEN` | RN51 | Este jogo já foi cancelado ou concluído. |
| `GAME_FULL` | RN51 | A lista está cheia. Você pode entrar na lista de espera. |
| `GAME_NOT_FULL` | RN51 | Ainda há vagas. Você pode entrar direto na lista. |
| `GAME_STARTED` | RN03, RN33 | O jogo já começou. |
| `GAME_NOT_ENDED` | RN44 | O jogo só pode ser concluído a partir do horário de fim. |
| `LIST_LOCKED` | RN57 | A lista está travada até a conclusão do jogo. |
| `ALREADY_PARTICIPANT` | RN51 | Você já está na lista. |
| `ALREADY_ON_WAITLIST` | RN51 | Você já está na lista de espera. |
| `NOT_ON_WAITLIST` | RN51 | Você não está na lista de espera. |
| `NOT_PARTICIPANT` | RN57, RN58 | Esta pessoa não está na lista. |
| `RECEIVER_LOCKED` | RN29 | Indique outro recebedor antes. |
| `SLOT_LIMIT_BELOW_PARTICIPANTS` | RN33, RN59 | O limite não pode ficar abaixo do número de participantes. |
| `ADMIN_MUST_BE_PARTICIPANT` | RN27 | Só quem está na lista pode ser admin do jogo. |
| `ALREADY_GAME_ADMIN` | RN25 | Esta pessoa já é admin do jogo. |
| `NOT_GAME_ADMIN_TARGET` | RN25 | Esta pessoa não é admin do jogo. |
| `LAST_GAME_ADMIN` | RN25, RN26 | Indique outro admin antes. O jogo precisa de ao menos um. |

### Conclusão, recebedor e multas

| Código | Regra | Mensagem |
|--------|-------|----------|
| `ABSENT_NOT_PARTICIPANT` | RN47 | Só quem está na lista pode ser marcado como faltoso. |
| `RECEIVER_CANNOT_BE_ABSENT` | RF63 | O recebedor não pode ser marcado como faltoso. |
| `RECEIVER_MUST_BE_PARTICIPANT` | RN28 | O novo recebedor precisa estar na lista. |
| `RECEIVER_UNCHANGED` | RF33 | Esta pessoa já é a recebedora do jogo. |
| `RECEIVER_CHANGE_BLOCKED` | RN31 | Há valores Em análise. Decida-os antes de trocar o recebedor. |
| `NOT_A_PENALTY` | RN66 | Só multas podem ser isentadas. |
| `CHARGE_NOT_PENDING` | RN66, RN84, RN86 | Este valor não está mais Pendente. |

### Pagamentos e conta

| Código | Regra | HTTP (Edge) | Mensagem |
|--------|-------|-------------|----------|
| `CHARGE_NOT_REVERTIBLE` | RN85, RN104 | — | Este pagamento não pode ser revertido. |
| `RECEIPT_NOT_UNDER_REVIEW` | RN82, RN83 | — | Este comprovante já foi decidido. |
| `RECEIPT_NOTE_REQUIRED` | RN83 | — | Escreva uma observação para recusar. |
| `RECEIPT_FILE_NOT_FOUND` | RF78 | 422 | Não encontramos o arquivo enviado. Envie de novo. |
| `RECEIPT_TYPE_INVALID` | RN87 | 422 | Envie uma imagem ou um PDF. |
| `RECEIPT_TOO_LARGE` | RN87 | 422 | O arquivo passa de 10 MB. |
| `DUPLICATE_TRANSACTION` | RN89 | 200 (no resultado) | Este comprovante já foi usado em outro pagamento. |
| `ACCOUNT_DELETE_BLOCKED` | RN103 | — | Resolva as pendências antes de excluir a conta. |
| `PIX_KEY_IN_USE` | RN105 | — | Você pode trocar a chave, mas não removê-la enquanto tiver jogos em aberto ou valores a receber. |

## 3. Grupos (fatia 3)

### `create_group(p_name text)`
- **Quem:** usuário autenticado.
- **Erros:** `INVALID_INPUT` (nome fora de 1 a 60 caracteres, contados sem os espaços das pontas).
- **Efeitos:** cria o grupo com o nome sem os espaços das pontas e o código de convite, e torna o criador admin. A foto é enviada depois, com `update_group`, porque o caminho usa o `group_id`.
- **Retorno:** `{ group_id, invite_code }`.
- **Origem:** RF14, RN10, RN11.

### `update_group(p_group_id uuid, p_name text, p_photo_path text)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`, `INVALID_INPUT` (nome como em `create_group`, ou `p_photo_path` fora da pasta `groups/{p_group_id}/`).
- **Efeitos:** grava nome e foto. Passar `p_photo_path` nulo retira a foto. O arquivo antigo é apagado pelo app (`docs/ui/telas.md`, 6.8).
- **Retorno:** `{ group_id }`.
- **Origem:** RF18, RN106.

### `regenerate_group_invite(p_group_id uuid)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`.
- **Efeitos:** gera um novo código e invalida o anterior. As solicitações já criadas não mudam.
- **Retorno:** `{ invite_code }`.
- **Origem:** RF15, RN11.

### `invalidate_group_invite(p_group_id uuid)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`.
- **Efeitos:** deixa o código nulo. Um novo só existe depois de `regenerate_group_invite`.
- **Retorno:** `{ group_id }`.
- **Origem:** RN11.

### `request_group_join(p_invite_code text)`
- **Quem:** usuário autenticado.
- **Erros:** `INVITE_INVALID` (código que não existe, desativado ou de grupo arquivado), `ALREADY_MEMBER`, `JOIN_REQUEST_PENDING`.
- **Efeitos:** cria a solicitação pendente. Notifica cada admin do grupo (`group_join_requested`). O código é comparado exatamente, com maiúsculas e minúsculas; quem tira os espaços é o app. Dois pedidos simultâneos da mesma pessoa: o índice único fica com um, e o outro recebe `JOIN_REQUEST_PENDING`.
- **Retorno:** `{ request_id, group_id }`.
- **Origem:** RF16, RN12, RF89.

### `decide_join_request(p_request_id uuid, p_approve boolean)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`, `REQUEST_NOT_PENDING`. Quem pode ver a solicitação é o solicitante e os admins do grupo (`rls-matriz.md`, fatia 3): um membro que não é admin recebe `NOT_FOUND`, e o próprio solicitante, `NOT_GROUP_ADMIN`.
- **Efeitos:** bloqueia a linha da solicitação (`for update`), grava a decisão com `decided_at` e `decided_by` e, se aprovada, cria o membro com o papel `member`. Notifica o solicitante (`group_join_decided`).
- **Retorno:** `{ request_id, status }`.
- **Origem:** RF17, RF89.

### `set_group_role(p_group_id uuid, p_user_id uuid, p_role group_role)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`, `TARGET_NOT_MEMBER`, `LAST_ADMIN`.
- **Efeitos:** promove ou rebaixa, inclusive a si mesmo. Gravar o papel que a pessoa já tem é aceito e não muda nada. Como as outras funções de grupo, bloqueia a linha do grupo (`for update`): chamadas simultâneas no mesmo grupo ficam em fila, e a segunda é validada com o que a primeira gravou.
- **Retorno:** `{ user_id, role }`.
- **Origem:** RF23, RF24, RN10, RN13.

### `leave_group(p_group_id uuid)` e `remove_group_member(p_group_id uuid, p_user_id uuid)`
- **Quem:** o próprio membro; admin do grupo para remover outra pessoa.
- **Erros:** `NOT_FOUND`, `NOT_A_MEMBER`, `NOT_GROUP_ADMIN`, `TARGET_NOT_MEMBER`, `CANNOT_REMOVE_SELF` (na remoção), `LAST_ADMIN` (na saída), `MEMBER_IS_RECEIVER`, `MEMBER_IS_ONLY_GAME_ADMIN`. Nestes dois últimos, `detail` traz `game_ids`.
- **Efeitos:** retira do grupo, apagando a linha de `group_members`. O último admin recebe `LAST_ADMIN` também quando é o único membro: nesse caso, ele exclui o grupo (RN13). Na fatia 3, a RN16 ainda não é conferida, e `games_left` volta vazio. A partir da fatia 4, também retira das listas de presença e de espera dos jogos do grupo não iniciados, sem multa e com motivo `left_group`, remove o papel de admin dos jogos `open`/`confirmed`, recalcula o status dos jogos e avisa a espera. Na remoção, notifica o removido (`removed_from_group`).
- **RN16, a partir da fatia 4:** os jogos do grupo `open` ou `confirmed`, iniciados ou não, entram na conferência. Ser recebedor vem antes: se a pessoa for recebedora de algum desses jogos, o erro é `MEMBER_IS_RECEIVER`, com `game_ids` desses jogos, mesmo que ela também seja a única admin de algum. Senão, se for a única admin de algum, `MEMBER_IS_ONLY_GAME_ADMIN`, com os `game_ids` deles. Nada muda em nenhum dos dois casos. A conferência vem depois de `LAST_ADMIN` (na saída) e de `TARGET_NOT_MEMBER` (na remoção).
- **Retorno:** `{ games_left: uuid[] }`: os jogos de que a pessoa saiu da lista ou da espera, sem repetir. Os jogos em que ela só perdeu o papel de admin não entram.
- **Origem:** RF20 a RF22, RF102, RN14, RN16, RF104.

### `archive_group(p_group_id uuid)`
- **Quem:** admin do grupo.
- **Erros:** `NOT_FOUND`, `NOT_GROUP_ADMIN`, `GROUP_HAS_ACTIVE_GAMES`.
- **Efeitos:** remove os membros, cancela as solicitações pendentes (`cancelled`, com `decided_at` e `decided_by` nulo, como cancelamento automático), invalida o convite e grava `archived_at` e `archived_by`. Notifica os membros, exceto quem excluiu (`removed_from_group`). Auditoria: `group_archived`. A foto continua em `photo_path` e é apagada pelo `storage-cleanup` (fatia 6).
- **Retorno:** `{ group_id }`.
- **Origem:** RF103, RN17.

### Dados das notificações de grupo

O `p_data` de `emit_notification` em cada evento da fatia 3. O nome do grupo vai junto porque quem foi removido ou recusado deixa de ler o grupo, e a fatia 7 monta o texto a partir destes dados.

| Tipo | Para quem | `p_data` |
|------|-----------|----------|
| `group_join_requested` | Cada admin do grupo | `{ "group_id", "group_name", "request_id" }` |
| `group_join_decided` | O solicitante | `{ "group_id", "group_name", "request_id", "approved": true \| false }` |
| `removed_from_group` | O removido; na exclusão, cada membro exceto quem excluiu | `{ "group_id", "group_name", "reason": "removed" \| "archived" }` |

## 4. Jogo e lista (fatia 4)

### `create_game(p_group_id uuid, p_location_name text, p_maps_url text, p_cancellation_deadline timestamptz, p_starts_at timestamptz, p_ends_at timestamptz, p_total_cents integer, p_slot_limit integer)`
- **Quem:** membro do grupo; em jogo avulso (`p_group_id` nulo), qualquer usuário autenticado.
- **Erros:** `NOT_FOUND`, `RECEIVER_NEEDS_PIX_KEY`, `START_IN_PAST`, `INVALID_GAME_DATES`, `INVALID_INPUT`. Quem não é membro do grupo, inclusive de um grupo arquivado ou que não existe, recebe `NOT_FOUND` (seção 1, "sem acesso, sem pista"), como nas funções de grupo da fatia 3: `NOT_A_MEMBER` não é devolvido aqui.
- **Entrada:** `p_location_name` sem os espaços das pontas, de 1 a 120 caracteres; `p_maps_url` nulo ou começando com `https://`; `p_total_cents >= 1` (RN05); `p_slot_limit >= 1` (RN06). Fora disso, `INVALID_INPUT`.
- **Efeitos:** cria o jogo com `receiver_id` e `created_by` = quem chama, o código de convite (12 caracteres base62, como o do grupo), o admin (`added_by` nulo), a primeira passagem na lista e o histórico de limite (pela *trigger*). O status é `confirmed` se o limite for 1 (RN40). Não notifica ninguém.
- **Retorno:** `{ game_id, status, invite_code }`.
- **Origem:** RF26 a RF32, RN05, RN06, RN20 a RN23, RN40.

### `update_game(p_game_id uuid, p_location_name text, p_maps_url text, p_cancellation_deadline timestamptz, p_starts_at timestamptz, p_ends_at timestamptz, p_total_cents integer)`
- **Quem:** admin do jogo.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_NOT_OPEN`, `GAME_STARTED`, `INVALID_GAME_DATES`, `START_IN_PAST`, `INVALID_INPUT`.
- **Entrada:** a mesma de `create_game`.
- **Efeitos:** substitui os dados. O limite de vagas muda por `set_slot_limit`, e o grupo não muda. Cancelamentos já feitos mantêm a classificação (RN35). Notifica os participantes com passagem `active`, exceto quem editou (`game_updated`).
- **Retorno:** `{ game_id }`.
- **Origem:** RF36, RN23, RN33, RN34, RN35, RF91.

### `join_game(p_game_id uuid, p_invite_code text default null)`
- **Quem:** membro do grupo do jogo ou quem tem o código (RN50). O parâmetro do código vale desde a fatia 8.
- **Erros:** `NOT_FOUND`, `NO_GAME_ACCESS`, `INVITE_INVALID`, `GAME_NOT_OPEN`, `GAME_STARTED`, `ALREADY_PARTICIPANT`, `GAME_FULL`.
- **Acesso**, nesta ordem (decisão de 02/12/2026):
  1. jogo que não existe: `NOT_FOUND`;
  2. membro do grupo do jogo: entra, e o código, se vier, é ignorado. Um link antigo não barra quem já tem acesso pela RN50;
  3. quem está na espera do jogo, com `left_at` nulo: entra na lista sem código, porque já entrou pelo link ou por ser do grupo (decisão de 02/12/2026). Vale também depois de um código novo. Só vale para `join_game`;
  4. sem código: quem não pode ver o jogo (`can_view_game`, `rls-matriz.md`, fatia 4) recebe `NOT_FOUND`, e quem vê o jogo sem atender à RN50 (o ex-membro com passagem, quem saiu da lista de um avulso) recebe `NO_GAME_ACCESS`;
  5. com código diferente de `games.invite_code`, comparado com diferença entre maiúsculas e minúsculas: `INVITE_INVALID`, mesmo para quem não vê o jogo;
  6. com o código certo: entra, sem ser membro do grupo e sem ver o jogo antes.

  Depois do acesso, valem os erros de estado e de lista, na ordem de sempre. A mesma regra vale para `join_waitlist`, sem o item 3.
- **Efeitos:** bloqueia o jogo, conta as vagas e cria a passagem com `joined_at = now()`. Fecha a passagem na espera, anula o cancelamento anterior da pessoa (RN56) e recalcula o status. Ao encher, notifica os outros participantes com passagem `active` (`game_confirmed`).
- **Retorno:** `{ participant_id, status }`, em que `status` é o do jogo.
- **Origem:** RF47, RF48, RF51, RF55, RN03, RN50 a RN54, RN56.

### `leave_game(p_game_id uuid)`
- **Quem:** o próprio participante.
- **Erros:** `NOT_FOUND`, `GAME_NOT_OPEN`, `NOT_PARTICIPANT`, `RECEIVER_LOCKED`, `LIST_LOCKED`.
- **Efeitos:**
  - antes do início: `cancelled`, com `late_cancellation` fixado por `now() > prazo`. Libera a vaga, recalcula o status e avisa cada pessoa da espera com `left_at` nulo (`waitlist_slot_opened`);
  - entre o início e o fim: `left_after_start` com falta (`absence_source = left_after_start`). Não libera a vaga.
- **Retorno:** `{ outcome }`, em que `outcome` é `cancelled_on_time`, `cancelled_late` ou `left_after_start`.
- **Origem:** RF50, RN03, RN29, RN35, RN57, RN60, RN61.

### `remove_participant(p_game_id uuid, p_user_id uuid)`
- **Quem:** admin do jogo, nunca sobre si mesmo.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_NOT_OPEN`, `GAME_STARTED`, `CANNOT_REMOVE_SELF`, `NOT_PARTICIPANT`, `RECEIVER_LOCKED`.
- **Efeitos:** `removed` com motivo `by_admin`, sem multa. Libera a vaga, recalcula o status e avisa a espera. Notifica o removido (`removed_from_game`).
- **Retorno:** `{ status }`.
- **Origem:** RF54, RF59, RN29, RN58, RF104.

### `set_slot_limit(p_game_id uuid, p_slot_limit integer)`
- **Quem:** admin do jogo.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_NOT_OPEN`, `GAME_STARTED`, `SLOT_LIMIT_BELOW_PARTICIPANTS`, `INVALID_INPUT`.
- **Efeitos:** grava o limite (a *trigger* registra o histórico) e recalcula o status. No aumento, avisa a espera (`waitlist_slot_opened`). Notifica os participantes com passagem `active`, exceto quem mudou (`game_updated` e, se a lista encher, `game_confirmed`). Gravar o limite que o jogo já tem é aceito e não notifica.
- **Retorno:** `{ slot_limit, status }`.
- **Origem:** RF52, RF53, RN41, RN42, RN53, RN59.

### `join_waitlist(p_game_id uuid, p_invite_code text default null)` e `leave_waitlist(p_game_id uuid)`
- **Quem:** quem atende à RN50, na entrada, com o acesso de `join_game` (membro do grupo ou o código, desde a fatia 8); a própria pessoa, na saída.
- **Erros na entrada:** `NOT_FOUND`, `NO_GAME_ACCESS`, `INVITE_INVALID`, `GAME_NOT_OPEN`, `GAME_STARTED`, `GAME_NOT_FULL`, `ALREADY_PARTICIPANT`, `ALREADY_ON_WAITLIST`.
- **Erros na saída:** `NOT_FOUND`, `NOT_ON_WAITLIST`.
- **Efeitos:** entrar cria a linha ou, se ela já existe, limpa `left_at` e grava `joined_at = now()`, para que quem volta à espera fique no fim da ordem (decisão de 16/11/2026). Sair preenche `left_at`. A ordem da espera é só de exibição: a espera não dá prioridade (RN53).
- **Retorno:** `{ game_id }`.
- **Origem:** RF49, RN51, RN54.

### `cancel_game(p_game_id uuid)`
- **Quem:** admin do jogo.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_NOT_OPEN`.
- **Efeitos:** `cancelled`, com `cancelled_at = now()` e `cancelled_by`, sem rateio nem multas. Vale também com o jogo em andamento ou depois do fim, até a conclusão (RN43). Notifica, exceto quem cancelou, as passagens `active` e `left_after_start` e a espera com `left_at` nulo (`game_cancelled`).
- **Retorno:** `{ game_id }`.
- **Origem:** RF39, RF66, RN43, RN67, RN114.

### `add_game_admin(p_game_id uuid, p_user_id uuid)` e `remove_game_admin(p_game_id uuid, p_user_id uuid)`
- **Quem:** admin do jogo. Pode remover a si mesmo, desde que haja outro admin.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `ADMIN_MUST_BE_PARTICIPANT` e `ALREADY_GAME_ADMIN` (na adição), `NOT_GAME_ADMIN_TARGET` e `LAST_GAME_ADMIN` (na remoção).
- **Efeitos:** adiciona ou retira o papel, com `added_by` = quem chama. Vale também para jogos concluídos, já que nem o RF34 nem a RN25 limitam o momento e os admins continuam com a isenção de multas. Não notifica.
- **Retorno:** `{ game_id, user_id }`.
- **Origem:** RF34, RF35, RN25 a RN27.

### `regenerate_game_invite(p_game_id uuid)` (fatia 8)
- **Quem:** admin do jogo.
- **Erros:** `NOT_FOUND` (quem não vê o jogo), `NOT_GAME_ADMIN`, `GAME_NOT_OPEN` (cancelado ou concluído). Depois do início, mas antes da conclusão, é aceito: o código novo só não serve para entrar, porque as listas fecharam (RN51).
- **Efeitos:** bloqueia o jogo e grava um código novo, com 12 caracteres base62 aleatórios, gerado como em `create_game` e diferente do anterior. O anterior deixa de valer em `join_game`, `join_waitlist` e na `preview-invite`. Quem entrou com o código antigo continua na lista e na espera. Não notifica.
- **Retorno:** `{ invite_code }`.
- **Origem:** RF43, RN55.

### `get_game_invite(p_game_id uuid)` (fatia 8, decisão de 02/12/2026)
- **Quem:** quem tem passagem `active` no jogo e os admins do jogo. É `security definer`, porque `authenticated` não lê mais a coluna `games.invite_code` (`rls-matriz.md`, fatia 8).
- **Erros:** `NOT_FOUND` (jogo que não existe ou que quem chama não vê), `NOT_PARTICIPANT` (vê o jogo, mas não está na lista nem é admin: o membro do grupo fora da lista, quem está só na espera, quem saiu ou foi removido).
- **Efeitos:** nenhum. Devolve o código em qualquer status do jogo: a sheet só aparece com o jogo Aberto ou Confirmado e antes do início (`docs/ui/telas.md`, 11.4), e as funções de entrada recusam o resto.
- **Retorno:** `{ invite_code }`. O app monta o link com a base fixa `https://convite.voleiin.com.br/j/`.
- **Origem:** RF43, RN55.

### `get_profile_contact(p_user_id uuid)`
- **Quem:** usuário autenticado.
- **Erros:** nenhum. Sem permissão ou com usuário inexistente, os campos voltam nulos.
- **Regras:**
  - quem chama é o próprio dono: devolve o telefone e a chave dele, como estão;
  - `phone`: o dono com `phone_visible = true` e contexto compartilhado com quem chama (RN101, RN107);
  - `pix_key_type` e `pix_key`: esse usuário é o recebedor de um jogo não cancelado em que quem chama tem passagem `active` ou `left_after_start`, ou quem chama tem um valor `pending` ou `under_review` devido a ele (RF45, RF77, RN102).
- **Retorno:** `{ phone, pix_key_type, pix_key }`.
- **Origem:** RF11, RF77, RF101, RN101, RN102, RN107.

### `get_game_groups(p_game_ids uuid[])` (decisão de 16/11/2026)
- **Quem:** usuário autenticado.
- **Erros:** nenhum. IDs que não existem, de jogo avulso ou de jogo que quem chama não pode ver (`can_view_game`) ficam fora do retorno.
- **Efeitos:** nenhum. É `security definer` e lê `groups` só para devolver o nome. Não devolve o código de convite nem os membros.
- **Retorno:** `table (game_id uuid, group_id uuid, group_name text)`, uma linha por jogo de grupo visível. O nome vem também de grupo arquivado: os jogos dele continuam no histórico de quem participou (RN17).
- **Por que existe:** o card e o topo do jogo mostram o nome do grupo, e quem vê o jogo sem ser membro (o ex-membro com o jogo no histórico, e, na fatia 8, quem entrou pelo convite) não lê `groups`, que guarda o `invite_code` do grupo (`rls-matriz.md`, fatia 4).
- **Origem:** RF44, RF45.

### Dados das notificações de jogo

O `p_data` de `emit_notification` em cada evento da fatia 4, no mesmo formato da fatia 3. O local, o início e o nome do grupo vão junto porque quem foi removido ou saiu da espera pode deixar de ver o jogo, e a fatia 7 monta o texto a partir destes dados. `group_name` é nulo em jogo avulso.

| Tipo | Para quem | `p_data` |
|------|-----------|----------|
| `game_confirmed` | Participantes `active`, exceto quem fez a lista encher | `{ "game_id", "group_name", "location_name", "starts_at" }` |
| `game_updated` | Participantes `active`, exceto o admin que mudou | `{ "game_id", "group_name", "location_name", "starts_at" }` |
| `game_cancelled` | Passagens `active` e `left_after_start` e a espera com `left_at` nulo, exceto quem cancelou | `{ "game_id", "group_name", "location_name", "starts_at" }` |
| `waitlist_slot_opened` | Cada pessoa da espera com `left_at` nulo, só antes do início | `{ "game_id", "group_name", "location_name", "starts_at", "reason": "slot_freed" \| "limit_increased" }` |
| `removed_from_game` | Quem foi removido pelo admin | `{ "game_id", "group_name", "location_name", "starts_at" }` |

- Uma operação que libera várias vagas, como a saída do grupo de quem estava em vários jogos, gera um `waitlist_slot_opened` por jogo e por pessoa da espera.

## 5. Conclusão e rateio (fatia 5)

### `preview_complete_game(p_game_id uuid, p_total_cents integer default null, p_absent_user_ids uuid[] default '{}')`
- **Quem:** admin do jogo.
- **Erros:** os mesmos de `complete_game`.
- **Efeitos:** nenhum. Usa o mesmo cálculo de `complete_game` e não grava nada.
- **Retorno:** o mesmo de `complete_game`, com `share_cents`, `total_to_receive_cents`, `receiver_covered_cents`, `uncovered_slots` e `penalties_exempted`.
- **Por que existe:** o RF41 exige mostrar o valor por conta do recebedor antes de confirmar, e o cálculo não pode rodar só no app.
- **Origem:** RF41, RN48, RN74.

### `complete_game(p_game_id uuid, p_total_cents integer default null, p_absent_user_ids uuid[] default '{}')`
- **Quem:** admin do jogo. A conclusão automática usa a mesma lógica interna, sem `auth.uid()` (seção 7).
- **Parâmetros:** `p_total_cents` nulo mantém o valor. `p_absent_user_ids` é a lista **completa** de faltosos: quem saiu após o início e não estiver nela tem a falta desmarcada (RN47).
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_NOT_OPEN`, `GAME_NOT_ENDED`, `ABSENT_NOT_PARTICIPANT`, `RECEIVER_CANNOT_BE_ABSENT`, `INVALID_INPUT`.
- **Efeitos:** passo a passo no `modelo-dados.md` (seção 6). Na RN62, o desempate de `left_at` igual é pelo `id` da linha. O cálculo da parte usa `bigint`. Notifica `game_completed`, `charge_created` e `penalty_waived`. Auditoria: `game_completed`.
- **Retorno:** `{ game_id, share_cents, total_to_receive_cents, receiver_covered_cents, uncovered_slots, penalties_exempted, charges_created }`.
- **Origem:** RF40 a RF42, RF56 a RF63, RF67 a RF71, RN36, RN44 a RN49, RN60 a RN65, RN70 a RN75.

### `change_receiver(p_game_id uuid, p_new_receiver_id uuid)`
- **Quem:** admin do jogo.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `GAME_CANCELLED`, `RECEIVER_UNCHANGED`, `RECEIVER_MUST_BE_PARTICIPANT`, `RECEIVER_NEEDS_PIX_KEY`, `RECEIVER_CHANGE_BLOCKED`.
- **Efeitos antes da conclusão:** troca o recebedor (RN30).
- **Efeitos após a conclusão (RN31), nesta ordem:**
  1. Recusa se houver valor `under_review` no jogo.
  2. O valor `pending` do novo recebedor, de qualquer tipo, passa para `waived` com motivo `receiver_change` (RN94).
  3. Os valores `pending` do jogo passam a ser devidos ao novo recebedor. Os `paid` não mudam.
  4. Se o antigo recebedor **não tiver valor ativo** (diferente de `waived`) no jogo, ganha um `share` `pending` igual a `share_cents`, devido ao novo recebedor. Se tiver, nada é criado: ele já pagou a parte dele. Se ele tiver excluído a conta, também nada é criado (RN104; a mudança entra na etapa C da fatia 6).
- **Em ambos os casos:** grava `receiver_changes`, notifica o antigo e o novo recebedor e quem tem valor Pendente (`receiver_changed`) e, se houver novo valor, `charge_created` ao antigo recebedor, que então não recebe `receiver_changed` (RN110, decisão de 30/11/2026). Auditoria: `receiver_changed`.
- **Retorno:** `{ game_id, receiver_id, charges_transferred, charge_created }`.
- **Origem:** RF33, RF97, RN28, RN30, RN31, RN32, RN94, RN115.

### `waive_penalty(p_charge_id uuid)`
- **Quem:** admin do jogo do valor.
- **Erros:** `NOT_FOUND`, `NOT_GAME_ADMIN`, `NOT_A_PENALTY`, `CHARGE_NOT_PENDING`.
- **Efeitos:** `waived` com motivo `manual_waiver` e autor. Notifica o participante (`penalty_waived`).
- **Retorno:** `{ charge_id, status }`.
- **Origem:** RF64, RN66, RN93, RF104.

### Dados das notificações de conclusão (decisão de 18/11/2026)

O `p_data` de `emit_notification` nos eventos da fatia 5, no mesmo formato da fatia 4. `amount_cents` e `kind` vão junto para a fatia 7 montar o texto sem ler `charges`.

| Tipo | Para quem | `p_data` |
|------|-----------|----------|
| `game_completed` | Passagens `active` e `left_after_start` e o recebedor, exceto o admin que concluiu (na automática, sem essa exceção) **e exceto quem ganha valor nesta conclusão** (decisão de 30/11/2026, a partir da fatia 7) | `{ "game_id", "group_name", "location_name", "starts_at", "completion_mode" }` |
| `charge_created` | O pagador de cada valor criado, na conclusão ou na troca de recebedor (RN31, item 5), inclusive o admin que concluiu | `{ "game_id", "group_name", "location_name", "starts_at", "charge_id", "kind", "amount_cents", "origin": "completion" \| "receiver_change" }` (`origin` a partir da fatia 7) |
| `penalty_waived` | Quem teve a multa isentada: na conclusão, cada passagem com `late_cancellation_exempt = true` (sem `charge_id`); em `waive_penalty`, o pagador | `{ "game_id", "group_name", "location_name", "starts_at", "charge_id" \| null, "reason": "automatic" \| "manual_waiver" }` |
| `receiver_changed` | O antigo e o novo recebedor e cada pagador com valor `pending` no jogo depois da troca, exceto o admin que trocou **e exceto o antigo recebedor que ganha `charge_created` na troca** (a partir da fatia 7) | `{ "game_id", "group_name", "location_name", "starts_at", "old_receiver_id", "new_receiver_id" }` |

- **Um aviso por pessoa** (RN110, decisão de 30/11/2026): até a fatia 6, um pagador recebia `game_completed` e `charge_created` na mesma conclusão. A etapa A da fatia 7 muda `complete_game` (a manual e a automática) e `change_receiver` para mandar só o `charge_created`, cujo texto já diz que o jogo foi concluído ou que o recebedor mudou (`docs/copy.md`, 11.1). Na prática, `game_completed` fica para o recebedor que não concluiu e para quem estava no jogo sem gerar valor.

## 6. Pagamentos e conta (fatia 6)

Decisões de 24/11/2026. Nas funções sobre um valor, quem não pode ver o valor (`private.can_view_charge`) recebe `NOT_FOUND`. As funções bloqueiam primeiro o jogo e depois o valor (seção 1), na mesma ordem de `waive_penalty` e `change_receiver`, e releem o status depois do bloqueio.

### `mark_charge_paid(p_charge_id uuid)`
- **Quem:** o recebedor do valor (`charges.receiver_id`).
- **Erros:** `NOT_FOUND`, `NOT_CHARGE_RECEIVER`, `CHARGE_NOT_PENDING`.
- **Efeitos:** `paid` com `paid_via = manual`. Notifica o pagador (`charge_paid`).
- **Retorno:** `{ charge_id, status }`.
- **Origem:** RF84, RN84, RF97.

### `revert_charge(p_charge_id uuid)`
- **Quem:** o recebedor do valor.
- **Erros:** `NOT_FOUND`, `NOT_CHARGE_RECEIVER`, `CHARGE_NOT_REVERTIBLE`.
- **Efeitos:** volta para `pending`, com `paid_at` e `paid_via` nulos, se `paid_via = manual` e a marcação for do próprio recebedor. `charge_events` guarda quem e quando. Notifica o pagador (`charge_back_to_pending`).
- **Conta excluída:** se o pagador excluiu a conta, devolve `CHARGE_NOT_REVERTIBLE` (RN104).
- **Pagador que virou o recebedor do jogo** (decisão de 24/11/2026): também `CHARGE_NOT_REVERTIBLE`, enquanto ele for o recebedor (RN85, PG07).
- **Retorno:** `{ charge_id, status }`.
- **Origem:** RF85, RN85, RF97.

### `review_receipt(p_receipt_id uuid, p_approve boolean, p_note text default null)`
- **Quem:** o recebedor do comprovante (`receipts.receiver_id`).
- **Erros:** `NOT_FOUND`, `NOT_CHARGE_RECEIVER`, `RECEIPT_NOT_UNDER_REVIEW`, `RECEIPT_NOTE_REQUIRED` (recusa sem observação ou só com espaços), `INVALID_INPUT` (observação com mais de 200 caracteres depois do `trim`). Os admins do jogo não veem o comprovante (RF87): recebem `NOT_FOUND`, e o pagador, `NOT_CHARGE_RECEIVER`.
- **Efeitos:**
  - aprova: comprovante `approved`, valor `paid` com `paid_via = receipt`. Notifica `charge_paid`;
  - recusa: comprovante `rejected` com motivo `receiver_rejected`, valor volta para `pending`. Notifica `charge_back_to_pending`;
  - em ambos: grava `decided_at`, `decided_by` e `receiver_note` (nulo na aprovação sem observação) e um `charge_events` com o `receipt_id` e sem `note`.
- **Retorno:** `{ receipt_id, status, charge_status }`.
- **Origem:** RF83, RN82, RN83, RN90, RN91.

### `delete_account()`
- **Quem:** a própria pessoa.
- **Erros:** `ACCOUNT_DELETE_BLOCKED`, com `detail.reasons` contendo um ou mais de, sempre nesta ordem: `pending_charges`, `pending_receivables`, `last_group_admin`, `game_sole_admin`, `game_receiver`, `unfinished_game`. `unfinished_game` é a passagem num jogo `open` ou `confirmed` que pode gerar valor: `active` ou `left_after_start` com `starts_at <= now()`, ou `cancelled` com `late_cancellation` e sem `cancellation_voided_at` (RN103).
- **Efeitos, em transação única:**
  1. retira das listas de presença e de espera dos jogos não iniciados, sem multa e com motivo `account_deleted`, recalcula o status e avisa a espera;
  2. retira dos grupos e dos papéis de admin dos jogos `open`/`confirmed`, e cancela as solicitações pendentes;
  3. apaga tokens e preferências;
  4. anonimiza `profiles` (`name = 'Usuário removido'`, `nickname` e `photo_path` nulos, `deleted_at = now()`), `profile_private` (tudo nulo, `phone_visible = false`) e `auth.users` (e-mail `deleted-<uuid>@deleted.invalid`, sem senha, sem metadados e com `banned_until` sem fim), e apaga as identidades e as sessões do Auth. As fotos são apagadas por `storage-cleanup`.
- **Bloqueios:** antes de validar, bloqueia, em ordem de `id`, os jogos `open` e `confirmed` em que a pessoa tem passagem, espera ou papel de admin (C17). Nos grupos, bloqueia as linhas de `groups` de que ela é membro.
- **Token que sobra:** o *token* de acesso já emitido vale até expirar (1 h). `private.require_uid()` passa a recusar conta excluída (`NOT_AUTHENTICATED`), e as escritas diretas também (`rls-matriz.md`, fatia 6).
- **Auditoria:** `account_deleted`, sem dados pessoais. O histórico continua associado ao perfil anônimo.
- **Retorno:** `{ deleted: true }`. Em seguida, o app encerra a sessão.
- **Origem:** RF13, RN65, RN103, RN104.

### Dados das notificações de pagamento (decisão de 24/11/2026)

O `p_data` de `emit_notification` nos eventos da fatia 6. Todos levam `{ "game_id", "group_name", "location_name", "starts_at", "charge_id", "amount_cents" }` e o que a tabela acrescenta.

| Tipo | Para quem | Quando | Acrescenta |
|------|-----------|--------|------------|
| `charge_paid` | O pagador | `mark_charge_paid`, aprovação em `review_receipt` e aprovação automática | `"paid_via": "manual" \| "receipt"`, `"receipt_id"` \| null |
| `charge_back_to_pending` | O pagador | `revert_charge` e recusa em `review_receipt` | `"reason": "reverted" \| "receipt_rejected"`, `"receipt_id"` \| null |
| `receipt_needs_review` | O recebedor do valor | Comprovante em `under_review` | `"receipt_id"`, `"payer_id"` |
| `payment_received` | O recebedor do valor | Só na aprovação automática | `"receipt_id"`, `"payer_id"` |

- A observação do recebedor não vai na notificação: o pagador a lê no comprovante.
- `delete_account` avisa a espera de cada jogo de que a pessoa saiu (`waitlist_slot_opened`, `reason` `slot_freed`), como a saída do grupo.

## 7. Funções internas

Sem permissão de execução para o app.

| Função | Chamada por | Faz | Origem |
|--------|-------------|-----|--------|
| `emit_notification(p_type, p_user_id, p_data)` | Funções SQL e Edge Functions | Grava em `notifications` e devolve o `id` da linha. Até a fatia 6, com texto provisório (`title` = o tipo, `body` vazio). A partir da etapa A da fatia 7, com o texto final e o disparo de `send-push` (seção 11) | RN110 |
| `auto_complete_due_games()` | `pg_cron`, a cada 5 minutos | Conclui os jogos com `ends_at + 1h <= now()`, com a mesma lógica de `complete_game` (`completion_mode = automatic`) | RF42, RN45, RN46, RN49 |
| `record_receipt(p_charge_id uuid, p_payer_id uuid, p_storage_path text, p_mime_type text, p_size_bytes integer, p_reading jsonb)` | Edge Function `process-receipt` | Bloqueia o jogo e o valor, confere a RN88 e grava o comprovante, os eventos e as notificações, numa transação. Fica em `public`, com `execute` só para `service_role` (ADR 0019). Erros: `NOT_FOUND`, `NOT_CHARGE_PAYER`, `CHARGE_NOT_PENDING`, `INVALID_INPUT` (caminho de outro valor ou já usado por um comprovante). `p_reading` em `docs/comprovantes-ia.md`, seção 4. Devolve o retorno de `process-receipt` | RF79 a RF83, RN80, RN81, RN86 a RN89 |
| `list_storage_cleanup()` | Edge Function `storage-cleanup` | Lista os arquivos a apagar, por motivo (`receipt_expired`, `receipt_orphan`, `photo_orphan`), como `table (reason, bucket, path, receipt_id)`. Em `public`, só para `service_role` | RF87, RN91, RN92 |
| `mark_receipts_file_deleted(p_receipt_ids uuid[])` | Edge Function `storage-cleanup` | Grava `file_deleted_at` e `storage_path` nulo, só nos comprovantes decididos há mais de 30 dias, e devolve quantos mudou. Em `public`, só para `service_role` | RN91 |
| `send_game_reminders()` | `pg_cron`, a cada 5 minutos | Lembretes de prazo e de início (`reminder_cancellation_deadline`, `reminder_game_start`) e aviso de fim (`reminder_complete_game`), sem repetir. Detalhe na seção 11 (etapa B da fatia 7) | RF92 a RF94, RN111, RN112 |
| `send_charge_reminders()` | `pg_cron`, às 9h e às 20h de `America/Fortaleza` | Uma cobrança por usuário com total Pendente (`charge_reminder`). Detalhe na seção 11 (etapa B da fatia 7) | RF96, RN113 |
| `notification_category(p_type)` | `emit_notification` e testes | A categoria de cada tipo (`modelo-dados.md`, seção 3). `immutable`, no esquema `private` (fatia 7) | RF98 |
| `notification_content(p_type, p_user_id, p_data)` | `emit_notification` | O `title` e o `body` finais, com os textos do `docs/copy.md` (11.1). Lê os nomes que o texto cita em `profiles`, pelos IDs do `data` ou do valor a pagar. No esquema `private` (fatia 7) | RN110 |
| `request_send_push(p_notification_id)` | `emit_notification` | Põe na fila do `pg_net` a chamada a `send-push`, com a chave e o endereço do Vault, como `request_storage_cleanup` (fatia 7, ADR 0020) | RF88 |

## 8. Edge Functions

### `preview-invite` (fatia 3 para grupos, fatia 8 para jogos)

- **Autenticação:** JWT do usuário. Sem login, o app guarda o convite e chama a função depois do login.
- **Corpo:** `{ "code": "<codigo>", "kind": "group" | "game" }`.
- **Erros:** `NOT_AUTHENTICATED`, `INVALID_INPUT` (sem `code`, ou `kind` diferente de `group` e `game`), `INVITE_INVALID` (HTTP 404). Desde a fatia 8, `kind: game` procura em `games.invite_code`. O código é procurado só no tipo pedido: o código de um grupo com `kind: game`, e o de um jogo com `kind: group`, respondem `INVITE_INVALID`.
- **Efeitos:** nenhum. Roda como Edge Function porque precisa gerar URLs assinadas das fotos.
- **Retorno para grupo:** `{ "kind": "group", "group_id", "name", "photo_url", "is_member", "has_pending_request" }`. `has_pending_request` diz se quem chama já tem solicitação pendente no grupo (decisão de 15/11/2026), para a tela mostrar o pedido no lugar do botão (`docs/ui/telas.md`, 6.3). `photo_url` é nulo quando o grupo não tem foto.
- **Retorno para jogo:** `{ "kind": "game", "game_id", "group_name", "location_name", "maps_url", "cancellation_deadline", "starts_at", "ends_at", "total_cents", "slot_limit", "occupied_slots", "status", "is_participant", "on_waitlist", "participants": [{ "display_name", "photo_url" }] }`.
- **Regras:** a lista traz apelido ou nome e foto dos participantes `active`, por ordem de entrada. Não traz telefone, chave Pix, e-mail nem a lista de espera. As URLs são de curta duração. Um jogo cancelado ou concluído devolve o status, com `participants` vazia. `group_name` é nulo no jogo avulso e vem também de grupo arquivado. `occupied_slots` conta as passagens `active` e `left_after_start`, como no app (`modelo-dados.md`, seção 5). `is_participant` é ter passagem `active`, e `on_waitlist`, ter linha na espera com `left_at` nulo. A prévia não devolve o código nem diz se quem chama é membro do grupo: quem entra pelo link manda o código às funções de entrada.
- **Origem:** RF16, RF48, RN12, RN107 (exceção da prévia).

### `process-receipt` (fatia 6)

- **Autenticação:** JWT do pagador.
- **Corpo:** `{ "charge_id": "<uuid>", "storage_path": "<charge_id>/<uuid>.<ext>" }`. O arquivo é enviado antes ao bucket `receipts`.
- **Erros:** `NOT_AUTHENTICATED`, `NOT_FOUND`, `NOT_CHARGE_PAYER`, `CHARGE_NOT_PENDING` (409), `INVALID_INPUT` (corpo inválido, caminho de outro valor ou já usado por um comprovante), `RECEIPT_FILE_NOT_FOUND`, `RECEIPT_TYPE_INVALID` (tipo fora da RN87, ou conteúdo que não é do tipo declarado), `RECEIPT_TOO_LARGE`. Um erro não grava comprovante nem conta como leitura.
- **Fluxo:** segue o `stacks.md` (seção 6.1) e o `docs/comprovantes-ia.md`. Os passos 3 a 6 são de `record_receipt` (seção 7).
  1. Com `auto_reads_used >= 3`, ou com um arquivo que a API não lê (HEIC, PDF acima do limite de tokens), grava `under_review` com `auto_read = false`, sem chamar a API.
  2. Caso contrário, chama a API e extrai os campos.
  3. Bloqueia o valor a pagar e confere que ele continua `pending`. Se a API respondeu, mesmo com um comprovante ilegível, incrementa `auto_reads_used` sem passar de 3 e grava `auto_read = true`. Se a API falhou (erro, tempo esgotado ou sem resposta), não incrementa e grava `auto_read = false`.
  4. Se o ID estiver em uso, grava `rejected` com motivo `duplicate_transaction` (a violação do índice único leva ao mesmo resultado).
  5. Se todas as condições da RN88 passarem, grava `approved` e o valor vira `paid`.
  6. Em qualquer outro caso, inclusive falha da API, grava `under_review` e o valor vira `under_review`.
- **Retorno (HTTP 200):** `{ "receipt_id", "result": "approved" | "under_review" | "rejected", "error_code": "DUPLICATE_TRANSACTION" | null, "charge_status", "auto_reads_used" }`. O ID repetido é um resultado registrado, por isso não usa a resposta de erro.
- **Eventos:** `approved` grava um `charge_events` de `pending` para `paid`, e `under_review`, de `pending` para `under_review`, com `actor_id` do pagador e o `receipt_id`. `rejected` não muda o valor e não gera evento.
- **Notifica:** `approved` gera `payment_received` para o recebedor e `charge_paid` para o pagador. `under_review` gera `receipt_needs_review`. `rejected` não notifica, porque o pagador vê o motivo na resposta.
- **Tempo limite, tentativas e modelo:** definidos em `docs/comprovantes-ia.md`.
- **Origem:** RF78 a RF83, RN32, RN80, RN81, RN86 a RN92, RF104.

### `send-push` (fatia 7)

- **Autenticação:** chave interna (`INTERNAL_FUNCTION_KEY`), no cabeçalho `x-internal-key`, como a `storage-cleanup`. Nunca chamada pelo app. Quem chama é o `pg_net`, a pedido de `emit_notification`, depois do *commit* (ADR 0020).
- **Corpo:** `{ "notification_id": "<uuid>" }`.
- **Erros:** `NOT_AUTHENTICATED` (401), `INVALID_INPUT` (422, corpo sem `uuid`), `NOT_FOUND` (404).
- **Efeitos:** lê a notificação e os tokens do usuário com a chave de serviço e envia uma mensagem por token pela API HTTP v1 do FCM, com a credencial `FCM_SERVICE_ACCOUNT`. Com ao menos um envio aceito, grava `push_sent_at`. Apaga o token que o FCM recusa como inválido (`UNREGISTERED`, ou `INVALID_ARGUMENT` sobre o token). Outras falhas ficam no log, não apagam token e não desfazem o histórico. A preferência já foi conferida por `emit_notification`: esta função não a lê de novo (decisão de 30/11/2026).
- **Mensagem:** `notification` com o `title` e o `body` da linha; `data` com `notification_id`, `type` e `data` (o `jsonb` da linha, em texto); `android.notification.channel_id` = `voleiin` e prioridade alta.
- **Tempo:** o token de acesso do Google é guardado na memória da instância até perto de vencer. O endereço do FCM e o do token vêm de variáveis com o padrão do Google, para os testes usarem um dublê (`setup.md`, 5.2), como o da Claude API na fatia 6.
- **Retorno (HTTP 200):** `{ "sent", "failed", "tokens_removed" }`. `sent` conta as mensagens aceitas pelo FCM; `failed`, todas as outras, inclusive as dos tokens apagados (research R9 de `specs/012-notificacoes-etapa-a`). Usuário sem token devolve tudo zero.
- **Erro interno** (credencial ausente ou inválida, falha do banco ou do Google): `INTERNAL_ERROR` (500), como a `storage-cleanup`, com o log sem dado pessoal.
- **Origem:** RF88, RN110.

### `storage-cleanup` (fatia 6)

- **Autenticação:** chave interna (`INTERNAL_FUNCTION_KEY`, `setup.md`, 5.2), no cabeçalho `x-internal-key`. Chamada por `pg_cron` uma vez por dia, às 4h de `America/Fortaleza`, via `pg_net`, com a chave e o endereço do projeto lidos do Vault (`internal_function_key` e `project_url`, `setup.md`, 5.2).
- **Erros:** `NOT_AUTHENTICATED`.
- **Efeitos:** apaga os arquivos pela API do Storage, para que não fiquem órfãos:
  - comprovantes decididos há mais de 30 dias, gravando `file_deleted_at` e deixando `storage_path` nulo (RN91, RN92);
  - arquivos em `receipts` sem registro há mais de 24 horas;
  - fotos em `avatars` que nenhum perfil ou grupo não arquivado referencia (troca de foto, grupo arquivado, conta anonimizada), enviadas há mais de 24 horas.
- **Falha no meio:** o arquivo é apagado antes de `mark_receipts_file_deleted`. Se a gravação falhar, a próxima execução repete as duas sem erro: apagar um arquivo que não existe não falha.
- **Retorno:** `{ "receipts_deleted", "orphans_deleted", "photos_deleted" }`.
- **Origem:** RF87, RN91, RN92, `modelo-dados.md` (seção 7).

## 9. Acesso direto do app

**Escrita direta**, permitida pelo RLS (`modelo-dados.md`, seção 8):

| Tabela ou serviço | O que o app faz | Erros | Origem |
|-------------------|-----------------|-------|--------|
| `profiles` | Edita `name`, `nickname`, `photo_path` da própria linha (fatia 2) | Constraints | RF08, RF09, RF12 |
| `profile_private` | Edita telefone, visibilidade e chave Pix da própria linha (fatia 2). A linha já existe, criada com o perfil | `PIX_KEY_IN_USE` (*trigger*), constraints | RF10 a RF12, RN105 |
| `terms_acceptances` | Insere o próprio aceite, uma linha por documento, só na versão vigente (fatia 2) | Constraints, `42501` com versão que não é a vigente | RF105 |
| `device_tokens` | Apaga os próprios tokens (logout, fatia 7). O registro é por `register_device_token` (seção 11) | — | RF07, RF88 |
| `notification_preferences` | Liga e desliga categorias, gravando `(user_id, category, enabled)` em dois passos: `insert` com `on conflict do nothing` e depois `update` de `enabled`. O `upsert` do PostgREST (`merge-duplicates`) regrava `user_id` e `category` no conflito e é recusado (`42501`), porque o `update` liberado é só o de `enabled` (`rls-matriz.md`, fatia 7; decisão de 30/11/2026) (fatia 7) | Constraints | RF98 |
| `notifications` | Grava só `read_at`. A *trigger* troca o valor enviado por `now()` e não desfaz a leitura (`modelo-dados.md`, 4.5) | — | RF99 |
| Storage | Envia fotos e comprovantes, conforme as políticas e limites da seção 7 do `modelo-dados.md`. A foto do grupo é enviada pelo admin antes de `update_group` (fatia 3) | Erros do Storage | RF09, RF14, RF18, RF78 |
| Supabase Auth | Cadastro, login (e-mail e Google), confirmação, recuperação e troca de e-mail por código de 6 dígitos (`verifyOTP`, ADR 0017), troca de senha e logout | Erros do Auth (`docs/copy.md`) | RF01 a RF07, RF106 a RF108 |

**Leitura:** o app lê as tabelas por `select`, limitado pelo RLS e, em `games`, sem a coluna `invite_code`, que chega por `get_game_invite` (fatia 8), e assina o Realtime nas tabelas do `stacks.md` (seção 4.1). Consultas de leitura não têm contrato próprio, salvo os totais de RF75 e RF76, que somam `charges` por `status`, o rateio de RF73 e RF74 e a função abaixo.

### `current_terms_versions()` (fatia 2)

- **Retorno:** `table (document legal_document, version text)`, uma linha por documento. Na fatia 2, `terms_of_use` e `privacy_policy`, ambos na versão `1.0`.
- **Permissão:** `authenticated`. Não lê tabela nem depende de quem chama: é `sql`, `immutable` e `security invoker`, com as versões escritas no corpo.
- **Erros:** nenhum.
- **Uso:** o roteador compara com a última versão aceita de cada documento em `terms_acceptances` e manda para `/terms` se faltar alguma (RF105, `arquitetura-app.md`, seção 9). A política de inserção de `terms_acceptances` usa a mesma função (`rls-matriz.md`, fatia 2).
- **Para mudar uma versão:** uma migração nova recria a função com o valor novo. Na próxima abertura, todo mundo que aceitou a versão anterior vê o aceite de novo, em qualquer versão do app.

## 10. Decisões registradas com estes contratos

| Decisão | Registrada em |
|---------|---------------|
| O admin não remove a si mesmo da lista | RN58 |
| Ao trocar de recebedor, quem já tem valor ativo no jogo não ganha outro | RN31 |
| Na edição, o novo início também precisa estar no futuro | RN33 |
| A prévia do convite de jogo mostra os dados e a lista de participantes a quem tem o código e está logado | RN107, `stacks.md` (seção 12) |
| A conclusão e o rateio são função SQL, testada em pgTAP | `stacks.md` (seções 4.1 e 11) |
| A chave Pix do recebedor é visível aos participantes desde a criação do jogo | RN102, RF45, `stacks.md` (seção 12) |
| Uma falha da Claude API manda o comprovante para Em análise e não conta como leitura | RN86, `stacks.md` (seção 6.1) |
| O admin do grupo vê nome e foto de quem tem solicitação pendente no grupo | RN107, `rls-matriz.md` (fatia 3) |
| A prévia do convite de grupo diz se quem chama já tem solicitação pendente | `preview-invite`, `docs/ui/telas.md` (6.3) |
| O nome do grupo dos jogos vem de `get_game_groups`, sem abrir `groups` a quem não é membro | `get_game_groups`, `rls-matriz.md` (fatia 4) |
| Quem volta à lista de espera vai para o fim da ordem | `join_waitlist` |
| Na RN16, ser recebedor é conferido antes de ser o único admin | `leave_group`, `docs/ui/telas.md` (7.8) |
| Quem não pode ver o grupo recebe `NOT_FOUND` ao criar jogo nele, e não `NOT_A_MEMBER` | `create_game`, seção 1 |
| Todo membro vê e compartilha o código do grupo; só os admins o regeneram e desativam | RN11, `docs/ui/telas.md` (6.5) |
| A exclusão de conta é bloqueada por jogo não concluído que pode gerar valor (`unfinished_game`) | RN103, `delete_account` |
| Conta excluída nunca volta a dever | RN31, RN85, RN104, `revert_charge`, `change_receiver` |
| Só o código do Pix (EndToEnd) vale como ID da transação | RN88, `docs/comprovantes-ia.md` |
| Recebedor com um nome só confere pela chave | RN88 |
| A conferência da RN88 roda no SQL, e as Edge Functions chamam funções de `public` abertas só a `service_role` | ADR 0019 |
| A observação do recebedor tem até 200 caracteres e não vai para `charge_events` nem para a notificação | `review_receipt` |
| O código de convite continua com 12 caracteres base62, com diferença entre maiúsculas e minúsculas | `modelo-dados.md` (seção 9), `docs/ui/telas.md` (6.3) |
| Um acontecimento gera no máximo uma notificação por pessoa | RN110, seção 5 |
| A preferência de notificação é por categoria e vale só para o push | RF98, RN110, `modelo-dados.md` (seção 3) |
| O lembrete vai a quem está na lista em qualquer momento da janela de 2 horas | RN111, seção 11 |
| O push sai pelo `pg_net` depois do *commit*, chamado por `emit_notification` | ADR 0020 |
| Só quem está na lista e os admins do jogo leem o código do jogo, por `get_game_invite`; `authenticated` perde a leitura da coluna `games.invite_code` | RN55, `get_game_invite`, `rls-matriz.md` (fatia 8) |
| Para o membro do grupo, o código mandado a `join_game` e `join_waitlist` é ignorado; para os outros, o código errado é `INVITE_INVALID` | `join_game` |
| Quem está na espera entra na lista sem código, também depois de um código novo | RN50, `join_game` |
| A `preview-invite` procura o código só no tipo pedido | `preview-invite` |

## 11. Notificações (fatia 7)

Decisões de 30/11/2026. A fatia 7 roda em duas etapas (`plano-implementacao.md`, fatia 7): a **A** entrega os textos, o push, os tokens, as preferências e o sino; a **B**, os lembretes, a cobrança diária e a lista em texto.

### `emit_notification(p_type, p_user_id, p_data)`, versão final (etapa A)

Mesma assinatura e mesmo retorno da fatia 1, no esquema `private`. Passos, na transação de quem chama:

1. Se a conta de `p_user_id` foi excluída (`deleted_at` preenchido), não grava nada e devolve nulo (RN104, RN110).
2. Monta `title` e `body` com `notification_content` (seção 7) e grava a linha em `notifications`.
3. Se a categoria do tipo está ativa para o usuário (sem linha em `notification_preferences` = ativa) e ele tem ao menos um token, chama `request_send_push(id)`. Senão, a linha fica com `push_sent_at` nulo.
4. Devolve o `id`.

- Como o `pg_net` só envia o que foi confirmado, uma transação desfeita não deixa nem a linha nem o push (ADR 0020). O histórico sempre vem antes do push (RN110).
- Os textos, com os formatos de dinheiro, data e hora em `America/Fortaleza` iguais aos do app (`docs/copy.md`, seção 3), ficam em funções SQL no esquema `private`: `format_cents`, `format_short_date` e `format_time`.

### `register_device_token(p_token text, p_platform device_platform)` (etapa A)

- **Quem:** usuário logado, com a conta ativa.
- **Erros:** `NOT_AUTHENTICATED`, `INVALID_INPUT` (token vazio ou com mais de 4.096 caracteres).
- **Efeitos:** grava o token para quem chama, com `updated_at = now()`. Se o token já existe, de quem chama ou de outra conta, a linha passa a ser de quem chama: é o mesmo aparelho, com outra pessoa logada, e a conta anterior não deve mais receber push nele.
- **Retorno:** nada (`void`).
- **Uso:** o app chama depois do login, a cada abertura com sessão e quando o FCM troca o token (`docs/ui/telas.md`, 10.6). No logout, o app apaga a própria linha direto (seção 9) antes de encerrar a sessão.
- **Origem:** RF07, RF88.

### `send_game_reminders()` (etapa B)

Roda a cada 5 minutos. Para cada jogo `open` ou `confirmed`, e sem repetir o que já está em `scheduled_notifications_log` (RN111):

| Tipo | Quando (`now()`) | Para quem | `scheduled_for` |
|------|------------------|-----------|-----------------|
| `reminder_cancellation_deadline` | `cancellation_deadline − 2h <= now() < cancellation_deadline` | Passagens `active` (RN112) | `cancellation_deadline` |
| `reminder_game_start` | `starts_at − 2h <= now() < starts_at` | Passagens `active` (RN112) | `starts_at` |
| `reminder_complete_game` | `ends_at <= now() < ends_at + 1h` | Admins do jogo | `ends_at` |

- A linha do log e a notificação são gravadas juntas. O índice único do log (`modelo-dados.md`, 4.5) decide quem já recebeu: `insert ... on conflict do nothing`, e só as linhas inseridas geram notificação. Duas execuções simultâneas não mandam dois avisos.
- Quem entra na lista depois da marca das 2 horas recebe na rodada seguinte (RN111). Quem saiu antes da rodada não recebe.
- Um horário alterado por `update_game` muda o `scheduled_for` e gera um lembrete novo, se a janela nova estiver aberta (RN111).
- **Dados:** `{ "game_id", "group_name", "location_name", "starts_at", "scheduled_for" }`.
- **Retorno:** o número de notificações criadas (`integer`), para os testes.

### `send_charge_reminders()` (etapa B)

Roda às 9h e às 20h de `America/Fortaleza` (12:00 e 23:00 UTC, já que o fuso não tem horário de verão, ADR 0007).

- Uma notificação `charge_reminder` por usuário com conta ativa e ao menos um valor `pending` como pagador (RN113). `under_review`, `paid` e `waived` não entram.
- **`scheduled_for`:** a hora cheia da execução em `America/Fortaleza`, levada a UTC. O log impede a segunda cobrança do mesmo horário, inclusive numa execução repetida.
- **Dados:** `{ "total_cents", "games_count" }`, com a soma dos valores `pending` e o número de jogos distintos deles.
- **Retorno:** o número de notificações criadas (`integer`).

### Agendamento (etapa B)

Pelo `pg_cron`, criado por migração, como `auto_complete_due_games`: `send_game_reminders()` com `*/5 * * * *`, e `send_charge_reminders()` com `0 12 * * *` e `0 23 * * *`, em duas tarefas.
