# Casos de Teste de Referência

> Decisões de 06/11/2026. Base: `regras-negocio.md`, `modelo-dados.md` e `contratos-api.md`.
> Os resultados esperados vêm das regras, nunca do código. Se um teste falhar, a primeira hipótese é erro no código. Só se muda um valor daqui com uma mudança na regra correspondente.
> Revisados pelo responsável do produto em 06/11/2026: I04, I09, I10, V02, V04, V05 e V06.

## 1. Escopo e execução

Esta é a versão da Fase 0, com os cenários de maior risco. Antes de cada fatia, eles viram testes executáveis, e todos devem falhar antes da implementação (`plan-docs.md`, seção 8.4).

| Seção | Tema | Fatia | Onde roda |
|-------|------|-------|-----------|
| 3 | Limites de tempo | 4 e 5 | pgTAP, `supabase/tests/` |
| 4 | Rateio | 5 | pgTAP |
| 5 | Isenção automática (RN62) | 5 | pgTAP |
| 6 | Faltas e multas | 5 | pgTAP |
| 7 | Troca de recebedor (RN31) | 5 | pgTAP |
| 8 | Concorrência | 4, 5 e 6 | Deno test com conexões separadas |
| 9 | Fundação: segurança da base, estrutura, *triggers*, formatação, erros e login | 1 | pgTAP, `flutter_test` e `integration_test` |
| 10 | Conta e perfil: RLS da conta, chave Pix e RN105, fotos (RN106), validações, telas e fluxos | 2 | pgTAP, Deno test, `flutter_test` e `integration_test` |
| 11 | Grupos: funções, RLS e contexto (RN107), fotos do grupo, prévia do convite, concorrência, telas e fluxos | 3 | pgTAP, Deno test, `flutter_test` e `integration_test` |
| 12 | Jogo e lista: criar, editar, cancelar, admins, lista, espera e status, saída do grupo com jogos, RLS e visibilidade (RN102), concorrência, telas e fluxos | 4 | pgTAP, Deno test, `flutter_test` e `integration_test` |
| 14 | Pagamentos, comprovantes e exclusão de conta: marcação manual, RN88, `process-receipt`, análise, RLS e Storage, limpeza, exclusão, concorrência, telas e fluxos | 6 | pgTAP, Deno test, `flutter_test` e `integration_test` |
| 15 | Notificações e tarefas agendadas: textos, categorias, `emit_notification`, um aviso por pessoa, tokens, `send-push`, RLS, lembretes, cobrança diária, telas e fluxos | 7 | pgTAP, Deno test, `flutter_test` e `integration_test` |

**Ficam para o ciclo de cada fatia:** a máquina de estados do jogo (RN40 a RN43 na seção 12; RN44 e RN45 na fatia 5) e do valor a pagar (RN80 a RN94), a exclusão de conta (RN103), o RLS de cada tabela e os comprovantes.

**Como controlar o tempo nos testes:** dentro de uma transação, `now()` não muda. Para testar um instante exato, o teste insere o jogo direto na tabela, com `starts_at = now()`, por exemplo, e chama a função na mesma transação. Para simular uma ordem de cancelamentos ou uma mudança de limite, grava `left_at` e `effective_from` direto.

**Como testar concorrência:** um teste pgTAP roda em uma única conexão e por isso não reproduz uma disputa real. Os cenários da seção 8 usam conexões separadas, disparadas ao mesmo tempo, e repetem cada cenário 50 vezes.

## 2. Base dos cenários

Salvo indicação em contrário:
- **Horários** do mesmo dia: prazo às 18h, início às 20h, fim às 22h.
- **Recebedora:** Ana, com chave Pix, que fica na lista e conta como um dos participantes.
- **Valores** em centavos e, onde ajuda, em reais.
- **"Por conta"** é o valor por conta do recebedor (RN74). **"Sobra"** é parte × limite − total (RN75).

## 3. Limites de tempo (RN02, RN03, RN57)

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| T01 | `cancellation_deadline = now()` | Participante sai | `cancelled`, `late_cancellation = false`, `outcome = cancelled_on_time` |
| T02 | `cancellation_deadline` 1 µs antes de `now()`, início no futuro | Participante sai | `cancelled`, `late_cancellation = true`, `outcome = cancelled_late` |
| T03 | `starts_at` 1 µs depois de `now()`, com vaga | Usuário entra na lista | Entra |
| T04 | `starts_at = now()`, com vaga | Usuário entra na lista | `GAME_STARTED` |
| T05 | `starts_at = now()`, jogo cheio | Usuário entra na espera | `GAME_STARTED` |
| T06 | `starts_at` 1 µs depois de `now()` | Participante sai | `cancelled`, libera a vaga |
| T07 | `starts_at = now()` | Participante sai | `left_after_start`, com falta, não libera a vaga |
| T08 | `cancellation_deadline = starts_at = now()` | Participante sai | `left_after_start`. O início prevalece, porque o cancelamento exige instante < início |
| T09 | `ends_at` 1 µs depois de `now()`, jogo iniciado | Participante sai | `left_after_start` |
| T10 | `ends_at = now()` | Participante sai | `LIST_LOCKED` |
| T11 | `ends_at` 1 µs depois de `now()` | Admin conclui | `GAME_NOT_ENDED` |
| T12 | `ends_at = now()` | Admin conclui | Conclui, `completion_mode = manual` |
| T13 | `ends_at + 1h` 1 µs depois de `now()` | Roda `auto_complete_due_games` | O jogo não muda |
| T14 | `ends_at + 1h = now()` | Roda `auto_complete_due_games` | Conclui, `completion_mode = automatic` |
| T15 | Jogo já concluído manualmente | Roda `auto_complete_due_games` | Nada muda: nenhum valor novo |
| T16 | Prazo mudou de 18h para 19h depois de um cancelamento às 18h30, classificado como fora do prazo | Conclusão | O cancelamento continua fora do prazo (RN35) |

## 4. Rateio (RN71 a RN75)

Os participantes incluem Ana. Ninguém faltou, salvo indicação.

| ID | Cenário | Total | Limite | Participantes | Parte | Valores criados | Soma | Por conta | Sobra |
|----|---------|-------|--------|---------------|-------|-----------------|------|-----------|-------|
| R01 | Exemplo do `regras-negocio.md`, com 2 multas mantidas | 25.000 | 12 | 10 | 2.084 | 11 | 22.924 | 2.076 | 8 |
| R02 | Divide exato | 24.000 | 12 | 12 | 2.000 | 11 | 22.000 | 2.000 | 0 |
| R03 | Limite 1 | 10.000 | 1 | 1 | 10.000 | 0 | 0 | 10.000 | 0 |
| R04 | Total pequeno | 1 | 10 | 10 | 1 | 9 | 9 | **−8** | 9 |
| R05 | Arredonda para cima | 10.000 | 3 | 3 | 3.334 | 2 | 6.668 | 3.332 | 2 |
| R06 | Vagas não cobertas (6) | 25.000 | 12 | 6 | 2.084 | 5 | 10.420 | 14.580 | 8 |
| R07 | Total editado de 25.000 para 30.000 na conclusão | 30.000 | 12 | 12 | 2.500 | 11 | 27.500 | 2.500 | 0 |
| R08 | R01 com uma multa isentada depois da conclusão | 25.000 | 12 | 10 | 2.084 | 11 (10 ativos) | 22.924 (20.840 ativos) | 4.160 | 8 |
| R09 | Maior total em `integer` | 2.147.483.647 | 12 | 12 | 178.956.971 | 11 | 1.968.526.681 | 178.956.966 | 5 |
| R10 | Sobra mínima | 1.000 | 7 | 7 | 143 | 6 | 858 | 142 | 1 |

**Notas:**
- **R01** deve dar exatamente **R$ 20,84** por vaga, **R$ 229,24** a receber e **R$ 20,76** por conta de Ana, como no exemplo do `regras-negocio.md`.
- **R03:** nenhum valor é criado, e o jogo nasce Confirmado (RN40).
- **R04:** o por conta é negativo porque a sobra (9) passa da vaga da recebedora (1). O contrato devolve o número com sinal. A forma de exibir fica no catálogo de textos.
- **R06:** `uncovered_slots = 6`, e o valor aparece no aviso ao admin antes de concluir (RF41, RN48).
- **R07:** as multas usam a parte final, 2.500 (RN64).
- **R09:** o cálculo intermediário `total + limite − 1` estoura o tipo `integer`, então precisa rodar em `bigint`.
- **Em todos:** o cálculo usa só inteiros (RN04), todos os valores começam Pendentes e são devidos a Ana (RN73), e Ana não tem valor a pagar (RF71).
- **`preview_complete_game`:** para qualquer cenário acima, devolve os mesmos números de `complete_game`, sem gravar nada.

## 5. Isenção automática (RN62)

Todos com limite 10, total R$ 100,00 (parte 1.000) e cancelamentos fora do prazo, salvo indicação. `L` é o menor limite vigente entre o prazo e o início.

| ID | Dado | `L` | Ociosas | Mantidas | Pagam multa | Isentos |
|----|------|-----|---------|----------|-------------|---------|
| I01 | Exemplo do `regras-negocio.md`: Ana (18h10), Bruno (18h30) e Davi (19h20) cancelam. Carla entra às 19h. 8 no início | 10 | 2 | 2 | Bruno, Davi | Ana |
| I02 | Lista cheia no início: 10 participantes. Ana, Bruno e Davi cancelaram | 10 | 0 | 0 | Ninguém | Ana, Bruno, Davi |
| I03 | 5 no início. Ana e Bruno cancelaram | 10 | 5 | 2 | Ana, Bruno | Ninguém |
| I04 | Limite subiu de 10 para 12 às 19h. 10 no início. Ana e Bruno cancelaram antes | 10 | 0 | 0 | Ninguém | Ana, Bruno |
| I05 | Limite caiu de 10 para 8 às 19h. 8 no início. Ana e Bruno cancelaram antes | 8 | 0 | 0 | Ninguém | Ana, Bruno |
| I06 | Limite caiu de 12 para 10 às 17h, antes do prazo. 9 no início. Ana cancelou | 10 | 1 | 1 | Ana | Ninguém |
| I07 | Limite foi de 10 para 8 e voltou a 10, tudo depois do prazo. 8 no início. Ana cancelou | 8 | 0 | 0 | Ninguém | Ana |
| I08 | Ana cancela às 18h10. Bruno cancela às 18h30 e volta às 19h (anulado, RN56). 9 no início | 10 | 1 | 1 | Ana | Ninguém |
| I09 | Ana cancela às 19h. Bruno cancela às 18h30, volta às 18h50 e cancela de novo às 19h30. 9 no início | 10 | 1 | 1 | Bruno | Ana |
| I10 | 9 ativos e 1 que saiu após o início (a saída não libera a vaga). Ana cancelou | 10 | 0 | 0 | Ninguém | Ana |
| I11 | Davi é removido por um admin às 19h. 9 no início. Ana cancelou | 10 | 1 | 1 | Ana | Ninguém |
| I12 | Cancelamento só dentro do prazo. 9 no início | 10 | 1 | 0 | Ninguém | Ninguém |

**Notas:**
- Nos cenários I01 a I12, "Ana" é quem cancela e a recebedora é outra pessoa, porque a recebedora não pode cancelar (RN29).
- **I04:** a isenção usa `L = 10`, mas a parte usa o limite final, 12 (RN71). Com total de R$ 120,00, a parte é 1.000, há 9 valores (9.000) e 3.000 ficam por conta da recebedora, incluindo as 2 vagas não cobertas.
- **I05:** com total de R$ 100,00 e limite 8, a parte é 1.250, há 7 valores (8.750) e 1.250 ficam por conta da recebedora.
- **I08 e I09:** só a passagem mais recente conta. Na I09, o instante de Bruno é 19h30.
- **I11:** Davi não recebe multa nem entra na conta dos cancelamentos (RN58). O mesmo vale para quem sai do grupo (RN14) e para quem exclui a conta (RN104).
- **Empate:** se dois cancelamentos tiverem o mesmo `left_at`, o desempate é pelo `id` da linha, para que o resultado seja sempre o mesmo.
- **Efeitos:** quem tem multa mantida recebe um valor `late_cancellation_penalty` igual à parte. Quem é isento fica com `late_cancellation_exempt = true`, sem valor a pagar, e recebe `penalty_waived`.

## 6. Faltas e multas (RN47, RN49, RN63 a RN66)

Limite 10, total R$ 100,00 (parte 1.000), lista cheia, recebedora Ana.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| F01 | Edu sai às 20h30 | Admin conclui com Edu em `p_absent_user_ids` | Edu fica com `absence_penalty` de 1.000. Os outros 8 ficam com `share` de 1.000 |
| F02 | Edu sai às 20h30 | Admin conclui sem Edu na lista | A falta é desmarcada. Edu fica com `share` de 1.000 (RN47) |
| F03 | Edu sai às 20h30 | Conclusão automática | Edu mantém a falta, com `absence_penalty` (RN49) |
| F04 | Ninguém saiu | Conclusão automática | Ninguém fica com falta. O total não muda. 9 valores `share` |
| F05 | Carla está na lista | Admin conclui com Carla em `p_absent_user_ids` | `absence_penalty` para Carla, com `absence_source = marked_by_admin` |
| F06 | Ana está na lista | Admin conclui com Ana em `p_absent_user_ids` | `RECEIVER_CANNOT_BE_ABSENT`. Nada é gravado |
| F07 | Ana é a recebedora, jogo iniciado | Ana sai da lista | `RECEIVER_LOCKED` (RN29) |
| F08 | Zeca não está na lista | Admin conclui com Zeca em `p_absent_user_ids` | `ABSENT_NOT_PARTICIPANT`. Nada é gravado |
| F09 | Edu tem multa Pendente | Admin isenta | `waived`, `manual_waiver`. Sai dos totais |
| F10 | Carla tem `share` Pendente | Admin tenta isentar | `NOT_A_PENALTY` |
| F11 | Edu tem multa Paga | Admin tenta isentar | `CHARGE_NOT_PENDING` |
| F12 | Bruno, admin, cancela às 19h | Bruno chama `remove_participant` sobre si mesmo | `CANNOT_REMOVE_SELF` (RN58) |
| F13 | Bruno cancela às 19h, com vaga ociosa no início | Conclusão | Multa mantida, como a de qualquer participante |
| F14 | Davi é removido por outro admin às 19h | Conclusão | Davi não tem multa nem valor (RF59) |

## 7. Troca de recebedor após a conclusão (RN31)

**Base:** jogo concluído, total R$ 100,00, limite 5 (parte 2.000), recebedora Ana.

| Pessoa | Valor | Status | Devido a |
|--------|-------|--------|----------|
| Bruno | `share` | Pago | Ana |
| Carla | `share` | Pendente | Ana |
| Davi | `share` | Pendente | Ana |
| Edu | `absence_penalty` | Pendente | Ana |

Todos têm chave Pix.

| ID | Troca | Resultado | Pendente a receber | Pago |
|----|-------|-----------|--------------------|------|
| V01 | Ana → Carla, com o valor de Davi Em análise | `RECEIVER_CHANGE_BLOCKED`. Nada muda | — | — |
| V02 | Ana → Carla | Carla: Isento. Davi e Edu: devidos a Carla. Ana: novo `share` Pendente a Carla. Bruno: sem mudança | Carla: 6.000 | Ana: 2.000 |
| V03 | Ana → Bruno | Bruno continua Pago a Ana. Carla, Davi e Edu: devidos a Bruno. Ana: novo `share` Pendente a Bruno | Bruno: 8.000 | Ana: 2.000 |
| V04 | Ana → Bruno → Ana | O valor de Ana vira Isento. Carla, Davi e Edu voltam a Ana. **Bruno não ganha novo valor**, porque já tem um Pago | Ana: 6.000 | Ana: 2.000 |
| V05 | Ana → Carla → Davi | Davi: Isento. Ana e Edu: devidos a Davi. Carla, com valor Isento, ganha novo `share` Pendente a Davi | Davi: 6.000 | Ana: 2.000 |
| V06 | Ana → Edu, com Edu na lista | A multa de Edu vira Isento. Carla e Davi: devidos a Edu. Ana: novo `share` Pendente a Edu | Edu: 6.000 | Ana: 2.000 |
| V07 | Ana → Edu, que saiu após o início | `RECEIVER_MUST_BE_PARTICIPANT` | — | — |
| V08 | Ana → Zeca, fora da lista | `RECEIVER_MUST_BE_PARTICIPANT` | — | — |
| V09 | Ana → Carla, sem chave Pix | `RECEIVER_NEEDS_PIX_KEY` | — | — |
| V10 | Ana → Ana | `RECEIVER_UNCHANGED` | — | — |
| V11 | Em jogo cancelado | `GAME_CANCELLED` | — | — |

**Em todos os cenários com troca:**
- nenhum valor fica com pagador igual ao recebedor;
- há no máximo um valor não Isento por pessoa no jogo;
- `share_cents` e `total_cents` do jogo não mudam (RN36);
- `receiver_changes`, `charge_events` e `audit_log` registram a troca, e as notificações seguem a RN115.

**Antes da conclusão (RN30):** Ana → Carla só troca o recebedor, sem criar valores. Na conclusão, os valores são devidos a Carla, e Ana paga a própria parte como qualquer participante.

## 8. Concorrência

Cada cenário dispara as chamadas ao mesmo tempo, em conexões separadas, e repete 50 vezes. O resultado vale em todas as repetições.

| ID | Fatia | Dado | Quando | Então |
|----|-------|------|--------|-------|
| C01 | 4 | Limite 10, 9 ocupadas | 2 usuários entram | Um entra, o outro recebe `GAME_FULL`. 10 ocupadas, status Confirmado |
| C02 | 4 | Limite 10, 7 ocupadas | 20 usuários entram | Exatamente 3 entram, 17 recebem `GAME_FULL`. 10 ocupadas |
| C03 | 4 | Lista cheia, 5 na espera | O admin aumenta o limite em 1, e os 5 entram | Um entra e sai da espera. Os outros 4 recebem `GAME_FULL` e continuam na espera (RN53, RN54) |
| C04 | 4 | Limite 10, 5 ocupadas | O mesmo usuário entra 2 vezes | Uma passagem criada. A outra chamada recebe `ALREADY_PARTICIPANT` |
| C05 | 4 | Limite 10, 9 ocupadas | Um usuário entra, e o admin reduz o limite para 9 | Ou a entrada vence (10 ocupadas, redução recebe `SLOT_LIMIT_BELOW_PARTICIPANTS`), ou a redução vence (9 ocupadas, entrada recebe `GAME_FULL`). Nunca ocupadas > limite |
| C06 | 4 | Lista cheia | Um participante sai, e outro usuário entra | Ocupadas nunca passam do limite. O status final corresponde às vagas |
| C07 | 4 | Jogo Aberto | Um usuário entra, e o admin cancela o jogo | Se a entrada vier depois, recebe `GAME_NOT_OPEN`. O jogo termina Cancelado |
| C08 | 5 | Jogo a partir de `ends_at + 1h` | Admin conclui, e `auto_complete_due_games` roda | Uma única conclusão, com valores criados uma vez. A outra chamada recebe `GAME_NOT_OPEN` ou ignora o jogo |
| C09 | 5 | Valor de Carla Pendente | Admin isenta, e o recebedor marca como pago | Só uma transição vale. A outra recebe `CHARGE_NOT_PENDING` |
| C10 | 6 | 2 valores Pendentes e 2 comprovantes com o mesmo ID de transação | `process-receipt` nos dois | Um é gravado. O outro fica `rejected` com `duplicate_transaction` (RN89) |
| C11 | 6 | Um valor Pendente | `process-receipt` 2 vezes, com a API simulada | Só um comprovante decide o valor. O segundo recebe `CHARGE_NOT_PENDING` se o valor já tiver mudado |
| C12 | 6 | Valor Pendente e troca de recebedor em curso | `change_receiver` e `process-receipt` | A comparação do destinatário usa o recebedor gravado no valor no momento do bloqueio (RN32). Nenhuma das duas perde dados |

## 9. Fundação (fatia 1)

Decisões de 09/11/2026. Nenhuma tabela está liberada ao app nesta fatia (`rls-matriz.md`, seção 3). Por isso, os testes de banco conferem o catálogo do Postgres e chamam as *triggers* direto, como `postgres`.

### 9.1 Segurança da base

pgTAP, em `supabase/tests/database/base_security.test.sql`. B03, B04 e B06 comparam com uma lista esperada, que cada fatia acrescenta no mesmo PR em que concede o acesso (`rls-matriz.md`, seção 5).

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| B01 | Banco após `supabase db reset` | Lista as tabelas de `public` (tipos `r` e `p` em `pg_class`) com RLS desligado | Lista vazia. É o teste "tabela sem RLS" do CI |
| B02 | Idem | Lista as tabelas de `public` | Exatamente as 20 da seção 4 do `modelo-dados.md` |
| B03 | Idem | Lista as políticas de `public` (`pg_policies`) | Igual à lista esperada. Na fatia 1, vazia |
| B04 | Idem | Lista os privilégios de tabela e de coluna de `anon` e `authenticated` em `public` | Igual à lista esperada. Na fatia 1, vazia |
| B05 | Como `postgres`, o teste cria uma tabela e uma função novas em `public` | Consulta os privilégios delas | A **tabela** nasce sem privilégio algum para `anon`, `authenticated` e `public`. A **função** nasce com o `execute` que o Postgres dá a `public`, que nenhuma configuração remove (`rls-matriz.md`, seção 1): o teste registra esse comportamento e falha se ele mudar. Quem cobra o fechamento de cada função é o B06 |
| B06 | Banco após reset | Lista as funções de `public`, fora as de extensões, que `anon` ou `authenticated` podem executar | Igual à lista esperada. Na fatia 1, vazia. É o teste que cobra o `revoke execute ... from public, anon` de toda função nova (B05) |
| B07 | Idem | Consulta `usage` de `anon` e `authenticated` no esquema `private` e `execute` em `private.emit_notification` | Falso em todos |
| B08 | Usuário autenticado (`role authenticated` com o `sub` de um usuário de teste) | `insert` em `groups` e em `notifications` | Erro `42501` nos dois. Até a fatia 1, o primeiro era um `select` em `profiles`, que a fatia 2 libera para a própria linha (seção 10.1); até a fatia 2, um `select` em `groups`, que a fatia 3 libera aos membros (seção 11) |
| B09 | Banco após reset | Lê `storage.buckets` | `avatars` e `receipts` existem, com `public = false` e os tamanhos e tipos da `rls-matriz.md` (seção 3) |
| B10 | Usuário autenticado | `insert` em `storage.objects`, bucket `receipts`, caminho `<uuid>/x.png` | Recusado pelo RLS. As políticas de `storage.objects` são exatamente as da lista esperada: nenhuma na fatia 1; as três de `avatars` da fatia 2 (`rls-matriz.md`). Até a fatia 1, o caminho testado era `avatars/profiles/<uid>/x.png`, que a fatia 2 libera ao próprio usuário |

### 9.2 Estrutura e *triggers*

pgTAP, em `supabase/tests/database/base_schema.test.sql` e `base_triggers.test.sql`. Os testes das invariantes de admin usam `set constraints all immediate` para disparar na hora a checagem adiada para o fim da transação.

**Tipos (RN01, RN02, RN04)**

| ID | Regra | Quando | Então |
|----|-------|--------|-------|
| B11 | RN04 | Lista as colunas de `public` do tipo `real`, `double precision`, `numeric` ou `money` | Lista vazia |
| B12 | RN04 | Lista as colunas de `public` terminadas em `_cents` | Todas `integer` |
| B13 | RN01 | Lista as colunas de `public` do tipo `timestamp without time zone`, `time` ou `timetz` | Lista vazia |
| B14 | RN02 | Lista as colunas `created_at` de `public` | Todas `not null`, com padrão `now()` |

**Perfil.** O perfil e o `profile_private` nascem juntos quando o e-mail fica confirmado: na confirmação do código (cadastro por e-mail, ADR 0017) ou no próprio cadastro (Google, que já chega confirmado). O nome vem de `name` e, sem ele, de `full_name` nos metadados. Sem nenhum dos dois, vem do início do e-mail (`modelo-dados.md`, `profiles`).

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| B15 | Insert em `auth.users` com `email_confirmed_at` nulo e metadados `{"name": "Carla Souza"}` | — | Nenhuma linha em `profiles` nem em `profile_private` |
| B16 | O usuário de B15 | `email_confirmed_at` passa a `now()` | `profiles` com `name = 'Carla Souza'`, `nickname` nulo e `display_name = 'Carla Souza'`. `profile_private` com `phone_visible = false` e o resto nulo |
| B17 | Insert com `email_confirmed_at = now()` e metadados `{"full_name": "Carla Souza"}`, sem `name` | — | Perfil com `name = 'Carla Souza'`, criado no próprio insert |
| B18 | Metadados `{"name": "Carla", "full_name": "Carla Souza"}` | Confirmação | `name = 'Carla'` |
| B19 | Metadados `{"name": "  Carla Souza  "}` | Confirmação | `name = 'Carla Souza'` |
| B20 | `name` com 100 caracteres | Confirmação | Os 80 primeiros caracteres, sem espaço nas pontas |
| B21 | Sem `name` nem `full_name`, ou os dois só com espaços. E-mail `carla.souza@gmail.com` | Confirmação | `name = 'carla.souza'` |
| B22 | Usuário confirmado, com perfil | `email_confirmed_at` muda de novo | O perfil não muda, e não há erro |
| B23 | Insert não confirmado com e-mail `carla@voleiin.test` e `{"name": "Bruno"}` (Bruno digitou o e-mail da Carla) | Na mesma atualização, os metadados viram `{"name": "Carla Souza"}` e `email_confirmed_at` é preenchido (o que o Supabase faz quando a Carla entra pelo Google) | Perfil com `name = 'Carla Souza'`. Nunca existiu perfil "Bruno" |

