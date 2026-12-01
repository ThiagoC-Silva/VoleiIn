# Research: Notificações, etapa A (fatia 7)

Escolhas de implementação que só interpretam os documentos. Nenhuma muda regra, contrato ou resultado esperado.

## R1. Esquema, RLS e Realtime (migração `notifications_rls`)

- **Decisão:** cria o enum `notification_category` (`modelo-dados.md`, seção 3) e troca a coluna de `notification_preferences`: tira a PK `(user_id, type)` e a coluna `type`, acrescenta `category notification_category not null` e a PK `(user_id, category)`. A tabela nunca recebeu linha (sem política de escrita até a fatia 6), na produção também: a troca não precisa de conversão de dados.
- **Privilégios e políticas:** exatamente os da `rls-matriz.md`, fatia 7, com `(select auth.uid())` e `private.is_active_account` nas escritas. O `upsert` da preferência (`insert ... on conflict (user_id, category) do update set enabled`) usa o `insert` das três colunas, o `update` de `enabled` e o `select` para achar o conflito.
- **Realtime:** `alter publication supabase_realtime add table public.notifications`, como os jogos na fatia 4.
- **B37:** sai do `base_triggers.test.sql`, porque conferia o texto provisório da fatia 1. O EN01 o substitui (`testes-referencia.md`, seção 15).

## R2. Formatos

- **Decisão:** `private.format_cents(bigint)`, `immutable`: reais e centavos por divisão inteira, o milhar com `regexp_replace` (lookahead de grupos de três dígitos) e `R$` + U+00A0. Valor negativo levanta erro, como no app (`docs/copy.md`, seção 3): nenhum texto de notificação o usa.
- `private.format_time(timestamptz)` e `private.format_short_date(timestamptz)`, `stable`: `at time zone 'America/Fortaleza'`, `to_char` com `HH24:MI` e `DD/MM`, e o dia da semana por uma lista fixa indexada por `extract(dow)`, sem depender do `lc_time` do servidor (o mesmo motivo do app não usar o `intl`).

## R3. Categoria

- **Decisão:** `private.notification_category(notification_type)`, `language sql immutable`, com um `case` que repete a tabela do `modelo-dados.md` (seção 3). Sem `else`: um tipo novo devolve nulo, e o NC01 quebra.

## R4. Textos

- **Decisão:** `private.notification_content(p_type, p_user_id, p_data, out title text, out body text)`, `stable security definer`. O título de jogo é `location_name · format_short_date(starts_at)`; o de grupo, `group_name`; o da cobrança, `Valores a pagar`.
- **`{nome}`**, sempre `profiles.display_name` (já "Usuário removido" na conta anonimizada):
  - `group_join_requested`: o `user_id` de `group_join_requests` pelo `request_id`;
  - `charge_created` de `receiver_change`, `charge_paid` e `charge_back_to_pending`: o `receiver_id` do valor pelo `charge_id`, que é o recebedor do valor no momento da gravação;
  - `receiver_changed`: o `new_receiver_id`;
  - `receipt_needs_review` e `payment_received`: o `payer_id`.
  - Sem linha (dado inconsistente), "Usuário removido", para a notificação não derrubar a transação de quem chama com um `body` nulo.
- **`receiver_changed`:** a variante sai de `p_user_id` comparado com `new_receiver_id` e depois com `old_receiver_id`, na ordem do `docs/copy.md` (11.1).
- **`charge_created` sem `origin`** (nenhuma função grava assim depois desta etapa) usa a variante de `completion`.

## R5. `emit_notification` e `request_send_push`

- **Decisão:** os passos da seção 11 do contrato, na ordem: conta excluída devolve nulo sem gravar; grava com `notification_content`; pede o push só sem linha `enabled = false` da categoria e com ao menos um `device_tokens`.
- `private.request_send_push(uuid)` repete a `request_storage_cleanup`: lê `project_url` e `internal_function_key` do Vault e chama `net.http_post` em `<project_url>/functions/v1/send-push`, com `{ "notification_id" }`, o cabeçalho `x-internal-key` e 30 s de limite. Sem um dos segredos, só avisa (`raise warning`) e devolve nulo: o histórico fica (ADR 0020, consequências).
- Nos testes pgTAP, os segredos vêm do `seed.sql`; o arquivo os cria dentro da transação se faltarem, para não depender da ordem do *reset*.

