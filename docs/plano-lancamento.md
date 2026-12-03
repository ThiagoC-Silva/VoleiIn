# Plano de Lançamento

> Rascunho de 03/12/2026, escrito depois da fatia 8. Base: `plan-docs.md` (seção 6 e fase 3 da seção 8), `stacks.md` (seções 10, 13 e 14), `requisitos-nao-funcionais.md`, `setup.md` (seções 6, 9 e 10), ADR 0009 e as observações deixadas nos Mxx.
> Este documento diz **o que falta e em que ordem** para liberar o app ao teste com usuários e depois à produção. As regras continuam nos documentos de origem. Ele vira a referência de escopo da fase de lançamento, como o `plano-implementacao.md` é das fatias.

## 1. Objetivo e marcos

O produto está fechado: os 108 RFs estão *Concluídos* (`rastreabilidade.md`), com as migrações, as Edge Functions e as tarefas do `pg_cron` na produção. O que falta não é funcionalidade: é o que transforma o build de teste num app que pode ir para a mão de quem não é o responsável.

| Marco | O que significa | Pronto quando |
|-------|-----------------|---------------|
| **L-A. Pronto para a loja** | Build de release assinado, com ícone, termos definitivos e a produção limpa | O AAB sobe na trilha de **teste interno** e passa no ensaio geral (seção 6.2) |
| **L-B. Teste fechado** | A turma usa o app de verdade, em jogos reais | O período mínimo da Play termina sem bug bloqueante aberto (seção 7) |
| **L-C. Produção** | O app aparece na Google Play para qualquer pessoa | O checklist de Go/No-Go (seção 8) está todo marcado |

**Legenda de responsável:** **R** = responsável (Thiago), **A** = agente, **J** = assessoria jurídica. O que exige login interativo, senha ou console web fica com o **R** (`setup.md`, seção 9).

## 2. Pendências já registradas

O que os documentos e os Mxx deixaram em aberto, com a origem:

| Pendência | Origem |
|-----------|--------|
| Ícone do app e da notificação ainda são o padrão do Flutter | `CLAUDE.md`; `setup.md`, 9.15 (M11) |
| Termos de Uso e Política de Privacidade com texto provisório (`termsPlaceholderBody`) | `telas.md`, seção 5; `copy.md`, linha da chave; `plan-docs.md`, 6.1 |
| Revisão jurídica, incluindo a guarda sem prazo dos dados lidos dos comprovantes | `stacks.md`, seção 14 |
| Uso comercial no plano grátis do Cloudflare Pages | `stacks.md`, seção 14; ADR 0008 |
| Termos de retenção e de uso de dados da Claude API | `stacks.md`, seções 13.3 e 14 |
| Ferramenta de observabilidade: o gatilho do ADR 0009 ("os primeiros usuários reais") chega com o teste fechado | ADR 0009; `stacks.md`, seção 9 |
| Build de release assinado com a chave de **debug** (`signingConfig = debug` no `app/android/app/build.gradle.kts`) | Código |
| `version: 0.1.0+1` no `pubspec.yaml` | Código |
| `assetlinks.json` sem a chave de debug da outra máquina e sem a chave de assinatura da Google Play | `CLAUDE.md`; `setup.md`, 10.1 |
| Clientes Android do Google sem a chave de *upload* e a de assinatura da Play | `setup.md`, 6.2 |
| Workflow de deploy (GitHub Actions) ainda não existe | `trabalho-com-agente.md`, 6.3; `setup.md`, 9.2 |
| `docs/legal/`, `docs/play-store.md` e `docs/release.md` não existem | `plan-docs.md`, itens 16 a 18 |
| RNF04 sem medição completa: abrir o app (3 s) não tem registro; a lista (2 s) foi medida no Wi-Fi, não no 4G (M06) | `requisitos-nao-funcionais.md`, seção 4; `rastreabilidade.md` |
| Produção com dados de teste: jogos "Teste M06" a "Teste M13", valores, comprovantes, notificações e duas contas | `setup.md`, 9.9 a 9.17 |
| WARN de Auth: proteção contra senha vazada desligada | `setup.md`, 9.5 |