**`updated_at` e histórico do limite**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| B24 | Tabelas de `public` com coluna `updated_at` | Lista as que não têm a *trigger* de `updated_at` | Lista vazia |
| B25 | Linha de `groups` com `updated_at` gravado 1 dia antes | `update` do nome | `updated_at = now()` |
| B26 | — | Insert de jogo com limite 10 | Uma linha em `game_limit_history`: limite 10, `effective_from = now()` |
| B27 | Jogo com limite 10 | `update` do limite para 12 | Uma segunda linha, com 12 |
| B28 | Jogo com limite 10 | `update` do local, ou do limite para o mesmo 10 | Nenhuma linha nova |

**Invariantes de admin (RN13, RN25).** As *triggers* são a rede de segurança. As funções das fatias 3 e 4 validam antes e devolvem o mesmo código.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| B29 | Grupo ativo com um admin, Ana | Apaga a linha de Ana em `group_members` | `LAST_ADMIN` |
| B30 | Idem | Muda o papel de Ana para `member` | `LAST_ADMIN` |
| B31 | Grupo ativo com Ana admin e Bruno membro | Na mesma transação, promove Bruno e rebaixa Ana | Aceito |
| B32 | — | Insert de um grupo ativo sem membros | `LAST_ADMIN` |
| B33 | Grupo ativo com Ana admin | Na mesma transação, grava `archived_at`, deixa `invite_code` nulo e apaga todos os membros | Aceito |
| B34 | — | Insert de um jogo sem admin | `LAST_GAME_ADMIN` |
| B35 | Jogo com um admin | Apaga a linha dele em `game_admins` | `LAST_GAME_ADMIN` |
| B36 | Jogo com dois admins | Apaga um | Aceito |

**`emit_notification`**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| B37 | Usuário com perfil | Como `postgres`, `private.emit_notification('game_confirmed', <uid>, '{"game_id": "<id>"}')` | Uma linha em `notifications` com o tipo, o usuário e o `data` informados. Texto provisório até a fatia 7: `title` é o tipo (`game_confirmed`) e `body` fica vazio. `read_at` e `push_sent_at` nulos. A função devolve o `id` da linha. **Na etapa A da fatia 7**, o texto passa a ser o final, e o B37 dá lugar ao EN01 (seção 15.2) |

### 9.3 Formatação (RN01, RN04)

Testes unitários em `app/test/core/format/`. Nos valores em dinheiro, o espaço depois de `R$` é o espaço sem quebra (U+00A0, `docs/copy.md`, seção 3).

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| D01 | 2084 | `formatCents` | `R$ 20,84` |
| D02 | 22924 | `formatCents` | `R$ 229,24` |
| D03 | 123456 | `formatCents` | `R$ 1.234,56` |
| D04 | 0 | `formatCents` | `R$ 0,00` |
| D05 | 5 | `formatCents` | `R$ 0,05` |
| D06 | 100 | `formatCents` | `R$ 1,00` |
| D07 | 100000000 | `formatCents` | `R$ 1.000.000,00` |
| D08 | 2147483647 (maior `integer`, cenário R09) | `formatCents` | `R$ 21.474.836,47` |
| D09 | `2026-11-09T23:00:00Z` | `formatDate` e `formatTime` | `09/11/2026` e `20:00` |
| D10 | `2026-11-10T02:30:00Z` | `formatDate` e `formatTime` | `09/11/2026` e `23:30`: ainda é dia 9 em Fortaleza |
| D11 | `2026-11-10T03:00:00Z` | `formatDate` e `formatTime` | `10/11/2026` e `00:00` |
| D12 | `2026-10-22T23:00:00Z` | `formatShortDate` | `qui, 22/10` |
| D13 | `2026-10-25T02:59:00Z` | `formatShortDate` | `sáb, 24/10` (23h59 em Fortaleza) |
| D14 | Data 09/11/2026 e hora 20:00 escolhidas na tela | Conversão para envio | `2026-11-09T23:00:00.000Z` |
| D15 | D09 a D14, com o processo de teste no fuso `Asia/Tokyo` (variável `TZ`) | As mesmas funções | Os mesmos resultados: o fuso do aparelho não entra na conta |

O formato de valor negativo fica para a fatia 5 (cenário R04).

### 9.4 Erros e login

**Conversão de erros**, testes unitários em `app/test/core/errors/` (`arquitetura-app.md`, seção 7):

| ID | Exceção recebida | `ErrorCode` |
|----|------------------|-------------|
| E01 | `PostgrestException` com `code = 'P0001'` e `message = 'NOT_FOUND'` | `notFound` |
| E02 | `PostgrestException` com `code = 'P0001'` e um código que o app não conhece | `internalError` |
| E03 | `PostgrestException` com `code = '42501'` | `internalError` |
| E04 | `FunctionException` 401 com `{"error": {"code": "NOT_AUTHENTICATED"}}` | `notAuthenticated` |
| E05 | `AuthException` com `code = 'invalid_credentials'` | `authInvalidCredentials` |
| E06 | `AuthException` com um código que o app não mapeia (`unexpected_failure`). Até a fatia 1, o exemplo era `weak_password`, que a fatia 2 mapeia (seção 10.4) | `internalError` |
| E07 | `SocketException`, `ClientException` e `TimeoutException` | `noConnection` |
| E08 | Cada valor de `ErrorCode` | O texto vem do `app_pt.arb` e não é vazio |

**Login e navegação**, testes de widget com o repositório trocado por um dublê e testes de integração no emulador contra o Supabase local com o seed (`docs/ui/telas.md`, seção 4):

| ID | Tipo | Dado | Quando | Então |
|----|------|------|--------|-------|
| L01 | Widget | Login com os campos vazios | Toca em Entrar | Erros `authEmailRequired` e `authPasswordRequired` nos campos. O repositório não é chamado |
| L02 | Widget | O repositório responde `authInvalidCredentials` | Toca em Entrar | `SnackBar` com `errorAuthInvalidCredentials`. Os campos mantêm o que foi digitado |
| L03 | Widget | O repositório responde `noConnection` | Toca em Entrar | `SnackBar` com `errorNoConnection` |
| L04 | Widget | Fonte do sistema em 150% | Abre o login e cada aba | Nenhum *overflow* |
| L05 | Widget | Usuário logado | Abre o app | Barra com Jogos, Grupos, Cobranças e Perfil, nesta ordem, na aba Jogos. Trocar de aba não empilha telas |
| L06 | Integração, API 29 e 36 | Sem sessão | Abre o app, entra com `ana@voleiin.test` e `voleiin123`, fecha e reabre | Vai do login para a aba Jogos e, ao reabrir, continua logado na aba Jogos |
| L07 | Integração, API 29 e 36 | Ana logada | Toca em Sair, na aba Perfil, e depois no voltar do Android | Volta ao login, e o voltar não retorna às abas |

## 10. Conta e perfil (fatia 2)

Decisões de 12/11/2026. Base: `rls-matriz.md` (fatia 2), `modelo-dados.md` (4.1), `docs/ui/telas.md` (seção 5) e `docs/copy.md` (seção 6). Personagens do seed: Ana (`...00a`) e Bruno (`...00b`), criados pelo próprio teste quando faltarem (`arquitetura-app.md`, 14.4). "Ana logada" é `role authenticated` com o `sub` da Ana.

Os resultados de B03, B04, B06 e B10 passam a ser as listas da fatia 2 da `rls-matriz.md`.

### 10.1 RLS da conta

pgTAP, em `supabase/tests/database/account_security.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| P01 | Ana logada. Ana e Bruno têm perfil | `select` em `profiles` | Só a linha da Ana |
| P02 | Ana logada, sem apelido | `update` do próprio `nickname` para `'Aninha'` e depois para nulo | O `display_name` vira `'Aninha'` e depois volta ao `name` (RN100) |
| P03 | Ana logada | `update` do `name` do Bruno | Nenhuma linha alterada. O perfil do Bruno não muda |
| P04 | Ana logada | `update` do próprio `deleted_at`, e depois do próprio `id` | `42501` nos dois |
| P05 | Ana logada | `update` do próprio `photo_path` para `profiles/<bruno>/x.png`; para `profiles/<ana>/x.png`; para nulo | O primeiro é recusado pelo RLS (`42501`). Os outros dois são aceitos |
| P06 | Ana logada, com `deleted_at` preenchido | `update` do próprio `name` | Nenhuma linha alterada |
| P07 | Ana logada | `insert` em `profiles` e em `profile_private` | `42501` nos dois |
| P08 | Ana logada | `select` em `profile_private`; `update` do próprio `phone` para `'+5586999991234'`; `update` do `phone` do Bruno | Só a linha da Ana; o próprio `update` é aceito; o do Bruno não altera nenhuma linha |
| P09 | Ana logada | `update` do próprio `user_id` em `profile_private` | `42501` |
| P10 | Ana logada | `select * from current_terms_versions()` | Duas linhas: `terms_of_use` e `privacy_policy`, ambas `'1.0'` |
| P11 | Ana logada, sem aceite | `insert` em `terms_acceptances` de `(ana, 'terms_of_use', '1.0')`; e outro com `accepted_at` informado | O primeiro é aceito, com `accepted_at = now()`. O segundo dá `42501` |
| P12 | Ana logada | `insert` com a versão `'0.9'`; e com o `user_id` do Bruno e a versão `'1.0'` | `42501` nos dois |
| P13 | Ana e Bruno com aceites | Ana logada lê `terms_acceptances` | Só as linhas da Ana |
| P14 | `role anon` | `select` nas três tabelas e `current_terms_versions()` | `42501` em todos |
| P15 | Ana logada | `insert` em `storage.objects`, bucket `avatars`, em `profiles/<ana>/<uuid>.png`, em `profiles/<bruno>/<uuid>.png` e em `groups/<uuid>/<uuid>.png` | Só o primeiro é aceito |
| P16 | Um arquivo da Ana e um do Bruno em `avatars` | Ana logada faz `select`, `update` e `delete` em `storage.objects` | O `select` vê só o arquivo da Ana. O `update` não altera nenhuma linha. O `delete` apaga o da Ana e não altera o do Bruno |

### 10.2 Chave Pix e RN105

pgTAP, em `supabase/tests/database/account_pix.test.sql`. Os formatos rodam como `postgres`, direto em `profile_private`. A RN105 roda como Ana logada, para provar que a *trigger* vale também para a escrita do app.

**Formato** (`modelo-dados.md`, 4.1). "Recusado" é a violação de constraint (`23514`).

| ID | Tipo | Chave | Então |
|----|------|-------|-------|
| X01 | `cpf` | `52998224725` | Aceito |
| X02 | `cpf` | `52998224724` (último dígito trocado) | Recusado |
| X03 | `cpf` | `11111111111` (passa na conta, mas é sequência repetida) | Recusado |
| X04 | `cnpj` | `11222333000181` | Aceito |
| X05 | `cnpj` | `11222333000180` | Recusado |
| X06 | `cnpj` | `00000000000000` | Recusado |
| X11 | `cnpj` | `12ABC34501DE35` (alfanumérico, exemplo da Receita Federal) | Aceito |
| X12 | `cnpj` | `12ABC34501DE36` (último dígito trocado) | Recusado |
| X13 | `cnpj` | `12abc34501de35` (letras minúsculas) | Recusado: a chave é gravada em maiúsculas |
| X14 | `cnpj` | `12ABC34501DEA5` (letra no dígito verificador) | Recusado |
| X07 | `email` | `Ana@Exemplo.com`; `ana@exemplo.com` | Recusado; aceito |
| X08 | `phone` | `+5586999991234`; `86999991234` | Aceito; recusado |
| X09 | `random` | `123e4567-e89b-12d3-a456-426614174000`; a mesma em maiúsculas | Aceito; recusado |
| X10 | `cpf` | nulo | Recusado (`profile_private_pix_pair`) |

**Remoção da chave (RN105).** Ana tem chave Pix. "Remover" é `update` de `pix_key_type` e `pix_key` para nulo.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| N01 | Ana é recebedora de um jogo `open` | Remove a chave | `PIX_KEY_IN_USE`. A chave continua |
| N02 | Ana é recebedora de um jogo `confirmed` | Remove a chave | `PIX_KEY_IN_USE` |
| N03 | Ana é recebedora só de jogos `cancelled` e `completed`, sem valor a receber | Remove a chave | Aceito |
| N04 | Ana é o `receiver_id` de um valor `pending` | Remove a chave | `PIX_KEY_IN_USE` |
| N05 | Ana é o `receiver_id` de um valor `under_review` | Remove a chave | `PIX_KEY_IN_USE` |
| N06 | Ana é o `receiver_id` só de valores `paid` e `waived` | Remove a chave | Aceito |
| N07 | Como N01 | Troca a chave por outra válida, de outro tipo | Aceito: a troca é livre |
| N08 | Bruno é participante, não recebedor, de um jogo `open` | Bruno remove a própria chave | Aceito |
| N09 | Como N01 | Ana troca só o telefone, sem mexer na chave | Aceito: a *trigger* só olha a remoção da chave |

### 10.3 Fotos (RN106)

Deno test, em `supabase/functions/_tests/avatars_test.ts`, contra a API do Storage local, com a Ana e o Bruno logados por e-mail e senha. Roda no job do CI que sobe o Supabase. O Storage confere o tipo declarado no envio e o tamanho: o app garante o tipo real ao redimensionar.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| A01 | Ana logada | Envia um PNG de 100 KB para `profiles/<ana>/<uuid>.png` | Aceito |
| A02 | Ana logada | Envia um JPEG de 2.097.153 bytes (2 MB mais 1 byte) | Recusado pelo tamanho |
| A03 | Ana logada | Envia um JPEG de exatamente 2.097.152 bytes | Aceito |
| A04 | Ana logada | Envia um GIF (`image/gif`) | Recusado pelo tipo |
| A05 | Ana logada | Envia um PNG para `profiles/<bruno>/<uuid>.png` | Recusado pelo RLS |
| A06 | Um arquivo da Ana e um do Diego | Ana pede a URL assinada de cada um | Recebe a do próprio arquivo. A do Diego é recusada. Até a fatia 2, o outro arquivo era do Bruno; desde o seed da fatia 3, Bruno e Ana estão no mesmo grupo e compartilham contexto (RN107). Troca decidida pelo responsável em 15/11/2026: o Diego é a pessoa sem contexto do seed (`setup.md`, seção 8) |

### 10.4 App

**Validações e formatação**, testes unitários em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U01 | `52998224725`, `529.982.247-25`, `52998224724`, `11111111111` | Validação de CPF | Verdadeiro, verdadeiro, falso, falso. A mesma regra do banco (X01 a X03) |
| U02 | `11222333000181`, `11.222.333/0001-81`, `11222333000180`, `00000000000000`, `12ABC34501DE35`, `12.ABC.345/01DE-35`, `12abc34501de35`, `12ABC34501DE36`, `12ABC34501DEA5` | Validação de CNPJ | Verdadeiro, verdadeiro, falso, falso, verdadeiro, verdadeiro, verdadeiro (o app passa para maiúsculas antes de conferir), falso, falso. A mesma regra do banco (X04 a X06, X11 a X14) |
| U03 | `(86) 99999-1234`, `(86) 3322-1234`, `(86) 9999-123` | Telefone digitado para E.164 | `+5586999991234`, `+558633221234`, inválido |
| U04 | `+5586999991234`, `+558633221234` | E.164 para exibição | `(86) 99999-1234`, `(86) 3322-1234` |
| U05 | CPF `52998224725`, CNPJ `11222333000181`, CNPJ `12ABC34501DE35`, telefone `+5586999991234` | Chave Pix para exibição | `529.982.247-25`, `11.222.333/0001-81`, `12.ABC.345/01DE-35`, `(86) 99999-1234` |
| U06 | E-mail ` Ana@Exemplo.com `, aleatória em maiúsculas, CNPJ `12.abc.345/01de-35` | Normalização da chave | `ana@exemplo.com`, a mesma em minúsculas, `12ABC34501DE35` |
| U07 | Identidades `[email]`, `[google]`, `[email, google]` | Tem acesso por e-mail e senha | Verdadeiro, falso, verdadeiro |

**Conversão de erros**, em `app/test/core/errors/`:

| ID | Exceção recebida | `ErrorCode` |
|----|------------------|-------------|
| E09 | `AuthException` com cada código da tabela da seção 6.8 do `docs/copy.md` | O `ErrorCode` da mesma linha |
| E10 | `PostgrestException` `P0001` com `PIX_KEY_IN_USE` | `pixKeyInUse` |
| E11 | `StorageException` com HTTP 413; e com `invalid_mime_type` | `photoTooLarge`; `photoInvalidType` |
| E12 | O `google_sign_in` devolve nulo (seletor fechado) | Nenhum erro, e nada é mostrado |

**Telas**, testes de widget com os repositórios trocados por dublês (`docs/ui/telas.md`, seção 5):

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S01 | Cadastro | Toca em Criar conta com os campos vazios; depois com senha de 7 caracteres | Erros nos campos (`authNameRequired`, `authEmailRequired`, `authPasswordRequired`; depois `authPasswordTooShort`). O repositório não é chamado |
| S02 | Cadastro | Cadastro aceito | Abre a `/confirm-email` com o e-mail na frase. O voltar não retorna ao cadastro |
| S03 | Confirmar e-mail | Digita o sexto dígito; o repositório responde `authInvalidCode` | O `verifyOTP` é chamado sem tocar no botão. Erro `errorAuthInvalidCode` no campo, que é limpo |
| S04 | Confirmar e-mail | Abre a tela; passam 60 s | **Reenviar código** desabilitado com a contagem (`authResendCodeIn`), e habilitado depois |
| S05 | Confirmar e-mail | Rota aberta sem e-mail em memória | Vai para o login |
| S06 | Login | O repositório responde `authEmailNotConfirmed`; a pessoa toca em **Confirmar** no `SnackBar` | O `resend` é chamado com o e-mail digitado e a `/confirm-email` abre |
| S07 | Login | O Google devolve nulo; depois falha | Nada na primeira vez. `SnackBar` `errorAuthGoogleFailed` na segunda |
| S08 | Recuperar senha | Envia o código; o `verifyOTP` vale, e o `updateUser` responde `authSamePassword`; toca de novo em Salvar | Passa à etapa 2. Depois, só o campo de senha, com o erro. O novo toque chama só o `updateUser` |
| S09 | Aceite dos termos | Abre sem aceite; marca a caixa; toca em Aceitar | Botão desabilitado até marcar. Insere uma linha por documento que falta. Frase `termsSubtitleFirst` |
| S10 | Roteador | Sessão sem aceite; sessão com aceite da versão vigente; vigente `1.1` e aceite `1.0`; sessão abrindo `/signup` | `/terms`; `/games`; `/terms` com `termsSubtitleUpdated`; `/games` |
| S11 | Meu perfil | Conta só com Google; conta com e-mail; conta só com Google abrindo `/profile/email` | Sem as linhas Trocar e-mail e Trocar senha; com as duas; volta ao perfil |
| S12 | Editar perfil | Telefone vazio; apaga o telefone com o interruptor ligado; telefone com 9 dígitos; Salvar com foto nova no lugar da antiga | Interruptor desabilitado; interruptor desliga; erro `profilePhoneInvalid`; chamadas nesta ordem: envio da foto, `profiles`, `profile_private`, remoção da foto antiga |
| S13 | Chave Pix | CPF `52998224724`; troca de CPF para E-mail; Remover, confirmar, e o repositório responde `pixKeyInUse` | Erro `pixInvalidCpf` sem chamar o servidor; o campo é limpo; `SnackBar` `errorPixKeyInUse`, e a chave continua na tela |
| S14 | Trocar e-mail | Novo e-mail igual ao atual; o repositório responde `authEmailInUse` | Erro `emailSameAsCurrent` sem chamar o servidor; erro `errorAuthEmailInUse` no campo |
| S15 | Trocar senha | O `signInWithPassword` responde `authInvalidCredentials` | Erro `passwordCurrentWrong` no campo Senha atual. O `updateUser` não é chamado |
| S16 | Todas as telas da seção 5 do `telas.md` | Fonte do sistema em 150% | Nenhum *overflow* |
| S17 | Meu perfil | Perfil com `name = 'Ana Souza'` e `nickname = 'Aninha'` | O cabeçalho mostra `Aninha` (RN100) |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local com o seed. O código chega pelo Mailpit, lido pela API dele em `http://10.0.2.2:54324`. Cada fluxo deixa o seed como encontrou, para poder rodar de novo sem `db reset`: o L08 usa um e-mail novo a cada execução, e L09 a L11 devolvem, no fim, a senha, o apelido, o telefone e o e-mail originais:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L08 | Sem sessão, e-mail novo | Cria a conta com o nome `Carla Souza`, lê o código no Mailpit, confirma e aceita os termos | Chega à aba Jogos. O perfil mostra `Carla Souza` |
| L09 | Bruno sem sessão | Recupera a senha com o código do Mailpit e uma senha nova; sai e entra com a senha nova | Entra nas duas vezes. A senha antiga não entra mais |
| L10 | Ana logada | Muda o apelido para `Aninha` e o telefone, salva e reabre o app | O perfil mostra `Aninha`, e Editar perfil mostra o telefone formatado (a tela Meu perfil não mostra telefone, `telas.md`, 5.7) |
| L11 | Diego logado | Troca o e-mail com o código do Mailpit, sai e entra com o e-mail novo | Entra com o novo. O antigo não entra mais |

**Conferência manual**, no emulador e na produção, porque depende de conta Google real e do Resend (`plano-implementacao.md`, fatia 2, "Pronto quando"):

| ID | O que conferir |
|----|----------------|
| M01 | Conta nova pelo Google: o perfil nasce com o nome do Google e a `/terms` aparece |
| M02 | Google com o e-mail de uma conta criada por e-mail e senha (RF108): entra na mesma conta, sem criar outra, e as linhas Trocar e-mail e Trocar senha continuam aparecendo |
| M03 | Na produção, os três e-mails chegam pelo Resend com o remetente `nao-responda@mail.voleiin.com.br` e o código no assunto |
| M04 | Na produção, o cadastro por e-mail, o Google e a vinculação funcionam, ainda sem usuários reais |

## 11. Grupos (fatia 3)

Decisões de 15/11/2026. Base: `contratos-api.md` (seção 3 e `preview-invite`), `rls-matriz.md` (fatia 3), `docs/ui/telas.md` (seção 6) e `docs/copy.md` (seção 7). "Ana logada" é `role authenticated` com o `sub` da Ana.

**Base dos cenários pgTAP**, inserida como `postgres` no começo de cada teste, sem depender do seed (`arquitetura-app.md`, 14.4): o grupo **Quinta**, com o código `VoleiQuinta1`, Ana como admin e Bruno como membro. Carla e Diego não estão em nenhum grupo, salvo quando o cenário diz. Os resultados de B03, B04, B06 e B10 passam a ser as listas da fatia 3 da `rls-matriz.md`. O B08 troca o `select` em `groups`, que agora devolve zero linhas a quem não é membro em vez de `42501`, por um `insert` em `groups`, que continua sem privilégio (seção 9.1).

"Notifica" é conferido em `notifications`: o tipo, o `user_id` e o `data` da tabela "Dados das notificações de grupo" do `contratos-api.md` (seção 3).

### 11.1 Funções de grupo

pgTAP, em `supabase/tests/database/groups_functions.test.sql`.

**Criar e editar (RF14, RF18, RN10, RN11)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| G01 | Ana logada | `create_group('  Vôlei de Sábado  ')` | Retorna `group_id` e um `invite_code` de 12 caracteres base62. O grupo tem o nome `Vôlei de Sábado`, `created_by` = Ana, e Ana é a única linha em `group_members`, com o papel `admin` |
| G02 | Ana logada | `create_group` com `''`, com `'   '` e com 61 caracteres; depois com 60 | `INVALID_INPUT` nos três primeiros. O de 60 é aceito |
| G03 | `role authenticated` sem `sub` | `create_group('Teste')` | `NOT_AUTHENTICATED` |
| G04 | Ana logada | `update_group(quinta, 'Quinta à noite', 'groups/<quinta>/<uuid>.png')`; depois com a foto nula | Nome e foto gravados; depois `photo_path` nulo |
| G05 | Ana logada | `update_group` com a foto em `groups/<outro grupo>/x.png`, em `profiles/<ana>/x.png` e com o nome vazio | `INVALID_INPUT` nos três. Nada muda |
| G06 | Bruno logado; Diego logado | `update_group(quinta, ...)` | Bruno: `NOT_GROUP_ADMIN`. Diego: `NOT_FOUND` |