## R6. `read_at`

- **Decisão:** *trigger* `notifications_read_at`, `before update of read_at`, com `new.read_at := coalesce(old.read_at, now())`. Só dispara quando o `update` cita a coluna: a gravação de `push_sent_at` pela `send-push` não marca a notificação como lida.

## R7. Um aviso por pessoa

- **`complete_game_core`:** o laço do `game_completed` pula quem é pagador de algum valor do jogo, que acabaram de ser criados todos nesta conclusão. O admin que conclui continua de fora na manual. O `charge_created` ganha `"origin": "completion"`.
- **`change_receiver`:** com valor novo para o antigo recebedor, ele sai do laço do `receiver_changed` e recebe só o `charge_created`, com `"origin": "receiver_change"`. O resto da função é o da fatia 6, etapa C, sem mudança.

## R8. `register_device_token`

- **Decisão:** em `public`, `security definer`, com `private.require_uid` (que já recusa a conta excluída, TK05). `INVALID_INPUT` para token nulo, só com espaços ou com mais de 4.096 caracteres, ou plataforma nula. Grava com `insert ... on conflict (token) do update set user_id, platform, updated_at = now()`: o mesmo aparelho com outra pessoa logada passa a ser dela (TK02). `execute` só para `authenticated`.

## R9. `send-push`

- **Arquivos:** `send-push/handler.ts` (o fluxo), `send-push/fcm.ts` (conta de serviço, token de acesso e envio) e `send-push/index.ts` (lê o ambiente). `verify_jwt = false` no `config.toml`, como a `storage-cleanup`.
- **Ordem:** chave interna (401) → corpo com `notification_id` em formato `uuid` (422) → notificação pela chave de serviço (404) → tokens do usuário (sem token, tudo zero, sem chamar o Google) → token de acesso → um envio por token, em paralelo → apaga os tokens inválidos → grava `push_sent_at` com ao menos um envio aceito.
- **Token de acesso:** JWT RS256 assinado com a `private_key` da conta de serviço pelo WebCrypto (escopo `https://www.googleapis.com/auth/firebase.messaging`, `aud` = endereço do token), trocado no `GOOGLE_TOKEN_URL`. Fica na memória do *handler* até 5 minutos antes de vencer.
- **Token inválido:** `UNREGISTERED` no `errorCode` dos `details`, ou `INVALID_ARGUMENT` com violação do campo `message.token` ou mensagem sobre o *registration token*. Outros erros ficam no log, sem o token.
- **Contagens:** `sent` são as mensagens aceitas; `failed`, todas as outras, inclusive as dos tokens apagados, que também entram em `tokens_removed`. Assim `sent + failed` é sempre o número de aparelhos (o contrato não fixava; registrado na seção 8 do `contratos-api.md`).
- **Erros internos** (credencial ausente, falha do banco ou do Google): `INTERNAL_ERROR` (500), como a `storage-cleanup`, e o log sem dado pessoal.

## R10. Testes da `send-push`

- **Decisão:** `supabase/functions/_tests/send_push.test.ts`, como diz o `testes-referencia.md` (15.3), com as contas e o jogo de `process-receipt/test_support.ts`. O dublê do FCM fica em `_tests/fcm_stub.ts` e responde pelo prefixo do token: `unregistered-` (404, `UNREGISTERED`), `invalid-` (400, `INVALID_ARGUMENT` em `message.token`), `fail-` (500); os outros, 200. Guarda as mensagens recebidas e as mostra em `GET /_received`.
- **SP01 a SP05** rodam o *handler* no processo do teste, com o dublê no mesmo processo, como a `storage-cleanup` (research R8 de `specs/011-pagamentos-etapa-c`): não dependem do Edge Runtime.
- **SP06** precisa do caminho real (`pg_net` → gateway → Edge Runtime → dublê) e roda contra o `supabase functions serve` do `scripts/functions-serve-stub.sh`, que passa a subir também o dublê do FCM, com uma conta de serviço falsa gerada na hora e a `INTERNAL_FUNCTION_KEY` local. O teste roda só com `FCM_STUB_URL` definida (o endereço do dublê no host); sem ela, fica ignorado. O CI sobe o script em segundo plano antes do `deno test` e define a variável.

## R11. Seed

