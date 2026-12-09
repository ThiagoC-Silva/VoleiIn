# VoleiIn

App Android para grupos de vôlei de Parnaíba (PI). Organiza jogos e listas de presença, calcula o rateio e as multas ao concluir o jogo e acompanha os pagamentos por Pix entre os participantes, com leitura automática de comprovantes. O app não processa pagamentos.

**Estado atual:** fatias 1 a 8 concluídas. A fatia 2 (Conta e perfil) fechou em 13/11/2026 (`setup.md`, 9.4), a fatia 3 (Grupos) em 16/11/2026 (`setup.md`, 9.5) e a fatia 4 (Jogo e lista de presença), em três etapas (A, B e C, `specs/003-jogo-etapa-a/` a `specs/005-jogo-etapa-c/`), em 18/11/2026: testes automáticos verdes, L15 a L19 nas APIs 29 e 36, M06 e M07 no celular e as migrações das três etapas na produção, com o ensaio (`setup.md`, 9.6 a 9.8; `docs/rastreabilidade.md`). Fatia 5 (Conclusão, multas e rateio), em três etapas (A: conclusão e rateio; B: faltas, multas e isenções; C: troca de recebedor e Cobranças), cada uma com as sessões 2 a 4: a sessão 1 (Documentação) rodou em 18/11/2026, no *branch* `fatia-5/docs`, com `telas.md` (seção 8), `copy.md` (seção 9), `rls-matriz.md` (fatia 5), `testes-referencia.md` (seção 13, com as etapas), os dados das notificações em `contratos-api.md` (seção 5) e o briefing em `docs/ui/referencias/fatia-5/telas-fatia-5.md`. A sessão 2 (Servidor) da etapa A rodou em 18/11/2026, no *branch* `fatia-5/servidor-a` (`specs/006-conclusao-etapa-a/`): `preview_complete_game`, `complete_game` (já com a isenção automática, research R1), `auto_complete_due_games` no `pg_cron` e o RLS de `charges`, `charge_events` e `receiver_changes`. A sessão 3 (App) da etapa A rodou em 18/11/2026, no *branch* `fatia-5/app-a`: detalhe depois do fim e concluído, Concluir jogo e Rateio, com os PNGs de `docs/ui/referencias/fatia-5/` (`specs/006-conclusao-etapa-a/tasks.md`). A sessão 4 (Validação) da etapa A rodou em 18/11/2026, no *branch* `fatia-5/validacao-a`: L20 nas APIs 29 e 36, ensaio e as 2 migrações na produção (`setup.md`, 9.9). O M08 fica para 20/11/2026, pelo jogo de teste "Teste M06" da produção, que o `pg_cron` deve concluir até 23:05 (Fortaleza). A sessão 2 (Servidor) da etapa B rodou em 18/11/2026, no *branch* `fatia-5/servidor-b` (`specs/007-conclusao-etapa-b/`): os cenários de faltas e de isenção automática, `waive_penalty`, o C09 e o seed "Quinta com multas". A sessão 3 (App) da etapa B rodou em 18/11/2026, no *branch* `fatia-5/app-b`: faltas na conclusão, isenção manual no Rateio e o card "Sua participação" no detalhe. A sessão 4 (Validação) da etapa B rodou em 18/11/2026, no *branch* `fatia-5/validacao-b`: L21 nas APIs 29 e 36, ensaio e a migração `create_waive_penalty` na produção (`setup.md`, 9.10). A sessão 2 (Servidor) da etapa C rodou em 19/11/2026, no *branch* `fatia-5/servidor-c` (`specs/008-conclusao-etapa-c/`): `change_receiver`, os cenários V01 a V11, Z10 a Z15 e Y04 e o seed "Quinta com troca". A sessão 3 (App) da etapa C rodou em 19/11/2026, no *branch* `fatia-5/app-c`: troca de recebedor no detalhe, a aba Cobranças com o contador e o L22. A sessão 4 (Validação) da etapa C rodou em 24/11/2026, no *branch* `fatia-5/validacao-c`: L22 nas APIs 29 e 36, com a correção da releitura depois da troca no jogo concluído, ensaio, a migração `create_change_receiver` na produção e o M08 (`setup.md`, 9.11). **A fatia 5 está concluída.** Fatia 6 (Pagamentos, comprovantes e exclusão de conta), em três etapas (A: valor a pagar e marcação manual; B: comprovantes; C: limpeza do Storage e exclusão de conta), cada uma com as sessões 2 a 4: a sessão 1 (Documentação) rodou em 24/11/2026, no *branch* `fatia-6/docs`, com `comprovantes-ia.md`, o ADR 0019, `telas.md` (seção 9), `copy.md` (seção 10), `rls-matriz.md` (fatia 6), `testes-referencia.md` (seção 14, com as etapas), os contratos e as notificações em `contratos-api.md` (seções 6 a 8), as RN31, RN85, RN88, RN103 e RN104 completadas e o briefing em `docs/ui/referencias/fatia-6/telas-fatia-6.md`. A sessão 2 (Servidor) da etapa A rodou em 24/11/2026, no *branch* `fatia-6/servidor-a` (`specs/009-pagamentos-etapa-a/`): `mark_charge_paid`, `revert_charge`, que recusa também o pagador que virou o recebedor do jogo (RN85, PG07, decisão de 24/11/2026), o C09 com a marcação e um valor Pago no seed. A sessão 3 (App) da etapa A rodou em 25/11/2026, no *branch* `fatia-6/app-a`: valor a pagar, marcar como pago e reverter no Rateio e **Devidos a você**, com os PNGs da fatia 6, todos já em `docs/ui/referencias/fatia-6/`. A sessão 4 (Validação) da etapa A rodou em 25/11/2026, no *branch* `fatia-6/validacao-a`: L23 nas APIs 29 e 36, ensaio e a migração `create_manual_payment` na produção (`setup.md`, 9.12). A chave da Claude API foi criada pelo responsável em 25/11/2026, com o alerta de US$ 4 (`setup.md`, 6.3). A sessão 2 (Servidor) da etapa B rodou em 25/11/2026, no *branch* `fatia-6/servidor-b` (`specs/010-pagamentos-etapa-b/`): `record_receipt`, `review_receipt`, o RLS de `receipts` e do bucket, a Edge Function `process-receipt`, o conjunto fixo CF01 a CF26 e o seed "Quinta com comprovantes". A medição com a API real escolheu o `claude-haiku-5-5` (`comprovantes-ia.md`, seção 9). A sessão 3 (App) da etapa B rodou em 26/11/2026, no *branch* `fatia-6/app-b`: Enviar comprovante, Comprovante, **Para conferir** em Cobranças e **Conferir comprovante** no Rateio, com o L24 e o L25 escritos (`specs/010-pagamentos-etapa-b/tasks.md`). A sessão 4 (Validação) da etapa B rodou em 26/11/2026, no *branch* `fatia-6/validacao-b`: o dublê da Claude API para o `functions serve` (`scripts/functions-serve-stub.sh`), L24 e L25 verdes nas APIs 29 e 36, a chave `voleiin-prod`, o ensaio, as 2 migrações na produção e o deploy da `process-receipt` (`setup.md`, 9.13). O M09 rodou em 29/11/2026, no *branch* `fatia-6/m09`, no celular do responsável, com a API real (`setup.md`, 9.13). **A etapa B está concluída.** A sessão 2 (Servidor) da etapa C rodou em 30/11/2026, no *branch* `fatia-6/servidor-c` (`specs/011-pagamentos-etapa-c/`): `delete_account`, a conta excluída barrada com o *token* que sobra, a `change_receiver` sem valor para conta excluída, a Edge Function `storage-cleanup` e o agendamento diário pelo `pg_cron` e `pg_net`, com os segredos no Vault. A sessão 3 (App) da etapa C rodou em 30/11/2026, no *branch* `fatia-6/app-c`: a tela Excluir conta, com o bloqueio por motivo, e o L26 escrito. A sessão 4 (Validação) da etapa C rodou em 30/11/2026, no *branch* `fatia-6/validacao-c`: L26 nas APIs 29 e 36, a `INTERNAL_FUNCTION_KEY` e o `project_url` da produção no Vault, o ensaio, as 2 migrações, o deploy da `storage-cleanup` e o M10 (`setup.md`, 9.14). **A fatia 6 está concluída.** Fatia 7 (Notificações e tarefas agendadas), em duas etapas (A: textos finais, push, tokens, preferências por categoria e sino; B: lembretes, cobrança diária e lista em texto), cada uma com as sessões 2 a 4: a sessão 1 (Documentação) rodou em 30/11/2026, no *branch* `fatia-7/docs`, com as decisões do responsável (preferência por categoria, um aviso por pessoa na conclusão e na troca, lembrete pela janela de 2 horas, RN110, RN111 e RN115), o ADR 0020, `telas.md` (seção 10), `copy.md` (seção 11, com os textos das notificações), `rls-matriz.md` (fatia 7), `testes-referencia.md` (seção 15, com as etapas), `contratos-api.md` (seção 11) e o briefing em `docs/ui/referencias/fatia-7/telas-fatia-7.md`. O responsável criou o projeto Firebase e a conta de serviço em 30/11/2026 (`setup.md`, seção 7). A sessão 2 (Servidor) da etapa A rodou em 30/11/2026, no *branch* `fatia-7/servidor-a` (`specs/012-notificacoes-etapa-a/`): textos finais em `notification_content`, preferência por categoria, `emit_notification` com o pedido de push pelo `pg_net`, `register_device_token`, um aviso por pessoa na conclusão e na troca, o RLS e o Realtime de `notifications`, a Edge Function `send-push` com o dublê do FCM (`scripts/functions-serve-stub.sh`) e o seed. A sessão 3 (App) da etapa A rodou em 30/11/2026, no *branch* `fatia-7/app-a`, com os PNGs de `docs/ui/referencias/fatia-7/` e o `flutterfire configure`: o sino nas abas, Notificações, as preferências por categoria, o pedido de permissão, o registro do token, a abertura da rota pelo sino e pelo push e o Sair com o token, com L27 e L28 verdes na API 36 (`specs/012-notificacoes-etapa-a/tasks.md`). A sessão 4 (Validação) da etapa A começou em 30/11/2026, no *branch* `fatia-7/validacao-a`: L27 e L28 verdes nas APIs 29 e 36, com o `compileSdk` da API 37.0 e as preferências gravadas uma de cada vez (research R14), e a `FCM_SERVICE_ACCOUNT` gravada na produção pelo responsável (`specs/012-notificacoes-etapa-a/tasks.md`). Em 01/12/2026, no *branch* `fatia-7/producao-a`: o ensaio, com os dumps rodados pelo responsável com `!` (o modo automático barra o `db dump --linked` para o agente), o deploy da `send-push`, o `db push` das 2 migrações, os advisors e o M11 no celular, com as ações do admin pelas funções de regra e a sessão simulada no SQL (`setup.md`, 9.15). **A etapa A está concluída.** A sessão 2 (Servidor) da etapa B rodou em 01/12/2026, no *branch* `fatia-7/servidor-b` (`specs/013-notificacoes-etapa-b/`): `send_game_reminders` e `send_charge_reminders` com o log, as três tarefas do `pg_cron`, LM01 a LM10, CB01 a CB03, C19 e o B06d. A sessão 3 (App) da etapa B rodou em 01/12/2026, no *branch* `fatia-7/app-b`: o botão de compartilhar a lista no detalhe do jogo, com `buildShareListText`, U17 e S95 verdes e o L29 escrito com dois na lista e um na espera, porque o Vôlei de Quinta tem três membros no seed (decisão de 01/12/2026, `specs/013-notificacoes-etapa-b/research.md`, R8). A sessão 4 (Validação) da etapa B rodou em 01/12/2026, no *branch* `fatia-7/validacao-b`: L29 nas APIs 29 e 36, o ensaio, com os dumps rodados pelo agente, e o `db push` da `create_scheduled_notifications`, com as três tarefas novas do `pg_cron` já na produção (`setup.md`, 9.16). O M12 rodou em 02/12/2026, no *branch* `fatia-7/m12`, no celular do responsável, com o build da produção: a lista no WhatsApp, os dois lembretes, as duas conclusões e a cobrança das 20:00, com o push (`setup.md`, 9.16; `specs/013-notificacoes-etapa-b/tasks.md`, T012). **A fatia 7 está concluída.** Fica em aberto o ícone do app e da notificação, ainda o padrão do Flutter, que nenhum documento define. Fatia 8 (Convites por link), numa etapa só, com as sessões 2 a 4: a sessão 1 (Documentação) rodou em 02/12/2026, no *branch* `fatia-8/docs`, com as decisões do responsável (só quem está na lista e os admins recebem o código do jogo, por `get_game_invite`, e `authenticated` perde a leitura de `games.invite_code`; quem está na espera passa à lista sem código; o convite sem login continua em memória, como no `arquitetura-app.md`; a página do convite de jogo não mostra o código), `telas.md` (seção 11), `copy.md` (seção 12), `rls-matriz.md` (fatia 8), `testes-referencia.md` (seção 16), os contratos de `join_game`, `join_waitlist`, `regenerate_game_invite`, `get_game_invite` e `preview-invite`, o passo a passo do Cloudflare Pages com o DNS do Registro.br (`setup.md`, 10.1) e o briefing em `docs/ui/referencias/fatia-8/telas-fatia-8.md`. Os PNGs da fatia 8 estão em `docs/ui/referencias/fatia-8/`. A sessão 2 (Servidor) rodou em 02/12/2026, no *branch* `fatia-8/servidor` (`specs/014-convites/`): `games.invite_code` fora da leitura de `authenticated`, `get_game_invite`, `regenerate_game_invite`, a ordem de acesso de `join_game` e `join_waitlist` com o código e `kind: game` na `preview-invite`, com CV01 a CV16, C20, Q05, Q08 a Q13 e RT01 verdes. A sessão 3 (App e página de convite) rodou em 03/12/2026, no *branch* `fatia-8/app`: o `app_links`, as rotas `/g/:code` e `/j/:code`, a prévia do convite de jogo, a sheet Convite do jogo, a retomada depois do login (em memória) e a pasta `web/`, com U18 a U20, S98 a S104 e WP01 a WP05 verdes e o L30 a L32 escritos (`specs/014-convites/tasks.md`). O `assetlinks.json` tem só a impressão digital da chave de debug desta máquina. A sessão 4 (Validação) rodou em 03/12/2026, no *branch* `fatia-8/validacao`: o Cloudflare Pages com `convite.voleiin.com.br` (`setup.md`, 10.1), L30 a L32 nas APIs 29 e 36, o ensaio, as 2 migrações na produção, o deploy da `preview-invite` e os advisors (`setup.md`, 9.17). O M13 rodou em 03/12/2026, no *branch* `fatia-8/m13`, no celular do responsável, com o build da produção desta máquina: o link do WhatsApp abriu o app na prévia, a conta entrou, o jogo concluído gerou o valor dela e o link antigo, depois de **Gerar novo link**, abriu o convite inválido (`setup.md`, 9.17). **A fatia 8 está concluída.** Falta no `assetlinks.json` a impressão digital da chave de debug da outra máquina. **Fase de lançamento** (`docs/plano-lancamento.md`, que faz o papel do plano das fatias, com as sessões L1 a L6 e a banca do TCC): a sessão L1 (Documentação) rodou em 08/12/2026, no *branch* `lancamento/docs`, com as decisões D13 a D16 do responsável (DNS do domínio na Cloudflare, textos legais em Markdown simples, versão dos termos mantida em `1.0`, logo desenhado por ele), `docs/release.md`, o esqueleto de `docs/legal/`, o briefing do ícone e do logo em `docs/ui/referencias/lancamento/`, a estrutura de `docs/tcc/`, o ADR 0021 (Crashlytics) e o modelo de *issue*. Em 08/12/2026, os Termos de Uso e a Política de Privacidade foram escritos pelo agente e revisados pelo responsável (`docs/legal/`), e o ícone e o logo chegaram como vetores (`docs/ui/referencias/lancamento/`). O responsável gerou a chave de release e gravou os quatro *secrets* `ANDROID_*` em 08/12/2026 (impressões no `release.md`, seção 3, e no `assetlinks.json`) e publicou a tela de consentimento do Google. A sessão L2 (App e páginas) rodou em 08/12/2026, no *branch* `lancamento/app`: os textos legais no app, com o leitor do Markdown simples e o teste das cópias, as páginas `/termos`, `/privacidade` e `/excluir-conta` em `web/`, o aviso de teste no convite, o ícone adaptativo, o da notificação e a tela de abertura gerados dos vetores (`scripts/brand-assets.mjs`), a assinatura de release, a versão `1.0.0+1`, o Crashlytics com o teste da falha forçada e os workflows `release.yml` e `keepalive.yml`. O logo do login entrou no mesmo dia, em azul sobre o bloco amarelo (escolha do responsável). Ainda em 08/12/2026, o responsável gravou os *secrets* `PROD_SUPABASE_PUBLISHABLE_KEY` e `GOOGLE_WEB_CLIENT_ID`, confirmou a falha forçada no console do Crashlytics e criou o cliente Android do Google com a chave de release. Em 09/12/2026, o DNS passou para a Cloudflare, com o DNSSEC, e o domínio raiz entrou no Pages, com as páginas legais no ar (`setup.md`, 10.2). O APK do `release.yml`, no celular do responsável, passou pelo login com Google, pelo push e pelo comprovante, depois de três correções: o AGP 9.1.1, a conferência dos *secrets* vazios no workflow e o tipo do comprovante pelos primeiros bytes (`plano-lancamento.md`, seção 5). O `contato@voleiin.com.br` encaminha ao Gmail do responsável pelo Email Routing, conferido no mesmo dia. A sessão L3 (Produção) rodou em 09/12/2026, no *branch* `lancamento/producao`: conferência final, revisão das funções `security definer`, `gitleaks`, revisão de segurança e a limpeza da produção, com o dump antes e os buckets recriados (`setup.md`, 9.18). A produção está zerada. Os dados de demonstração ficam para a sessão da banca (decisão de 09/12/2026, `plano-lancamento.md`, seção 6). Ficam para o responsável os itens **R** das seções 5.5 e 5.6.