**Convite (RF15, RN11)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| G07 | Ana logada; Diego tem solicitação pendente no Quinta | `regenerate_group_invite(quinta)` | Retorna um código novo, diferente de `VoleiQuinta1`, e grava `invite_code_updated_at = now()`. A solicitação do Diego continua `pending` |
| G08 | Depois do G07 | Carla logada chama `request_group_join('VoleiQuinta1')`; depois com o código novo | `INVITE_INVALID`; depois aceito |
| G09 | Ana logada | `invalidate_group_invite(quinta)`; Carla pede com `VoleiQuinta1`; Ana chama `regenerate_group_invite` | `invite_code` nulo; `INVITE_INVALID`; um código novo |
| G10 | Bruno logado; Diego logado | `regenerate_group_invite(quinta)` e `invalidate_group_invite(quinta)` | Bruno: `NOT_GROUP_ADMIN` nos dois. Diego: `NOT_FOUND` nos dois |

**Solicitações (RF16, RF17, RN12)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| G11 | Diego logado | `request_group_join('VoleiQuinta1')` | Retorna `request_id` e o `group_id` do Quinta. A solicitação fica `pending`. Notifica Ana (`group_join_requested`), e só ela: Bruno não é admin |
| G12 | Depois do G11 | Diego pede de novo | `JOIN_REQUEST_PENDING` |
| G13 | Bruno logado | `request_group_join('VoleiQuinta1')` | `ALREADY_MEMBER` |
| G14 | Diego logado | Pede com `voleiquinta1` (outra caixa), com `VoleiQuinta2` (não existe) e com o código que o grupo **Antigo** tinha antes de ser arquivado | `INVITE_INVALID` nos três. O código diferencia maiúsculas de minúsculas |
| G15 | Diego com solicitação pendente; Ana logada | `decide_join_request(<req>, true)` | `status = approved`, `decided_by` = Ana, `decided_at = now()`. Diego entra em `group_members` como `member`. Notifica Diego (`group_join_decided`, `approved: true`) |
| G16 | Idem | `decide_join_request(<req>, false)`; depois Diego pede de novo | `status = rejected`, e Diego não vira membro. Notifica Diego (`approved: false`). O novo pedido é aceito (RN12) |
| G17 | Solicitação já aprovada | Ana decide de novo | `REQUEST_NOT_PENDING` |
| G18 | Diego com solicitação pendente | Bruno logado decide; Diego decide a própria; Carla decide | Bruno: `NOT_FOUND` (não vê a solicitação). Diego: `NOT_GROUP_ADMIN`. Carla: `NOT_FOUND` |

**Papéis (RF23, RF24, RN10, RN13)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| G19 | Ana logada | `set_group_role(quinta, bruno, 'admin')`; depois Bruno logado chama `set_group_role(quinta, ana, 'member')` | Os dois aceitos. No fim, Bruno é o único admin |
| G20 | Ana é a única admin | Ana chama `set_group_role(quinta, ana, 'member')` | `LAST_ADMIN`. Ana continua admin |
| G21 | Ana logada | `set_group_role(quinta, ana, 'admin')` (o papel que ela já tem) | Aceito, sem mudança |
| G22 | — | Ana: `set_group_role(quinta, diego, 'admin')`. Bruno: `set_group_role(quinta, ana, 'member')`. Diego: `set_group_role(quinta, bruno, 'admin')` | Ana: `TARGET_NOT_MEMBER`. Bruno: `NOT_GROUP_ADMIN`. Diego: `NOT_FOUND` |

**Saída, remoção e exclusão (RF20, RF21, RF103, RN13, RN17)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| G23 | Bruno logado | `leave_group(quinta)` | Retorna `games_left` vazio. Bruno sai de `group_members`. Nenhuma notificação |
| G24 | Ana é a única admin, com Bruno no grupo | Ana chama `leave_group(quinta)` | `LAST_ADMIN` |
| G25 | Grupo **Solo**, só com a Ana | Ana chama `leave_group(solo)` | `LAST_ADMIN`: o único membro exclui o grupo (RN13) |
| G26 | Diego logado | `leave_group(quinta)` | `NOT_FOUND` |
| G27 | Ana logada | `remove_group_member(quinta, bruno)` | Bruno sai de `group_members`. Notifica Bruno (`removed_from_group`, `reason: removed`) |
| G28 | Bruno promovido a admin | Ana remove Bruno | Aceito: Ana continua admin, e o grupo não fica sem admin |
| G29 | — | Ana remove a si mesma; Ana remove Diego; Bruno remove Ana; Diego remove Bruno | `CANNOT_REMOVE_SELF`; `TARGET_NOT_MEMBER`; `NOT_GROUP_ADMIN`; `NOT_FOUND` |
| G30 | Quinta com Bruno membro e Diego com solicitação pendente | Ana chama `archive_group(quinta)` | `archived_at = now()`, `archived_by` = Ana, `invite_code` nulo, `group_members` vazio. A solicitação do Diego fica `cancelled`, com `decided_at = now()` e `decided_by` nulo. Notifica Bruno (`reason: archived`) e não Ana. Uma linha `group_archived` em `audit_log`, com `actor_id` = Ana |
| G31 | Jogo do Quinta `open`, inserido direto; depois só `confirmed`; depois só `cancelled` e `completed` | Ana chama `archive_group(quinta)` | `GROUP_HAS_ACTIVE_GAMES` nos dois primeiros. Aceito no terceiro (RN17) |
| G32 | — | Bruno chama `archive_group(quinta)`; Diego chama | `NOT_GROUP_ADMIN`; `NOT_FOUND` |
| G33 | Depois do G30 | Ana chama `update_group(quinta, ...)` e `regenerate_group_invite(quinta)` | `NOT_FOUND` nos dois: o grupo arquivado não tem mais membros |

### 11.2 RLS e contexto (RN107)

pgTAP, em `supabase/tests/database/groups_security.test.sql`. Os jogos usados para contexto são inseridos direto, como `postgres`, com o admin na mesma transação (`modelo-dados.md`, 4.3).

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| K01 | Base | Bruno lê `groups`; Diego lê `groups` | Bruno vê o Quinta, com o `invite_code`. Diego não vê nenhuma linha |
| K02 | Base | Bruno lê `group_members`; Diego lê | Bruno vê Ana e Bruno. Diego, nenhuma linha |
| K03 | Bruno saiu do Quinta (`leave_group`) | Bruno lê `groups` e `group_members` | Nenhuma linha |
| K04 | Quinta arquivado | Ana lê `groups` | Nenhuma linha |
| K05 | Diego com solicitação pendente e uma recusada no Quinta | Diego, Ana, Bruno e Carla leem `group_join_requests` | Diego vê as duas dele. Ana vê as duas. Bruno e Carla, nenhuma |
| K06 | Ana logada | `insert`, `update` e `delete` em `groups`, `group_members` e `group_join_requests` | `42501` em todos |
| K07 | Base | Bruno lê `profiles`; Diego lê `profiles` | Bruno vê a própria linha e a da Ana. Diego vê só a própria (RN107, negativo) |
| K08 | Carla e Diego com linhas no mesmo jogo avulso: Carla `cancelled` na lista e Diego com `left_at` preenchido na espera | Diego lê `profiles` | Vê a Carla: jogo passado e espera contam como contexto |
| K09 | Diego com solicitação pendente no Quinta | Ana lê o perfil do Diego; Bruno lê | Ana vê (RN107, exceção 2). Bruno não vê |
| K10 | Depois do K09, Ana recusa a solicitação | Ana lê o perfil do Diego | Não vê |
| K11 | Depois do K09, Ana aprova a solicitação | Bruno lê o perfil do Diego | Vê, pelo contexto do grupo |
| K12 | Bruno sai do Quinta, sem jogo em comum com a Ana | Ana lê o perfil do Bruno | Não vê: o contexto acaba com a saída |
| K13 | Quinta arquivado | Ana lê o perfil do Bruno | Não vê |
| K14 | Base | Bruno lê `profile_private` | Só a própria linha. A da Ana não aparece, mesmo com contexto |
| K15 | `role anon` | `select` em `groups`, `group_members` e `group_join_requests` | `42501` nas três |

### 11.3 Fotos do grupo e de outras pessoas

Deno test, em `supabase/functions/_tests/avatars_test.ts`, junto da seção 10.3, com as contas e os grupos do seed (`setup.md`, seção 8): o Quinta, com Ana admin e Bruno e Carla membros, e o Domingo, só com o Bruno admin e a solicitação pendente do Diego.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| A07 | Ana logada | Envia um PNG para `groups/<quinta>/<uuid>.png` | Aceito |
| A08 | Bruno logado; Diego logado | Enviam um PNG para `groups/<quinta>/<uuid>.png` | Recusado pelo RLS nos dois |
| A09 | Foto do A07 | Bruno pede a URL assinada; Diego pede | Bruno recebe. Diego é recusado |
| A10 | Ana com foto de perfil | Bruno pede a URL assinada da foto da Ana; Diego pede | Bruno recebe (contexto). Diego é recusado (RN107) |
| A11 | Diego envia a própria foto de perfil | Bruno pede a URL assinada dela; Ana pede | Bruno recebe: Diego tem solicitação pendente no Domingo, que Bruno administra. Ana é recusada |
| A12 | Foto do A07 | Bruno apaga; Ana apaga | O de Bruno não remove o arquivo. O da Ana remove |
| A13 | Ana logada | Envia um PNG para `groups/nao-e-uuid/x.png` | Recusado, sem erro de conversão no banco |

### 11.4 Prévia do convite

Deno test, em `supabase/functions/preview-invite/index_test.ts`, contra o Supabase local com o seed. "Chama" é `functions.invoke('preview-invite', { code, kind: 'group' })`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| Q01 | Diego logado | Chama com `VoleiQuinta1` | HTTP 200: `kind = group`, o `group_id` e o nome do Quinta, `photo_url` nulo, `is_member` e `has_pending_request` falsos |
| Q02 | Bruno logado | Chama com `VoleiQuinta1` | `is_member` verdadeiro |
| Q03 | Diego logado | Chama com `VoleiDomingo` | `has_pending_request` verdadeiro, `is_member` falso |
| Q04 | Diego logado | Chama com `voleiquinta1` e com `VoleiQuinta2` | HTTP 404, `INVITE_INVALID`, nos dois |
| Q05 | Sem login; Diego logado sem `code`; Diego logado com `kind: 'team'` | Chama | HTTP 401 `NOT_AUTHENTICATED`; HTTP 422 `INVALID_INPUT`; HTTP 422 `INVALID_INPUT`. Até a fatia 7, a terceira parte era `kind: game`, que passou a valer na fatia 8 (seção 16.3) |
| Q06 | Ana põe uma foto no Quinta | Diego chama com `VoleiQuinta1` | `photo_url` é uma URL assinada que baixa a foto, mesmo com o Diego sem acesso ao bucket |
| Q07 | Diego logado | Chama com `VoleiQuinta1` | Nenhuma linha nova em `group_join_requests` nem em `notifications`: a prévia não grava nada |

### 11.5 Concorrência

Deno test, em `supabase/functions/_tests/concurrency/groups_test.ts`, com conexões separadas e cada cenário repetido 50 vezes, como na seção 8.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| C13 | Diego sem solicitação no Quinta | Duas chamadas simultâneas de `request_group_join('VoleiQuinta1')` pelo Diego | Uma cria a solicitação. A outra recebe `JOIN_REQUEST_PENDING`. Sempre uma só pendente (RN12) |
| C15 | Diego com solicitação pendente; Ana e Bruno admins | Ao mesmo tempo, Ana aprova e Bruno recusa | Uma decisão vale e a outra recebe `REQUEST_NOT_PENDING`. Diego é membro se, e só se, a aprovação venceu |

O C14 (dois admins que rebaixam um ao outro ao mesmo tempo) foi retirado em 15/11/2026, por decisão do responsável: é uma situação pouco provável. As funções de grupo bloqueiam a linha do grupo, então as chamadas simultâneas ficam em fila (research R2 de `specs/002-grupos`).

### 11.6 App

**Validação**, teste unitário em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U08 | ` VoleiQuinta1 `, `Volei Quinta1`, `VoleiQuinta`, `VoleiQuinta1!`, `voleiquinta1` | Código de convite digitado | `VoleiQuinta1`, `VoleiQuinta1`, inválido (11 caracteres), inválido, `voleiquinta1` (a caixa é mantida) |

**Conversão de erros**, em `app/test/core/errors/`:

| ID | Exceção recebida | `ErrorCode` |
|----|------------------|-------------|
| E13 | `PostgrestException` `P0001` com cada código da seção 7.7 do `docs/copy.md` | O `ErrorCode` da mesma linha |
| E14 | `FunctionException` da `preview-invite` com HTTP 404 e `{ "error": { "code": "INVITE_INVALID" } }` | `inviteInvalid` |

**Telas**, testes de widget com os repositórios trocados por dublês (`docs/ui/telas.md`, seção 6):

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S18 | Meus grupos | Nenhum grupo | Estado vazio com `groupsEmptyTitle` e os botões **Criar grupo** e **Entrar com código** |
| S19 | Meus grupos | Grupos `Vôlei de Quinta` (Ana admin, 3 integrantes, 2 solicitações) e `Areia` (Ana membro, 1 integrante) | Ordem: `Areia`, `Vôlei de Quinta`. O Quinta tem o selo **Admin** e o subtítulo "3 integrantes · 2 solicitações". O Areia, "1 integrante", sem selo |
| S20 | Criar grupo | Nome vazio; nome com 61 caracteres; criar sem foto | Erro `groupNameRequired`; erro `groupNameTooLong`, sem chamar o servidor; `create_group` chamado e `update_group` não, abre o detalhe, e o voltar não retorna à criação |
| S21 | Criar grupo | Criar com foto; depois, outro caso em que o envio da foto falha | Chamadas nesta ordem: `create_group`, envio para `groups/<id>/...`, `update_group`. Na falha, abre o detalhe do mesmo jeito, com o `SnackBar` `groupCreatedPhotoFailed` |
| S22 | Entrar com código | Campo vazio; `VoleiQuinta` (11); prévia responde `INVITE_INVALID` | `groupJoinCodeRequired`; `groupJoinCodeInvalid`, sem chamar a prévia; `errorInviteInvalid` no campo |
| S23 | Entrar com código | Prévia com `is_member`; com `has_pending_request`; nos dois falsos | **Abrir o grupo**; o aviso `groupJoinPending`, sem **Pedir para entrar**; **Pedir para entrar** |
| S24 | Entrar com código | Pedir é aceito; pedir responde `JOIN_REQUEST_PENDING`; responde `ALREADY_MEMBER`; responde `INVITE_INVALID` | Estado pendente; estado pendente, sem `SnackBar`; estado "Já é membro"; volta à etapa 1 com o erro no campo |
| S25 | Detalhe do grupo | Membro comum; admin com 2 pendentes; único membro | Sem **Solicitações** e **Editar grupo**, com **Sair do grupo**; com as duas linhas e "2 solicitações pendentes"; sem **Sair do grupo** |
| S26 | Detalhe do grupo | Sair, confirmar, aceito; depois `leave_group` responde `LAST_ADMIN`; o repositório não acha o grupo | Volta a Meus grupos com `groupLeft`; `SnackBar` `errorLastAdmin`; estado "não encontrado" |
| S27 | Convite | Membro com código; admin com código; Gerar novo código e confirmar; membro com convite desativado; admin com convite desativado | Código, **Compartilhar** e **Copiar código**, sem as ações de admin; com **Gerar novo código** e **Desativar convite**; `regenerate_group_invite` e o código novo na sheet; `groupInviteAskAdmin`, sem botão; **Gerar código**, que chama `regenerate_group_invite` sem confirmação |
| S28 | Convite | Copiar código; Compartilhar | O `Clipboard` recebe só o código, com `groupInviteCopied`; o compartilhamento recebe `groupInviteShareText` com o nome e o código |
| S29 | Integrantes | Ana (admin) e Bruno e Carla (membros), com Ana logada | Ordem: Ana (você), com o selo; depois Bruno e Carla. Tocar em Bruno abre a sheet com **Ver perfil**, **Tornar admin** e **Remover do grupo**. Tocar em si abre **Deixar de ser admin** |
| S30 | Integrantes | Bruno logado (membro) toca em Ana; toca em si | Abre `/people/<ana>`; nada acontece |
| S31 | Integrantes | Tornar Bruno admin; remover Carla e confirmar; Ana, única admin, deixa de ser admin e o repositório responde `LAST_ADMIN` | `set_group_role` e `groupMemberNowAdmin`; `remove_group_member` e `groupMemberRemoved`; `SnackBar` `errorLastAdmin` |
| S32 | Solicitações | Duas pendentes; aprovar a primeira; recusar a segunda; uma terceira responde `REQUEST_NOT_PENDING`; Bruno (membro) abre a rota | Ordem por `created_at`; `decide_join_request(true)`, a linha sai, `groupRequestApproved`; `decide_join_request(false)`, `groupRequestRejected`; `SnackBar` e a lista relê; estado "não encontrado" |
| S33 | Editar grupo | Salvar com foto nova no lugar da antiga; Excluir, confirmar, aceito; Excluir com `GROUP_HAS_ACTIVE_GAMES`; Bruno (membro) abre a rota | Chamadas nesta ordem: envio da foto, `update_group`, remoção da antiga; volta a Meus grupos com `groupDeleted`; `SnackBar` `errorGroupHasActiveGames`; estado "não encontrado" |
| S34 | Perfil de outra pessoa | Bruno com `name = 'Bruno Lima'` e `nickname = 'Brunão'`; Diego sem apelido; o repositório não acha o perfil | `Brunão` no título e `Bruno Lima` embaixo; só o nome; estado "não encontrado" |
| S35 | Todas as telas da seção 6 do `telas.md` e a sheet do convite | Fonte do sistema em 150% | Nenhum *overflow* |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local com o seed, pelos `scripts/` (`setup.md`, 3.1). Cada fluxo deixa o seed como encontrou:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L12 | Diego logado | Entra com o código `VoleiQuinta1` e pede para entrar; sai e entra como Ana, aprova em Solicitações do Quinta; sai e entra como Diego; no fim, Diego sai do grupo | Diego vê o Vôlei de Quinta em Meus grupos e Ana, Bruno e Carla em Integrantes. Depois de sair, o grupo some da lista |
| L13 | Ana logada | Cria o grupo `L13 <data e hora>`, abre o convite, gera um código novo e exclui o grupo em Editar grupo | O código muda na sheet. Depois da exclusão, o grupo não aparece em Meus grupos |
| L14 | Ana logada | No Quinta, torna a Carla admin e depois a deixa como membro | O selo **Admin** aparece e some na linha da Carla |

**Conferência manual**, no emulador:

| ID | O que conferir |
|----|----------------|
| M05 | **Compartilhar** abre o seletor do Android, e o texto chega ao WhatsApp com o nome do grupo e o código no fim, que dá para copiar sozinho e colar em **Entrar com código** |

## 12. Jogo e lista de presença (fatia 4)

Decisões de 16/11/2026. Base: `contratos-api.md` (seção 4 e a extensão de `leave_group`), `rls-matriz.md` (fatia 4), `docs/ui/telas.md` (seção 7) e `docs/copy.md` (seção 8). Os cenários T01 a T10 (seção 3) e C01 a C07 (seção 8) também são da fatia 4 e rodam junto destes.

**Base dos cenários pgTAP**, inserida como `postgres` no começo de cada teste, sem depender do seed: a base da seção 11 (o grupo **Quinta**, com Ana admin e Bruno membro), mais **Carla** e **Edu** como membros do Quinta. Diego continua sem grupo. Ana e Bruno têm chave Pix; Carla e Edu, não, salvo quando o cenário diz. Ana tem telefone visível; Bruno, telefone oculto.

**Jogo base**, inserido direto, como `postgres`: do Quinta, com prazo em `now() + 1 dia`, início 2 h depois do prazo e fim 2 h depois do início; total 9.000 e limite 3 (estimativa de 3.000); Ana como admin, recebedora e primeira da lista. "Jogo iniciado" é o mesmo jogo com o início em `now()` ou antes, e "jogo depois do fim", com o fim em `now()` ou antes, sempre respeitando prazo ≤ início < fim. "Prazo vencido" é o prazo 1 h antes de `now()` e o início 1 h depois.

"Notifica" é conferido em `notifications`: o tipo, o `user_id` e o `data` da tabela "Dados das notificações de jogo" do `contratos-api.md` (seção 4). Os resultados de B03, B04 e B06 passam a ser as listas da fatia 4 da `rls-matriz.md`.

**Cenários por etapa.** A fatia 4 roda em três etapas, cada uma com a sua especificação e as suas sessões 2 a 4 (`plano-implementacao.md`, fatia 4; `trabalho-com-agente.md`, 3.1). A divisão segue as etapas sugeridas pelo plano, com o limite de vagas junto da edição, na etapa A, para a tela de edição nascer inteira. Um cenário que precisa de dado de uma etapa seguinte o insere direto, como `postgres` (por exemplo, a linha da espera no O20). As listas do B03, B04 e B06 crescem a cada etapa, só com o que ela cria:

| Etapa | Escopo | Cenários |
|-------|--------|----------|
| **A** | Criar, ver e editar o jogo, inclusive o limite de vagas, com entrada na lista; Meus jogos, detalhe e chave Pix do recebedor | J01 a J13, O01 a O07, O20 a O23, T03 a T05, C01, C02, C04, C05, W01 a W11, W13 a W15, U09 a U11, S36 a S42, S50 a S53, L15 (sem o cancelamento), M06 |
| **B** | Saídas, remoção e lista de espera, com a concorrência | O08 a O19, T01, T02, T06 a T10, C03, C06, S43 a S47, L16, L17 |
| **C** | Admins do jogo, cancelamento, saída do grupo com jogos e telefone visível | J14 a J21, H01 a H10, C07, C16, W12, U12, S48, S49, S54 a S58, L15 (o cancelamento), L18, L19, M07 |

S59 e S60 crescem a cada etapa, com as telas dela. E15 também: cada etapa acrescenta os códigos das funções que cria. E16 entra na etapa C.

### 12.1 Criar, editar, cancelar e admins

pgTAP, em `supabase/tests/database/games_functions.test.sql`.

**Criar (RF26 a RF32, RN05, RN06, RN20 a RN23, RN40)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| J01 | Ana logada | `create_game(quinta, '  Quadra do Sesc  ', null, prazo, início, fim, 9000, 3)` | Retorna `game_id`, `status = open` e um `invite_code` de 12 caracteres base62. O jogo tem o local `Quadra do Sesc` e `created_by` e `receiver_id` = Ana. `game_admins` tem só a Ana, com `added_by` nulo. `game_participants` tem uma passagem `active` da Ana, com `joined_at = now()`. `game_limit_history` tem uma linha com 3. Nenhuma notificação |
| J02 | Bruno logado | `create_game(null, ...)` (avulso) | Aceito, com `group_id` nulo e Bruno admin, recebedor e primeiro da lista (RN20) |
| J03 | Ana logada | `create_game` com limite 1 | `status = confirmed` (RN40) |
| J04 | Carla logada, sem chave Pix | `create_game(quinta, ...)` | `RECEIVER_NEEDS_PIX_KEY`. Nenhuma linha em `games` (RN22) |
| J05 | Diego logado; Ana com um `uuid` que não é grupo; Ana com o grupo **Antigo**, arquivado | `create_game` | `NOT_FOUND` nos três |
| J06 | Ana logada | Prazo 1 µs depois do início; início igual ao fim; início em `now()`; início 1 h antes de `now()` (prazo antes dele); prazo igual ao início | `INVALID_GAME_DATES`; `INVALID_GAME_DATES`; `START_IN_PAST`; `START_IN_PAST`; aceito (RN23: prazo ≤ início) |
| J07 | Ana logada | Local `''`, `'   '` e com 121 caracteres; link `http://maps.app.goo.gl/x`; total 0; limite 0 | `INVALID_INPUT` em todos. Com local de 120 caracteres, link `https://maps.app.goo.gl/x`, total 1 e limite 1, aceito |
| J08 | `role authenticated` sem `sub` | `create_game` | `NOT_AUTHENTICATED` |

