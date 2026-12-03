# Testes contra o Supabase local

Testes Deno que falam com o Supabase de pé (`docs/arquitetura-app.md`, seção 14.4), com as contas e
os grupos do seed (`docs/setup.md`, seção 8):

- `avatars_test.ts`: fotos no bucket `avatars` (A01 a A13);
- `concurrency/`: chamadas simultâneas por clientes separados, cada uma numa conexão própria do
  banco (C13 e C15 na fatia 3, research R4 de `specs/002-grupos`; C01 a C07 e C16 na fatia 4 (etapas
  A a C), com as contas `conc-00` a `conc-26`, research R7 de `specs/003-jogo-etapa-a`; C08 na fatia
  5, que dispara `auto_complete_due_games` por uma conexão de `postgres`, com `SUPABASE_DB_URL` e,
  sem ela, o banco local, research R6 de `specs/006-conclusao-etapa-a`; C09 na fatia 6, com a
  isenção e a marcação de pagamento, research R7 de `specs/009-pagamentos-etapa-a`; C10 a C12 e C18
  na etapa B da fatia 6, com a `record_receipt` e a `review_receipt`; C17 na etapa C, com uma conta
  `c17-*` nova por repetição, que se exclui enquanto vira recebedora; C19 na etapa B da fatia 7, com
  duas rodadas de `send_game_reminders` por duas conexões de `postgres`, research R6 de
  `specs/013-notificacoes-etapa-b`; C20 na fatia 8, com a regeneração do código de um avulso e a
  entrada com o código antigo, research R7 de `specs/014-convites`);
- `realtime_invite.test.ts`: o evento de `games` no Realtime chega sem `invite_code` (RT01, fatia
  8). Espera a mensagem de sistema de que a assinatura ficou pronta no banco, que logo depois de um
  `db reset` leva uns 10 s, e devolve ao Quinta Aberto o código do seed, `JogoAberto01`;
- `receipts_test.ts`: o bucket `receipts` (RS06 a RS08);
- `send_push.test.ts`: a `send-push` (SP01 a SP06, research R10 de
  `specs/012-notificacoes-etapa-a`). SP01 a SP05 rodam o handler no processo do teste, com o dublê
  do FCM (`fcm_stub.ts`) também aqui. O SP06 confere o caminho `pg_net` → gateway → Edge Runtime →
  dublê e só roda com `FCM_STUB_URL=http://127.0.0.1:54398` e o `scripts/functions-serve-stub.sh` de
  pé; sem a variável, fica ignorado.

Os testes da etapa B da fatia 6 usam as contas `rcpt-*@voleiin.test`, criadas por
`process-receipt/test_support.ts` se faltarem, e um jogo concluído novo por cenário (research R10 de
`specs/010-pagamentos-etapa-b`). Antes de cada exemplo do conjunto fixo, os comprovantes ainda
ativos dessas contas viram recusados, para liberar os IDs de transação.

```bash
# em supabase/functions/
eval "$(supabase status -o env | grep -E '^(API_URL|PUBLISHABLE_KEY|SECRET_KEY|JWT_SECRET)=')"
SUPABASE_URL="$API_URL" SUPABASE_PUBLISHABLE_KEY="$PUBLISHABLE_KEY" \
  SUPABASE_SECRET_KEY="$SECRET_KEY" SUPABASE_JWT_SECRET="$JWT_SECRET" \
  deno test --allow-net --allow-env --allow-read
```

A chave secreta e o `JWT_SECRET` são os do Supabase **local**, que o CLI gera para todo projeto. A
concorrência dos jogos cria as próprias contas de teste e as usa com tokens assinados com o
`JWT_SECRET`, sem login por senha: o Auth local aceita só 30 logins a cada 5 minutos. Os jogos e o
grupo "Concorrência" dessas contas ficam no banco até o próximo `supabase db reset`.

Os testes das Edge Functions ficam na pasta de cada uma (`preview-invite/index_test.ts`,
`process-receipt/index_test.ts`, `storage-cleanup/index_test.ts`) e rodam com o mesmo comando. A
`preview-invite` é chamada pelo gateway e precisa do Edge Runtime de pé (o do `supabase start` ou um
`supabase functions serve`). Depois de mudar o código dela, o Edge Runtime do `supabase start` pode
continuar servindo a versão anterior até `docker restart supabase_edge_runtime_VoleiIn` (ou um
`supabase db reset`), como aconteceu na fatia 8. A `process-receipt` roda no próprio processo do teste, com a Claude API
simulada por um servidor local (research R7 de `specs/010-pagamentos-etapa-b`), e a
`storage-cleanup` também, com uma chave interna só do teste (research R8 de
`specs/011-pagamentos-etapa-c`).

`claude_stub.ts` não é teste: é o dublê da Claude API do `supabase functions serve` dos fluxos L24 e
L25 no emulador, que `scripts/functions-serve-stub.sh` sobe (`docs/setup.md`, seção 3). Ele responde
pela imagem enviada, as duas de `app/integration_test/receipts_flow_test.dart`. `fcm_stub.ts` também
não: é o dublê do FCM e do token do Google, que responde pelo prefixo do token do aparelho
(`unregistered-`, `invalid-`, `fail-`) e que o mesmo script sobe para o SP06 e os fluxos da fatia 7.

**Com a API real** (`docs/comprovantes-ia.md`, seções 7 e 9), à parte e fora do CI, porque gasta
crédito: com as mesmas variáveis, `deno task receipts:live <modelo>`, que lê a `ANTHROPIC_API_KEY`
do `supabase/functions/.env`.