## Antes de implementar

1. Veja em `docs/plano-implementacao.md` a fatia atual, seu escopo e o que fica fora dela. Na fase de lançamento, o escopo é o do `docs/plano-lancamento.md`.
2. Confira a lista de início de fatia na seção 8.4 de `plan-docs.md`.
3. Consulte os documentos abaixo. Não assuma regra, valor padrão ou nome que eles já definem.

| Documento | Use para |
|-----------|----------|
| `docs/requisitos.md` | O que o app faz (RF) |
| `docs/regras-negocio.md` | Como as regras funcionam (RN) e o glossário do domínio |
| `docs/modelo-dados.md` | Tabelas, enums, constraints e passo a passo de `complete_game` |
| `docs/contratos-api.md` | Assinatura, permissões, erros e efeitos de cada função |
| `docs/testes-referencia.md` | Resultados esperados dos cenários de maior risco |
| `docs/comprovantes-ia.md` | Leitura de comprovantes: arquivo, prompt, JSON, normalização, conferência, erros, exemplos, modelo e custo |
| `docs/requisitos-nao-funcionais.md` | Android, velocidade, acessibilidade, custo e uso sem internet |
| `docs/stacks.md` | Tecnologias, bibliotecas, ambientes e CI |
| `docs/setup.md` | Ambientes, variáveis, segredos, seeds e produção |
| `docs/arquitetura-app.md` | Padrões do app (pastas, Riverpod, erros, Realtime, testes) e convenções do servidor |
| `docs/trabalho-com-agente.md` | Ciclo da fatia, definição de pronto, Git e PR, o que o agente nunca faz |
| `docs/ui/design-system.md` | Cores, fontes, componentes, mapa de status e tema Flutter |
| `docs/ui/telas.md` | Mapa de todas as telas e rotas, navegação e o detalhe das telas de cada fatia |
| `docs/copy.md` | Textos da interface (chaves do ARB), tom de voz, formatos e mensagens de erro |
| `docs/rls-matriz.md` | Privilégios e políticas de RLS por tabela, e a fatia que libera cada uma |
| `docs/rastreabilidade.md` | Cada RF com as RNs, a fatia, o banco, as telas, os testes e o status |
| `docs/plano-lancamento.md` | O que falta para distribuir, a banca do TCC e a Google Play, com as decisões D1 a D16 |
| `docs/release.md` | Versão, chave de release, ordem de publicação, distribuição e plano de volta |
| `docs/legal/` | Termos de Uso e Política de Privacidade (fonte dos textos do app e das páginas) |
| `docs/adr/` | Decisões de arquitetura já tomadas, que não devem ser reabertas |
| `plan-docs.md` | Documentos ainda a escrever e o que cada fatia exige antes do código |