**Editar (RF36, RN23, RN33 a RN35)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| J09 | Jogo base com Bruno na lista e Edu na espera | Ana chama `update_game` com outro local e o início 1 h mais tarde | Dados gravados. Notifica Bruno (`game_updated`), e não Ana nem Edu |
| J10 | Jogo base com Bruno na lista | Bruno chama `update_game`; Diego chama | `NOT_GAME_ADMIN`; `NOT_FOUND` |
| J11 | Jogo iniciado; jogo cancelado | Ana chama `update_game` | `GAME_STARTED`; `GAME_NOT_OPEN` |
| J12 | Jogo base | Ana chama `update_game` com o início no passado; com o prazo depois do início | `START_IN_PAST`; `INVALID_GAME_DATES`. Nada muda |
| J13 | Prazo vencido; Bruno cancelou fora do prazo (`late_cancellation = true`) | Ana chama `update_game` com o prazo igual ao início, depois do cancelamento do Bruno | A passagem do Bruno continua com `late_cancellation = true` (RN35) |

**Cancelar (RF39, RN43, RN67, RN114)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| J14 | Jogo base com Bruno e Carla na lista (cheio) e Edu na espera | Ana chama `cancel_game`; depois chama de novo; depois Edu chama `join_waitlist` | `status = cancelled`, `cancelled_at = now()`, `cancelled_by` = Ana. Notifica Bruno, Carla e Edu (`game_cancelled`), e não Ana. Depois, `GAME_NOT_OPEN` nas duas chamadas |
| J15 | Jogo iniciado; jogo depois do fim | Ana chama `cancel_game` | Aceito nos dois (RN43: até a conclusão) |
| J16 | Jogo base | Bruno chama `cancel_game`; Diego chama | `NOT_GAME_ADMIN`; `NOT_FOUND` |

**Admins do jogo (RF34, RF35, RN25 a RN27)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| J17 | Jogo base com Bruno na lista e Edu na espera | Ana chama `add_game_admin` com Bruno; de novo com Bruno; com Edu; com Diego | Bruno vira admin, com `added_by` = Ana; `ALREADY_GAME_ADMIN`; `ADMIN_MUST_BE_PARTICIPANT` (RN27); `ADMIN_MUST_BE_PARTICIPANT`. Nenhuma notificação |
| J18 | Ana é a única admin | Ana chama `remove_game_admin` com ela mesma; com Carla, que não é admin | `LAST_GAME_ADMIN`; `NOT_GAME_ADMIN_TARGET` |
| J19 | Depois do J17 | Ana chama `remove_game_admin` com ela mesma | Aceito. Ana continua na lista e recebedora. Bruno fica como único admin |
| J20 | Bruno admin (J17) | Bruno sai da lista antes do prazo; depois chama `update_game` | Bruno continua em `game_admins` (RN26), e o `update_game` é aceito |
| J21 | Jogo base | Bruno, membro e não admin, chama `add_game_admin`; Diego chama | `NOT_GAME_ADMIN`; `NOT_FOUND` |

### 12.2 Lista, espera e status

pgTAP, em `supabase/tests/database/games_list.test.sql`, junto dos cenários T01 a T10.

**Entrar e encher (RF47, RF51, RF55, RN03, RN41, RN50 a RN52)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| O01 | Jogo base, só com a Ana | Bruno chama `join_game` | Retorna `participant_id` e `status = open`. Passagem `active` com `joined_at = now()`. 2 vagas ocupadas. Nenhuma notificação |
| O02 | Ana e Bruno na lista | Carla chama `join_game` | `status = confirmed` (RN41). Notifica Ana e Bruno (`game_confirmed`), e não Carla |
| O03 | Lista cheia (Ana, Bruno e Carla) | Edu chama `join_game`; `join_waitlist`; `join_waitlist` de novo; Bruno chama `join_waitlist` | `GAME_FULL`; linha na espera com `joined_at = now()` e `left_at` nulo; `ALREADY_ON_WAITLIST`; `ALREADY_PARTICIPANT` |
| O04 | Jogo base, Aberto | Edu chama `join_waitlist` | `GAME_NOT_FULL` (RN51) |
| O05 | Bruno na lista | Bruno chama `join_game` | `ALREADY_PARTICIPANT` |
| O06 | Jogo base; jogo avulso do Bruno | Diego chama `join_game` e `join_waitlist` no jogo base; Carla chama `join_game` no avulso | `NOT_FOUND` nos três: nenhum deles vê o jogo |
| O07 | Jogo iniciado, com vaga; jogo cheio iniciado; jogo cancelado | Edu chama `join_game`; `join_waitlist`; `join_game` | `GAME_STARTED` (T04); `GAME_STARTED` (T05); `GAME_NOT_OPEN` |

**Sair (RF50, RN29, RN57, RN60, RN61)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| O08 | Lista cheia, Edu na espera | Bruno chama `leave_game` antes do prazo | `outcome = cancelled_on_time`. Passagem `cancelled`, com `left_at = now()` e `late_cancellation = false`. 2 ocupadas e `status = open` (RN42). Notifica Edu (`waitlist_slot_opened`, `reason: slot_freed`). Edu continua na espera (RN51) |
| O09 | Prazo vencido, Bruno na lista | Bruno chama `leave_game` | `outcome = cancelled_late`, `late_cancellation = true` |
| O10 | Jogo iniciado e ainda não terminado, lista cheia, Edu com linha na espera | Bruno chama `leave_game` | `outcome = left_after_start`. Passagem `left_after_start`, `absent = true`, `absence_source = left_after_start`. 3 ocupadas, `status = confirmed`. Nenhuma notificação |
| O11 | Jogo base; jogo iniciado | Ana, a recebedora, chama `leave_game` | `RECEIVER_LOCKED` nos dois (RN29, F07) |
| O12 | Jogo depois do fim; jogo cancelado | Bruno chama `leave_game` | `LIST_LOCKED` (T10); `GAME_NOT_OPEN` |
| O13 | Carla fora da lista | Carla chama `leave_game`; Diego chama | `NOT_PARTICIPANT`; `NOT_FOUND` |
| O14 | Prazo vencido; Bruno cancelou fora do prazo | Bruno chama `join_game`; depois `leave_game` | A passagem antiga ganha `cancellation_voided_at = now()`, e a nova é `active`, no fim da ordem (RN56). A nova saída é `cancelled_late`, e a passagem antiga continua anulada |

**Espera (RF49, RN51, RN53, RN54)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| O15 | Edu na espera, e o jogo voltou a Aberto (O08) | Edu chama `join_game` | Entra na lista. A linha da espera fica com `left_at = now()` (RN54) |
| O16 | Edu na espera, lista cheia | Edu chama `leave_waitlist`; de novo; depois `join_waitlist` | `left_at = now()`; `NOT_ON_WAITLIST`; `left_at` nulo e `joined_at = now()`, no fim da ordem |

**Remover (RF54, RF59, RN58)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| O17 | Lista cheia, Edu na espera | Ana chama `remove_participant` com Bruno | Retorna `status = open`. Passagem `removed`, com `removal_reason = by_admin` e `late_cancellation` nulo. Notifica Bruno (`removed_from_game`) e Edu (`waitlist_slot_opened`) |
| O18 | Jogo base com Bruno na lista | Ana remove a si mesma; Ana remove a Carla, fora da lista; Bruno remove a Ana; Ana remove o Bruno com o jogo iniciado | `CANNOT_REMOVE_SELF` (F12); `NOT_PARTICIPANT`; `NOT_GAME_ADMIN`; `GAME_STARTED` |
| O19 | Bruno admin e na lista | Bruno remove a Ana, a recebedora | `RECEIVER_LOCKED` (RN29) |

**Limite de vagas (RF52, RF53, RN41, RN42, RN59)**

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| O20 | Lista cheia (3), Edu na espera | Ana chama `set_slot_limit(4)` | Retorna `slot_limit = 4` e `status = open`. Linha nova em `game_limit_history`, com `effective_from = now()`. Notifica Edu (`waitlist_slot_opened`, `reason: limit_increased`) e Bruno e Carla (`game_updated`), e não Ana |
| O21 | 3 na lista, limite 4 | Ana chama `set_slot_limit(3)`; depois `(2)`; depois `(0)` | `status = confirmed`, notifica Bruno e Carla (`game_updated` e `game_confirmed`); `SLOT_LIMIT_BELOW_PARTICIPANTS`; `INVALID_INPUT` |
| O22 | Limite 3 | Ana chama `set_slot_limit(3)` | Aceito, sem linha nova no histórico e sem notificação |
| O23 | Jogo iniciado; jogo cancelado; jogo base | Ana chama `set_slot_limit(5)` nos dois primeiros; Bruno chama no terceiro | `GAME_STARTED` (RN34); `GAME_NOT_OPEN`; `NOT_GAME_ADMIN` |

### 12.3 Saída do grupo com jogos (RF22, RF102, RN14, RN16)

pgTAP, em `supabase/tests/database/groups_games.test.sql`. Estende a seção 11.1, em que `games_left` voltava vazio.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| H01 | Prazo vencido, com Bruno na lista; um segundo jogo do Quinta, cheio e não iniciado, com Bruno na espera e Edu na espera | Bruno chama `leave_group(quinta)` | A passagem do Bruno fica `removed`, com `removal_reason = left_group` e `late_cancellation` nulo: sem multa candidata, mesmo depois do prazo (RN14). A linha dele na espera fica com `left_at = now()`. `games_left` traz os dois jogos. O status de cada jogo é recalculado |
| H02 | Bruno com passagem `active` num jogo do Quinta iniciado e com passagem num jogo concluído, inseridos direto | Bruno chama `leave_group(quinta)` | As duas passagens não mudam, e `games_left` não traz esses jogos (RN14, item 3) |
| H03 | Bruno admin, junto da Ana, de um jogo do Quinta Aberto, de um iniciado e de um cancelado | Bruno chama `leave_group(quinta)` | Bruno sai de `game_admins` nos dois primeiros e continua no cancelado (RN14, item 2) |
| H04 | Bruno único admin de um jogo Aberto do Quinta, com a Ana como recebedora | Bruno chama `leave_group(quinta)` | `MEMBER_IS_ONLY_GAME_ADMIN`, com `detail.game_ids` = esse jogo. Nada muda |
| H05 | Bruno criou um jogo Aberto do Quinta: é recebedor e único admin | Bruno chama `leave_group(quinta)` | `MEMBER_IS_RECEIVER`, com `detail.game_ids` = esse jogo: ser recebedor vem antes. Nada muda |
| H06 | Bruno recebedor de um jogo do Quinta iniciado | Bruno chama `leave_group(quinta)` | `MEMBER_IS_RECEIVER` (RN16 vale para `open` e `confirmed`, iniciados ou não) |
| H07 | Os dados do H01; depois os do H05 | Ana chama `remove_group_member(quinta, bruno)` | Os mesmos efeitos do H01, mais a notificação `removed_from_group` ao Bruno; depois, `MEMBER_IS_RECEIVER` |
| H08 | Bruno recebedor de um jogo avulso Aberto e na lista de outro avulso | Bruno chama `leave_group(quinta)` | Aceito. Os jogos avulsos não mudam |
| H09 | Bruno único admin de um jogo do Quinta cancelado | Bruno chama `leave_group(quinta)` | Aceito: só os jogos `open` e `confirmed` bloqueiam |
| H10 | Depois do H01 | Bruno lê `games`; chama `join_game` e `join_waitlist` no primeiro jogo | Vê os dois jogos em que teve passagem e nenhum outro do Quinta; `NO_GAME_ACCESS` nas duas chamadas |

### 12.4 RLS e visibilidade (RN101, RN102, RN107)

pgTAP, em `supabase/tests/database/games_security.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| W01 | Jogo base com Ana e Bruno na lista; Carla membro, fora da lista | Ana, Bruno, Carla e Diego leem `games` | Os três primeiros veem o jogo. Até a fatia 7, com o `invite_code`; desde a fatia 8, a coluna sai da leitura e o código vem de `get_game_invite` (decisão de 02/12/2026, CV04). Diego, nenhuma linha |
| W02 | Jogo base com Bruno na lista e Edu na espera | Os mesmos leem `game_admins`, `game_participants` e `game_waitlist` | Ana, Bruno e Carla veem todas as linhas. Diego, nenhuma |
| W03 | Jogo avulso do Bruno, com uma linha do Diego na espera, com `left_at` preenchido | Ana lê `games`; Diego lê | Ana não vê o avulso. Diego vê: passar pela espera conta (`can_view_game`) |
| W04 | Edu saiu do Quinta com uma passagem `removed` no jogo base; outro jogo do Quinta sem passagem dele | Edu lê `games` | Vê só o jogo base |
| W05 | Jogo base com Bruno na lista | Ana lê `game_limit_history`; Bruno lê | Ana vê a linha. Bruno, nenhuma |
| W06 | Ana logada | `insert`, `update` e `delete` em `games`, `game_admins`, `game_participants`, `game_waitlist` e `game_limit_history` | `42501` em todos |
| W07 | `role anon` | `select` nas cinco tabelas | `42501` em todas |
| W08 | Jogo base: Ana recebedora, com chave CPF e telefone visível; Bruno na lista, Carla na espera, Edu com passagem `cancelled` | Bruno, Carla, Edu e Diego chamam `get_profile_contact(ana)` | Bruno: telefone e chave. Carla e Edu: telefone (contexto) e chave nula (RN102). Diego: tudo nulo |
| W09 | Jogo iniciado, com Bruno `left_after_start` | Bruno chama `get_profile_contact(ana)` | Recebe a chave |
| W10 | Jogo base cancelado, com Bruno ainda `active` | Bruno chama `get_profile_contact(ana)` | Chave nula: o jogo foi cancelado (RN102) |
| W11 | Jogo concluído, inserido direto, com Edu `cancelled` e um valor `pending` dele devido à Ana; depois o valor passa a `paid` | Edu chama `get_profile_contact(ana)` | Recebe a chave; depois, chave nula |
| W12 | Bruno com telefone oculto | Ana chama `get_profile_contact(bruno)`; Ana chama `get_profile_contact(ana)` | Telefone nulo (RN101); o próprio telefone e a própria chave |
| W13 | Os dados do W04, mais o avulso do Bruno | Edu chama `get_game_groups` com o jogo base, o outro jogo do Quinta, o avulso e um `uuid` qualquer | Uma linha só: o jogo base, com o `group_id` e o nome do Quinta |
| W14 | Depois do W13, o jogo base cancelado e o Quinta arquivado | Edu chama `get_game_groups` com o jogo base | Continua recebendo o nome do Quinta (RN17) |
| W15 | — | Catálogo `pg_publication_tables` da publicação `supabase_realtime` | Exatamente `games`, `game_participants` e `game_waitlist`. **A partir da etapa A da fatia 7**, também `notifications` (NR08) |

### 12.5 Concorrência

Deno test, em `supabase/functions/_tests/concurrency/games_test.ts`, com conexões separadas e cada cenário repetido 50 vezes, como na seção 8. Roda os cenários C01 a C07 e mais:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| C16 | Jogo Aberto do Quinta, sem o Bruno | Ao mesmo tempo, Bruno chama `join_game` e `leave_group(quinta)` | Bruno nunca fica com passagem `active` sem ser membro: ou a entrada vence e a saída o retira (o jogo vem em `games_left`), ou a saída vence e a entrada recebe `NOT_FOUND`, porque o Bruno, sem passagem, não pode mais ver o jogo (`contratos-api.md`, `join_game`) |

### 12.6 App

**Formatação e entrada**, testes unitários em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U09 | Digitar `1`; `1`, `2`, `0`, `0`, `0`; `0`; apagar tudo; digitar além de `2147483647` | Campo de dinheiro (`docs/ui/telas.md`, 7.2) | `R$ 0,01` e 1; `R$ 120,00` e 12000; `R$ 0,00` e 0 (erro `gameTotalRequired` ao criar); vazio; o dígito a mais é ignorado (R09) |
| U10 | 28/11/2026 (sáb), início 20:00, fim 22:00; início 23:00, fim 01:00; início 20:00, fim 20:00; prazo 28/11 18:00 | Instantes do formulário, de `America/Fortaleza` para UTC | `2026-11-28T23:00:00Z` e `2026-11-29T01:00:00Z`; fim `2026-11-29T04:00:00Z`, com a dica "Termina dom, 29/11."; erro `gameEndSameAsStart`; `2026-11-28T21:00:00Z` |
| U11 | (9000, 3), (10000, 3), (1, 10), (2147483647, 12) | Estimativa por pessoa | 3000, 3334, 1, 178956971, só com inteiros |
| U12 | `+5586999998888`; `+558633224455` | `formatPhone` e os links | `(86) 99999-8888`, `tel:+5586999998888` e `https://wa.me/5586999998888`; `(86) 3322-4455` |

**Conversão de erros**, em `app/test/core/errors/`:

| ID | Exceção recebida | `ErrorCode` |
|----|------------------|-------------|
| E15 | `PostgrestException` `P0001` com cada código da seção 8.8 do `docs/copy.md` | O `ErrorCode` da mesma linha |
| E16 | `PostgrestException` `P0001` `MEMBER_IS_RECEIVER`, com `details` `{"game_ids":["<id1>","<id2>"]}` | `memberIsReceiver`, com os dois IDs |

**Telas**, testes de widget com os repositórios e o relógio trocados por dublês (`docs/ui/telas.md`, seção 7):

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S36 | Meus jogos | Próximos com um jogo Aberto do Quinta com a Ana na lista, um Confirmado com a Ana em 2º na espera e um avulso; um cancelado | Ordem pelo início. Cards com "Vôlei de Quinta" ou "Avulso", vagas "2/12" e os selos "Na lista" e "2º na espera". O cancelado só aparece no chip **Anteriores** |
| S37 | Meus jogos | Nenhum jogo | Estado vazio com `gamesEmptyUpcomingTitle` e o botão **Criar jogo** |
| S38 | Criar jogo | Sem chave Pix; tocar em **Cadastrar chave Pix** | Aviso `gamePixNeededBody` e **Criar jogo** desabilitado; abre `/profile/pix` |
| S39 | Criar jogo | Aberta pelo Quinta; por Meus jogos com um grupo só; com dois grupos, e criar sem escolher | Grupo Quinta escolhido; o grupo escolhido; erro `gameGroupRequired`, sem chamar o servidor |
| S40 | Criar jogo | Campos vazios; prazo depois do início; link `http://`; fim igual ao início; início 23:00 e fim 01:00 | Erros nos campos (`gameLocationRequired` etc.); `gameDeadlineAfterStart`; `gameMapsInvalid`; `gameEndSameAsStart`; a dica `gameEndsNextDay`. O servidor não é chamado nos quatro primeiros |
| S41 | Criar jogo | Tudo válido, com **Avulso** | A dica `gameGroupStandaloneHint`. `create_game` com `p_group_id` nulo e os instantes do U10. Abre o detalhe, o voltar não retorna à criação, e aparece `gameCreated` |
| S42 | Detalhe | Bruno, membro fora da lista, num jogo Aberto; num Confirmado; num avulso de outra pessoa em que ele tem passagem cancelada | **Entrar na lista**; **Entrar na lista de espera** com `gameFullHint`; `gameNeedsInvite`, sem botão. Nos três, `gamePixOnlyParticipants` no lugar da chave |
| S43 | Detalhe | Bruno na lista, antes do prazo pelo relógio; Sair e confirmar, com o servidor devolvendo `cancelled_on_time`; outro caso com `cancelled_late` | Confirmação com `gameLeaveOnTimeBody`; `leave_game` e `gameLeftOnTime`; `gameLeftLate`, porque o resultado vem do servidor |
| S44 | Detalhe | Ana, recebedora, na lista; tocar em **Copiar chave** | Aviso `gameReceiverCannotLeave`, sem **Sair da lista**. A chave aparece formatada; o `Clipboard` recebe a chave sem formatação, com `gamePixCopied` |
| S45 | Detalhe | Bruno em 2º na espera, jogo Confirmado; o mesmo com o jogo Aberto | `gameWaitlistNotice` com "2º" e **Sair da lista de espera**; **Entrar na lista** e **Sair da lista de espera** |
| S46 | Detalhe | `join_game` responde `GAME_FULL` | `SnackBar` `errorGameFull`, a tela relê, e o pé passa a **Entrar na lista de espera** |
| S47 | Detalhe | Relógio entre o início e o fim, Bruno na lista, Sair; relógio depois do fim | Selo `gameInProgress` e confirmação com `gameLeaveAfterStartBody`; selo `gameAwaitingCompletion` e aviso `gameListLocked`, sem botão |
| S48 | Detalhe | Ana admin antes do início; depois do início; antes do início, tocar no Bruno, Remover e confirmar; tocar na própria linha | Menu com **Editar jogo**, **Admins do jogo** e **Cancelar jogo**; sem **Editar jogo**; `remove_participant` e `gameParticipantRemoved`; nada acontece |
| S49 | Detalhe | **Cancelar jogo** e confirmar | `cancel_game`, `gameCancelled`, a tela relê, o topo diz "Cancelado" e o pé fica vazio |
| S50 | Detalhe | Lista com Ana (recebedora e admin), Bruno (saiu após o início) e Carla; espera com Edu e Diego | Numeração 1 a 3 pela entrada; selos **Recebedor** e **Admin** na Ana e "Saiu após o início" no Bruno; "Lista · 3 de 3"; espera com "1º na espera" e "2º na espera" |
| S51 | Detalhe | O dublê do Realtime emite um evento | O repositório é lido de novo, sem `SnackBar` |
| S52 | Detalhe | O repositório não acha o jogo | Estado "não encontrado" |
| S53 | Editar jogo | 3 ocupadas e limite 4; mudar o limite e o local e salvar; mudar só o local; `set_slot_limit` aceito e `update_game` com erro; Bruno, não admin, abre a rota | − desabilitado no 3, com `gameSlotsOccupiedHint`; `set_slot_limit` antes de `update_game`, e `gameSaved`; só `update_game`; `SnackBar` com a tela aberta; estado "não encontrado" |
| S54 | Admins do jogo | Ana e Bruno admins, Bruno fora da lista; **Adicionar admin**; adicionar a Carla; remover o Bruno; Ana deixa de ser admin e confirma | Subtítulos "Na lista" e "Fora da lista"; a sheet lista a Carla (na lista) e não o Edu (na espera); `add_game_admin` e `gameAdminAdded`; `remove_game_admin` e `gameAdminRemoved`; volta ao detalhe com `gameAdminSteppedDown` |
| S55 | Detalhe do grupo | Dois jogos Abertos e um cancelado do grupo; tocar em **Criar jogo**; grupo sem jogos | **Próximos jogos** com os dois cards; abre `/games/new` com o grupo; `groupGamesEmpty` |
| S56 | Detalhe do grupo | Sair e confirmar, com `games_left` de dois jogos; outro caso com `MEMBER_IS_RECEIVER` e dois `game_ids`; tocar num card da sheet | A confirmação tem `groupLeaveGamesBody`, e o `SnackBar` é `groupLeftWithGames` com "2 jogos"; sheet com `groupLeaveBlockedTitle`, `groupBlockedReceiverBody` e os dois cards; abre o detalhe do jogo |
| S57 | Integrantes | Remover o Bruno, com `MEMBER_IS_ONLY_GAME_ADMIN` | Sheet com `groupRemoveBlockedTitle` e `groupRemoveBlockedOnlyAdminBody`, com "Brunão" |
| S58 | Perfil de outra pessoa | `get_profile_contact` devolve `+5586999998888`; tocar em **Ligar** e em **WhatsApp**; devolve nulo | Linha **Telefone** com `(86) 99999-8888`; o dublê do `url_launcher` recebe `tel:+5586999998888` e `https://wa.me/5586999998888`; sem a linha |
| S59 | Todas as telas da seção 7 do `telas.md` e as sheets | Fonte do sistema em 150% | Nenhum *overflow* |
| S60 | Meus jogos, detalhe, criação e Admins do jogo | Leitura pelo TalkBack (`Semantics`) | Card com `gameCardLabel`; botões `gameMenuLabel`, `gameOpenMaps`, `gameSlotLimitDecrease` e `gameSlotLimitIncrease` com rótulo e área de 48 × 48 |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local com o seed, pelos `scripts/` (`setup.md`, 3.1). Cada fluxo deixa o que se vê no seed como encontrou:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L15 | Ana logada | No Vôlei de Quinta, toca em **Criar jogo**, cria o jogo `L15 <data e hora>` para depois de amanhã, com limite 2; abre o detalhe; cancela o jogo | O jogo aparece em **Próximos jogos** do grupo e em Meus jogos. O detalhe mostra a Ana na lista, com os selos **Recebedor** e **Admin**, e a chave Pix dela. Depois de cancelado, o jogo sai de Próximos e aparece em **Anteriores** |
| L16 | Bruno logado | No Quinta Aberto do seed, entra na lista e sai antes do prazo; no Quinta Confirmado, em que ele está na espera, sai da espera e entra de novo | O Brunão aparece e some da lista, com `gameJoined` e `gameLeftOnTime`; a lista de espera some e volta como "Lista de espera · 1" |
| L17 | Ana logada, no detalhe do Quinta Aberto do seed | O teste, com um cliente Supabase separado logado como Carla, chama `join_game` e depois `leave_game` | A Carlinha aparece na lista em até 5 s sem puxar a tela, e some depois (Realtime) |
| L18 | Ana logada | Edita o local e o limite do Quinta Confirmado do seed (de 2 para 3) e depois devolve os valores; em **Admins do jogo**, torna a Carla admin e depois a remove | O detalhe mostra o local novo e "Lista · 2 de 3", com o status Aberto; depois, os valores do seed e o status Confirmado. A Carlinha aparece e some na lista de admins |
| L19 | Carla logada | Tenta sair do Vôlei de Quinta; toca no card da sheet | Sheet de bloqueio com `groupBlockedReceiverBody` e o jogo da Carla; abre o detalhe dele. Carla continua no grupo |