## 3. Decisões do responsável

Precisam de resposta **antes** das sessões de código. A recomendação segue o critério de preferir a opção que elimina estado.

| # | Decisão | Opções | Recomendação |
|---|---------|--------|--------------|
| D1 | Tipo da conta de desenvolvedor da Play | Pessoal ou organização | **Pessoal**, se ainda não houver CNPJ. Consequência: conta pessoal nova precisa de **teste fechado com pelo menos 12 testadores inscritos por 14 dias seguidos** antes de pedir acesso à produção (regra vigente na última consulta; conferir no Play Console ao criar a conta). A seção 7 já parte dessa regra |
| D2 | Ícone e identidade | O R desenha (como os PNGs das telas) ou encomenda | O **R** entrega o PNG do ícone (512 × 512, com versão adaptativa: frente e fundo) e um símbolo monocromático para a notificação. O agente escreve o briefing antes (seção 5.2) |
| D3 | Canal de contato | E-mail próprio (`contato@voleiin.com.br`) ou o Gmail pessoal | **E-mail no domínio**, encaminhado ao Gmail pelo Cloudflare Email Routing (grátis). A política de privacidade, a página da loja e a página de exclusão de conta precisam de um contato, e o Resend só envia |
| D4 | Dados de teste na produção | Limpar tudo ou manter as contas do responsável | **Limpar tudo** (contas, jogos, valores, comprovantes, arquivos, notificações e tokens), com o ensaio antes, e o R cria a conta de novo pelo build da Play. A produção começa sem histórico falso e sem aceite do texto provisório dos termos |
| D5 | Observabilidade (ADR 0009) | Sentry; Firebase Crashlytics; continuar só com os logs do Supabase | **Crashlytics** para as falhas do app: o Firebase já está no projeto, é grátis e não cria conta nova. As Edge Functions seguem nos logs nativos, que já são estruturados. Exige um ADR que substitui o 0009 e a linha de "diagnóstico" no formulário de segurança de dados |
| D6 | Workflow de deploy | Criar o da `stacks.md`, 10.2, completo; só o build do app; continuar à mão | **Só o build do app** num workflow manual (`release.yml`), que gera o AAB assinado com o *keystore* dos *secrets* do GitHub. Migrações e functions continuam à mão, com o ensaio, como nas fatias (`setup.md`, 9.2). Atualizar a `stacks.md`, 10.2 |
| D7 | Pausa do plano grátis durante o teste fechado | Requisição externa semanal; reativar pelo painel quando pausar | **Requisição semanal** por um workflow agendado do GitHub, até o app ter uso diário (`requisitos-nao-funcionais.md`, seção 8). Uma pausa no meio do teste fecha o app para todos |
| D8 | Atualização obrigatória do app | Criar uma versão mínima no servidor; não criar | **Não criar** agora. Regra no `release.md`: toda migração continua compatível com a versão anterior do app (`plan-docs.md`, 6.3) |
| D9 | Endereço das páginas públicas (termos, política, exclusão de conta) | Paths em `convite.voleiin.com.br`; o domínio raiz `voleiin.com.br` no mesmo projeto do Cloudflare Pages | **Domínio raiz** no mesmo projeto e na mesma pasta `web/`: `voleiin.com.br/privacidade`, `/termos` e `/excluir-conta`. Endereço estável que não parece de convite |
| D10 | Revisão jurídica | Assessoria; publicar sem revisão, com risco aceito | Decisão só do R. Sem revisão, registrar o risco aceito na `stacks.md`, seção 14, como a RNF09 faz com o backup |
| D11 | Classificação e público | Livre; 18+ | **18+**: o app trata dinheiro entre pessoas, chave Pix e comprovantes bancários |
| D12 | Backup (RNF09) | Manter sem backup; dump semanal guardado na máquina | Não muda a RNF09 sem decisão do R. Registro o fato: a partir do teste fechado, o risco aceito passa a valer sobre dados reais. A cópia do ensaio (`setup.md`, 9.2) só existe quando há migração |