Em caso de conflito, siga `contratos-api.md` para assinaturas, `regras-negocio.md` para regras e `plano-implementacao.md` para escopo. **Se os documentos divergirem ou a regra for ambígua, pare e pergunte.** O documento prevalece sobre o código até ser atualizado.

Com o Spec Kit, cada `spec.md` cita os RFs e RNs em vez de copiar o texto: `docs/` é a fonte da verdade.

## Stack

Flutter (Android), Riverpod, `go_router` e `freezed`. Supabase (Postgres, Auth, Storage, Edge Functions em Deno, Realtime), `pg_cron`, FCM, Claude API e Resend. Testes com `flutter_test`, pgTAP e Deno test.

## Comandos

```bash
# em app/
dart analyze                    # análise estática (nunca flutter analyze: o "Á" do caminho o quebra, ADR 0014)
flutter test                    # testes unitários e de widget
flutter run --dart-define-from-file=env/local.json   # app no emulador, com o Supabase local

# na raiz
supabase start                  # sobe o Supabase local
supabase db reset               # recria o banco com migrações e seeds
supabase test db                # testes pgTAP
supabase migration new <nome>   # cria uma migração
supabase functions serve        # Edge Functions locais
deno test                       # testes das Edge Functions e de concorrência
scripts/emulator.sh 36          # abre o emulador (29 ou 36) com memória limitada
scripts/integration-test.sh     # testes de integração no emulador aberto
```