**Conferência manual**, no celular, com o build da produção:

| ID | O que conferir |
|----|----------------|
| M06 | RNF04: do toque no card de um jogo até a lista visível, em até 2 s em ao menos 9 de 10 medições, com a internet 4G do celular |
| M07 | **Abrir no Maps** abre o Google Maps no local do link; **Ligar** abre o discador com o número; **WhatsApp** abre a conversa com o número |

## 13. Conclusão, multas e rateio (fatia 5)

Decisões de 18/11/2026. Base: `contratos-api.md` (seção 5), `modelo-dados.md` (seção 6, `complete_game`), `rls-matriz.md` (fatia 5), `docs/ui/telas.md` (seção 8) e `docs/copy.md` (seção 9). Os cenários das seções 3 a 8 marcados para a fatia 5 (T11 a T16, R01 a R10, I01 a I12, F01 a F14, V01 a V11, C08 e C09) rodam junto destes, em pgTAP e Deno, com os resultados escritos lá.

**Base dos cenários pgTAP**, inserida como `postgres` no começo de cada teste, sem depender do seed: a base da seção 12 (o grupo **Quinta**, com Ana admin e Bruno, Carla e Edu membros; Diego sem grupo), mais as pessoas que o cenário pedir para completar a lista (Davi, Fábio e outras, membros do Quinta). Ana, Bruno e Carla têm chave Pix; Edu não, salvo quando o cenário diz.

**Jogo base**, inserido direto, como `postgres`: do Quinta, com prazo, início e fim nos horários da seção 2 levados para o passado, de modo que `now()` fique depois do fim e antes de `fim + 1h` ("jogo depois do fim"); Ana como admin, recebedora e primeira da lista; total e limite pelo cenário. As passagens, os cancelamentos, as faltas e o histórico de limite também são inseridos direto, com os instantes do cenário. "Jogo concluído" é o resultado de `complete_game` sobre ele, salvo quando o cenário insere os valores direto.

"Notifica" é conferido em `notifications`, com o tipo, o `user_id` e o `data` da tabela "Dados das notificações de conclusão" do `contratos-api.md` (seção 5). Os resultados de B03, B04 e B06 passam a ser as listas da fatia 5 da `rls-matriz.md`.

**Cenários por etapa.** A fatia 5 roda em três etapas, cada uma com a sua especificação e as suas sessões 2 a 4 (`plano-implementacao.md`, fatia 5; `trabalho-com-agente.md`, 3.1). A etapa A cria `complete_game` já com a assinatura final; a etapa B acrescenta ao corpo dela as faltas marcadas pelo admin e a isenção automática, sem mudar o contrato. Um cenário que precisa de dado de uma etapa seguinte o insere direto, como `postgres`. As listas do B03, B04 e B06 crescem a cada etapa, só com o que ela cria:

| Etapa | Escopo | Cenários |
|-------|--------|----------|
| **A** | Conclusão manual e automática, rateio; Rateio do jogo e detalhe do jogo concluído | T11 a T15, R01 a R07, R09, R10, F03, F04, C08, Z01 a Z07, Y01 a Y03, Y05 a Y07, U13, S61 a S66, S68, S69 (sem Isentos), L20, M08 |
| **B** | Faltas, multas e isenções, automática e manual; histórico da pessoa no jogo | T16, I01 a I12, F01, F02, F05 a F14, R08, C09, Z08, Z09, S67, S69 (Isentos), S70, S71, L21 |
| **C** | Troca de recebedor e totais; aba Cobranças | V01 a V11, Z10 a Z15, Y04, S72 a S74, L22 |

S75 e S76 crescem a cada etapa, com as telas dela. E15 também, com os códigos das funções que a etapa cria. O seed ganha, na etapa A, um jogo do Quinta concluído com valores e um jogo depois do fim aguardando conclusão, e na etapa B uma multa Pendente e um valor Isento (`setup.md`, seção 8).

- **Decisão de 18/11/2026 (responsável):** `complete_game` nasce na etapa A com o passo a passo inteiro do `modelo-dados.md` (seção 6), inclusive a isenção automática (RN62), as faltas de `p_absent_user_ids` e a notificação `penalty_waived`, para a produção nunca cobrar multa que a regra isenta entre as etapas (research R1 de `specs/006-conclusao-etapa-a`). A divisão da tabela continua valendo para os **cenários**: os da etapa B passam a conferir um comportamento que já existe.
- **F03** fica na etapa A porque a conclusão automática mantém as faltas de saída após o início (RN49) desde o começo. **F07** e **F12** repetem regras da fatia 4 (RN29, RN58) e entram na etapa B só como regressão.
- **C09** cita a marcação de pagamento, que só existe na fatia 6. Na fatia 5, ele roda com a multa Pendente do Edu e duas chamadas simultâneas de `waive_penalty`, por Ana e por outro admin do jogo: uma vale, a outra recebe `CHARGE_NOT_PENDING`. O C09 como está escrito, com `mark_charge_paid`, roda na fatia 6.

### 13.1 Conclusão

pgTAP, em `supabase/tests/database/completion_functions.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| Z01 | Jogo base do R01 (total 25.000, limite 12, 10 na lista com Ana, Carla e Davi com multa de cancelamento mantida) | Ana chama `complete_game` | Jogo `completed`, `share_cents = 2084`, `completed_at = now()`, `completion_mode = manual`. 11 valores `pending`, todos com `receiver_id` = Ana. Um `charge_events` por valor, de nulo para `pending`, com `actor_id` = Ana. Uma linha `game_completed` em `audit_log`. Notifica `game_completed` às passagens que ocupam vaga, exceto Ana, e `charge_created` a cada pagador. **A partir da etapa A da fatia 7** (RN110, decisão de 30/11/2026): só `charge_created`, com `origin` `completion`, a cada pagador, e nenhum `game_completed`, porque Ana concluiu e é a única sem valor (CN01) |
| Z02 | Jogo base do R06 (6 na lista) | Ana chama `complete_game` | Devolve `share_cents` 2.084, `total_to_receive_cents` 10.420, `receiver_covered_cents` 14.580, `uncovered_slots` 6, `penalties_exempted` 0 e `charges_created` 5 |
| Z03 | Jogos base do R01, R04, R06 e R07 | Ana chama `preview_complete_game` com os mesmos parâmetros e depois `complete_game` | O *preview* devolve os mesmos números da conclusão. Antes da conclusão, `games`, `game_participants`, `charges`, `charge_events`, `notifications` e `audit_log` continuam iguais ao início do teste |
| Z04 | Jogo base | Bruno chama `complete_game` e `preview_complete_game`; Ana chama num jogo cancelado, num já concluído e com um `uuid` qualquer; Ana chama com `p_total_cents` 0 e −1 | `NOT_GAME_ADMIN`; `GAME_NOT_OPEN`, `GAME_NOT_OPEN` e `NOT_FOUND`; `INVALID_INPUT`. Nada é gravado em nenhum caso |
| Z05 | Jogo base com `fim + 1h <= now()` e Edu `left_after_start` com falta | Roda `auto_complete_due_games` | `completion_mode = automatic`, o total não muda, Edu tem `absence_penalty` (F03). Os `charge_events` e o `audit_log` têm `actor_id` nulo. Notifica `game_completed` a todas as passagens que ocupam vaga, inclusive Ana. **A partir da etapa A da fatia 7:** `game_completed` só a Ana, e `charge_created` aos pagadores (CN02) |
| Z06 | Jogo concluído | Ana chama `cancel_game` e de novo `complete_game` | `GAME_NOT_OPEN` nos dois. `share_cents`, `total_cents` e os valores não mudam (RN36) |
| Z07 | Banco após reset | Lê `cron.job` | Uma tarefa que chama `auto_complete_due_games()`, com o agendamento `*/5 * * * *` |

### 13.2 Isenção e troca de recebedor

pgTAP, em `supabase/tests/database/completion_functions.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| Z08 | Jogo concluído do F09, com a multa Pendente do Edu; Carla na lista, sem ser admin | Ana chama `waive_penalty`; Carla chama sobre outra multa; Ana chama com um `uuid` qualquer | `waived`, `waive_reason = manual_waiver`, `waived_by` = Ana, um `charge_events` de `pending` para `waived` com `actor_id` = Ana, e notifica `penalty_waived` ao Edu com `reason` `manual_waiver`; `NOT_GAME_ADMIN`; `NOT_FOUND` |
| Z09 | Jogo base do I01, com outra recebedora (nota da seção 5) | A recebedora, admin do jogo, conclui | `late_cancellation_exempt = true` na passagem de quem foi isento e `false` nas mantidas. Notifica `penalty_waived` a quem foi isento, com `charge_id` nulo e `reason` `automatic` |
| Z10 | Jogo base antes do início, com Carla na lista | Ana chama `change_receiver(carla)` | `games.receiver_id` = Carla. Uma linha em `receiver_changes` com o antigo, o novo, o autor e o instante. Nenhum valor. Notifica `receiver_changed` a Carla. `audit_log` com `receiver_changed`. Devolve `charges_transferred` 0 e `charge_created` falso |
| Z11 | Depois do Z10 | Ana sai da lista; Carla tenta sair | Ana sai (`cancelled`). Carla recebe `RECEIVER_LOCKED` (RN29) |
| Z12 | Depois do Z10, com Carla também admin do jogo | Ana chama `leave_group(quinta)` | O jogo não aparece como bloqueio de recebedor (RN16): a saída segue as regras da seção 12.3 |
| Z13 | Jogo base antes do início | Bruno chama `change_receiver(carla)`; Ana chama `change_receiver(edu)`, com Edu na lista e sem chave Pix | `NOT_GAME_ADMIN`; `RECEIVER_NEEDS_PIX_KEY` |
| Z14 | Depois do Z10 | Ana conclui | Os valores são devidos a Carla, e Ana tem um `share` como qualquer participante (seção 7, "Antes da conclusão") |
| Z15 | Base do V02 | Ana chama `change_receiver(carla)` | Os efeitos do V02. Mais: um `charge_events` de `pending` para `waived` no valor de Carla, com a nota `receiver_change`; notifica `receiver_changed` a Carla, Davi e Edu e `charge_created` a Ana (a partir da fatia 7, com `origin` `receiver_change`); devolve `charges_transferred` 2 e `charge_created` verdadeiro |

### 13.3 Rateio, isenção automática, faltas e troca

pgTAP, em `supabase/tests/database/completion_split.test.sql`, um teste por linha das seções 4 a 7, com os resultados escritos lá. Cada cenário confere também as notas de "Em todos" da sua seção.

### 13.4 RLS (RN76, RN32)

pgTAP, em `supabase/tests/database/completion_security.test.sql`.

**Base:** jogo concluído, inserido direto: Ana recebedora e admin; Edu admin, na lista, com `share` Pendente; Bruno com `share` Pendente; Carla com `absence_penalty` Pendente; Fábio com passagem `cancelled` no prazo, sem valor; Diego fora do jogo.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| Y01 | Base | Ana, Edu, Bruno, Carla, Fábio e Diego leem `charges` | Ana e Edu veem os três valores. Bruno e Carla, só o próprio. Fábio e Diego, nenhum |
| Y02 | Base, com os `charge_events` da conclusão | Os mesmos leem `charge_events` | O mesmo recorte do Y01 |
| Y03 | Base, com uma linha em `receiver_changes` | Ana, Edu e Bruno leem `receiver_changes` | Ana e Edu veem a linha. Bruno, nenhuma |
| Y04 | Base do V02, com Edu como único admin (Ana deixou de ser admin), depois da troca Ana → Carla | Ana, Carla e Davi leem `charges` | Ana vê o valor Pago de Bruno (devido a ela) e o próprio `share` novo, e não vê os de Davi e Edu. Vê também o valor Isento de Carla, que continua devido a ela (research R8 de `specs/008-conclusao-etapa-c`). Carla, nova recebedora, vê todos. Davi, só o próprio. Carla não lê `receiver_changes` |
| Y05 | Ana logada | `insert`, `update` e `delete` em `charges`, `charge_events` e `receiver_changes`; `select` em `audit_log` | `42501` em todos |
| Y06 | `role anon` | `select` nas três tabelas | `42501` em todas |
| Y07 | Ana logada | Chama `auto_complete_due_games()` | `42501` |

### 13.5 Concorrência

Deno test, em `supabase/functions/_tests/concurrency/completion_test.ts`, com conexões separadas e cada cenário repetido 50 vezes, como na seção 8. Roda o C08 e o C09 na forma da fatia 5 (início desta seção). No C08, a conclusão automática é disparada pela chamada direta a `auto_complete_due_games`, com a conexão de `postgres`.

### 13.6 App

**Formatação**, teste unitário em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U13 | 2.076, 0 e −8, com o recebedor Ana | Texto do valor por conta do recebedor (`docs/ui/telas.md`, seção 8) | `R$ 20,76`; `R$ 0,00`; a frase `splitReceiverExtra`: "Ana recebe R$ 0,08 a mais que o total, pelo arredondamento." |

**Conversão de erros:** o E15 passa a cobrir também os códigos da seção 9.6 do `docs/copy.md`.

**Telas**, testes de widget com os repositórios e o relógio trocados por dublês (`docs/ui/telas.md`, seção 8). Os números dos dublês são os da seção 4:

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S61 | Detalhe | Jogo concluído do R01, visto por Bruno, com `share` Pendente de 2.084, e Edu com `absent = true`; o mesmo jogo visto por Ana | Topo com **Concluído** e sem selo de tempo; trio "10/12", "R$ 20,84" e "R$ 250,00"; card **Rateio** com "Parte do jogo", "R$ 20,84" e **Pendente**; selo **Faltou** no Edu; sem lista de espera e sem pé. O menu da Ana tem **Trocar recebedor** e **Admins do jogo**, sem **Editar jogo**, **Concluir jogo** e **Cancelar jogo** |
| S62 | Detalhe | Jogo Aberto depois do fim, visto por Ana (admin) e por Bruno; o mesmo jogo antes do fim, visto por Ana | Ana: botão **Concluir jogo** com `gameCompleteHint`, e a opção no menu. Bruno: o aviso `gameListLocked`. Antes do fim, sem a opção no menu |
| S63 | Concluir jogo | Abre com o R01; muda o total para R$ 300,00; o *preview* demora; o *preview* falha | `preview_complete_game` com total nulo; o campo com "R$ 250,00"; o resumo com "R$ 20,84", "R$ 229,24" e "Por conta de Ana" "R$ 20,76". 400 ms depois da mudança, novo *preview* com 30.000. **Concluir jogo** desabilitado enquanto o *preview* não volta e depois da falha, que mostra **Tentar de novo** |
| S64 | Concluir jogo | *Preview* do R06 | O aviso em `owe`: "6 vagas ficaram sem ninguém. R$ 145,80 fica por conta de Ana." |
| S65 | Concluir jogo | *Preview* do R04 | "Ana recebe R$ 0,08 a mais que o total, pelo arredondamento.", sem sinal de menos |
| S66 | Concluir jogo | Tocar em **Concluir jogo** e confirmar; outro caso com `GAME_NOT_OPEN`; outro com o total apagado | Confirmação com `completeConfirmTitle`; `complete_game` com o mesmo total e as mesmas faltas do último *preview*; `gameCompleted`; a tela vira o Rateio, e o voltar leva ao detalhe. `errorGameNotOpen` e volta ao detalhe. Erro `gameTotalRequired`, sem chamar o servidor |
| S67 | Concluir jogo | Edu `left_after_start` com falta, Carla e Bruno na lista; marcar Carla; desmarcar Edu; *preview* com `penalties_exempted` 2; `ABSENT_NOT_PARTICIPANT` ao concluir | Edu já marcado, com "Saiu às 20:30"; Ana fora da lista, com `completeReceiverNoAbsence`. *Preview* com `[edu, carla]`, depois com `[carla]`. "2 multas de cancelamento isentadas: sobraram vagas." `SnackBar`, e a tela relê e refaz o *preview* |
| S68 | Rateio | Bruno com `share` Pendente; Davi, que cancelou no prazo; Fábio, isento na conclusão | Bruno: **Seu valor** com "Parte do jogo", "R$ 20,84", **Pendente** e "Para Ana", sem totais e sem a lista. Davi: `splitNoChargeOnTime`. Fábio: `splitNoChargeExempt` |
| S69 | Rateio | Ana recebedora no R08 (uma multa isentada pelo admin); o mesmo com um valor cujo `receiver_id` é outra pessoa | Totais "R$ 0,00" recebido, "R$ 208,40" pendente e "Por conta de Ana" "R$ 41,60"; 10 linhas em **Valores**; 1 em **Isentos**, com `chargeWaivedManual`; em **Sem valor a pagar**, Ana com **Recebedor** e o isento com `historyExempt`. A linha de apoio "Para {nome}" no valor de outro recebedor |
| S70 | Rateio | Ana toca na multa Pendente do Edu, isenta e confirma; Ana toca num `share`; Bruno toca na multa; `CHARGE_NOT_PENDING` | Sheet com **Isentar multa**; confirmação com `waiveTitle`; `waive_penalty` e `penaltyWaived`. O perfil, sem sheet, nos dois casos seguintes. `SnackBar`, e a tela relê |
| S71 | Detalhe | Bruno cancelou às 18:30, fora do prazo, voltou às 19:00 e foi marcado faltoso, com `absence_penalty` Pendente; Carla só na lista; Davi cancelou no prazo | Card **Sua participação** do Bruno com `historyCancelledLate`, `historyVoided` com "19:00", `historyMarkedAbsent` e o valor "Multa por falta". Sem card para a Carla. Davi: `historyCancelledOnTime` |
| S72 | Detalhe, sheet | Ana troca o recebedor antes do início: lista com Bruno, Carla e Edu `left_after_start`; toca em Carla e confirma; outro caso com `RECEIVER_NEEDS_PIX_KEY` | `receiverChangeBeforeBody`; Brunão e Carlinha na lista, sem a Ana e sem o Edu; `receiverChangeConfirmTitle`; `change_receiver(carla)` e "Carlinha agora é o recebedor."; o `SnackBar` do código, com a sheet aberta |
| S73 | Detalhe, sheet | Jogo concluído; `RECEIVER_CHANGE_BLOCKED`; só Ana na lista | `receiverChangeAfterBody`; `SnackBar` e a sheet fecha; `receiverChangeEmpty` |
| S74 | Cobranças | Bruno deve `share` de 2.084 à Ana (qui, 19/11, Quadra do Sesc) e `absence_penalty` de 1.500 à Carla (sáb, 21/11, Ginásio Verdão); Ana tem 11 valores Pendentes a receber no jogo de 19/11; tocar numa linha; sem nenhum valor | Bruno: **A pagar** "R$ 35,84" e "em 2 jogos"; as duas linhas nessa ordem, com "Para Ana" e "Para Carlinha · Multa por falta"; contador 2 na aba. Ana: **A receber** "R$ 229,24", "de 11 pessoas" e a linha com "11 pessoas". Abre `/games/:gameId/split`. Estado vazio com `chargesEmptyTitle` |
| S75 | Todas as telas da seção 8 do `telas.md` e as sheets | Fonte do sistema em 150% | Nenhum *overflow* |
| S76 | Concluir jogo, Rateio, Cobranças e a barra inferior | Leitura pelo TalkBack (`Semantics`) | Caixas de falta com `completeAbsentLabel`; contador da aba com `chargesTabBadgeLabel`; botões e linhas tocáveis com rótulo e área de 48 × 48 |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local com o seed, pelos `scripts/` (`setup.md`, 3.1). A conclusão é definitiva, então cada fluxo prepara o próprio jogo: antes de abrir o app, o teste insere com a chave secreta um jogo `L2x <data e hora>` do Quinta, depois do fim, com Ana recebedora e admin e Bruno e Carla na lista (total R$ 90,00, limite 3). O seed não muda.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L20 | Ana logada, jogo `L20` | Abre o jogo pelo Quinta, toca em **Concluir jogo**, confere o resumo e conclui | Resumo com "R$ 30,00" por vaga e "R$ 60,00" a receber. O Rateio mostra Brunão e Carlinha com "R$ 30,00" e **Pendente**. O jogo vai para **Anteriores**, com **Concluído** |
| L21 | Ana logada, jogo `L21` | Marca a falta da Carla e conclui; no Rateio, isenta a multa dela | A Carlinha aparece com "Multa por falta" e, depois, em **Isentos**, com `chargeWaivedManual`. **Pendente** cai de "R$ 60,00" para "R$ 30,00" |
| L22 | Ana logada, jogo `L22` já concluído pelo teste | Troca o recebedor para o Bruno; abre Cobranças | O detalhe mostra o Brunão como recebedor. Cobranças mostra em **A pagar** a linha do `L22` com "Para Brunão" e "R$ 30,00" |

**Conferência manual**, com o build da produção:

| ID | O que conferir |
|----|----------------|
| M08 | RN45: um jogo de teste na produção, sem conclusão manual, aparece **Concluído** em até 1 h 05 min depois do fim, com `completion_mode = automatic` (o `pg_cron` da produção está ativo) |

## 14. Pagamentos, comprovantes e exclusão de conta (fatia 6)

Decisões de 24/11/2026. Base: `contratos-api.md` (seções 6 a 8), `docs/comprovantes-ia.md`, `rls-matriz.md` (fatia 6), `docs/ui/telas.md` (seção 9) e `docs/copy.md` (seção 10). Os cenários C09 (com `mark_charge_paid`, como está escrito na seção 8) e C10 a C12 rodam junto destes.

**Base dos cenários pgTAP**, inserida como `postgres` no começo de cada teste, sem depender do seed: a base da seção 13, com o nome da Ana trocado para **Ana Souza Lima** e a chave CPF `52998224725`. **Jogo concluído** do R01, inserido direto: início em 19/11/2026 às 20:00 (`America/Fortaleza`), parte de 2.084, Ana recebedora e admin, **Edu** também admin; **Fábio** com `share` Pendente de 2.084, devido à Ana; Bruno com `share` Pendente; Carla com `absence_penalty` Pendente; Diego fora do jogo. As datas fixas ficam no passado do relógio do teste.

**Leitura boa:** `p_reading` da seção 4 do `comprovantes-ia.md`, com `outcome = read`, 2.084, `2026-11-19T22:15`, `ANA SOUZA LIMA`, chave nula e um ID válido e livre. `record_receipt` é chamada como `service_role`, com o Fábio como pagador, o caminho `<charge>/<uuid>.jpg`, `image/jpeg` e 200.000 bytes.

"Notifica" é conferido em `notifications`, com o tipo, o `user_id` e o `data` da tabela "Dados das notificações de pagamento" (`contratos-api.md`, seção 6). B03, B04 e B06 passam às listas da fatia 6 da `rls-matriz.md`.

**Cenários por etapa.** A fatia 6 roda em três etapas, cada uma com a sua especificação e as suas sessões 2 a 4 (`plano-implementacao.md`, fatia 6):

| Etapa | Escopo | Cenários |
|-------|--------|----------|
| **A** | Valor a pagar com a chave Pix, marcar como pago e reverter | PG01 a PG07, C09, S77 (sem comprovantes), S84 (sem **Conferir comprovante**), S85 (sem **Para conferir**), L23 |
| **B** | Envio, leitura e análise de comprovantes | CP01 a CP24, RV01 a RV06, PR01 a PR10, NM01 a NM05, CF01 a CF26, RS01 a RS09, C10 a C12, C18, U14, S77 a S83, S84 (**Conferir comprovante**), S85 (**Para conferir**), L24, L25, M09 |
| **C** | Limpeza do Storage e exclusão de conta | SC01 a SC07, EX01 a EX12, RS10, C17, S86, S87, L26, M10 |

S88 e S89 crescem a cada etapa, com as telas dela. E15 também, com os códigos das funções que a etapa cria. E17 entra na etapa C.

- **Decisões de 25/11/2026 (responsável):** o S77 espera **Pagar para** com o nome embaixo, como no `charge.png`, no `telas.md` (9.2) e no `copy.md`, e não "Para Ana". Do S84, **Conferir comprovante** fica para a etapa B, com a tela do comprovante (`telas.md`, 9.5).
- **Na fatia 5:** a partir da etapa A, o S84 substitui o caso "Ana toca num `share`" do S70 (a Ana é a recebedora, e vê **Marcar como pago**), e o S85 substitui o toque na linha de **A pagar** do S74. Os outros casos do S70 e do S74 continuam.

### 14.1 Marcar como pago e reverter (RN84, RN85)