## 4. Escopo da fase

Para o agente, esta fase é tratada como uma fatia (o `CLAUDE.md` proíbe trabalho fora do escopo da fatia atual): o escopo é o desta seção e da seção 5.

**Dentro:** os itens da seção 5. **Fora:** iOS, *deferred deep link*, código de jogo digitado no app, uso sem internet (RNF07), novos tipos de notificação, novos RFs. Bug achado no teste fechado entra, com teste que o reproduz; pedido de funcionalidade vai para uma lista de depois do lançamento.

## 5. Trabalho por frente

### 5.1 Jurídico e privacidade (`plan-docs.md`, 6.1)

- [ ] **A** Rascunho dos Termos de Uso e da Política de Privacidade em `docs/legal/`, com o conteúdo mínimo do `plan-docs.md`, 6.1: dados e finalidades (telefone, chave Pix, fotos, comprovantes, token do aparelho), uso de IA nos comprovantes, retenção (arquivo 30 dias após a decisão, registro sem prazo, RN91), anonimização na exclusão (RN104), visibilidade entre usuários (RN102, RN107), "o app não processa pagamentos", direitos do titular e o contato (D3).
- [ ] **R** Conferir os termos de retenção e de uso de dados da Claude API e registrar o que valem na política (`stacks.md`, 13.3).
- [ ] **R** Conferir os termos do Cloudflare Pages para uso comercial (`stacks.md`, 14).
- [ ] **J** Revisão dos textos (ou o risco aceito da D10).
- [ ] **A** Textos definitivos no app como arquivos (`telas.md`, seção 5), `termsPlaceholderBody` fora do ARB e do `copy.md`, e nova versão em `current_terms_versions()` por migração, com o seed junto (`setup.md`, seção 8). Um teste confere que a versão do app e a da página pública são a mesma.
- [ ] **A** Páginas públicas em `web/` (D9): termos, política e **como excluir a conta** (a Play exige um endereço web para o pedido de exclusão, além do fluxo no app): os passos do RF13, os bloqueios da RN103, o que é anonimizado e o que fica (RN104) e o contato para quem não consegue entrar.

### 5.2 Identidade visual

- [ ] **A** Briefing do ícone em `docs/ui/referencias/lancamento/`: ícone adaptativo (frente, fundo e monocromático para o Android 13+), símbolo da notificação (branco sobre transparente, só a silhueta), arte da loja (ícone 512 × 512 e gráfico de destaque 1024 × 500) e as cores do `design-system.md`.
- [ ] **R** Entregar os PNGs. Sem PNG, o agente não implementa.
- [ ] **A** Ícone no app (`mipmap-*`, adaptativo), ícone da notificação no push do FCM (`default_notification_icon` no manifesto) e no `flutter_local_notifications`, e a cor da notificação.
- [ ] **A** Tela de abertura nativa com a cor de fundo do tema (claro e escuro, ADR 0013), sem o branco padrão entre o toque e a primeira tela.
- [ ] **A** Capturas da loja (no mínimo 2, recomendado 4 a 8), tiradas no emulador com o seed: Jogos, detalhe com a lista, Rateio, Enviar comprovante e Cobranças.

### 5.3 Build de release e assinatura

