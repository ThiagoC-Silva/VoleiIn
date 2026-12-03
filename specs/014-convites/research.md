# Research: Convites por link (fatia 8)

Escolhas de implementação que só interpretam os documentos. Nenhuma muda regra, contrato ou resultado esperado.

## R1. A coluna `games.invite_code` sai da leitura (migração `games_invite_code_privilege`)

- **Decisão:** `revoke select on public.games from authenticated` e `grant select (<as 20 colunas da lista da fatia 8>) on public.games to authenticated`, como pede a `rls-matriz.md` (fatia 8). As políticas não mudam.
- **B04:** sai `authenticated games SELECT` da lista de tabela (B04a) e entram as 20 linhas `authenticated games.<coluna> SELECT` na lista de coluna (B04b).
- **Funções `security definer`** que leem `games` (todas as de regra, `can_view_game` e as auxiliares) rodam como o dono e não mudam. Nenhuma função `security invoker` lê `games`.
- **Realtime:** o Realtime monta o registro só com as colunas que o papel de quem assina lê (RT01). Nada muda na publicação.
- **Testes antigos:** os que leem `games` como `authenticated` com `*` passam a listar as colunas (`docs/testes-referencia.md`, seção 16).

## R2. Ordem de acesso de `join_game` e `join_waitlist` (migração `create_game_invite_functions`)

- **Decisão:** uma auxiliar nova, `private.lock_game_for_entry(p_game_id, p_uid, p_invite_code, p_waitlist_enters)`, troca o par `lock_game` + `require_game_access` nas duas funções. Ela bloqueia o jogo (`for update`) e aplica a ordem do contrato:
  1. jogo que não existe: `NOT_FOUND`;
  2. membro do grupo do jogo: passa, e o código é ignorado;
  3. com `p_waitlist_enters` (só `join_game`) e linha na espera com `left_at` nulo: passa;
  4. sem código: `NOT_FOUND` se não vê o jogo (`can_view_game`), `NO_GAME_ACCESS` se vê;
  5. código diferente de `games.invite_code` (comparação exata, com a caixa): `INVITE_INVALID`;
  6. código certo: passa.
- `private.require_game_access`, da fatia 4, sai: só as duas funções a usavam. O resto de `join_game` e `join_waitlist` (estado, lista, efeitos, retorno) não muda.
- **Concorrência (C20):** o código é comparado depois do bloqueio, com a linha bloqueada. A entrada e a regeneração bloqueiam a mesma linha, então a entrada vê o código de antes ou o de depois da troca, nunca um meio-termo.
- **Código vazio:** `''` não é nulo, então segue para o item 5 e recebe `INVITE_INVALID`.

## R3. `regenerate_game_invite`

- **Decisão:** `lock_game` (bloqueia e devolve `NOT_FOUND` a quem não vê o jogo), `require_game_admin` e, depois do papel, `GAME_NOT_OPEN` para o status fora de `open` e `confirmed`. Não confere o início (contrato: aceito depois do início).
- O código novo vem de `private.generate_invite_code()`, como em `create_game` (`insert_game_with_code`), com até 5 tentativas: descarta o código igual ao anterior e tenta de novo numa violação do índice único. Esgotadas, `INTERNAL_ERROR`.
- `security definer`, `execute` só para `authenticated` (B06). Não notifica.

## R4. `get_game_invite`

- **Decisão:** `security definer`, sem bloqueio e sem `stable`, porque chama `require_uid` e `raise_error`, que são voláteis (o `supabase db lint` aponta). Jogo que não existe ou que quem chama não vê: `NOT_FOUND`. Sem passagem `active` e sem ser admin do jogo: `NOT_PARTICIPANT`. Devolve `{ invite_code }` em qualquer status. `execute` só para `authenticated` (B06).

## R5. `preview-invite` para jogos

- **Decisão:** o mesmo *handler*, com `kind` aceito em `group` e `game` (outro valor: `INVALID_INPUT`, Q05). Com `kind: game`, a função lê com a chave de serviço, sem RPC nova (a `rls-matriz.md` não prevê função para a Edge Function):
  1. `games` pelo `invite_code`, comparado exatamente (`eq`), sem filtro de status;
  2. em paralelo: o nome do grupo (`groups.name`, também de grupo arquivado; nulo no avulso), as passagens `active` e `left_after_start` com `display_name` e `photo_path` de `profiles`, ordenadas por `joined_at`, e a linha da espera de quem chama com `left_at` nulo;
  3. as URLs assinadas das fotos dos participantes `active`, por 600 s, como a do grupo, com o mesmo ajuste de endereço do Supabase local.
- `occupied_slots` conta `active` e `left_after_start`; `is_participant` é ter passagem `active`; `participants` traz só as `active`, e fica vazia com o jogo `cancelled` ou `completed`. O corpo tem exatamente as chaves do contrato, sem `invite_code` (Q13).
- A prévia não grava nada (Q12) e registra no log só o `kind`, o `game_id` e o resultado.