pgTAP, em `supabase/tests/database/payment_functions.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| PG01 | Valor do Fábio Pendente | Ana chama `mark_charge_paid` | `paid`, `paid_at = now()`, `paid_via = manual`. Um `charge_events` de `pending` para `paid` com `actor_id` = Ana. Notifica `charge_paid` ao Fábio, com `paid_via` `manual` e `receipt_id` nulo |
| PG02 | Valor do Fábio Pendente | Edu (admin, não recebedor), Fábio, Bruno e Diego chamam; Ana chama com um `uuid` qualquer | `NOT_CHARGE_RECEIVER`, `NOT_CHARGE_RECEIVER`, `NOT_FOUND`, `NOT_FOUND`; `NOT_FOUND` |
| PG03 | Valor `under_review`; valor `paid`; valor `waived` | Ana chama `mark_charge_paid` | `CHARGE_NOT_PENDING` nos três |
| PG04 | Depois do PG01 | Ana chama `revert_charge` | `pending`, `paid_at` e `paid_via` nulos. Um `charge_events` de `paid` para `pending` com `actor_id` = Ana. Notifica `charge_back_to_pending` ao Fábio, com `reason` `reverted`. `auto_reads_used` não muda |
| PG05 | Valor Pendente; valor pago por comprovante; depois do PG01, Edu e Fábio | Ana chama `revert_charge` nos dois primeiros; Edu e Fábio chamam no terceiro | `CHARGE_NOT_REVERTIBLE` nos dois; `NOT_CHARGE_RECEIVER` nos dois |
| PG06 | Depois do PG01: Ana passa o recebimento para o Bruno (`change_receiver`); depois, outro caso em que o Fábio excluiu a conta | Bruno e Ana chamam `revert_charge` sobre o valor do Fábio; no outro caso, Ana chama | Bruno: `NOT_CHARGE_RECEIVER`. Ana: aceito, e o valor volta a Pendente devido à Ana (RN32). No outro caso, `CHARGE_NOT_REVERTIBLE` e nada muda (RN104) |
| PG07 | Ana marca o valor do Bruno como pago e depois passa o recebimento para o Bruno (decisão de 24/11/2026) | Ana chama `revert_charge` sobre o valor do Bruno; depois, Ana volta o recebimento para ela e chama de novo | `CHARGE_NOT_REVERTIBLE`, e nada muda: o recebedor do jogo não volta a dever (RN85). Na volta, aceito, e o valor fica Pendente devido à Ana |

### 14.2 Conferência do comprovante (RN80, RN81, RN86, RN88, RN89)

pgTAP, em `supabase/tests/database/receipt_rules.test.sql`. Cada linha muda a leitura boa só no que diz.

| ID | Leitura ou dado | Resultado |
|----|-----------------|-----------|
| CP01 | Leitura boa | `approved`, `decided_at = now()`, `decided_by` nulo, `auto_read` verdadeiro, `auto_reads_used` 1; valor `paid`, `paid_via = receipt`. Um `charge_events` com o `receipt_id`. Notifica `payment_received` à Ana e `charge_paid` ao Fábio. `validation` com as quatro chaves verdadeiras. `extracted_paid_at` = 20/11/2026 01:15 UTC |
| CP02 | Nome nulo, chave `529.982.247-25` | `approved` |
| CP03 | Nome `ANA S LIMA` | `approved` |
| CP04 | Nome `Ana Sóuza Líma`, com acentos | `approved` |
| CP05 | Nome `MARIANA LIMA`, chave nula | `under_review`, `recipient` falso (palavra inteira) |
| CP06 | Perfil da Ana só com `Ana`; nome lido `ANA PAULA LIMA`, chave nula; o mesmo com a chave dela | `under_review`, `recipient` falso; `approved` |
| CP07 | Nome `BRUNO COSTA`, chave do Bruno | `under_review`, `recipient` falso |
| CP08 | Nome e chave nulos | `under_review`, `recipient` nulo |
| CP09 | A Ana trocou a chave para o telefone `+5586999998888` depois da conclusão; nome nulo e chave lida `(86) 99999-8888`; o mesmo com a chave antiga | `approved`; `under_review`, `recipient` falso (chave atual) |
| CP10 | Valor 2.083; 2.085; nulo | `under_review` nos três: `amount` falso, falso e nulo |
| CP11 | `2026-11-19T20:00`, com início às 20:00; `2026-11-19T19:59` | `approved`; `under_review`, `paid_at` falso |
| CP12 | Início do jogo às 20:00:40; `2026-11-19T20:00` | `approved` (minuto truncado) |
| CP13 | `paid_at` 1 dia depois de `now()`; 3 min depois | `under_review`, `paid_at` falso; `approved` (os dois com o restante bom) |
| CP14 | `paid_at` nulo; ID nulo | `under_review` nos dois, com a chave nula em `validation` |
| CP15 | ID de um comprovante `approved` do Bruno; de um `under_review` do Bruno | `rejected`, `duplicate_transaction`, `decided_at = now()`, nos dois. O valor do Fábio continua `pending`, com `auto_reads_used` 1. Sem notificação e sem `charge_events`. Devolve `error_code` `DUPLICATE_TRANSACTION` |
| CP16 | Depois do CP15, a Ana recusa o comprovante Em análise do Bruno; o Fábio envia de novo o mesmo ID | `approved` (RN89: o ID voltou a ficar livre) |
| CP17 | `auto_reads_used` 3, `outcome` `skipped_limit` | `under_review`, `auto_read` falso, `auto_reads_used` continua 3, `validation.skipped` `read_limit`. Notifica `receipt_needs_review` à Ana |
| CP18 | `outcome` `failed` | `under_review`, `auto_read` falso, `auto_reads_used` 0, `skipped` `api_failed` |
| CP19 | `outcome` `skipped_file` | `under_review`, `auto_read` falso, `auto_reads_used` 0, `skipped` `file_not_supported` |
| CP20 | Três recusas da Ana seguidas, com três leituras `read` ilegíveis | `auto_reads_used` 1, 2 e 3 |
| CP21 | Valor já `paid`, `under_review` ou `waived` | `CHARGE_NOT_PENDING`. Nenhum comprovante, e `auto_reads_used` não muda |
| CP22 | Caminho de outro valor; caminho já usado por um comprovante; pagador Bruno no valor do Fábio | `INVALID_INPUT`; `INVALID_INPUT`; `NOT_CHARGE_PAYER`. Nada é gravado |
| CP23 | A Ana passou o recebimento para o Bruno antes do envio; nome lido `ANA SOUZA LIMA`; o mesmo com o nome do Bruno (`Bruno Costa`) | `under_review`, `recipient` falso, `receiver_id` = Bruno; `approved`, `receiver_id` = Bruno (RN32) |
| CP24 | Ana logada (`authenticated`) | Chamar `record_receipt`: `42501` |

**Análise do recebedor (RN82, RN83, RN90)**, no mesmo arquivo:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| RV01 | Comprovante do Fábio Em análise | Ana aprova, sem observação | `approved`, `decided_by` = Ana, `decided_at = now()`, `receiver_note` nulo; valor `paid`, `paid_via = receipt`. Um `charge_events` com o `receipt_id` e `note` nulo. Notifica `charge_paid` ao Fábio, com `paid_via` `receipt` |
| RV02 | O mesmo | Ana recusa com `'  O valor está errado.  '` | `rejected`, `receiver_rejected`, `receiver_note` = `O valor está errado.`; valor `pending`. `charge_events` com `note` nulo. Notifica `charge_back_to_pending`, com `reason` `receipt_rejected`, sem a observação |
| RV03 | O mesmo | Ana recusa com observação nula, `'   '` e com 201 caracteres | `RECEIPT_NOTE_REQUIRED`, `RECEIPT_NOTE_REQUIRED`, `INVALID_INPUT`. Com 200, aceito |
| RV04 | O mesmo | Fábio, Edu (admin do jogo), Bruno e Diego aprovam; Ana com um `uuid` qualquer | `NOT_CHARGE_RECEIVER`; `NOT_FOUND` nos demais |
| RV05 | Depois do RV01; depois do RV02 | Ana aprova e recusa de novo | `RECEIPT_NOT_UNDER_REVIEW` nos quatro |
| RV06 | Valor do Fábio Em análise | Ana chama `change_receiver(bruno)` e `mark_charge_paid`; Edu chama `waive_penalty` sobre a multa da Carla, Em análise | `RECEIVER_CHANGE_BLOCKED`; `CHARGE_NOT_PENDING`; `CHARGE_NOT_PENDING` |

### 14.3 `process-receipt`

Deno test, em `supabase/functions/process-receipt/`, com a Claude API simulada e o Supabase local. O conjunto CF01 a CF26 (`comprovantes-ia.md`, seção 7) roda inteiro aqui, cada um com o resultado escrito lá.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| PR01 | Arquivo CF01 enviado pelo pagador | Chama com o valor e o caminho | HTTP 200, `result` `approved`, `error_code` nulo, `charge_status` `paid`, `auto_reads_used` 1. A API recebeu um bloco de imagem em base64 e nenhum dado do valor, do recebedor ou do jogo |
| PR02 | Sem token; token de conta excluída | Chama | 401 `NOT_AUTHENTICATED` |
| PR03 | Outra pessoa do jogo, sem ver o valor; o recebedor; valor que não existe | Chama | 404 `NOT_FOUND`; 403 `NOT_CHARGE_PAYER`; 404 `NOT_FOUND` |
| PR04 | Valor Pago | Chama | 409 `CHARGE_NOT_PENDING`, sem chamar a API |
| PR05 | Caminho de outro valor; corpo sem `charge_id`; caminho sem arquivo | Chama | 422 `INVALID_INPUT`; 422 `INVALID_INPUT`; 422 `RECEIPT_FILE_NOT_FOUND` |
| PR06 | Um texto gravado como `image/png` | Chama | 422 `RECEIPT_TYPE_INVALID`, sem chamar a API e sem comprovante |
| PR07 | A API devolve 500; 429 e depois sucesso; não responde em 25 s | Chama | `under_review`, `auto_reads_used` 0; `approved`, com duas chamadas; `under_review`, em até 28 s |
| PR08 | A API devolve `stop_reason` `refusal`; `max_tokens`; JSON fora do schema; um bloco de raciocínio antes do texto | Chama | `under_review` com `skipped` `api_failed` nos três primeiros; a leitura normal no quarto |
| PR09 | `auto_reads_used` 3 | Chama | `under_review`, sem chamar a API |
| PR10 | Um log capturado do PR01 | — | Sem nome, chave, valor, ID da transação nem caminho do arquivo |

**Normalização**, teste unitário Deno, `normalize_test.ts`:

| ID | Entrada | Resultado |
|----|---------|-----------|
| NM01 | `R$ 20,84`; `20,84`; `R$ 1.234,56`; `R$20,84` | 2084; 2084; 123456; 2084 |
| NM02 | `20.84`; `R$ 20,8`; `R$ 0,00`; `-20,84`; `20,84 e 1,00`; vazio | Nulo em todos |
| NM03 | `2026-11-19T22:15`; `2026-02-30T10:00`; `19/11/2026 22:15`; o primeiro com `payment_status` `scheduled` | O mesmo texto; nulo; nulo; nulo |
| NM04 | ` e18236120 202611200115\ns0123456789 `; com 31 caracteres; com 33; `D1823...` com 32 | `E18236120202611200115S0123456789`; nulo; nulo; nulo |
| NM05 | Chave `***.982.247-**`; `529.982.247-25`; `   ` | Nulo; `529.982.247-25`; nulo |
| NM06 | `R$ 4`; `R$ 1.828`; `20`; `R$ 0` (valor inteiro, sem centavos; decisão de 29/11/2026, achado no M09) | 400; 182800; 2000; nulo |

### 14.4 Limpeza do Storage (RN91, RN92)

Deno test, em `supabase/functions/storage-cleanup/`, com o Supabase local. As datas são gravadas direto.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| SC01 | Comprovante aprovado há 30 dias e 1 min; há 29 dias e 23 h | Roda | O primeiro: arquivo apagado, `storage_path` nulo e `file_deleted_at` preenchido, com os outros campos iguais. O segundo, intacto |
| SC02 | Comprovante Em análise há 60 dias; recusado por ID repetido há 31 dias; recusado pela Ana há 31 dias | Roda | O primeiro, intacto (RN92). Os outros dois, apagados |
| SC03 | Arquivo em `receipts` sem registro, de 25 h atrás; de 23 h | Roda | O primeiro, apagado. O segundo, intacto |
| SC04 | Em `avatars`: a foto antiga da Ana, a atual da Ana, a de um grupo arquivado, a de uma conta excluída e uma sem uso de 1 h atrás (as outras, de 25 h) | Roda | Apaga a antiga, a do grupo e a da conta. Mantém a atual e a de 1 h |
| SC05 | Roda duas vezes seguidas | Segunda vez | `receipts_deleted`, `orphans_deleted` e `photos_deleted` iguais a 0, sem erro |
| SC06 | Sem `x-internal-key`; com uma chave errada; com o JWT da Ana | Chama | 401 `NOT_AUTHENTICATED` nos três, e nada é apagado |
| SC07 | Banco após reset (pgTAP) | Lê `cron.job` | Uma tarefa diária de `storage-cleanup`, às `0 7 * * *` UTC (4h em `America/Fortaleza`) |

### 14.5 RLS e Storage

RS01 a RS05, RS09 e RS10 em pgTAP, em `supabase/tests/database/receipt_security.test.sql`. RS06 a RS08 em Deno, em `supabase/functions/_tests/receipts_test.ts`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| RS01 | Comprovante do Fábio para a Ana | Fábio, Ana, Edu (admin), Bruno e Diego leem `receipts` | Fábio e Ana veem. Os outros, nenhum |
| RS02 | Comprovante do Fábio recusado pela Ana; depois, Ana → Bruno | Ana e Bruno leem | Ana vê. Bruno, não |
| RS03 | Depois do RS02, o Fábio envia outro comprovante | Ana e Bruno leem | Ana vê só o antigo. Bruno, só o novo |
| RS04 | Comprovante recusado com observação | Edu lê `charge_events` do valor | Vê a transição, com `note` nulo |
| RS05 | Ana e Fábio logados; `role anon` | `insert`, `update` e `delete` em `receipts`; `select` como `anon` | `42501` em todos |
| RS06 | Valor do Fábio Pendente | Fábio envia um JPEG para `<charge>/<uuid>.jpg`; Ana e Bruno enviam; Fábio envia para o valor do Bruno, para `nao-e-uuid/x.jpg` e para `<charge>/sub/<uuid>.jpg` | Aceito; recusado pelo RLS em todos os outros |
| RS07 | Valor do Fábio Pago | Fábio envia; Fábio tenta sobrescrever e apagar o arquivo antigo | Recusado nos três |
| RS08 | Arquivo com registro | Fábio, Ana, Edu e Diego pedem a URL assinada; o mesmo com um arquivo sem registro | Fábio e Ana recebem. Edu e Diego, não. Sem registro, ninguém |
| RS09 | Fábio e Ana logados | Chamam `record_receipt`, `list_storage_cleanup` e `mark_receipts_file_deleted` | `42501` em todos |
| RS10 | Fábio com a conta excluída e o token ainda válido | `create_group`, `update` em `profiles` e em `profile_private`, `insert` em `terms_acceptances`, foto em `avatars` | `NOT_AUTHENTICATED` na função. As escritas não mudam nenhuma linha ou são recusadas |

### 14.6 Exclusão de conta (RN65, RN103, RN104)

pgTAP, em `supabase/tests/database/delete_account.test.sql`. O Fábio é membro do Quinta, sem papel de admin, com telefone, chave Pix, apelido, foto, um token e uma preferência, salvo quando o cenário diz.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| EX01 | Fábio sem valores em aberto; na lista de um jogo Confirmado (cheio) não iniciado, com o prazo vencido e a Carla na espera; na espera de outro; com uma solicitação pendente no Domingo | Chama `delete_account` | `{ "deleted": true }`. Passagem `removed` com `account_deleted`, sem falta e sem `late_cancellation`; o jogo volta a `open`, e a Carla recebe `waitlist_slot_opened`. Sai da espera e do grupo. Solicitação `cancelled`, com `decided_by` nulo. Um `account_deleted` em `audit_log`, com `data` sem nome, e-mail, telefone ou chave |
| EX02 | Depois do EX01 | Lê `profiles`, `profile_private`, `auth.users`, `auth.identities`, `auth.sessions`, `device_tokens`, `notification_preferences` | `Usuário removido`, apelido e foto nulos, `deleted_at` preenchido; telefone e chave nulos, `phone_visible` falso; e-mail `deleted-<id>@deleted.invalid`, sem senha, sem metadados, banido; nenhuma identidade, sessão, token ou preferência |
| EX03 | Fábio com um valor Pago e um comprovante aprovado | Chama `delete_account`; a Ana lê o rateio | Aceito. Valor, comprovante e eventos iguais. A Ana vê "Usuário removido" |
| EX04 | Valor a pagar Pendente; Em análise; a receber Pendente; a receber Em análise | Chama, em cada caso | `ACCOUNT_DELETE_BLOCKED` com `pending_charges`, `pending_charges`, `pending_receivables`, `pending_receivables`. Nada muda |
| EX05 | Fábio último admin de um grupo com outros membros; único membro de um grupo | Chama | `last_group_admin` nos dois |
| EX06 | Fábio único admin de um jogo Aberto; recebedor de um jogo Confirmado; os dois em jogos cancelados e concluídos | Chama | `game_sole_admin`; `game_receiver`; aceito |
| EX07 | Fábio na lista de um jogo em andamento; depois do fim, sem conclusão; `left_after_start` de um jogo não concluído | Chama | `unfinished_game` nos três |
| EX08 | Fábio cancelou fora do prazo num jogo não iniciado; o mesmo, com o cancelamento anulado (voltou à lista); cancelou no prazo; foi removido pelo admin | Chama | `unfinished_game`; aceito nos três seguintes |
| EX09 | EX07 (em andamento) depois que o jogo é concluído | Chama; a Ana marca o valor como pago; chama de novo | `pending_charges`; aceito |
| EX10 | Um valor Pendente, único admin de um grupo e na lista de um jogo em andamento | Chama | `detail.reasons` = `["pending_charges", "last_group_admin", "unfinished_game"]`, nesta ordem |
| EX11 | Ana, recebedora de um jogo concluído com todos os valores Pagos e sem outro bloqueio, excluiu a conta; Edu é admin do jogo | Edu chama `change_receiver(bruno)` | Aceito, `charge_created` falso, sem valor novo para a Ana (RN31.5, RN104) |
| EX12 | Conta excluída com o e-mail `fabio@voleiin.test` | Cria uma conta nova com o mesmo e-mail | Perfil novo, sem grupos, jogos nem valores do antigo |

### 14.7 Concorrência

Deno test, em `supabase/functions/_tests/concurrency/payments_test.ts`, 50 repetições. Roda C09 (etapa A), C10 a C12 (etapa B) e:

| ID | Etapa | Dado | Quando | Então |
|----|-------|------|--------|-------|
| C17 | C | Jogo Aberto antes do início, com Fábio na lista e com chave Pix | Ana troca o recebedor para o Fábio, e o Fábio exclui a conta | Ou a troca vence, e a exclusão recebe `ACCOUNT_DELETE_BLOCKED` com `game_receiver`; ou a exclusão vence, e a troca recebe `RECEIVER_MUST_BE_PARTICIPANT`. Nunca uma conta excluída como recebedora |
| C18 | B | Comprovante Em análise | Ana aprova e recusa ao mesmo tempo | Uma vale. A outra recebe `RECEIPT_NOT_UNDER_REVIEW`. O valor segue a que venceu |

- C10 a C12 chamam `record_receipt` direto, com a leitura pronta. No C11, as duas leituras são boas e têm IDs diferentes. No C12, `change_receiver` e `record_receipt` disputam o bloqueio do jogo: se a troca vence, o comprovante fica com o novo recebedor e é conferido contra ele; se o comprovante vence com `approved`, o valor fica Pago ao antigo; se vence com `under_review`, a troca recebe `RECEIVER_CHANGE_BLOCKED`.

### 14.8 App

**Formatação e modelos**, teste unitário em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U14 | `validation` com as quatro verdadeiras; com `amount` falso e `paid_at` nulo; com `skipped` `api_failed` | Linhas da conferência (`docs/ui/telas.md`, 9.4) | Quatro **Confere**; **Não confere** no valor e **Não lido** na data; só a frase `receiptSkippedApi` |
| U15 | A contagem 0, 1 e 2 em `chargesToPayGames` e `chargesToReceivePeople`; o `app_pt.arb` inteiro | Plurais do ARB (`docs/copy.md`, seção 7) | `em 0 jogos`, `em 1 jogo`, `de 0 pessoas`, `de 2 pessoas`; todo plural com `=1` também define `=0`. No português, a categoria `one` vale para 0 e 1, e sem o `=0` a contagem 0 mostrava o singular (achado no M09, 29/11/2026) |

**Conversão de erros**, em `app/test/core/errors/`: o E15 cobre também os códigos da seção 10.7 do `docs/copy.md`, inclusive pela resposta de erro da Edge Function (`{ "error": { "code" } }`).

| ID | Exceção recebida | `ErrorCode` |
|----|------------------|-------------|
| E17 | `PostgrestException` `P0001` `ACCOUNT_DELETE_BLOCKED`, com `details` `{"reasons":["pending_charges","unfinished_game"]}` | `accountDeleteBlocked`, com os dois motivos na ordem |

**Telas**, testes de widget com os repositórios e o relógio trocados por dublês:

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S77 | Valor a pagar | Fábio, Pendente, sem comprovante; tocar em **Copiar chave**; com um comprovante recusado pela Ana e um por ID repetido; Pago manual; Pago por comprovante; Em análise; Isento; aberto pela Ana | Topo com "R$ 20,84" e **Pendente**, **Pagar para** com "Ana", a chave "CPF · 529.982.247-25" e **Enviar comprovante**. `gamePixCopied`. Os dois comprovantes, do mais novo para o mais antigo, com **Recusado**, a observação e `receiptRejectedDuplicate`. `chargePaidManual`; `chargePaidReceipt`; o aviso `chargeUnderReviewNotice`, sem **Enviar comprovante**; `chargeWaivedManual`. Estado "não encontrado" |
| S78 | Enviar comprovante | Escolher uma imagem; um PDF; um arquivo de 11 MB; um `.docx`; `auto_reads_used` 3 | A conferência com a miniatura, ou o nome e o tamanho do PDF; `errorReceiptTooLarge` e `errorReceiptTypeInvalid`, sem enviar; o aviso `receiptNoMoreReads` |
| S79 | Enviar comprovante | Enviar; tocar fora e no voltar durante a leitura | `receiptReading`, a sheet não fecha, e o botão fica desabilitado. O arquivo vai para `<charge>/<uuid>.<ext>` e depois `process-receipt` é chamada uma vez |
| S80 | Enviar comprovante | Resultado `approved`; `under_review`; `rejected`; `CHARGE_NOT_PENDING`; sem conexão no meio; `receiptUploadFailed` | `receiptApproved`; `receiptUnderReview` com "Ana"; `receiptDuplicate`, com **Enviar outro**; `SnackBar`, fecha e relê; o erro, fecha e relê; erro na sheet, com **Tentar de novo** |
| S81 | Comprovante | Fábio, Em análise; recusado com observação; arquivo apagado; PDF | Selo, a imagem, sem botões e sem a conferência; a observação; `receiptFileDeleted` com a data; **Abrir PDF** |
| S82 | Comprovante | Ana, Em análise com `amount` falso e `paid_at` nulo; com `skipped`; Aprovado automático | **Conferência** com o esperado e o lido de cada linha, **Não confere** e **Não lido**; a frase do motivo; `receiptDecidedAuto`, sem botões |
| S83 | Comprovante | Ana toca em **Aprovar** e confirma; em **Recusar** sem observação, com 201 caracteres e com texto; `RECEIPT_NOT_UNDER_REVIEW` | `review_receipt(true)`, `receiptApprovedByYou`, e volta. Erro `receiptNoteRequired`; o campo para em 200; `review_receipt(false, texto)` e `receiptRejectedByYou`. `SnackBar`, e relê |
| S84 | Rateio | Ana toca no valor Pendente do Fábio; na multa Pendente da Carla; num Pago manual; num Pago por comprovante; num Em análise; Edu (admin) toca na multa; Bruno, antigo recebedor sem ser admin, com um Pago manual devido a ele | **Marcar como pago**; **Marcar como pago** e **Isentar multa**; **Reverter pagamento**; o perfil, sem sheet; **Conferir comprovante**; só **Isentar multa**. A seção **Devidos a você**, com a linha e **Reverter pagamento**. As confirmações `markPaidTitle` e `revertTitle`, as chamadas e os `SnackBar` |
| S85 | Cobranças | Ana com dois valores Em análise a receber; Fábio toca na linha de A pagar; sem nada a conferir | **Para conferir · 2**, do envio mais antigo para o mais novo, e a linha abre o comprovante. Abre `/charges/:chargeId`. Sem a seção |
| S86 | Excluir conta | Abre; toca em **Excluir minha conta** e volta; confirma; sem conexão | Os avisos `deleteKeeps` e `deleteLoses`; a confirmação destrutiva; `delete_account`, encerra a sessão e o login mostra `accountDeleted`; o erro, e a conta continua |
| S87 | Excluir conta | `ACCOUNT_DELETE_BLOCKED` com os seis motivos; tocar em cada um | `deleteBlockedTitle` e as seis linhas, na ordem. Pendências vão a Cobranças; grupo, a Grupos; jogo, a Jogos |
| S88 | Todas as telas da seção 9 do `telas.md` e as sheets | Fonte do sistema em 150% | Nenhum *overflow* |
| S89 | Valor a pagar, Enviar comprovante, Comprovante e Excluir conta | Leitura pelo TalkBack (`Semantics`) | Imagem do comprovante com `receiptImageLabel`; linhas da conferência lidas inteiras ("Valor, não confere. Esperado R$ 20,84, lido R$ 20,80"); botões e linhas com rótulo e área de 48 × 48 |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local, pelos `scripts/` (`setup.md`, 3.1). Cada fluxo prepara o próprio jogo concluído, como o L22 (total R$ 90,00, limite 3, Ana recebedora, Bruno e Carla com R$ 30,00 Pendente). A `process-receipt` local fala com um servidor simulado da Claude API, pela variável `ANTHROPIC_BASE_URL` do SDK, que só o `supabase functions serve` dos testes define (`scripts/functions-serve-stub.sh`, com o dublê `supabase/functions/_tests/claude_stub.ts`): a função não tem caminho de leitura falsa. O seletor de arquivo do app é trocado por um dublê.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L23 | Ana logada, jogo `L23` | No Rateio, marca o Brunão como pago e depois reverte | **Recebido** "R$ 30,00" e volta a "R$ 0,00". O status da linha acompanha |
| L24 | Bruno logado, jogo `L24` | Abre Cobranças, a linha do jogo, envia um comprovante com a leitura boa | Resultado aprovado, valor **Pago**, e a linha some de A pagar |
| L25 | Bruno envia um comprovante ilegível no jogo `L25`; Ana entra | Ana abre **Para conferir**, recusa com observação; Bruno entra | Bruno vê **Pendente**, o comprovante **Recusado** e a observação |
| L26 | Uma conta nova, criada pelo teste e membro do Quinta | Exclui a conta pelo Perfil | Volta ao login com `accountDeleted`. Entrar de novo dá `errorAuthInvalidCredentials` |

**Conferência manual**, com o build da produção:

| ID | O que conferir |
|----|----------------|
| M09 | Com a API real, ao menos três comprovantes reais do responsável, de bancos diferentes: o que foi lido, o resultado e o tempo (até 30 s, RNF04). Os arquivos não entram no repositório |
| M10 | Uma conta de teste da produção, com login por Google, excluída pelo app: não entra mais na conta antiga, e entrar de novo com o mesmo Google cria uma conta nova e vazia |


## 15. Notificações e tarefas agendadas (fatia 7)

Decisões de 30/11/2026. Base: `contratos-api.md` (seções 5, 7, 8 e 11), `modelo-dados.md` (seções 3 e 4.5), `rls-matriz.md` (fatia 7), `docs/ui/telas.md` (seção 10), `docs/copy.md` (seção 11) e o ADR 0020.

**Base dos cenários pgTAP**, inserida como `postgres`, sem depender do seed: a base da seção 14 (Ana Souza Lima recebedora e admin, Edu admin, Fábio, Bruno e Carla com valores, Diego fora), com o jogo em **Quadra do Sesc** e o Bruno com o apelido **Brunão**. Fábio e Ana têm um token cada (`tok-fabio`, `tok-ana`), inseridos direto; Bruno, Carla e Edu não têm. Ninguém tem linha em `notification_preferences`, salvo quando o cenário diz.

**"Pede o push"** = uma linha nova em `net.http_request_queue`, com a URL `<project_url>/functions/v1/send-push`, o cabeçalho `x-internal-key` e o corpo `{"notification_id": "<id>"}`, com o `project_url` e a chave do Vault local (`setup.md`, 5.2). Os testes não dependem de rede: o `pg_net` não processa a fila dentro da transação do teste.

"Notifica" continua conferido em `notifications`, com o tipo, o `user_id` e o `data` do `contratos-api.md`. B03, B04 e B06 passam às listas da fatia 7 da `rls-matriz.md`.

**Cenários por etapa.** A fatia 7 roda em duas etapas, cada uma com a sua especificação e as suas sessões 2 a 4 (`plano-implementacao.md`, fatia 7):

| Etapa | Escopo | Cenários |
|-------|--------|----------|
| **A** | Textos finais, push, tokens, preferências por categoria, sino e abertura da rota; um aviso por pessoa na conclusão e na troca | FM01 a FM04, NT01 a NT19, NC01, EN01 a EN06, CN01 a CN04, TK01 a TK05, NR01 a NR08, SP01 a SP06, Z01, Z05 e Z15 (atualizados), U16, S90 a S94, L27, L28, M11 |
| **B** | Lembretes de prazo, de início e de fim, cobrança das 9h e 20h e lista em texto | LM01 a LM10, CB01 a CB03, C19, U17, S95, L29, M12 |

S96 e S97 crescem a cada etapa, com as telas dela. O B37 dá lugar ao EN01. O seed ganha, na etapa A, notificações lidas e não lidas para a Ana e o Bruno, de tipos variados, e uma categoria desligada para o Bruno (`setup.md`, seção 8).

### 15.1 Formatos, textos e categorias (RN01, RN04, RN110)

pgTAP, em `supabase/tests/database/notification_functions.test.sql`. Os formatos do servidor repetem os do app (seção 9.3), para o texto do push ser igual ao da tela.

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| FM01 | 2084; 22924; 123456; 5; 0 | `private.format_cents` | `R$ 20,84`; `R$ 229,24`; `R$ 1.234,56`; `R$ 0,05`; `R$ 0,00`, sempre com o espaço sem quebra (U+00A0) depois do `R$` |
| FM02 | `2026-11-09T23:00:00Z`; `2026-11-20T02:30:00Z` | `private.format_time` | `20:00`; `23:30` |
| FM03 | `2026-11-20T02:30:00Z` (23:30 de 19/11 em Fortaleza); um instante de cada dia da semana | `private.format_short_date` | `qui, 19/11`; `dom`, `seg`, `ter`, `qua`, `qui`, `sex`, `sáb`, em minúsculas e sem ponto |
| FM04 | Os casos D01 a D15 que se aplicam ao dinheiro, à hora e à data curta | As três funções | Os mesmos resultados do app |

**Textos**, com `private.notification_content(tipo, usuário, data)`. O `data` é montado pelo teste, com `location_name` "Quadra do Sesc", `starts_at` `2026-11-19T23:00:00Z` (20:00 em Fortaleza) e `group_name` "Vôlei de Quinta", mais os campos do tipo. Título de jogo esperado: `Quadra do Sesc · qui, 19/11`. Cada cenário confere **todas as variantes** do tipo, com o título e o corpo da linha correspondente do `docs/copy.md` (11.1); a coluna "Então" mostra uma delas.

| ID | Tipo | Dado | Então (uma variante) |
|----|------|------|----------------------|
| NT01 | `group_join_requested` | Bruno, admin do Domingo; `request_id` da solicitação do Diego | `Vôlei de Domingo` / `Diego pediu para entrar no grupo.` |
| NT02 | `group_join_decided` | `approved` verdadeiro e falso | `Vôlei de Quinta` / `Sua entrada no grupo foi aprovada.` |
| NT03 | `removed_from_group` | `reason` `removed` e `archived` | `Vôlei de Quinta` / `O grupo foi excluído.` |
| NT04 | `game_confirmed` | — | Título de jogo / `A lista encheu. O jogo está confirmado.` |
| NT05 | `game_updated` | `location_name` "Arena Beira-Rio" | `Arena Beira-Rio · qui, 19/11` / `O jogo mudou. Confira o local e os horários.` |
| NT06 | `game_cancelled` | `group_name` nulo (avulso) | Título de jogo, igual / `O jogo foi cancelado.` |
| NT07 | `waitlist_slot_opened` | `reason` `slot_freed` e `limit_increased` | `Abriu uma vaga na lista. Quem entrar primeiro fica com ela.` |
| NT08 | `removed_from_game` | — | `Um admin tirou você da lista.` |
| NT09 | `reminder_cancellation_deadline` | `scheduled_for` `2026-11-19T21:00:00Z` | `O prazo para cancelar sem multa termina às 18:00.` |
| NT10 | `reminder_game_start` | `scheduled_for` `2026-11-19T23:00:00Z` | `O jogo começa às 20:00.` |
| NT11 | `reminder_complete_game` | `scheduled_for` `2026-11-20T01:00:00Z` (fim às 22:00) | `O jogo terminou. Conclua para gerar o rateio. Se ninguém concluir, o app conclui às 23:00.` |
| NT12 | `game_completed` | `completion_mode` `manual` e `automatic` | `O app concluiu o jogo. Confira o rateio.` |
| NT13 | `charge_created` | Os três `kind` com `origin` `completion`, 2084; `origin` `receiver_change`, com o valor devido ao Bruno | `Jogo concluído. Multa por falta: R$ 20,84.`; `Brunão passou a ser o recebedor. Sua parte: R$ 20,84.` |
| NT14 | `penalty_waived` | `reason` `automatic` e `manual_waiver` | `Sua multa por cancelamento foi isentada.` |
| NT15 | `receiver_changed` | `old_receiver_id` Ana, `new_receiver_id` Bruno; para Bruno, para Ana e para Fábio | `Agora você é o recebedor do jogo.`; `Brunão passou a ser o recebedor do jogo.`; `O recebedor mudou. Pague para Brunão.` |
| NT16 | `charge_reminder` | `total_cents` 4168 com `games_count` 2; 2084 com 1 | `Valores a pagar` / `Você tem R$ 41,68 a pagar em 2 jogos.`; `…em 1 jogo.` |
| NT17 | `charge_paid` | Valor do Fábio, `paid_via` `manual` e `receipt` | `Ana Souza Lima marcou o seu valor de R$ 20,84 como pago.` |
| NT18 | `charge_back_to_pending` | `reason` `reverted` e `receipt_rejected` | `Ana Souza Lima recusou o seu comprovante. Veja a observação.` |
| NT19 | `receipt_needs_review` e `payment_received` | Para a Ana, `payer_id` Fábio | `Fábio enviou um comprovante de R$ 20,84 para você conferir.`; `Fábio pagou R$ 20,84. O app conferiu o comprovante.` |

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| NC01 | Banco após reset | Lê `private.notification_category` para cada valor de `enum_range(null::notification_type)` | Nenhum nulo, e cada tipo na categoria da tabela do `modelo-dados.md` (seção 3). Um tipo novo sem categoria quebra este teste |

### 15.2 `emit_notification` e um aviso por pessoa (RN110, RN115)

pgTAP, em `supabase/tests/database/notification_functions.test.sql` e `completion_functions.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| EN01 | Fábio com token, sem preferência | Como `postgres`, `emit_notification('charge_paid', fabio, <data do PG01>)` | Devolve o `id`. Uma linha com o tipo, o `data`, o título `Quadra do Sesc · qui, 19/11`, o corpo `Ana Souza Lima marcou o seu valor de R$ 20,84 como pago.`, `read_at` e `push_sent_at` nulos. Pede o push com esse `id` |
| EN02 | Fábio com `(payments, false)`; depois, só com `(games, false)` | Emite `charge_paid` ao Fábio nos dois casos | No primeiro, a linha é gravada e o push não é pedido (RN110). No segundo, a linha e o pedido: outra categoria não interfere |
| EN03 | Bruno sem token | Emite `game_cancelled` ao Bruno | A linha é gravada, e o push não é pedido |
| EN04 | Fábio com `deleted_at` preenchido | Emite `charge_paid` ao Fábio | Devolve nulo. Nenhuma linha e nenhum pedido (RN104) |
| EN05 | Fábio com token | Num bloco com exceção, emite ao Fábio e depois levanta um erro, capturado | Nenhuma linha em `notifications` e nenhum pedido na fila: a transação desfeita leva os dois (ADR 0020) |
| EN06 | Uma notificação do Fábio, não lida | Como Fábio, `update` de `read_at` para `2000-01-01`; depois, de `read_at` para nulo | `read_at = now()` no primeiro. No segundo, continua `now()`: a notificação lida não volta (`modelo-dados.md`, 4.5) |
| CN01 | Jogo base do Z01 | Ana chama `complete_game` | Cada pagador tem exatamente uma notificação deste jogo: `charge_created`, com `origin` `completion`. Nenhum `game_completed` |
| CN02 | Jogo base do Z05 | Roda `auto_complete_due_games` | Ana tem um `game_completed` (`automatic`) e nenhum `charge_created`. Cada pagador, inclusive o Edu com a falta, tem só o `charge_created` |
| CN03 | Jogo base, com Edu admin e na lista | Edu chama `complete_game` | Ana tem um `game_completed` (`manual`). Edu, que concluiu e paga, tem o `charge_created` da sua parte, e nenhum `game_completed` |
| CN04 | Base do V02, com Edu admin | Edu chama `change_receiver(carla)` | Ana, antiga recebedora que passa a dever, tem só o `charge_created` com `origin` `receiver_change`, sem `receiver_changed`. Carla tem `receiver_changed`. Cada pagador com valor Pendente depois da troca, exceto Edu, tem `receiver_changed` |