- [ ] **R** Gerar a chave de *upload* (`keytool -genkey`), guardar o arquivo e as senhas fora do repositório e num gerenciador de senhas, e gravar os quatro *secrets* do GitHub (`setup.md`, 5.3). Perder essa chave obriga a pedir troca à Google.
- [ ] **A** `signingConfigs.release` no `build.gradle.kts`, lendo um `key.properties` fora do Git (e as variáveis de ambiente no CI). Build de release sem a chave falha em vez de cair na de debug.
- [ ] **A** Versão `1.0.0+N` no `pubspec.yaml`, com a regra do `versionCode` no `release.md` (sobe a cada AAB enviado, nunca se repete).
- [ ] **A** Workflow `release.yml` (D6): disparo manual, `env/prod.json` dos *secrets*, `flutter build appbundle --release`, AAB como artefato.
- [ ] **A** Conferir o manifesto final do AAB (`bundletool dump manifest`): só as permissões que o app usa (internet, notificações e o que os plugins de câmera e arquivos pedem). Permissão sensível, como alarme exato ou tela cheia, exige declaração na Play: tirar se não for usada.
- [ ] **A** Rodar o build de release com R8 no emulador e passar pelos fluxos de login com Google, push e envio de comprovante, que são os que mais quebram com código removido. Regras de `proguard` só se algo quebrar, com o motivo no comentário.
- [ ] **R** Ativar a **assinatura do app pela Google Play** ao criar o app e copiar os SHA-1 e SHA-256 da chave de assinatura e da de *upload* (Play Console → Integridade do app).
- [ ] **R** Criar no Google Cloud os clientes Android para os SHA-1 da chave de *upload* e da de assinatura da Play (`setup.md`, 6.2). Sem eles, o login com Google falha só no app da loja.
- [ ] **A** `assetlinks.json` com o SHA-256 da chave de assinatura da Play e o da chave de debug da outra máquina (`setup.md`, 10.1). Conferir com `pm get-app-links br.com.voleiin` no app instalado pela Play.
- [ ] **R** Tela de consentimento OAuth do Google em **produção** (publicada), não em "Teste": em teste, só os usuários de teste entram com Google.

### 5.4 Google Play Console (`plan-docs.md`, 6.2)

- [ ] **R** Conta de desenvolvedor (D1): taxa, verificação de identidade e a verificação de aparelho Android que a Play pede às contas novas.
- [ ] **R** Criar o app `br.com.voleiin`: gratuito, sem anúncios, categoria Esportes.
- [ ] **A** `docs/play-store.md` com os textos em pt-BR: nome, descrição curta (até 80 caracteres), descrição completa (até 4.000) e notas da versão. Sem prometer o que o app não faz (não processa pagamento).
- [ ] **A** Rascunho do formulário de **segurança de dados** no `docs/play-store.md`; **R** preenche no Console:

  | Tipo de dado | Coletado | Obrigatório | Finalidade |
  |--------------|----------|-------------|------------|
  | Nome, e-mail, ID do usuário | Sim | Sim | Funcionalidade, conta |
  | Telefone | Sim | Não | Funcionalidade (RF10) |
  | Outras informações financeiras (chave Pix, valores) | Sim | Não para a chave, sim para os valores | Funcionalidade |
  | Fotos (perfil, grupo, comprovante em imagem) | Sim | Não | Funcionalidade |
  | Arquivos e documentos (comprovante em PDF) | Sim | Não | Funcionalidade |
  | IDs do dispositivo (token do FCM) | Sim | Não | Funcionalidade (push) |
  | Registros de falha e diagnóstico | Só com a D5 | — | Análise |

  Criptografia em trânsito: sim. Exclusão: no app e pelo endereço da seção 5.1, com a observação de que o histórico fica anonimizado (RN104). A Claude API, o FCM e o Resend atuam como prestadores de serviço: conferir no texto de ajuda da Play se isso dispensa a marcação de "compartilhado".
- [ ] **R** Classificação de conteúdo (questionário IARC), público-alvo (D11), declaração de anúncios, de recursos financeiros (o app não processa pagamento nem empresta dinheiro) e de apps de governo/saúde (não).
- [ ] **R** URL da política de privacidade e URL de exclusão de conta (D9).
- [ ] **A** **Acesso ao app para a revisão da Google:** uma conta de revisor na produção (e-mail e senha), num grupo de demonstração com um jogo aberto e um concluído com valores, criados pelas funções do servidor, como nos M11 a M13. Instruções em inglês no campo "Acesso ao app". Sem isso, a revisão recusa um app que só funciona logado.

