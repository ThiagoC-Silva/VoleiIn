# 0020. O push sai pelo `pg_net`, pedido por `emit_notification`

- **Status:** Aceito
- **Data:** 2026-11-30

## Contexto
Desde a fatia 1, toda função que gera um evento chama `private.emit_notification` dentro da sua transação (`plano-implementacao.md`, decisão 2). A fatia 7 precisa transformar cada linha de `notifications` num push pelo FCM, que só a Edge Function `send-push` pode enviar, porque a credencial do Google não entra no banco. A RN110 exige o histórico antes do push, e um evento desfeito (a transação falhou depois de chamar `emit_notification`) não pode gerar push. O projeto já chama Edge Functions pelo `pg_net`, com a chave interna e o endereço guardados no Vault (`storage-cleanup`, fatia 6).

## Decisão
- `emit_notification` grava a linha e, se a categoria está ativa e o usuário tem token, chama `private.request_send_push(id)`, que põe na fila do `pg_net` um `POST` para `send-push` com `{ "notification_id" }` e o cabeçalho `x-internal-key`, lidos do Vault (`internal_function_key` e `project_url`).
- O `pg_net` só processa os pedidos de transações confirmadas. Assim, o push sai depois do *commit*, e um *rollback* leva junto a linha e o pedido.
- A preferência e a existência de token são conferidas no SQL, antes de pedir o envio, para não gastar invocação da Edge Function à toa. `send-push` não confere a preferência de novo.
- `send-push` é uma Edge Function com a chave interna, como a `storage-cleanup`, e usa a chave de serviço para ler a notificação e os tokens e gravar `push_sent_at` (ADR 0019).

## Alternativas descartadas
- **Webhook do banco (*trigger* em `notifications`)**: também usa o `pg_net`, mas esconde a chamada fora das funções testadas e dispara mesmo quando a preferência está desligada.
- **A Edge Function lê uma fila periodicamente (`pg_cron`)**: atrasa o push em até um minuto e gasta invocações sem nada a enviar.
- **O app manda o push:** a credencial do FCM iria para o aparelho.

## Consequências
- Os testes pgTAP conferem o pedido na fila do `pg_net` (`net.http_request_queue`) sem rede. O envio real é testado em Deno, com o FCM simulado, e no celular (M11).
- Uma conclusão com muitos pagadores gera um pedido por pessoa. No volume do app (dezenas por jogo), cabe na cota grátis de invocações.
- Se o Vault não tiver a chave ou o endereço, o pedido falha no `pg_net` e fica no log (`net._http_response`), sem desfazer o histórico. Os dois segredos já estão no Vault da produção desde a fatia 6 (`setup.md`, 9.14), e a sessão de validação da etapa A confere o caminho com um push real.