### 15.3 Tokens e `send-push` (RF07, RF88)

Tokens em pgTAP, em `supabase/tests/database/notification_functions.test.sql`. `send-push` em Deno, em `supabase/functions/_tests/send_push.test.ts`, contra o `supabase functions serve` local e um dublê do FCM (`setup.md`, 5.2), com a notificação e os tokens inseridos pelo teste.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| TK01 | Bruno logado, sem token | Chama `register_device_token('tok-b', 'android')` duas vezes | Uma linha só, do Bruno, com `updated_at` da segunda chamada |
| TK02 | `tok-b` do Bruno | Carla chama `register_device_token('tok-b', 'android')` | A linha passa a ser da Carla. O Bruno não tem mais token |
| TK03 | `tok-b` do Bruno e `tok-c` da Carla | Bruno lê `device_tokens` e apaga `tok-b`; tenta apagar `tok-c` | Lê só o próprio. `tok-b` sai. `tok-c` continua (0 linhas afetadas) |
| TK04 | Bruno logado; `anon` | Bruno chama com token vazio e com 4.097 caracteres; `anon` chama | `INVALID_INPUT` nos dois; sem permissão para `anon` |
| TK05 | Conta do Bruno excluída, com o JWT ainda válido | Chama `register_device_token` | `NOT_AUTHENTICATED`, e nada é gravado |
| SP01 | Notificação do Fábio com dois tokens; o dublê aceita | `send-push` com a chave interna | `{ "sent": 2, "failed": 0, "tokens_removed": 0 }`, `push_sent_at` preenchido. O dublê recebeu, em cada mensagem, o título e o corpo da linha, `channel_id` `voleiin` e o `data` com `notification_id`, `type` e o `data` da linha |
| SP02 | Dois tokens; o dublê responde `UNREGISTERED` a um | Idem | `sent` 1, `tokens_removed` 1, e a linha do token recusado sai de `device_tokens` |
| SP03 | Dois tokens; o dublê responde 500 aos dois | Idem | `sent` 0, `failed` 2, `push_sent_at` nulo, e os tokens continuam |
| SP04 | Usuário sem token | Idem | Tudo zero, `push_sent_at` nulo |
| SP05 | — | Sem `x-internal-key`; com a chave errada; corpo sem `uuid`; `uuid` que não existe | `NOT_AUTHENTICATED` (401) nos dois; `INVALID_INPUT` (422); `NOT_FOUND` (404) |
| SP06 | Fábio com um token, Supabase local com o `functions serve` e o dublê | Ana chama `mark_charge_paid` no valor do Fábio | Em até 10 s, `net._http_response` registra `200` da `send-push`, e o dublê recebeu a mensagem do `charge_paid`: o caminho do `pg_net` ao FCM funciona |

### 15.4 RLS e Realtime

pgTAP, em `supabase/tests/database/notification_rls.test.sql`. Dados como na base, mais uma notificação de cada pessoa e uma preferência do Bruno.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| NR01 | Uma notificação do Bruno e uma da Carla | Bruno lê `notifications` | Só a dele |
| NR02 | Idem | Bruno grava `read_at` na da Carla | 0 linhas afetadas |
| NR03 | Idem | Bruno tenta mudar `title`, `body`, `type`, `data`, `user_id` ou `push_sent_at` da própria | `42501` (sem privilégio de coluna) |
| NR04 | — | Bruno tenta inserir e apagar notificação | `42501` nos dois |
| NR05 | Preferência do Bruno | Bruno grava `(groups, false)` para si, por `upsert`, e depois `enabled` verdadeiro; Carla lê e grava a do Bruno; Bruno insere com `user_id` da Carla | Aceito. Carla não lê (0 linhas) nem muda (0 linhas). `42501` na inserção em nome de outra |
| NR06 | Conta do Bruno excluída, com o JWT válido | Grava `read_at` numa notificação dele, muda a preferência dele e insere uma nova | Nada é gravado: os dois `update` afetam 0 linhas, e a inserção recebe `42501` |
| NR07 | `anon` | Lê `notifications`, `device_tokens`, `notification_preferences` e `scheduled_notifications_log` | Sem permissão nas quatro |
| NR08 | Banco após reset | Lê a publicação `supabase_realtime` | Contém `notifications`, além das tabelas da fatia 4 |

### 15.5 Lembretes e cobrança diária (RN111 a RN113)

pgTAP, em `supabase/tests/database/scheduled_notifications.test.sql` (etapa B). **Jogo dos lembretes:** um jogo Aberto do Quinta, inserido direto, com os horários relativos a `now()` que o cenário diz; Ana admin, recebedora e na lista; Bruno e Carla na lista; Edu na espera; Diego fora.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| LM01 | Prazo em `now() + 1h59` | Roda `send_game_reminders()` | `reminder_cancellation_deadline` a Ana, Bruno e Carla, não ao Edu (RN112) nem ao Diego. Três linhas no log com `scheduled_for` = prazo. Devolve 3 |
| LM02 | Depois do LM01 | Roda de novo | Devolve 0. Nada novo (RN111) |
| LM03 | Prazo em `now() + 2h01`; prazo em `now()`; prazo em `now() − 1 min` | Roda | Nada nos três |
| LM04 | Depois do LM01: Fábio entra na lista; Carla cancela | Roda | Só o Fábio recebe (decisão de 30/11/2026). Carla não recebe de novo |
| LM05 | Depois do LM01 | Ana chama `update_game` com o prazo em `now() + 1h30`, e roda | Os três recebem de novo, com `scheduled_for` = o prazo novo (RN111) |
| LM06 | Prazo dentro da janela; o jogo Cancelado; outro Concluído | Roda | Nada nos dois |
| LM07 | Prazo já passado, início em `now() + 1h` | Roda; depois, roda de novo | `reminder_game_start` a Ana, Bruno e Carla, não ao Edu. Na segunda vez, nada |
| LM08 | Fim em `now() − 10 min`, Ana e Edu admins do jogo, Edu fora da lista; outro jogo com fim em `now() − 61 min` | Roda duas vezes | `reminder_complete_game` uma vez à Ana e uma ao Edu, e a nenhum participante que não é admin. Nada no segundo jogo (passou da janela da RN45) |
| LM09 | Prazo e início iguais, em `now() + 1h` | Roda | Cada participante recebe os dois tipos, um de cada |
| LM10 | Banco após reset | Lê `cron.job` | Uma tarefa com `send_game_reminders()` e `*/5 * * * *`; duas com `send_charge_reminders()`, com `0 12 * * *` e `0 23 * * *` |
| CB01 | Fábio com dois valores Pendentes de 2.084 em dois jogos; Bruno com um Pendente e um Em análise; Carla com um Isento e um Pago; Diego sem valor | Roda `send_charge_reminders()` | Uma `charge_reminder` ao Fábio, com `{ "total_cents": 4168, "games_count": 2 }` e o corpo `Você tem R$ 41,68 a pagar em 2 jogos.`; uma ao Bruno, com 2084 e 1. Ninguém mais. `scheduled_for` = a hora cheia da execução em Fortaleza. Devolve 2 |
| CB02 | Depois do CB01; outro caso com uma linha do Fábio no log de outro horário | Roda de novo | Nada novo. No outro caso, a cobrança do Fábio sai: o horário anterior não bloqueia o atual (RN113) |
| CB03 | Fábio com `(charge_reminder, false)` | Roda | A notificação do Fábio é gravada, e o push não é pedido (RN110) |

| ID | Fatia | Dado | Quando | Então |
|----|-------|------|--------|-------|
| C19 | 7 (B) | Jogo com o prazo na janela e três participantes | Duas execuções simultâneas de `send_game_reminders()`, em conexões separadas | Cada participante tem exatamente um `reminder_cancellation_deadline`. A soma dos retornos é 3 |

### 15.6 App

**Modelos**, teste unitário em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U16 | Cada linha da tabela de `docs/ui/telas.md` (10.3), com o `data` mínimo; um tipo desconhecido | `notificationRoute` | A rota da tabela; nenhuma rota para `group_join_decided` recusado, `removed_from_group` e o tipo desconhecido; `/games/{id}` para `penalty_waived` sem `charge_id` |
| U17 | O jogo do exemplo do `docs/copy.md` (11.5); o mesmo, avulso; sem ninguém na espera | `buildShareListText` | O texto do exemplo, letra por letra; a 2ª linha sem o grupo; sem o bloco **Lista de espera** e sem linha em branco no fim |

**Telas**, testes de widget com os repositórios, o Firebase e o relógio trocados por dublês:

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S90 | Raízes das abas | Sem não lidas; com uma; chega um evento do Realtime; tocar no sino | Sino sem ponto, com `notificationsTitle`; com o ponto e `notificationsUnreadLabel`; o ponto aparece sem recarregar; abre `/notifications`. Nas quatro abas |
| S91 | Notificações | Três notificações, uma não lida; tocar na não lida de `charge_created`; tocar numa `removed_from_group`; **Marcar todas como lidas**; lista vazia; 31 notificações e rolar até o fim; chega uma pelo Realtime | Da mais nova para a mais antiga, o título e o corpo gravados, o ponto só na não lida; grava `read_at` e vai para `/charges/:chargeId`; só grava `read_at`; um `update` e o botão some; `notificationsEmpty`; carrega a 31ª; ela entra no topo |
| S92 | Preferências | Sem linhas; desligar **Cobrança diária**; a gravação falha; permissão negada; negada de vez; dois toques seguidos, com o servidor respondendo fora de ordem | Seis interruptores ligados, na ordem, com as linhas de apoio; `upsert` de `(charge_reminder, false)`; o interruptor volta e o `SnackBar`; `notificationPrefsSystemOff` com **Permitir notificações**; `notificationPrefsSystemBlocked`, sem botão; o servidor e a tela ficam com o último toque |
| S93 | Meu perfil | Tocar em **Notificações**; **Sair**; **Sair** sem conexão | Abre `/profile/notifications`; apaga o token do aparelho, chama `deleteToken` e encerra a sessão, nessa ordem; encerra a sessão mesmo com as duas falhas |
| S94 | Abertura e push | App aberto por um push de `charge_created`, com sessão; o mesmo sem sessão; push tocado com o app em segundo plano; primeira chegada às abas no Android 13; segunda; o FCM troca o token | Vai para `/charges/:chargeId` depois da conferência dos termos e grava `read_at`; vai para o login; vai para a rota; o pedido de permissão aparece uma vez; não aparece de novo; `register_device_token` na abertura e de novo com o token novo |
| S95 | Detalhe do jogo | Bruno na lista de um jogo Aberto; Edu só na espera; Diego, membro fora da lista; jogo Cancelado; tocar em compartilhar | O botão `gameShareList` para o Bruno; sem botão para os outros e no Cancelado; o compartilhamento recebe o texto de `buildShareListText` |
| S96 | Todas as telas da seção 10 do `telas.md` | Fonte do sistema em 150% | Nenhum *overflow* |
| S97 | Sino, Notificações, Preferências e o botão de compartilhar | Leitura pelo TalkBack (`Semantics`) | Sino com o rótulo do estado; cada linha lida inteira, com `notificationsUnread` quando for o caso; interruptores com o rótulo e a linha de apoio; área de 48 × 48 |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local, pelos `scripts/` (`setup.md`, 3.1). O FCM não entra nos fluxos: o sino chega pelo Realtime, e o push é conferido no M11. Cada fluxo prepara o próprio jogo, como o L22, e a mudança feita "pela Ana" usa um segundo cliente do Supabase, com a sessão dela, dentro do teste.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L27 | Bruno logado; jogo Aberto `L27`, com Bruno na lista | A Ana cancela o jogo; Bruno abre o sino e toca na notificação | O ponto do sino aparece sem recarregar. A linha mostra o título do jogo `L27` (local e data curta) e `O jogo foi cancelado.` O toque abre o detalhe do jogo Cancelado, e o ponto some |
| L28 | Bruno logado | Desliga **Cobrança diária**, volta ao Perfil, reabre o app e entra de novo na tela | Continua desligada. `notification_preferences` tem `(charge_reminder, false)` para o Bruno |
| L29 | Bruno logado; jogo Aberto `L29`, com Ana e Bruno na lista e Carla na espera: criado com 2 vagas, a Carla entra na espera com a lista cheia, e a Ana sobe o limite para 3 (o Vôlei de Quinta tem três membros no seed; decisão de 01/12/2026) | Toca em compartilhar no detalhe | O dublê do compartilhamento recebe o texto do formato 11.5, com `2 de 3 vagas`, `1. Ana` e `2. Brunão` na lista e `1. Carlinha` na espera |