Primeira execução, variáveis e problemas comuns: `docs/setup.md`. Há dois ambientes: o **Supabase local** (desenvolvimento e homologação, com o app no emulador) e a **produção** (um projeto remoto só, ADR 0011).

## Convenções

- **Idiomas:** código, banco e nomes de arquivo em inglês. Interface e documentos em pt-BR.
- **App:** organização *feature-first* (`stacks.md`, seção 3.2), com `data`, `domain` e `presentation`.
- **Banco:** `snake_case`. Todo o schema muda por migração versionada.
- **Dinheiro:** `integer` em centavos, colunas `_cents`. Cálculos intermediários que possam estourar usam `bigint`.
- **Tempo:** `timestamptz` em UTC, exibido em `America/Fortaleza`.
- **Erros:** funções devolvem os códigos estáveis de `contratos-api.md`. O app converte o código em texto.
- **Textos:** nenhuma string de interface solta no código.
- **Memória:** emulador e testes de integração só pelos scripts de `scripts/`. Com o emulador aberto, um comando pesado por vez: nada de `flutter test`, `supabase test db`, `deno test` ou build em paralelo ao teste de integração. A soma já derrubou a sessão gráfica por falta de memória (`setup.md`, seção 3.1).

## Glossário

| pt-BR | Código |
|-------|--------|
| Recebedor | `receiver` |
| Valor a pagar | `charge` |
| Multa | `penalty` (`absence_penalty`, `late_cancellation_penalty`) |
| Rateio, parte por vaga | `split`, `share`, `share_cents` |
| Lista de presença | `game_participants` |
| Lista de espera | `game_waitlist` |
| Vaga, limite de vagas | `slot`, `slot_limit` |
| Prazo de cancelamento | `cancellation_deadline` |
| Comprovante | `receipt` |
| Convite | `invite_code` |
| Aberto, Confirmado, Cancelado, Concluído | `open`, `confirmed`, `cancelled`, `completed` |
| Pendente, Em análise, Pago, Isento | `pending`, `under_review`, `paid`, `waived` |
| Compartilhar contexto | `shares_context` |