- **Decisão:** um bloco no fim do `seed.sql` grava, por `emit_notification`, notificações da Ana e do Bruno das quatro primeiras categorias (`groups`, `games`, `game_reminders`, `completion`), com os grupos e jogos do seed, espalha o `created_at` nas últimas horas e marca parte como lida. O Bruno ganha `(charge_reminder, false)`. As notificações que as funções chamadas pelo seed já emitem ficam, agora com o texto final.

## R12. Gravação da preferência (sessão 3)

- **Achado:** o `upsert` do PostgREST (`Prefer: resolution=merge-duplicates`) monta `on conflict do update set user_id = ..., category = ..., enabled = ...`, com todas as colunas do corpo, e é recusado (`42501`), porque a `rls-matriz.md` libera o `update` só de `enabled`. O NR05 usou `do update set enabled` escrito à mão e não pegou isso.
- **Decisão:** manter o privilégio da matriz e gravar em dois passos: `insert` com `on conflict do nothing` (`ignoreDuplicates`) e depois `update` de `enabled`. Toda falha volta o interruptor, e o estado do banco fica certo em qualquer ponto em que a sequência pare. Conferido pelo PostgREST no banco local, como o Bruno, e no L28. `contratos-api.md`, seção 9, atualizado.
- **Alternativa recusada:** liberar o `update` de `user_id` e `category`. Funcionaria com uma chamada, porque o RLS segura o `user_id`, mas abriria privilégio além do que a matriz pede.

## R13. Permissão, token e canal no app (sessão 3)

- **Uma vez por instalação, sem guardar nada:** o `firebase_messaging` não diz se o pedido já foi feito. O `MainActivity` responde no canal `br.com.voleiin/notifications` (`state`) o nível da API, `areNotificationsEnabled`, `POST_NOTIFICATIONS` concedida e `shouldShowRequestPermissionRationale`. O pedido automático só acontece na API 33+, sem a permissão e sem a explicação, o que vale antes do primeiro pedido (e depois da recusa de vez, quando o pedido volta sem aparecer). Uma marca em memória evita repetir na mesma abertura. Depois de um pedido, a explicação presente é "negada" (o pedido ainda aparece), e ausente é "negada de vez" (`telas.md`, 10.4 e 10.6).
- **Token:** o `firebase_messaging` 17 marcou o `getToken` como obsoleto, em favor do `register()` e do FID. A `send-push` envia para o token de registro (`message.token` da API HTTP v1), e o app continua com o `getToken`, com o `ignore` comentado. Trocar para o FID mudaria o servidor e fica fora da etapa.
- **Camadas:** `core/push/push_messaging.dart` esconde o Firebase, as notificações locais e o canal nativo atrás de `PushMessaging`, trocada por um dublê nos testes. Sem o Firebase iniciado (testes de integração), não faz nada. O `PushListener`, acima do roteador, registra o token com sessão e a cada troca, cria o canal `voleiin` e abre a rota do push. O push que abre o app fechado espera a conferência dos termos.
- **Ponto do sino e Realtime:** o primeiro L27 falhou porque a notificação chegou entre a contagem e a confirmação da assinatura. O repositório passa a avisar também quando a assinatura fica pronta, e o provider do sino relê a contagem sem refazer a assinatura (`arquitetura-app.md`, seção 6).

## R14. Preferências gravadas uma de cada vez (sessão 4)

- **Achado:** o L28 falhou uma vez na API 36. A gravação da preferência tem dois passos (R12: o `upsert` que só cria a linha e o `update` de `enabled`), e o interruptor muda na hora, sem esperar o servidor. Dois toques seguidos mandavam as duas gravações ao mesmo tempo, e o `update` do primeiro podia chegar depois do segundo: a tela mostrava ligada, e o servidor ficava desligado.
- **Decisão:** o `NotificationPrefsNotifier` encadeia as gravações, e a próxima só sai depois da anterior, com erro ou sem. Na falha, a categoria volta à posição anterior só se nenhum toque mais novo a mudou. A fila vive com a tela (o provider é `autoDispose`): sair e voltar no mesmo instante ainda pode ler antes da última gravação, o que não muda o que fica gravado.
- **Teste:** o S92 ganhou "dois toques seguidos, o servidor fica com o último", com o dublê respondendo sempre à gravação mais nova antes das outras. Falhou antes da correção (servidor desligado, tela ligada) e passa depois.