**Conferência manual**, com o build da produção:

| ID | O que conferir |
|----|----------------|
| M11 | No celular do responsável, com uma segunda conta de teste: com o app fechado, um evento real (um valor marcado como pago, ou um jogo de teste cancelado) chega como push, com o texto do `copy.md`, e o toque abre a tela certa; com o app aberto, aparece a notificação do sistema; com a categoria desligada, o próximo evento entra no sino e não toca o celular; depois de **Sair**, o próximo evento não chega ao celular |
| M12 | Na produção: o lembrete de início chega 2 horas antes de um jogo de teste (com a tolerância de 5 minutos da tarefa); a cobrança das 20h chega com o total e o número de jogos certos; a lista compartilhada no WhatsApp mostra o título em negrito e as listas na ordem |

## 16. Convites por link (fatia 8)

Decisões de 02/12/2026. Base: `contratos-api.md` (`join_game`, `join_waitlist`, `regenerate_game_invite`, `get_game_invite` e `preview-invite`), `rls-matriz.md` (fatia 8), `docs/ui/telas.md` (seção 11), `docs/copy.md` (seção 12) e o ADR 0008. A fatia roda numa etapa só, com as sessões 2 a 4.

**Base dos cenários pgTAP**, inserida como `postgres`, sem depender do seed: o **Vôlei de Quinta**, com a Ana admin e o Bruno e a Carla membros; o Diego e o Edu sem grupo. Dois jogos Abertos, que começam daqui a 2 dias:

- **Quadra do Sesc**, do Quinta, limite 3, código `ConviteSesc1`, com a Ana (admin e recebedora) e o Bruno na lista;
- **Praia do Coqueiro**, avulso da Ana, R$ 40,00, limite 2, código `ConvitePraia`, com a Ana na lista.

Quando o cenário diz que o jogo "começou" ou "terminou", o teste muda as datas como `postgres`. B04 e B06 passam às listas da fatia 8 da `rls-matriz.md`, e os testes das fatias anteriores que leem `games` como `authenticated` com `*` passam a listar as colunas.

| Escopo | Cenários |
|--------|----------|
| Servidor (sessão 2) | CV01 a CV16, C20, Q05 (atualizado), Q08 a Q13, RT01 |
| App e página de convite (sessão 3), com os PNGs | U18 a U20, S98 a S104, WP01 a WP05, L30 a L32 (escritos), M13 (sessão 4) |

### 16.1 Código, entrada e regeneração (RN50, RN55)

pgTAP, em `supabase/tests/database/game_invite.test.sql`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| CV01 | Base | Bruno e Ana chamam `get_game_invite` no Sesc | `{ "invite_code": "ConviteSesc1" }` nos dois |
| CV02 | Base; Bruno sai da lista do Sesc com `leave_game` | Carla (membro fora da lista), Bruno (depois de sair) e Diego chamam `get_game_invite` no Sesc | `NOT_PARTICIPANT`, `NOT_PARTICIPANT` e `NOT_FOUND` |
| CV03 | Carla entra no Sesc, que fica Confirmado; Edu entra na espera com `join_waitlist(sesc, 'ConviteSesc1')` | Edu chama `get_game_invite` no Sesc | `NOT_PARTICIPANT`: quem está só na espera não recebe o código |
| CV04 | Base | Bruno lê `select invite_code from games`, `select * from games` e `select id, status from games` | `42501` nos dois primeiros. O terceiro devolve o Sesc |
| CV05 | Base | Diego chama `join_game(praia, 'ConvitePraia')` | Entra: passagem `active`, retorno com `status = confirmed` (2 de 2) e `game_confirmed` para a Ana |
| CV06 | Base | Diego chama `join_game` no Praia sem código, com `ConviteXXXX1`, com `convitepraia` e com `ConviteSesc1` | `NOT_FOUND`; `INVITE_INVALID` nos outros três (a caixa conta, e o código de outro jogo não vale) |
| CV07 | Base | Diego, sem grupo, chama `join_game(sesc, 'ConviteSesc1')` | Entra na lista de um jogo de grupo pelo código (RN50) |
| CV08 | Base | Carla, membro, chama `join_game(sesc, 'ErradoErrad1')` | Entra: para o membro do grupo, o código é ignorado |
| CV09 | Base | Ana chama `regenerate_game_invite` no Praia; Diego chama `join_game` com `ConvitePraia` e depois com o código novo | O retorno tem 12 caracteres base62, diferente de `ConvitePraia` e igual ao de `get_game_invite`. `INVITE_INVALID` com o antigo; com o novo, entra |
| CV10 | Base | Bruno regenera o Sesc; Diego regenera o Sesc; Ana regenera o Sesc depois de cancelá-lo; Ana regenera o Praia depois do início | `NOT_GAME_ADMIN`; `NOT_FOUND`; `GAME_NOT_OPEN`; aceito |
| CV11 | Edu entra no Praia pelo código, e a lista enche | Diego chama `join_waitlist` no Praia sem código, com `ConviteXXXX1` e com `ConvitePraia` | `NOT_FOUND`; `INVITE_INVALID`; entra na espera |
| CV12 | O CV11, com o Diego na espera; Edu sai da lista, e a Ana regenera o código | Diego chama `join_game(praia, null)` | Entra na lista sem código: quem está na espera tem acesso, também depois do código novo. A linha da espera fica com `left_at` preenchido |
| CV13 | Diego entra no Praia pelo código; Ana o remove com `remove_participant` e regenera o código | Diego chama `get_game_invite`; `join_game` sem código; `join_game` com `ConvitePraia`; lê `select invite_code from games` | `NOT_PARTICIPANT`; `NO_GAME_ACCESS` (ele vê o jogo pela passagem `removed`); `INVITE_INVALID`; `42501`. É o caso que motivou a decisão de 02/12/2026 |
| CV14 | Bruno, na lista do Sesc, sai do grupo com `leave_group` (passagem `removed`, sem multa, RN14) | Bruno chama `join_game(sesc, null)` e depois `join_game(sesc, 'ConviteSesc1')` | `NO_GAME_ACCESS`; entra de novo pelo código (RN14, item 1) |
| CV15 | Diego entra no Praia pelo código; o jogo termina | Ana chama `complete_game` no Praia | `share_cents = 2000`. O Diego ganha um `share` Pendente de R$ 20,00 para a Ana e a notificação `charge_created`: o avulso recebeu participante pelo link e chegou à conclusão |
| CV16 | `anon` | Executa `get_game_invite` e `regenerate_game_invite` | Sem permissão nas duas. As duas estão na lista do B06, só com `authenticated` |

### 16.2 Concorrência

Deno test, em `supabase/functions/_tests/concurrency/games_test.ts`, com conexões separadas e cada repetição 50 vezes, como na seção 8.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| C20 | Avulso de uma conta de concorrência, com vaga e com o código conhecido de outra conta | Ao mesmo tempo, o admin chama `regenerate_game_invite` e a outra conta chama `join_game` com o código antigo | Em cada repetição, ou a entrada vale (veio antes da troca), ou recebe `INVITE_INVALID`. Nenhum outro erro, e o código final é sempre o novo |

### 16.3 `preview-invite` para jogos e Realtime

Deno test, em `supabase/functions/preview-invite/index_test.ts`, contra o Supabase local com o seed (`setup.md`, seção 8), como os Q01 a Q07. "Chama" é `functions.invoke('preview-invite', { code, kind: 'game' })`. O **Q05** passa a esperar, na terceira parte, `kind: 'team'` com `INVALID_INPUT`, no lugar de `kind: game`.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| Q08 | Diego logado | Chama com `JogoAvulso01` | HTTP 200: `kind = game`, o `game_id` do avulso, `group_name` nulo, `location_name = Praia do Coqueiro`, `total_cents = 4000`, `slot_limit = 4`, `occupied_slots = 1`, `status = open`, `is_participant` e `on_waitlist` falsos e `participants` só com a Ana (`display_name` dela e `photo_url` nulo) |
| Q09 | Bruno logado | Chama com `JogoCheio001` | `status = confirmed`, `group_name = Vôlei de Quinta`, `occupied_slots = 2`, `on_waitlist` verdadeiro, `is_participant` falso, `participants` com a Ana e a Carlinha, nessa ordem |
| Q10 | Diego logado; Ana logada | Diego chama com `JogoCancel01`; Ana chama com `JogoConclu01` | `status = cancelled`, com `participants` vazia; `status = completed`, com `participants` vazia e `is_participant` verdadeiro |
| Q11 | Diego logado | Chama com `VoleiQuinta1` e `kind: game`; com `JogoAvulso01` e `kind: group`; com `jogoavulso01` e `kind: game` | HTTP 404, `INVITE_INVALID`, nos três |
| Q12 | Diego logado | Chama com `JogoAvulso01` | Nenhuma linha nova em `game_participants`, `game_waitlist` nem `notifications`: a prévia não grava nada |
| Q13 | Bruno logado | Chama com `JogoAberto01` | As chaves do corpo são exatamente as do contrato, sem `invite_code`. Cada item de `participants` tem só `display_name` e `photo_url`. A Carla, que cancelou, não aparece |

Realtime em Deno, em `supabase/functions/_tests/realtime_invite.test.ts`, contra o Supabase local com o seed:

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| RT01 | Carla logada, membro do Quinta, assina `postgres_changes` de `games` com o filtro do Quinta Aberto | Ana chama `regenerate_game_invite` no Quinta Aberto | Em até 10 s chega o evento de `update`, com `status` e sem a chave `invite_code` no registro novo |

### 16.4 Página de convite

Deno test, em `web/invite_test.js`, sobre as funções puras de `web/invite.js` e os arquivos estáticos de `web/` (`docs/ui/telas.md`, 11.6). O `deno test` da CI passa a incluir `web/`.

| ID | Entrada | Função ou arquivo | Resultado |
|----|---------|-------------------|-----------|
| WP01 | `/g/VoleiQuinta1`; `/j/JogoAvulso01/`; `/j/JogoAvulso0`; `/j/Jogo-Avulso1`; `/x/JogoAvulso01`; `/`; `/j/` | `parseInvitePath` | `{ kind: 'group', code: 'VoleiQuinta1' }`; `{ kind: 'game', code: 'JogoAvulso01' }`; nulo nos outros cinco |
| WP02 | O *user agent* do Chrome no Android 14; do Safari no iPhone; do Chrome no Windows; do Safari no Mac | `isAndroid` | Verdadeiro; falso nos outros três |
| WP03 | `/g/VoleiQuinta1` no Android; `/j/JogoAvulso01` no Android; `/j/JogoAvulso01` no iPhone; `/x` no Android | `invitePageModel` | Título de grupo, com o código e sem o aviso; título de jogo, sem o código; título de jogo, sem o código e com o aviso `webInviteAndroidOnly`; página genérica, sem título de convite e sem código |
| WP04 | `web/.well-known/assetlinks.json` | Leitura do arquivo | JSON válido, uma declaração com `delegate_permission/common.handle_all_urls`, `namespace = android_app`, `package_name = br.com.voleiin` e ao menos uma impressão digital, cada uma no formato `AA:BB:...` com 32 pares hexadecimais em maiúsculas |
| WP05 | `web/_redirects` | Leitura do arquivo | Reescreve `/g/*` e `/j/*` para `/` com o código 200, e nenhuma regra alcança `/.well-known/` nem aponta para `/index.html` (a Cloudflare recusa esse destino como laço, decisão de 03/12/2026) |

**Lançamento** (sessão L2; `docs/ui/telas.md`, seção 12), em `web/legal_test.js`, sobre `web/legal.js` e as páginas de `voleiin.com.br`:

| ID | Entrada | Função ou arquivo | Resultado |
|----|---------|-------------------|-----------|
| WP06 | Um texto com título, versão, parágrafo em duas linhas, `##`, `###`, lista, fim de linha do Windows e sinais fora do formato | `parseLegal` | Os mesmos blocos do leitor do app (`docs/legal/README.md`): os sinais fora do formato ficam como texto |
| WP07 | `web/legal/terms_of_use.md` e `privacy_policy.md` | `parseLegal` | Título terminado em "do VoleiIn", a linha `Versão X.Y · em vigor desde dd/mm/aaaa` e ao menos uma seção |
| WP08 | `/termos`, `/privacidade/`, `/outra`; as três páginas | `legalPageModel` e leitura dos arquivos | O arquivo de cada documento; nulo em `/outra`; o `<title>` de `docs/copy.md`, 13.1 e 13.2 |
| WP09 | `index.html` e as três páginas | Leitura dos arquivos | Logo, rodapé com `/termos` e `/privacidade` e o `style.css` em todas; o convite com `webInviteTesting` e sem o endereço da Play; a de exclusão com o `contato@` |

**Textos no app** (sessão L2), em `flutter test`: `app/test/features/auth/domain/legal_markdown_test.dart` (o leitor, com as mesmas entradas do WP06) e `app/test/legal_documents_test.dart` (as três cópias de cada documento iguais byte a byte, a versão igual à da última migração de `current_terms_versions()` e nenhuma linha `> ` ou `[A ESCREVER`).

### 16.5 App

**Funções puras**, teste unitário em `app/test/`:

| ID | Entrada | Função | Resultado |
|----|---------|--------|-----------|
| U18 | `https://convite.voleiin.com.br/j/JogoAvulso01`; `.../g/VoleiQuinta1/`; `http://convite.voleiin.com.br/j/JogoAvulso01`; `https://outro.com.br/j/JogoAvulso01`; `.../x/JogoAvulso01`; `.../j/`; `.../j/abc` | `parseInviteUri` | Jogo `JogoAvulso01`; grupo `VoleiQuinta1`; nulo nos quatro seguintes; jogo `abc` (o formato é conferido pela tela) |
| U19 | Jogo `JogoAvulso01`; grupo `VoleiQuinta1`; o jogo do exemplo de `docs/copy.md` (12.3) | `inviteLink`; `inviteLink`; `buildGameInviteShareText` | `https://convite.voleiin.com.br/j/JogoAvulso01`; `https://convite.voleiin.com.br/g/VoleiQuinta1`; o texto do exemplo, letra por letra |
| U20 | Cada linha da tabela do pé da seção 11.3 do `telas.md`, com a resposta da prévia e um "agora" | `inviteGameFooterState` | O estado da linha. `is_participant` e `on_waitlist` valem em qualquer status, antes das outras linhas |

**Telas**, testes de widget com os repositórios, o `app_links`, o compartilhamento e o relógio trocados por dublês:

| ID | Tela | Quando | Então |
|----|------|--------|-------|
| S98 | Detalhe do jogo | Bruno na lista de um jogo Aberto; Ana admin; Carla, membro fora da lista; Edu só na espera; o jogo Cancelado; o jogo em andamento | O botão `gameInvite` para o Bruno e a Ana; sem o botão para os outros e nos dois últimos estados |
| S99 | Sheet Convite do jogo | Abrir como Bruno; tocar em Compartilhar; tocar em Copiar link; abrir como Ana; Gerar novo link e confirmar; `NOT_PARTICIPANT` ao abrir; `GAME_NOT_OPEN` ao gerar | Chama `get_game_invite` e mostra `convite.voleiin.com.br/j/<codigo>`, sem **Gerar novo link**; o compartilhamento recebe o texto de `buildGameInviteShareText`; o link completo vai para a área de transferência, com `gameInviteLinkCopied`; o botão aparece; chama `regenerate_game_invite`, mostra o link novo e `gameInviteRegenerated`; a sheet fecha, com `gameInviteNoAccess`, e o detalhe relê; `SnackBar` com o texto do código, e o detalhe relê |
| S100 | Convite de jogo (`/j/:code`) | Prévia de um jogo Aberto, fora das listas, e tocar em Entrar na lista; Confirmado; `is_participant`; depois do início; Cancelado; `INVITE_INVALID` na prévia; código `abc`; `GAME_FULL` ao entrar; `ALREADY_PARTICIPANT` ao entrar; sem conexão | Chama `join_game(game_id, code)` e troca a tela pelo detalhe, com `gameJoined`; `gameFullHint` e **Entrar na lista de espera**, que chama `join_waitlist` com o código; `inviteGameAlreadyIn` e **Abrir o jogo**; `inviteGameStarted`, sem botão; `inviteGameCancelled`, sem lista e sem botão; o estado de convite inválido; o mesmo estado, sem chamar o servidor; `SnackBar` e a prévia relida, com o pé da espera; o detalhe, sem `SnackBar`; o estado de sem conexão |
| S101 | Convite de grupo (`/g/:code`) | Abrir com `VoleiQuinta1`; com `INVITE_INVALID`; voltar na etapa 2 aberta pelo link | Chama a `preview-invite` com `kind: group` e mostra a etapa 2; a etapa 1 com o código no campo e `errorInviteInvalid`; a tela fecha |
| S102 | Abertura por link e retomada | Link de jogo sem sessão; login com o convite guardado; o mesmo, com os termos faltando; outro link antes do login; **Sair** com o convite guardado; link com sessão e o app fechado; link com sessão e o app aberto em Cobranças | O login com `inviteLoginNotice`, e o convite no provider; abre `/games` com `/j/:code` por cima e limpa o provider; passa por `/terms` antes; vale o último; o provider fica vazio; `/games` com a prévia por cima; a prévia empilhada sobre Cobranças |
| S103 | Sheet Convite do grupo | Tocar em Compartilhar | O compartilhamento recebe o `groupInviteShareText` novo, com o link e o código |
| S104 | Telas da seção 11 do `telas.md` | Fonte do sistema em 150%; leitura pelo TalkBack (`Semantics`) | Nenhum *overflow*. O botão `gameInvite` com o rótulo e a área de 48 × 48; o link da sheet lido inteiro; o pé da prévia lido com a frase e o botão |

**Fluxos**, testes de integração no emulador (API 29 e 36) contra o Supabase local, pelos `scripts/` (`setup.md`, 3.1). O link chega ao app pelo dublê do `app_links`, como o Android o entregaria: a verificação do domínio e a abertura pelo Android ficam no M13.

| ID | Dado | Quando | Então |
|----|------|--------|-------|
| L30 | Diego logado | Chega o link `https://convite.voleiin.com.br/j/JogoAvulso01`; toca em Entrar na lista | A prévia mostra o Praia do Coqueiro, "Avulso" e "Lista · 1 de 4" com a Ana. Depois, o detalhe do jogo com "Diego (você)" na lista e a chave Pix da Ana |
| L31 | Sem sessão | Chega o link `https://convite.voleiin.com.br/g/VoleiQuinta1`; entra como Diego; toca em Pedir para entrar | O login mostra `inviteLoginNotice`. Depois do login, a prévia do Vôlei de Quinta e, ao pedir, o estado "Solicitação pendente" |
| L32 | Ana logada | Abre o Quinta Aberto, toca em Convidar, gera um novo link e confirma; depois chega o link `https://convite.voleiin.com.br/j/JogoAberto01` | A sheet mostra um link diferente de `.../j/JogoAberto01`. O link antigo abre o estado de convite inválido |

**Conferência manual**, com o build da produção e a página publicada (`setup.md`, 10.1):

| ID | O que conferir |
|----|----------------|
| M13 | **No emulador**, com o build instalado: `adb shell pm get-app-links br.com.voleiin` mostra `convite.voleiin.com.br` verificado, e um link aberto por `am start -a android.intent.action.VIEW -d <link>`, sem o nome do pacote, abre o app direto na prévia. No Chrome do emulador sem o app: a página do jogo com o botão da Play e a frase de tocar de novo, sem o código; a do grupo, com o código. No navegador do computador, o aviso de Android. **No celular do responsável**, com a segunda conta de teste: o link de um avulso de teste mandado no WhatsApp abre o app na prévia, a conta entra pelo link, e o jogo, concluído, gera o valor dela; depois de **Gerar novo link**, o link antigo abre o convite inválido |

## 17. Rastreabilidade

| Regra | Cenários |
|-------|----------|
| RN01 | B13, D09 a D15 |
| RN02 | B14 |
| RN04 | B11, B12, D01 a D08 |
| RN13 | B29 a B33, G20, G24, G25, S26, S31 |
| RN25 | B34 a B36 |
| RN02, RN03 | T01 a T10 |
| RN35 | T16 |
| RN44, RN45, RN46 | T11 a T15, C08 |
| RN47, RN49 | F01 a F05 |
| RN53, RN54 | C01 a C07 |
| RN56 | I08, I09 |
| RN58, RN59 | F12, F14, I11 |
| RN62 | I01 a I12 |
| RN63 a RN66 | F01 a F11, C09 |
| RN71 a RN75 | R01 a R10 |
| RN30, RN31, RN32, RN94 | V01 a V11, C12 |
| RN89 | C10 |
| RN100 | P02, S17 |
| RN101 | S12 |
| RN105 | N01 a N09, S13 |
| RN106 | A01 a A06, S12, G04, G05, A07, A08, A12, A13, S21, S33 |
| RF105 | P10 a P13, S09, S10, L08 |
| RN10 | G01, G19, G28, S31, L14 |
| RN11 | G01, G07 a G10, S27 |
| RN12 | G11 a G18, C13, C15, Q03, S23, S24, S32, L12 |
| RN17 | G30 a G33, S33, L13 |
| RN107 | K07 a K14, A09 a A11, Q01, Q06, S34, W01 a W08, W12 |
| RN14, RN16 | H01 a H10, C16, S56, S57, L19 |
| RN20 a RN23 | J01 a J08, J12, S38 a S41, L15 |
| RN25 a RN27 | J17 a J21, S54, L18 |
| RN29 | O11, O19, S44, L19 |
| RN33, RN34 | J09 a J12, O23, S53, L18 |
| RN40 a RN43 | J03, J14, J15, O02, O08, O20, O21, S49, L15 |
| RN50 a RN54 | O01 a O07, O15, O16, C01 a C07, S42, S45, S46, L16, L17 |
| RN57 a RN59 | O08 a O13, O17 a O23, S43, S47, S48 |
| RN101, RN102 | W08 a W12, S44, S58, M07 |
| RN36, RN44 a RN49 | Z01 a Z07, S62 a S67, L20, M08 |
| RN60 a RN67 | Z08, Z09, S67, S70, S71, L21 |
| RN70 a RN76 | Z01 a Z03, Y01 a Y07, U13, S61, S63 a S65, S68, S69, S74, L20 |
| RN28 a RN31, RN94, RN115 | Z10 a Z15, Y04, S72, S73, L22 |
| RF65 | S71 |
| RF75, RF76 | S74, L22, S85 |
| RN80 a RN83, RN88, RN89 | CP01 a CP24, PR01 a PR10, C10 a C12, C18, S79 a S83, L24, L25, M09 |
| RN84, RN85 | PG01 a PG07, C09, S84, L23 |
| RN86, RN87 | CP17 a CP20, PR03 a PR09, RS06 a RS08, S78, S79 |
| RN90 | RS01 a RS04, S77, S81 |
| RN91, RN92 | SC01 a SC06, S82 |
| RN103, RN104 | EX01 a EX12, C17, S86, S87, L26 |
| RN110 | FM01 a FM04, NT01 a NT19, NC01, EN01 a EN06, CN01 a CN04, CB03, SP01 a SP06, S91, S92, L28, M11 |
| RN111, RN112 | LM01 a LM10, C19, M12 |
| RN113 | CB01 a CB03, NT16, M12 |
| RN114 | NT06, L27 |
| RN115 | CN04, NT15 |
| RF07, RF88 | TK01 a TK05, S93, S94, M11 |
| RF99, RF104 | NR01 a NR08, U16, S90, S91, L27 |
| RF100 | U17, S95, L29, M12 |
| RN50, RN55 | CV01 a CV16, C20, Q08 a Q13, RT01, U20, S98 a S100, L30, L32, M13 |
| RN14 (item 1) | CV14 |
| RF43 | CV01 a CV04, CV09, CV10, CV13, CV16, RT01, U19, S98, S99, S103, L32, M13 |
| RF48 | CV05 a CV08, CV11, CV12, CV15, Q08 a Q13, U18, U20, S100 a S102, L30, L31, M13, WP01 a WP05 |