### 5.5 Produção (Supabase e serviços)

- [ ] **A** Limpeza dos dados de teste (D4), com o dump antes (`setup.md`, 9.2): `public`, `auth`, arquivos dos buckets `avatars` e `receipts`, `device_tokens` e o `scheduled_notifications_log`. O schema, o Vault, os segredos e as tarefas do `pg_cron` ficam. Procedimento e conferência registrados no `setup.md`, seção 9 (contagens zeradas e as tarefas ativas).
- [ ] **A** Conferência final: lista de migrações igual à do repositório, versões das 4 Edge Functions iguais às do `main`, as tarefas do `pg_cron` (`auto_complete_due_games`, a limpeza do Storage, os lembretes e as cobranças) ativas, `project_url` e `internal_function_key` no Vault, advisors de segurança e de desempenho sem nada novo.
- [ ] **A** Revisar a lista do WARN `authenticated_security_definer_function_executable`: cada função ali tem o motivo "por desenho" num documento; o que não tiver, perde o `execute`.
- [ ] **R** Auth: limite de e-mails por hora, *rate limits* de login e cadastro, modelos de e-mail e o Google conferidos no painel. Proteção contra senha vazada: conferir se o plano grátis oferece; se não, registrar como risco aceito.
- [ ] **R** Resend: domínio `mail.voleiin.com.br` com SPF, DKIM e DMARC válidos; teste de entrega em Gmail, Outlook e Hotmail (o código não pode cair no spam).
- [ ] **R** Claude API: saldo e alerta de US$ 4 ativos. Com o Haiku a US$ 0,0006 por leitura, os US$ 5 de crédito duram muito, mas crédito zerado manda todo comprovante para Em análise, o contrário da RNF10, seção 9: conferir o saldo na rotina mensal (seção 9).
- [ ] **R** Domínio `voleiin.com.br` com renovação automática no Registro.br.
- [ ] **A** Workflow agendado contra a pausa (D7), com uma consulta leve pela API pública.
- [ ] **A** Observabilidade (D5): Crashlytics no app, um teste de falha forçada no build de release e o ADR novo.

### 5.6 Segurança

- [ ] **A** Varredura do histórico do Git por segredos (`gitleaks` ou equivalente). Se aparecer algo, o **R** troca a chave antes do teste fechado.
- [ ] **A** Conferir o `.gitignore` (`env/*.json` de produção, `supabase/.env`, `supabase/functions/.env`, `key.properties`, `*.jks`).
- [ ] **A** Rodar a revisão de segurança (`/security-review` ou equivalente) sobre as políticas de RLS, do Storage e as Edge Functions (verificação do JWT e da `INTERNAL_FUNCTION_KEY`).
- [ ] **R** Trocar a `INTERNAL_FUNCTION_KEY` da produção se ela tiver passado por algum lugar além do Vault e dos segredos.

### 5.7 Qualidade

- [ ] **A** Regressão completa no `main` final: `dart analyze`, `flutter test`, `supabase test db`, `deno test` e os fluxos L01 a L32 nas APIs 29 e 36, um comando pesado por vez (`CLAUDE.md`, "Memória").
- [ ] **A** e **R** **Ensaio geral (M14)**, com o build da trilha de teste interno instalado pela Play em dois celulares e a produção limpa (seção 6.2).
- [ ] **R** **RNF04** com o build da Play, no 4G, em 10 medições: abrir o app (até 3 s), carregar a lista (até 2 s) e ler o comprovante (até 30 s). Registrar no `setup.md`.
- [ ] **R** **RNF05** no celular: fonte do sistema em 150% nas telas principais e uma passada básica com o TalkBack nos botões de ação.
- [ ] **R** **RNF07**: modo avião em Jogos, detalhe, Rateio e Enviar comprovante. A tela de sem conexão aparece, e "Tentar de novo" volta sem perder a sessão.
- [ ] **R** Atualização por cima: instalar o AAB `N`, entrar, instalar o `N+1` pela trilha e conferir que a sessão e o token de push continuam.