## Nunca faça

- **Escrever direto em tabelas de regra.** Use as funções do servidor: só elas validam papel, tempo e estado. O que o app pode escrever direto está em `contratos-api.md`, seção 9.
- **Usar ponto flutuante para dinheiro.** Um centavo errado quebra o valor exato exigido na validação do comprovante (RN04, RN88).
- **Calcular rateio, multa ou status só no app.** O servidor decide, e o app apenas exibe.
- **Confiar no relógio do aparelho.** Prazos e início usam o relógio do servidor (RN02).
- **Colocar segredo no app ou no repositório.** No app, só identificadores públicos: a URL e a chave pública do Supabase, o ID do cliente web do Google e a configuração do Firebase. O resto fica nos *secrets* do GitHub e do Supabase (`setup.md`, seção 5).
- **Criar tabela sem RLS ou alterar política sem teste.** O RLS é o que protege telefone, chave Pix e comprovantes.
- **Aplicar migração na produção sem o ensaio.** O agente pode mexer na produção (decisão de 13/11/2026), mas o projeto não tem backup do banco (`requisitos-nao-funcionais.md`, seção 8): antes de cada `supabase db push`, o agente roda o ensaio de `setup.md`, seção 9.2.
- **Mudar um resultado esperado de `testes-referencia.md` para o teste passar.** Ele vem da regra. Se a regra parecer errada, pare e pergunte.
- **Implementar algo fora do escopo da fatia atual.**

## Definição de pronto

- Os testes da fatia foram escritos antes do código, falharam e agora passam.
- `dart analyze`, `flutter test`, `supabase test db` e `deno test` estão verdes.
- O fluxo de "Pronto quando" da fatia funciona de ponta a ponta.
- Nenhuma tabela está sem RLS.
- Todo bug corrigido ganhou um teste que o reproduz.
- Os documentos afetados foram atualizados.

O detalhe, com o checklist do PR, está em `docs/trabalho-com-agente.md` (seção 5).