## R6. Testes pgTAP (`game_invite.test.sql`)

- **Decisão:** a base da seção 16, sem o seed: na transação, os jogos, os valores e as notificações do seed saem, e entram o Quinta (Ana admin; Bruno e Carla membros), o Diego e o Edu sem grupo, o Sesc (`ConviteSesc1`, limite 3, Ana e Bruno) e o Praia (`ConvitePraia`, avulso da Ana, R$ 40,00, limite 2, Ana), com início daqui a 2 dias.
- Cada cenário roda num *savepoint* com *rollback* no fim, como `games_functions.test.sql`, e volta à base. O número de cada teste vem da sequência do pgTAP, que o *rollback* não desfaz.
- "Começou" e "terminou" mudam as datas como `postgres`. O CV15 conclui com `complete_game(praia, null, '{}')` pela Ana.

## R7. Testes Deno

- **C20**, em `_tests/concurrency/games_test.ts`: cada repetição cria um avulso da `conc-00` (limite 4) e dispara juntos `regenerate_game_invite` pela `conc-00` e `join_game` com o código antigo pela `conc-01`. Aceita só `ok` ou `INVITE_INVALID` na entrada, a regeneração sempre `ok`, e o código lido por `get_game_invite` ao fim é o da regeneração e diferente do antigo.
- **Q05, Q08 a Q13**, em `preview-invite/index_test.ts`, com o seed. O Q12 conta as linhas com a chave secreta, como o Q07.
- **RT01**, em `_tests/realtime_invite.test.ts`: a Carla assina `postgres_changes` de `games` com `id=eq.<Quinta Aberto>`, espera a mensagem de sistema de que a assinatura ficou pronta no banco (o `SUBSCRIBED` do canal vem antes, e logo depois de um `db reset` a diferença chega a 10 s), a Ana regenera, e o evento de `UPDATE` chega em até 10 s, com `status` e sem `invite_code`. No fim, o teste devolve `JogoAberto01` ao jogo com a chave secreta, porque o Q13 e o L32 contam com o código do seed.

## R8. App e página de convite (sessão 3)

- **Link:** `parseInviteUri`, `inviteLink` e `isInviteCodeFormat` em `app/lib/core/links/invite_links.dart`, com a base fixa `https://convite.voleiin.com.br`. O `app_links` fica atrás de `IncomingLinks` (`launchLink` e `openedLinks`), trocado por um dublê no harness e no L30 a L32, como o `PushMessaging`. O fluxo do `app_links` também entrega o link da abertura; `AppLinksIncoming` o tira de `openedLinks` uma vez, porque ele já veio por `launchLink`.
- **Retomada:** `InviteLinkListener`, montado sobre o roteador ao lado do `PushListener`. Com sessão, os termos aceitos e o app aberto, empilha `/j/:code` ou `/g/:code` sobre a tela atual. No link da abertura, sem sessão ou com os termos faltando, guarda o convite em `pendingInviteProvider` (memória) e, quando a sessão e os termos ficam prontos, faz `go('/games')` e, no quadro seguinte, `push` da rota do convite. O provider se limpa quando a sessão passa de um usuário a nenhum, o que cobre o **Sair** do perfil, o dos termos e a exclusão da conta.
- **Rotas:** `/g/:code` e `/j/:code` no nível de cima, fora das abas. `/g/:code` reaproveita `GroupJoinScreen` com `initialCode`: a prévia sai logo ao abrir, e o voltar na etapa 2 aberta pelo link fecha a tela.
- **Prévia e detalhe:** o topo colorido e o trio antes da conclusão saíram do detalhe para `GameHero` e `GameUpcomingTrio`, que a prévia também usa, com o título ao lado do voltar (inviteGame.png). Com os cinco botões redondos do detalhe (o admin na lista: Maps, Convidar, compartilhar e o menu), o vão entre eles passou de 12 para 8, que cabe em 360 dp (gameInvite.png; o S104 apontou o *overflow* de 4 px).
- **Entrada:** a prévia usa o `GameActionsController`, com o código. O sucesso faz `go` para o detalhe, que não volta para a prévia, e o `SnackBar` sai pelo `ScaffoldMessenger` da raiz.
- **Página:** `web/invite.js` exporta as funções puras e `renderInvitePage`, que só mostra e esconde os blocos do `index.html`, onde estão os textos da seção 12.5 do `copy.md`. As fontes e os ícones vêm do Google Fonts, como nas referências. O `assetlinks.json` tem a impressão digital da chave de debug desta máquina; a da outra máquina entra antes do M13 (`docs/setup.md`, 10.1). A CI roda `deno fmt`, `deno lint` e `deno test` em `web/`, no job das Edge Functions.
- **Sem conferência visual da página** nesta sessão: a máquina não tem Chrome. O M13 confere a página publicada.