### 5.8 Operação e documentos

- [ ] **A** `docs/release.md` (`plan-docs.md`, 6.3): trilhas e critérios de promoção; ordem migração → functions → app; versionamento e *keystore*; **plano de volta** (a Play não volta versão: corrige-se com um `versionCode` maior; migração com erro se corrige com outra migração, porque não há backup; função com erro volta pelo deploy da versão anterior; tarefa do `pg_cron` com erro se desliga com `cron.alter_job(..., active := false)`); a regra da D8; canal de incidentes.
- [ ] **A** Modelo de *issue* no GitHub para bug do teste fechado (aparelho, versão do app, passo a passo, captura) e a tabela de gravidade da seção 7.
- [ ] **A** Atualizar os documentos: `stacks.md` (seções 10.2 e 14), ADR da D5, `setup.md` (seção 9, lançamento), `telas.md` e `copy.md` (termos), `plano-implementacao.md` (fase de lançamento), `plan-docs.md` (itens 16 a 18 feitos), `CLAUDE.md` ("Estado atual" e a pendência do ícone).

## 6. Ordem e sessões

```mermaid
flowchart LR
  S1["L1 Decisões e documentos<br/>D1 a D12, legal, play-store, release, briefing do ícone"]
  S2["L2 App<br/>ícone, termos, assinatura, versão, Crashlytics, páginas web"]
  S3["L3 Produção<br/>limpeza, conferência, segurança, conta de revisor"]
  S4["L4 Teste interno<br/>AAB na Play, M14, RNF04/05/07"]
  S5["L5 Teste fechado<br/>12+ testadores, 14+ dias"]
  S6["L6 Produção<br/>Go/No-Go e lançamento"]
  S1 --> S2 --> S3 --> S4 --> S5 --> S6
  J["Revisão jurídica (J)"] -.-> S2
  P["Conta Play e chave de upload (R)"] -.-> S3
```

### 6.1 Sessões

| Sessão | *Branch* | Entrega | Depende de |
|--------|----------|---------|------------|
| **L1. Documentação** | `lancamento/docs` | Decisões D1 a D12 registradas; `docs/legal/` (rascunho), `docs/play-store.md`, `docs/release.md`; briefing do ícone | Respostas do R |
| **L2. App e páginas** | `lancamento/app` | 5.2 (com os PNGs), 5.3 (sem os passos do Console), termos no app e em `web/`, Crashlytics, workflows `release.yml` e contra a pausa | L1; PNGs do ícone; texto jurídico final ou o risco aceito |
| **L3. Produção** | `lancamento/producao` | 5.5 e 5.6: limpeza com ensaio, conferência, migração da versão dos termos, conta de revisor, `assetlinks.json` com a chave da Play | L2; app criado na Play com a assinatura ativada |
| **L4. Teste interno** | `lancamento/m14` | AAB na trilha interna, M14, RNF04, RNF05 e RNF07 registrados no `setup.md` | L3 |
| **L5. Teste fechado** | um *branch* por correção | Correções com teste; nova versão na trilha a cada lote | L4 sem bug bloqueante |
| **L6. Produção** | `lancamento/producao-final` | Go/No-Go, pedido de acesso à produção, lançamento com distribuição gradual | Fim do período da Play |

### 6.2 Ensaio geral (M14)

Dois celulares reais com o app da trilha interna, a produção limpa e duas contas novas (o R e uma segunda pessoa). Passa por todos os fluxos de "Pronto quando" das fatias, nesta ordem:

