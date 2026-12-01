# Research: Notificações, etapa B (fatia 7)

Escolhas de implementação que só interpretam os documentos. Nenhuma muda regra, contrato ou resultado esperado.

## R1. Onde ficam as funções (migração `create_scheduled_notifications`)

- **Decisão:** `public.send_game_reminders()` e `public.send_charge_reminders()`, `security definer`, `set search_path = ''`, com `revoke execute ... from public, anon, authenticated`, como `auto_complete_due_games` (fatia 5). O `pg_cron` roda como `postgres`. A `rls-matriz.md` (fatia 7) prevê essa forma, e o B06d confere que as duas existem e que o app não as executa.
- **Tabela:** `scheduled_notifications_log` não muda. O índice único `nulls not distinct (type, user_id, game_id, scheduled_for)` existe desde a fatia 1, e a tabela segue sem privilégio e sem política.

## R2. `send_game_reminders()`

- **Decisão:** uma consulta só monta os candidatos das três janelas do contrato (`docs/contratos-api.md`, seção 11), com `now()` do servidor (RN02):
  - prazo: passagens `active` de jogos `open` ou `confirmed`, com `cancellation_deadline − 2h <= now() < cancellation_deadline`;
  - início: as mesmas passagens, com `starts_at − 2h <= now() < starts_at`;
  - fim: `game_admins` dos jogos `open` ou `confirmed`, com `ends_at <= now() < ends_at + 1h`.
- Os candidatos vão para o log com `insert ... on conflict do nothing returning`. Só as linhas inseridas viram notificação, por `private.emit_notification`, na mesma transação, com o `data` do contrato (`game_id`, `group_name`, `location_name`, `starts_at`, `scheduled_for`). O `group_name` fica nulo no jogo avulso.
- **Concorrência:** a segunda rodada que tenta a mesma linha espera a primeira no índice único e, depois do *commit* dela, não insere. Assim nenhum aviso sai duas vezes (C19), sem *lock* explícito.
- **Retorno:** as notificações criadas, ou seja, as chamadas a `emit_notification` que devolvem um `id`. Uma conta excluída fica no log e não conta.
- A ordem de emissão (jogo, tipo, pessoa) é fixa, para os testes e os logs serem repetíveis.

## R3. `send_charge_reminders()`

- **Decisão:** `scheduled_for` = `date_trunc('hour', now() at time zone 'America/Fortaleza') at time zone 'America/Fortaleza'`, a hora cheia da execução em Fortaleza, levada a UTC. Às 12:00 e às 23:00 UTC dá 9h e 20h. Uma execução manual em outra hora usa a hora cheia dela, e o log continua impedindo a repetição no mesmo horário.
- Os totais saem de `charges` com `status = 'pending'`, agrupados por `payer_id`, só de contas com `deleted_at` nulo: `sum(amount_cents)` em `bigint` e `count(distinct game_id)`. O log recebe `(charge_reminder, payer, null, scheduled_for)` com `on conflict do nothing`, e só as linhas inseridas viram notificação, com `{ "total_cents", "games_count" }`.
- A preferência **Cobrança diária** fica com `emit_notification`, que grava a linha e não pede o push (CB03, RN110).

## R4. Agendamento

- **Decisão:** três tarefas do `pg_cron`, criadas pela migração com `cron.schedule`, que substitui a tarefa de mesmo nome:
  - `send-game-reminders`, com `*/5 * * * *`;
  - `send-charge-reminders-morning`, com `0 12 * * *`;
  - `send-charge-reminders-evening`, com `0 23 * * *`.
- Os nomes seguem os de `auto-complete-due-games` e `storage-cleanup`. O LM10 confere o comando e o horário, e não os nomes.

## R5. Testes pgTAP

- **Decisão:** `scheduled_notifications.test.sql` monta a base da seção 15 sem o seed, como a etapa A: apaga, na transação, os jogos, os valores, as notificações e o log do seed, e insere só o Quinta e os personagens.
- Como `now()` fica fixo na transação, os cenários rodam em sequência num arquivo só, cada um com o próprio jogo, horários relativos a `now()` e IDs `…0b01` a `…0b11`. O jogo de um cenário que muda a lista (LM04, LM05) é cancelado no fim dele, para as rodadas seguintes devolverem só o que o cenário espera. O LM05 parte de um jogo novo, já com o primeiro lembrete, porque o do LM04 ficou com outra lista.
- O CB02 limpa as cobranças e grava a linha do Fábio no log de outro horário (11 horas antes). O CB03 dá token ao Fábio e ao Bruno: o pedido de push do Bruno mostra que o caminho existe, e a ausência do pedido do Fábio vem da preferência.
- Os *savepoints* ficam de fora: o *rollback* para um deles apaga a contagem do pgTAP (como o EX12 na fatia 6).

## R6. Concorrência (C19)

- **Decisão:** em `_tests/concurrency/reminders_test.ts`, 50 repetições. Cada uma cria um jogo da `conc-00` com mais duas contas na lista (`newGame`, com o prazo para o dia seguinte), leva o prazo para `now() + 1h` por uma conexão de `postgres` e dispara duas rodadas de `send_game_reminders()` em duas outras conexões, ao mesmo tempo, como o C08.
- O banco local tem outros jogos (o seed e os de outros testes de concorrência) que podem cair numa janela durante o teste. Os lembretes deles, criados no intervalo da corrida, são contados e descontados da soma dos retornos, que precisa dar 3. Cada participante precisa ter exatamente um lembrete do jogo.
- O `pg_cron` local também roda a tarefa a cada 5 minutos. Ele só disputa o jogo do teste se disparar nos milissegundos entre a mudança do prazo e a corrida. Nesse caso o lembrete continua único, mas a soma dos retornos do teste fica menor. O risco é aceito e registrado aqui.