1. Cadastro por e-mail com o código do Resend na conta A; login com Google na conta B; aceite dos termos definitivos nas duas.
2. Perfil com foto, telefone visível e chave Pix na A.
3. A cria o grupo; B entra pelo **link** do WhatsApp (sem o app instalado na B, a página da loja; depois de instalar, tocar de novo no link); A aprova.
4. A cria um jogo de 15 min de duração, R$ 2,00 e 2 vagas; B entra pelo link do jogo; a lista é compartilhada no WhatsApp.
5. Os lembretes de início e de fim chegam por push; o jogo é concluído (à mão ou pelo `pg_cron`); B recebe o valor de R$ 1,00.
6. B paga R$ 1,00 de verdade pelo Pix e envia o comprovante: aprovado automaticamente ou, se ficar Em análise, A confere e aprova.
7. A cobrança das 9h ou das 20h chega a quem tem valor Pendente (num segundo jogo deixado sem pagar).
8. Tocar em cada push abre a tela certa; o sino mostra o histórico; uma categoria desligada não manda push.
9. B tenta excluir a conta com valor Pendente (recusado), paga, exclui (aceito) e aparece como "Usuário removido" no histórico da A.
10. Sair e entrar de novo nas duas contas; o push para de chegar no aparelho que saiu.

O M14 passa quando todos os passos dão o resultado das regras, sem falha registrada no Crashlytics.

## 7. Teste fechado

- **Testadores:** a turma dos grupos de Parnaíba, com a conta Google de cada um numa lista de e-mails do Play Console. Pelo menos 12 inscritos (D1), com folga para quem não entra: convidar uns 15.
- **Entrada:** mensagem pronta no WhatsApp com o link de inscrição da Play, o que testar e onde avisar problema. Enquanto o app não estiver na produção, o botão da página de convite só funciona para quem se inscreveu.
- **Uso:** os jogos reais da semana passam pelo app (lista, conclusão, valores e comprovantes), pelo menos 2 jogos por semana durante o período.
- **Acompanhamento semanal (A e R):** Crashlytics, logs das Edge Functions (`process-receipt`, `send-push`), advisors, uso do plano grátis e gasto da Claude API.

**Gravidade dos bugs:**

| Gravidade | Exemplo | O que acontece |
|-----------|---------|----------------|
| **Bloqueante** | Valor errado em um centavo, dado visível a quem não devia, falha ao abrir, comprovante aprovado indevidamente | Correção imediata, nova versão na trilha, e o período só fecha depois de uma semana sem outro bloqueante |
| **Alta** | Push que não chega, tela que não atualiza, texto cortado | Corrigido antes da produção |
| **Baixa** | Ajuste visual, texto | Lista de depois do lançamento, se não houver tempo |

## 8. Go/No-Go da produção

- [ ] Todos os itens da seção 5 marcados.
- [ ] M14 aprovado e registrado.
- [ ] Período mínimo do teste fechado cumprido, sem bloqueante ou alta aberta.
- [ ] Nenhum valor errado e nenhum vazamento de dado durante o teste.
- [ ] RNF04 dentro das metas em 9 de cada 10 medições.
- [ ] Termos e política publicados nos endereços da D9, com a versão igual à do app.
- [ ] Formulários da Play aprovados (segurança de dados, classificação, acesso ao app).
- [ ] Login com Google, App Links e push funcionando no app instalado pela loja.
- [ ] `release.md` com o plano de volta revisado pelo R.
- [ ] Documentos atualizados (seção 5.8) e `rastreabilidade.md` com a linha do lançamento.

**Lançamento:** distribuição gradual na produção (por exemplo, 20% e depois 100% em alguns dias), sem mudança de servidor na mesma semana.

## 9. Depois do lançamento

- Toda migração passa pelo ensaio com a cópia da produção, agora obrigatório (`setup.md`, 9.2; ADR 0011).
- Rotina mensal: uso do plano grátis (banco, Storage, Edge Functions), gasto e saldo da Claude API, entrega dos e-mails, falhas no Crashlytics.
- Revisar a `requisitos-nao-funcionais.md` nos gatilhos da seção 11 dela (mais de 100 pessoas ou 5 grupos, 80% de algum limite, gasto acima de US$ 5 por dois meses, perda de dados ou pausa).
- A `targetSdk` acompanha a exigência anual da Play (RNF02).
