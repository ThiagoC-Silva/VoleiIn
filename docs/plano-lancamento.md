# Plano de Lançamento

> Rascunho de 03/12/2026, escrito depois da fatia 8, com as decisões D1 a D12 do responsável tomadas no mesmo dia e as D13 a D16 de 08/12/2026, na sessão L1 (seção 3). Base: `plan-docs.md` (seção 6 e fase 3 da seção 8), `stacks.md` (seções 10, 13 e 14), `requisitos-nao-funcionais.md`, `setup.md` (seções 6, 9 e 10), ADR 0009 e as observações deixadas nos Mxx.
> Este documento diz **o que falta e em que ordem** para liberar o app ao teste com usuários, à banca do TCC e depois à Google Play. As regras continuam nos documentos de origem. Ele vira a referência de escopo da fase de lançamento, como o `plano-implementacao.md` é das fatias.

## 1. Objetivo e marcos

O produto está fechado: os 108 RFs estão *Concluídos* (`rastreabilidade.md`), com as migrações, as Edge Functions e as tarefas do `pg_cron` na produção. O que falta não é funcionalidade: é o que transforma o build de teste num app que pode ir para a mão de quem não é o responsável.

O VoleiIn é o TCC do responsável, com **apresentação no começo de janeiro de 2027**. A banca precisa da **demonstração**, de uma **documentação técnica** e do **registro do software** (seção 6). Ela não exige o app na Play nem usuários reais: por isso a Play fica para depois da banca (D1).

| Marco | O que significa | Pronto quando | Meta |
|-------|-----------------|---------------|------|
| **L-A. Pronto para distribuir** | Build de release assinado com a chave própria, com ícone, termos definitivos e a produção limpa | O AAB/APK passa no ensaio geral (seção 7.2), instalado pelo Firebase App Distribution | 17/12/2026 |
| **L-B. Banca** | Demonstração, documentação técnica e registro do software | Roteiro de demonstração ensaiado, com o vídeo de reserva, e os documentos entregues | Começo de janeiro de 2027 |
| **L-C. Teste fechado** | A turma usa o app em jogos reais, pelo Firebase App Distribution | Duas semanas de uso sem bug bloqueante aberto (seção 8) | Começa em 18/12/2026; segue em paralelo à banca |
| **L-D. Google Play** | O app aparece na loja para qualquer pessoa | O checklist de Go/No-Go (seção 9) está todo marcado, depois do teste fechado exigido pela Play | Depois da banca |

**Legenda de responsável:** **R** = responsável (Thiago), **A** = agente. O que exige login interativo, senha ou console web fica com o **R** (`setup.md`, seção 9).

## 2. Pendências já registradas

O que os documentos e os Mxx deixaram em aberto, com a origem:

| Pendência | Origem |
|-----------|--------|
| Ícone do app e da notificação ainda são o padrão do Flutter | `CLAUDE.md`; `setup.md`, 9.15 (M11) |
| Termos de Uso e Política de Privacidade com texto provisório (`termsPlaceholderBody`) | `telas.md`, seção 5; `copy.md`, linha da chave; `plan-docs.md`, 6.1 |
| Revisão jurídica, incluindo a guarda sem prazo dos dados lidos dos comprovantes | `stacks.md`, seção 14 (resolvida pela D10) |
| Uso comercial no plano grátis do Cloudflare Pages | `stacks.md`, seção 14; ADR 0008 |
| Termos de retenção e de uso de dados da Claude API | `stacks.md`, seções 13.3 e 14 |
| Ferramenta de observabilidade: o gatilho do ADR 0009 ("os primeiros usuários reais") chega com o teste fechado | ADR 0009; `stacks.md`, seção 9 (resolvida pela D5) |
| Build de release assinado com a chave de **debug** (`signingConfig = debug` no `app/android/app/build.gradle.kts`) | Código |
| `version: 0.1.0+1` no `pubspec.yaml` | Código |
| `assetlinks.json` sem a chave de debug da outra máquina e sem a chave de release | `CLAUDE.md`; `setup.md`, 10.1 |
| Clientes Android do Google sem a chave de release | `setup.md`, 6.2 |
| Workflow de deploy (GitHub Actions) ainda não existe | `trabalho-com-agente.md`, 6.3; `setup.md`, 9.2 (resolvida pela D6) |
| `docs/legal/`, `docs/play-store.md` e `docs/release.md` não existem | `plan-docs.md`, itens 16 a 18 |
| RNF04 sem medição completa: abrir o app (3 s) não tem registro; a lista (2 s) foi medida no Wi-Fi, não no 4G (M06) | `requisitos-nao-funcionais.md`, seção 4; `rastreabilidade.md` |
| Produção com dados de teste: jogos "Teste M06" a "Teste M13", valores, comprovantes, notificações e duas contas | `setup.md`, 9.9 a 9.17 |
| WARN de Auth: proteção contra senha vazada desligada | `setup.md`, 9.5 |

## 3. Decisões do responsável (03/12/2026)

| # | Decisão | Escolha | Consequência no plano |
|---|---------|---------|-----------------------|
| D1 | Distribuição | **Firebase App Distribution agora, Google Play depois da banca.** A conta da Play, quando vier, é pessoal, no Gmail de sempre, com a taxa única de US$ 25 | Desde 30/09/2026, no Brasil, app instalado fora da Play em aparelho Android certificado precisa de desenvolvedor verificado no **Android Developer Console**. A conta gratuita de **distribuição limitada** (sem taxa e sem documento, até 20 aparelhos pela maioria das fontes) basta para o teste fechado: **no máximo 20 aparelhos**, contando o do responsável. Na Play, a conta pessoal nova exige 14 dias de teste fechado com 12 testadores **dentro da Play**: o teste do Firebase não conta |
| D2 | Ícone e identidade | **O responsável desenha** os PNGs, a partir do briefing do agente | Sessão L2 espera os PNGs |
| D3 | Contato | **`contato@voleiin.com.br`**, encaminhado ao Gmail pelo Cloudflare Email Routing | O R configura no painel do Cloudflare, com o DNS já na Cloudflare (D13) |
| D4 | Dados de teste na produção | **Limpar tudo**, com o dump antes | O R cria a conta de novo pelo app distribuído |
| D5 | Observabilidade | **Firebase Crashlytics** no app; Edge Functions nos logs do Supabase | ADR novo que substitui o 0009 |
| D6 | Deploy | **Só o build no GitHub Actions** (`release.yml`, manual), com a chave de release nos *secrets*. Migrações e functions à mão, com o ensaio | `stacks.md`, 10.2 atualizada |
| D7 | Pausa do plano grátis | **Consulta semanal automática** por workflow agendado | Até o app ter uso diário |
| D8 | Versão mínima obrigatória | **Não criar.** Toda migração funciona com as versões do app ainda em uso; a cada versão, aviso no grupo do WhatsApp para atualizar | Regra no `release.md`. Pesa mais no Firebase, que não atualiza sozinho |
| D9 | Páginas públicas | **`voleiin.com.br/termos`, `/privacidade` e `/excluir-conta`**, no mesmo projeto do Cloudflare Pages e na pasta `web/` | O R liga o domínio raiz no Cloudflare, depois de passar o DNS para a Cloudflare (D13) |
| D10 | Revisão jurídica | **Sem advogado.** O responsável escreve os textos com o Claude, por ser um TCC | Risco aceito registrado na `stacks.md`, seção 14 |
| D11 | Idade | **18+** nos Termos e na classificação da Play | A política não trata dados de menores |
| D12 | Backup | **Continua sem backup** (RNF09) | Só a cópia do ensaio, a cada migração, serve de foto do banco. O repositório é público: nenhum dump vai para o GitHub |

**Decisões de 08/12/2026 (sessão L1):**

| # | Decisão | Escolha | Consequência no plano |
|---|---------|---------|-----------------------|
| D13 | DNS do domínio | **Os nameservers de `voleiin.com.br` vão para a Cloudflare**; o Registro.br continua como registrador | A D3 e a D9 supunham o DNS no Registro.br, mas o Cloudflare Pages só aceita o domínio raiz, e o Email Routing só funciona, com o domínio como zona da Cloudflare (documentação conferida em 08/12/2026). A troca leva junto os registros do Resend, o DMARC e o convite, e exige desligar o DNSSEC no Registro.br antes (`setup.md`, 10.2) |
| D14 | Formato dos textos legais | **Markdown simples**: um arquivo por documento em `docs/legal/`, só com títulos, parágrafos e listas, copiado sem mudança para `app/assets/legal/` e `web/legal/` | O app desenha com um leitor próprio, sem pacote novo; a página lê o mesmo arquivo com um JS pequeno, sem build. Um teste confere que as três cópias são iguais (`docs/legal/README.md`) |
| D15 | Versão dos textos definitivos | **Continua `1.0`** | Sem migração nem mudança no seed: a produção é limpa antes da distribuição (D4), e nenhum aceite da frase provisória sobrevive. A próxima mudança dos textos vira a `1.1`, por migração |
| D16 | Logo | **O responsável desenha o logo** e o entrega com o ícone | Entra no topo do login, do cadastro e das páginas de `web/` (`design-system.md`, 7.17) |

## 4. Escopo da fase

Para o agente, esta fase é tratada como uma fatia (o `CLAUDE.md` proíbe trabalho fora do escopo da fatia atual): o escopo é o desta seção e da seção 5.

**Dentro:** os itens da seção 5 e os entregáveis da banca (seção 6). **Fora:** iOS, *deferred deep link*, código de jogo digitado no app, uso sem internet (RNF07), novos tipos de notificação, versão mínima obrigatória (D8), backup (D12), novos RFs. Bug achado no teste fechado entra, com teste que o reproduz; pedido de funcionalidade vai para uma lista de depois do lançamento.

## 5. Trabalho por frente

### 5.1 Termos, privacidade e páginas públicas

- [x] **R** com o Claude: Termos de Uso e Política de Privacidade em `docs/legal/` (D10), com o conteúdo mínimo do `plan-docs.md`, 6.1: dados e finalidades (telefone, chave Pix, fotos, comprovantes, token do aparelho, registros de falha do Crashlytics), uso de IA nos comprovantes, retenção (arquivo 30 dias após a decisão, registro sem prazo, RN91), anonimização na exclusão (RN104), visibilidade entre usuários (RN102, RN107), "o app não processa pagamentos", idade mínima de 18 anos (D11), direitos do titular e o contato (D3). O agente entrega um esqueleto com esses tópicos (feito na L1: `docs/legal/`, com o formato no `README.md` de lá). **Textos completos escritos pelo agente em 08/12/2026**, com as escolhas do responsável (`docs/legal/README.md`, "Decisões dos textos"); **Revisados pelo responsável em 08/12/2026.** A data de vigência entra na L2 pelo critério do `docs/legal/README.md`, "Vigência".
- [x] Conferir os termos de retenção e de uso de dados da Claude API e registrar o que valem na política (`stacks.md`, 13.3). Conferido pelo agente em 08/12/2026: sem treino e apagados em até 30 dias (`docs/legal/README.md`).
- [x] Conferir os termos do Cloudflare Pages para uso comercial (`stacks.md`, 14). Conferido pelo agente em 08/12/2026: o contrato do plano grátis não restringe uso comercial.
- [x] **A** Textos definitivos no app como arquivos (`telas.md`, 5.6, e `docs/legal/README.md`, D14) e `termsPlaceholderBody` fora do ARB e do `copy.md`. A versão continua `1.0` (D15): sem migração. Um teste confere que as cópias do app e da página são iguais à de `docs/legal/` e que a versão escrita nelas é a de `current_terms_versions()`. **Feito na L2 (08/12/2026):** leitor próprio em `app/lib/features/auth/domain/legal_markdown.dart`, cópias por `scripts/sync-legal.sh` e o teste em `app/test/legal_documents_test.dart`.
- [x] **R** Passar o DNS de `voleiin.com.br` para a Cloudflare (D13), com o agente conferindo os registros antes e depois (`setup.md`, 10.2). Depois, ligar `voleiin.com.br` ao projeto do Cloudflare Pages (D9) e o Email Routing de `contato@voleiin.com.br` (D3). **Em 09/12/2026:** DNS na Cloudflare, com o DNSSEC, o domínio raiz no Pages, com as páginas no ar, e o `contato@` encaminhado ao Gmail do responsável, com o teste de outro endereço (`setup.md`, 10.2).
- [x] **A** Páginas em `web/`: termos, política e **como excluir a conta** (a Play exige um endereço web para isso, além do fluxo no app): os passos do RF13, os bloqueios da RN103, o que é anonimizado e o que fica (RN104) e o contato para quem não consegue entrar. O `_redirects` continua servindo `/g/` e `/j/` no `convite.voleiin.com.br`. **Feito na L2:** `web/termos.html`, `web/privacidade.html` (com `web/legal.js`) e `web/excluir-conta.html`, o rodapé em todas e o estilo comum em `web/style.css` (WP06 a WP09). O domínio raiz entra com a D13 (`setup.md`, 10.2, passo 8). A página genérica de `/` serve de página inicial na verificação da marca do Google (seção 5.3).

### 5.2 Identidade visual

- [x] **A** Briefing do ícone em `docs/ui/referencias/lancamento/` (L1, 08/12/2026), com o logo (D16): ícone adaptativo (frente, fundo e monocromático para o Android 13+), símbolo da notificação (branco sobre transparente, só a silhueta), arte da loja para a fase da Play (ícone 512 × 512 e gráfico de destaque 1024 × 500) e as cores do `design-system.md`.
- [x] **R** Entregar o ícone e o logo (D2, D16). **Entregues em 08/12/2026 como vetores** (`icon.svg` e `logo.svg`) e validados pelo agente; os PNGs saem deles na L2 (`identidade-visual.md`, "Entregue").
- [x] **A** Logo no topo do login, do cadastro e das páginas de `web/`, no lugar do texto `VoleiIn` (`design-system.md`, 7.17). **Feito em 08/12/2026:** no login, a versão em azul sobre o amarelo (opção A do responsável); nas páginas, o original. O cadastro não tem o espaço do logo no PNG e ficou sem (`design-system.md`, 7.17).
- [x] **A** Ícone no app (`mipmap-*`, adaptativo), ícone da notificação no push do FCM (`default_notification_icon` no manifesto) e no `flutter_local_notifications`, e a cor da notificação. **Feito na L2:** PNGs gerados dos vetores por `scripts/brand-assets.mjs`, o `flutter_launcher_icons` com a margem de 10% e o `ic_notification` com a cor `#FFE14F` no manifesto e no `flutter_local_notifications`.
- [x] **A** Tela de abertura nativa com a cor de fundo do tema escuro (o app só tem o modo escuro, ADR 0013), sem o branco padrão entre o toque e a primeira tela. **Feito na L2:** `values-v31/styles.xml`, com o ícone sobre `#192853`.

### 5.3 Build de release e assinatura

- [x] **R** Gerar a chave de release (`keytool -genkey`), guardar o arquivo e as senhas fora do repositório e num gerenciador de senhas, e gravar os quatro *secrets* do GitHub (`setup.md`, 5.3). **É a mesma chave que a Play vai usar** (seção 5.4): perdê-la obriga os testadores a desinstalar o app para receber a versão da loja. **Feito em 08/12/2026:** os quatro *secrets* gravados e o `key.properties` desta máquina conferidos pelo agente, sem ver as senhas; impressões digitais no `release.md`, seção 3.
- [x] **A** `signingConfigs.release` no `build.gradle.kts`, lendo um `key.properties` fora do Git (e as variáveis de ambiente no CI). Build de release sem a chave falha em vez de cair na de debug. **Feito na L2**, com o build de release conferido pelo `apksigner` (SHA-256 da chave de release).
- [x] **A** Versão `1.0.0+N` no `pubspec.yaml`, com a regra do `versionCode` no `release.md` (sobe a cada build distribuído, nunca se repete). **Feito na L2:** `1.0.0+1`.
- [x] **A** Workflow `release.yml` (D6): disparo manual, `env/prod.json` dos *secrets*, APK e AAB assinados como artefatos (o APK vai para o Firebase, o AAB fica para a Play). O artefato é o app, sem dado pessoal. **Feito na L2.** Pede os *secrets* `PROD_SUPABASE_PUBLISHABLE_KEY` e `GOOGLE_WEB_CLIENT_ID` (`setup.md`, 5.3), gravados pelo responsável.
- [x] **A** Conferir o manifesto final (`bundletool dump manifest` ou `aapt dump`): só as permissões que o app usa (internet, notificações e o que os plugins de câmera e arquivos pedem). Permissão sensível, como alarme exato ou tela cheia, exige declaração na Play: tirar se não for usada. **Feito na L2** (`aapt2 dump badging` do build de release): internet, estado da rede, notificações, vibração, *wake lock* e o recebimento do FCM, além de `USE_BIOMETRIC` e `USE_FINGERPRINT`, que vêm do `androidx.biometric` do login com Google (Credential Manager). Nenhuma exige declaração na Play.
- [x] **A** Rodar o build de release com R8 no emulador e passar pelos fluxos de login com Google, push e envio de comprovante, que são os que mais quebram com código removido. Regras de `proguard` só se algo quebrar, com o motivo no comentário. **Na L2:** o build de release com R8 abriu no emulador da API 36 até o login, sem erro no logcat; os fluxos de login com Google, push e comprovante ficam para o build da produção no celular do responsável, antes da L4. **Em 09/12/2026**, com o APK do `release.yml` no celular do responsável (API 37): login com Google, o token de push registrado e o push de `game_updated` recebido (pelo `update_game` do admin, com a sessão simulada no SQL, como no M11), e o comprovante lido pela Claude API, Em análise porque o nome do recebedor de teste ("Thiago C") não confere com o nome do Pix. Antes, o build pediu três correções: o AGP 9.1.1 (PR #70), a conferência dos *secrets* vazios no workflow (PR #71) e o tipo do comprovante pelos primeiros bytes, porque a galeria devolveu um JPEG com o nome `.png` (PR #73). Nenhuma regra de `proguard` foi preciso.
- [x] **R** Criar no Google Cloud o cliente Android com o SHA-1 da chave de release (`setup.md`, 6.2). Sem ele, o login com Google falha no app distribuído. **Criado pelo responsável em 08/12/2026.** O login com Google no build assinado com a chave de release é conferido no celular, com o build da produção, antes da L4.
- [ ] **A** `assetlinks.json` com o SHA-256 da chave de release e o da chave de debug da outra máquina (`setup.md`, 10.1). A da chave de release entrou em 08/12/2026; falta a da outra máquina. Conferir com `pm get-app-links br.com.voleiin` no app instalado pelo Firebase.
- [x] **R** Tela de consentimento OAuth do Google em **produção** (publicada), não em "Teste": em teste, só os usuários de teste entram com Google. **Publicada pelo responsável em 08/12/2026**, só com o nome, o e-mail de suporte e o contato. Sem logo e sem os links, para não depender da verificação da marca agora; com ela, o Google não mostra o nome e o logo do VoleiIn no login. A verificação (o domínio no Search Console, os links de `voleiin.com.br` e o logo, uns 2 a 3 dias úteis) fica para depois da troca do DNS.

### 5.4 Distribuição

**Agora, pelo Firebase (D1):**

- [x] **R** Conta gratuita de **distribuição limitada** no Android Developer Console, com o pacote `br.com.voleiin` e a chave de release registrados, e os aparelhos dos testadores, como o Console pedir (até 20). **Feito em 09/12/2026:** conta, pacote e o celular do responsável. Cada aparelho novo entra por um aperto de mão: o testador abre o link ou o QR code do Console no celular, autoriza e manda o código ao responsável, que o registra no Console. A página do Google, em inglês, fala em até 50 aparelhos; o plano mantém o teto de 20 até o Console confirmar. A instalação pelo `adb` não exige o registro.
- [x] **R** Ativar o App Distribution no projeto Firebase `voleiin` e criar o grupo de testadores (e-mails da conta Google de cada um). **Feito em 09/12/2026:** grupo `testers`, só com o responsável por enquanto; a turma entra na L5.
- [x] **A** Passo a passo de distribuição no `release.md` (L1, 08/12/2026): build pelo `release.yml`, envio do APK ao Firebase (pelo console ou pela CLI do Firebase), notas da versão e o aviso no grupo do WhatsApp (D8).
- [x] **A** Página de convite (`web/`) na fase do Firebase: o botão da Play leva a uma página que não existe. Trocar, até a Play, por uma frase de que o app está em teste e de que o convite de testador vem pelo responsável (`webInviteTesting`, `copy.md`, 12.5; `telas.md`, 11.6). Volta ao botão da Play na seção 5.4, "Depois". **Feito na L2**, com o logo e o rodapé.

**Depois da banca, pela Play:**

- [ ] **R** Conta de desenvolvedor pessoal no Gmail de sempre (taxa única de US$ 25, verificação de identidade e de aparelho). Criar o app `br.com.voleiin`: gratuito, sem anúncios, categoria Esportes.
- [ ] **R** Assinatura do app pela Google Play com a **chave que já existe** (opção de enviar a própria chave), para que os testadores do Firebase recebam a versão da loja por cima, sem desinstalar.
- [ ] **A** `docs/play-store.md` com os textos em pt-BR (nome, descrição curta até 80 caracteres, completa até 4.000, notas da versão) e o rascunho do formulário de **segurança de dados**:

  | Tipo de dado | Coletado | Obrigatório | Finalidade |
  |--------------|----------|-------------|------------|
  | Nome, e-mail, ID do usuário | Sim | Sim | Funcionalidade, conta |
  | Telefone | Sim | Não | Funcionalidade (RF10) |
  | Outras informações financeiras (chave Pix, valores) | Sim | Não para a chave, sim para os valores | Funcionalidade |
  | Fotos (perfil, grupo, comprovante em imagem) | Sim | Não | Funcionalidade |
  | Arquivos e documentos (comprovante em PDF) | Sim | Não | Funcionalidade |
  | IDs do dispositivo (token do FCM) | Sim | Não | Funcionalidade (push) |
  | Registros de falha e diagnóstico (Crashlytics, D5) | Sim | Sim | Análise |

  Criptografia em trânsito: sim. Exclusão: no app e em `voleiin.com.br/excluir-conta`, com a observação de que o histórico fica anonimizado (RN104). A Claude API, o FCM e o Resend atuam como prestadores de serviço: conferir no texto de ajuda da Play se isso dispensa a marcação de "compartilhado".
- [ ] **A** Capturas da loja (no mínimo 2, recomendado 4 a 8), tiradas no emulador com o seed: Jogos, detalhe com a lista, Rateio, Enviar comprovante e Cobranças.
- [ ] **R** Classificação de conteúdo (questionário IARC), público-alvo 18+ (D11), declarações de anúncios e de recursos financeiros (o app não processa pagamento nem empresta dinheiro), URL da política e de exclusão de conta (D9).
- [ ] **A** **Acesso ao app para a revisão da Google:** a conta de demonstração da seção 6 (e-mail e senha), com as instruções em inglês no campo "Acesso ao app".
- [ ] **R** Teste fechado da Play: 14 dias seguidos com pelo menos 12 testadores inscritos pela Play (regra vigente na última consulta; conferir no Console). Os testadores do Firebase se inscrevem pelo link da Play e recebem a versão da loja por cima.
- [ ] **A** Página de convite de volta ao botão da Play.

### 5.5 Produção (Supabase e serviços)

- [x] **A** Limpeza dos dados de teste (D4), com o dump antes (`setup.md`, 9.2): `public`, `auth`, arquivos dos buckets `avatars` e `receipts`, `device_tokens` e o `scheduled_notifications_log`. O schema, o Vault, os segredos e as tarefas do `pg_cron` ficam. Procedimento e conferência registrados no `setup.md`, seção 9 (contagens zeradas e as tarefas ativas). **Feita em 09/12/2026** (`setup.md`, 9.18), com o dump antes; o `storage rm -r` apagou também os buckets, recriados pela migração.
- [x] **A** Conferência final: lista de migrações igual à do repositório, versões das 4 Edge Functions iguais às do `main`, as tarefas do `pg_cron` (`auto_complete_due_games`, a limpeza do Storage, os lembretes e as cobranças) ativas, `project_url` e `internal_function_key` no Vault, advisors de segurança e de desempenho sem nada novo. **Feita em 09/12/2026** (`setup.md`, 9.18): tudo igual ao `main`. Os advisors foram refeitos por consulta, porque o MCP do Supabase não carregou; o de desempenho fica para a próxima sessão com o MCP.
- [x] **A** Revisar a lista do WARN `authenticated_security_definer_function_executable`: cada função ali tem o motivo "por desenho" num documento; o que não tiver, perde o `execute`. **Feito em 09/12/2026:** as 34 funções têm contrato no `contratos-api.md`, nenhuma é executável por `anon`; nenhuma perdeu o `execute` (`setup.md`, 9.18).
- [x] **R** Auth: limite de e-mails por hora, *rate limits* de login e cadastro, modelos de e-mail e o Google conferidos no painel. Proteção contra senha vazada: conferir se o plano grátis oferece; se não, registrar como risco aceito. **Conferido em 09/12/2026** (`setup.md`, 9.18): tudo como o esperado; a senha vazada é só do plano Pro e fica como risco aceito.
- [x] **R** Resend: domínio `mail.voleiin.com.br` com SPF, DKIM e DMARC válidos; teste de entrega em Gmail, Outlook e Hotmail (o código não pode cair no spam). **09/12/2026:** DNS conferido pelo agente e o Gmail recebeu o código; Outlook e Hotmail não foram testados, por decisão do responsável (`setup.md`, 9.18).
- [x] **R** Claude API: saldo e alerta de US$ 4 ativos. **Conferido em 09/12/2026:** US$ 4,96. Com o Haiku a US$ 0,0006 por leitura, os US$ 5 de crédito duram muito, mas crédito zerado manda todo comprovante para Em análise, o contrário da RNF10, seção 9: conferir o saldo na rotina mensal (seção 10).
- [x] **R** Domínio `voleiin.com.br` com renovação automática no Registro.br. **Ligada em 09/12/2026.**
- [x] **A** Workflow agendado contra a pausa (D7), com uma consulta leve pela API pública, sem dado pessoal na saída. **Feito na L2:** `.github/workflows/keepalive.yml`, toda segunda; a consulta respondeu 401 na produção em 08/12/2026, como esperado para o `anon`.
- [x] **A** Crashlytics no app (D5), com um teste de falha forçada no build de release e o ADR que substitui o 0009. **Feito na L2:** só o build de release envia (`kReleaseMode`), e o build com `--dart-define=CRASHLYTICS_TEST=true` lança uma falha 5 s depois de abrir; no emulador, o relatório foi enviado em 08/12/2026. O ADR 0021 já existia (L1). O responsável confirmou o evento no console do Firebase no mesmo dia.

### 5.6 Segurança

- [x] **A** Varredura do histórico do Git por segredos (`gitleaks` ou equivalente): o repositório é público. Se aparecer algo, o **R** troca a chave antes do teste fechado. **Feita em 09/12/2026** com o `gitleaks`: 6 achados, nenhum segredo (`setup.md`, 9.18).
- [x] **A** Conferir o `.gitignore` (`env/*.json` de produção, `supabase/.env`, `supabase/functions/.env`, `key.properties`, `*.jks`).
- [x] **A** Revisão de segurança (`/security-review` ou equivalente) sobre as políticas de RLS, do Storage e as Edge Functions (verificação do JWT e da `INTERNAL_FUNCTION_KEY`). **Feita em 09/12/2026**, sem achados (`setup.md`, 9.18).
- [x] **R** Trocar a `INTERNAL_FUNCTION_KEY` da produção se ela tiver passado por algum lugar além do Vault e dos segredos. **10/12/2026:** não precisa; o responsável confirmou que ela só passou pelo Vault e pelos segredos.

### 5.7 Qualidade

- [ ] **A** Regressão completa no `main` final: `dart analyze`, `flutter test`, `supabase test db`, `deno test` e os fluxos L01 a L32 nas APIs 29 e 36, um comando pesado por vez (`CLAUDE.md`, "Memória").
- [ ] **A** e **R** **Ensaio geral (M14)**, com o build instalado pelo Firebase em dois celulares e a produção limpa (seção 7.2).
- [ ] **R** **RNF04** com o build de release, no 4G, em 10 medições: abrir o app (até 3 s), carregar a lista (até 2 s) e ler o comprovante (até 30 s). Registrar no `setup.md`; os números também entram na documentação técnica da banca.
- [ ] **R** **RNF05** no celular: fonte do sistema em 150% nas telas principais e uma passada básica com o TalkBack nos botões de ação.
- [ ] **R** **RNF07**: modo avião em Jogos, detalhe, Rateio e Enviar comprovante. A tela de sem conexão aparece, e "Tentar de novo" volta sem perder a sessão.
- [ ] **R** Atualização por cima: instalar o build `N`, entrar, instalar o `N+1` pelo Firebase e conferir que a sessão e o token de push continuam.

### 5.8 Operação e documentos

- [x] **A** `docs/release.md` (`plan-docs.md`, 6.3), na L1, em 08/12/2026: distribuição pelo Firebase e depois pela Play; ordem migração → functions → app; versionamento e chave de release; **plano de volta** (não se volta versão: corrige-se com um `versionCode` maior; migração com erro se corrige com outra migração, porque não há backup, D12; função com erro volta pelo deploy da versão anterior; tarefa do `pg_cron` com erro se desliga com `cron.alter_job(..., active := false)`); a regra da D8; canal de incidentes (o grupo do WhatsApp dos testadores e o `contato@`).
- [x] **A** Modelo de *issue* no GitHub para bug do teste fechado (`.github/ISSUE_TEMPLATE/bug.yml`, L1) (aparelho, versão do app, passo a passo, captura, sem dado pessoal: o repositório é público) e a tabela de gravidade da seção 8.
- [x] **A** Atualizar os documentos (L1, 08/12/2026; o que depende do código fica para a sessão que o entrega): `stacks.md` (seções 10.2 e 14, com os riscos aceitos da D10 e da D12), ADR da D5, `setup.md` (seção 9, lançamento, e a seção do Firebase App Distribution), `telas.md` e `copy.md` (termos e página de convite), `plano-implementacao.md` (fase de lançamento), `plan-docs.md` (itens 16 a 18 feitos), `CLAUDE.md` ("Estado atual" e a pendência do ícone).

## 6. Banca do TCC

Começo de janeiro de 2027. A banca vê a demonstração, a documentação técnica e o registro do software.

- [ ] **A** **Conta e dados de demonstração na produção**, na sessão da banca, perto da apresentação (decisão de 09/12/2026: criados antes, o jogo aberto teria de ficar marcado para janeiro, e os lembretes e as cobranças rodariam sobre essas contas por semanas): duas contas de demonstração, um grupo, um jogo aberto com lista e espera, um concluído com valores Pendente, Pago e Em análise e um comprovante lido. Criados pelas funções do servidor, pela sessão simulada no SQL, como nos M11 a M13 (nada inserido direto nas tabelas de regra). A mesma conta serve depois à revisão da Play (seção 5.4).
- [ ] **A** **Roteiro da demonstração** (`docs/tcc/demonstracao.md`), dentro dos até 30 minutos da defesa (PPC, seção 2.13): criar o jogo, entrar pelo link, concluir com uma falta, o rateio, o envio de um comprovante com a leitura pela IA, o push e o sino.
- [ ] **R** **Vídeo de reserva** da demonstração inteira, gravado no celular. O app não funciona sem internet (RNF07): se a rede da sala falhar, o vídeo substitui a demonstração ao vivo.
- [ ] **A** **Documentação técnica** (`docs/tcc/`), montada a partir dos documentos que já existem, sem copiá-los: visão geral, arquitetura (app, Supabase, Edge Functions, FCM, Claude API, Cloudflare), modelo de dados, regras de maior risco (rateio, multas, concorrência, comprovantes), segurança (RLS e LGPD), estratégia de testes com os números (quantidade de testes por nível, cenários de referência), o processo com o agente e o Spec Kit, e os resultados medidos (RNF04, custo da Claude API, M09). O PPC do curso (2024) aceita monografia, artigo ou **Relatório Técnico de Software (RTS)**, com um roteiro fixo de seções; o modelo `docs/tcc/RTS_VoleiIn.docx` segue o RTS, com os rascunhos das seções em `docs/tcc/rts/`. O formato final (o manual de trabalhos acadêmicos do IFPI) fica com o **R**. A versão final vai ao orientador e à banca **até 15 dias antes da defesa**, que tem até 30 minutos e mais 30 de arguição.
- [ ] **R** **Registro do software.** O RTS do PPC pede, nos anexos, a **declaração de entrega do código-fonte à coordenação do curso** e a **declaração de submissão do software ao Núcleo de Inovação Tecnológica (NIT) da Reitoria**. O pedido no INPI, se houver, sai pelo NIT, que diz em nome de quem (o PPC não trata da titularidade). O agente gera o *hash* de um *commit* marcado (`git tag v1.0.0`) e a lista de arquivos; o **R** faz as entregas à coordenação e ao NIT.
- [ ] **R** **Comitê de Ética em Pesquisa (CEP/IFPI).** O PPC exige a aprovação do CEP, pela Plataforma Brasil, para pesquisa com seres humanos. A documentação técnica usa só medições do próprio responsável e métricas do sistema (RNF04, Crashlytics, custo), sem questionário, entrevista ou dado dos testadores, para não depender do CEP antes da banca (decisão do responsável, 08/12/2026).
- [ ] **R** Ensaio da apresentação no celular, com a produção e o roteiro, uns dias antes.

## 7. Ordem e sessões

```mermaid
flowchart LR
  S1["L1 Documentação<br/>decisões, release.md, briefing do ícone, esqueleto dos termos"]
  S2["L2 App e páginas<br/>ícone, termos, assinatura, versão, Crashlytics, web/"]
  S3["L3 Produção<br/>limpeza, conferência, segurança, dados de demonstração"]
  S4["L4 Distribuição<br/>Firebase, M14, RNF04/05/07"]
  S5["L5 Teste fechado<br/>até 20 aparelhos"]
  B["Banca<br/>demonstração, documentação, registro"]
  S6["L6 Google Play<br/>teste fechado da Play e produção"]
  S1 --> S2 --> S3 --> S4 --> S5
  S4 --> B
  B --> S6
  S5 --> S6
  T["Termos (R com o Claude)<br/>e PNGs do ícone (R)"] -.-> S2
  K["Chave de release e<br/>Android Developer Console (R)"] -.-> S4
```

### 7.1 Sessões

| Sessão | *Branch* | Entrega | Depende de | Meta |
|--------|----------|---------|------------|------|
| **L1. Documentação** | `lancamento/docs` | Decisões nos documentos (seção 5.8), `release.md`, briefing do ícone, esqueleto dos termos, estrutura de `docs/tcc/` | — | 05/12/2026. **Feita em 08/12/2026**, com as D13 a D16 |
| **L2. App e páginas** | `lancamento/app` | 5.2 (com os PNGs), 5.3, termos no app e em `web/`, Crashlytics, workflows `release.yml` e contra a pausa | L1; PNGs do ícone; textos dos termos | 12/12/2026. **Feita em 08/12/2026**, com o logo do login no mesmo dia |
| **L3. Produção** | `lancamento/producao` | 5.5 e 5.6: limpeza com ensaio, conferência, migração da versão dos termos, `assetlinks.json`, dados de demonstração | L2; chave de release | 15/12/2026. **Feita em 09/12/2026**, menos os dados de demonstração, que passam para a sessão da banca (decisão de 09/12/2026, seção 6) |
| **L4. Distribuição** | `lancamento/m14` | Build no Firebase, M14, RNF04, RNF05 e RNF07 registrados no `setup.md` | L3; conta de distribuição limitada | 17/12/2026 |
| **Banca** | `tcc/banca` | Seção 6 | L4 | Até o fim de dezembro |
| **L5. Teste fechado** | um *branch* por correção | Correções com teste; nova versão no Firebase a cada lote | L4 sem bug bloqueante | A partir de 18/12/2026 |
| **L6. Google Play** | `lancamento/play` | Seção 5.4, "Depois", e o Go/No-Go | Banca; L5 | Depois da banca |

O Natal e o Ano-Novo podem esvaziar os jogos de dezembro: o teste fechado continua em janeiro, e a banca não depende dele.

### 7.2 Ensaio geral (M14)

Dois celulares reais com o app do Firebase, a produção limpa e duas contas novas (o R e uma segunda pessoa). Passa por todos os fluxos de "Pronto quando" das fatias, nesta ordem:

1. Cadastro por e-mail com o código do Resend na conta A; login com Google na conta B; aceite dos termos definitivos nas duas.
2. Perfil com foto, telefone visível e chave Pix na A.
3. A cria o grupo; B entra pelo **link** do WhatsApp; A aprova.
4. A cria um jogo de 15 min de duração, R$ 2,00 e 2 vagas; B entra pelo link do jogo; a lista é compartilhada no WhatsApp.
5. Os lembretes de início e de fim chegam por push; o jogo é concluído (à mão ou pelo `pg_cron`); B recebe o valor de R$ 1,00.
6. B paga R$ 1,00 de verdade pelo Pix e envia o comprovante: aprovado automaticamente ou, se ficar Em análise, A confere e aprova.
7. A cobrança das 9h ou das 20h chega a quem tem valor Pendente (num segundo jogo deixado sem pagar).
8. Tocar em cada push abre a tela certa; o sino mostra o histórico; uma categoria desligada não manda push.
9. B tenta excluir a conta com valor Pendente (recusado), paga, exclui (aceito) e aparece como "Usuário removido" no histórico da A.
10. Sair e entrar de novo nas duas contas; o push para de chegar no aparelho que saiu.

O M14 passa quando todos os passos dão o resultado das regras, sem falha registrada no Crashlytics.

## 8. Teste fechado (Firebase)

- **Testadores:** a turma dos grupos de Parnaíba, todos com 18 anos ou mais (D11). **No máximo 20 aparelhos** na conta de distribuição limitada, contando o do responsável: convidar uns 15, com folga para troca de celular.
- **Entrada:** mensagem pronta no WhatsApp com o convite do Firebase, como instalar (o app Firebase App Tester e a permissão de instalar), o que testar e onde avisar problema.
- **Atualizações:** cada versão nova sai com um aviso no grupo para instalar (D8).
- **Fim do teste:** quando o teste fechado do Firebase acabar (a turma passa à Play), apagar os testadores no App Distribution, como a Política de Privacidade promete (seção 6 dela).
- **Uso:** os jogos reais da semana passam pelo app (lista, conclusão, valores e comprovantes).
- **Acompanhamento semanal (A e R):** Crashlytics, logs das Edge Functions (`process-receipt`, `send-push`), advisors, uso do plano grátis e gasto da Claude API.

**Gravidade dos bugs:**

| Gravidade | Exemplo | O que acontece |
|-----------|---------|----------------|
| **Bloqueante** | Valor errado em um centavo, dado visível a quem não devia, falha ao abrir, comprovante aprovado indevidamente | Correção imediata, nova versão no Firebase, e o período só fecha depois de uma semana sem outro bloqueante |
| **Alta** | Push que não chega, tela que não atualiza, texto cortado | Corrigido antes da Play |
| **Baixa** | Ajuste visual, texto | Lista de depois do lançamento, se não houver tempo |

## 9. Go/No-Go da Google Play

- [ ] Todos os itens da seção 5 marcados.
- [ ] M14 aprovado e registrado.
- [ ] Teste fechado do Firebase com duas semanas de uso, sem bloqueante ou alta aberta, e o teste fechado da Play cumprido.
- [ ] Nenhum valor errado e nenhum vazamento de dado durante os testes.
- [ ] RNF04 dentro das metas em 9 de cada 10 medições.
- [ ] Termos e política publicados em `voleiin.com.br`, com a versão igual à do app.
- [ ] Formulários da Play aprovados (segurança de dados, classificação, acesso ao app).
- [ ] Login com Google, App Links e push funcionando no app instalado pela loja, por cima do app do Firebase.
- [ ] `release.md` com o plano de volta revisado pelo R.
- [ ] Documentos atualizados (seção 5.8) e `rastreabilidade.md` com a linha do lançamento.

**Lançamento:** distribuição gradual na produção da Play (por exemplo, 20% e depois 100% em alguns dias), sem mudança de servidor na mesma semana.

## 10. Depois do lançamento

- Toda migração passa pelo ensaio com a cópia da produção, agora obrigatório (`setup.md`, 9.2; ADR 0011). Sem backup (D12), a cópia do ensaio é a única foto do banco.
- Rotina mensal: uso do plano grátis (banco, Storage, Edge Functions), gasto e saldo da Claude API, entrega dos e-mails, falhas no Crashlytics.
- Revisar a `requisitos-nao-funcionais.md` nos gatilhos da seção 11 dela (mais de 100 pessoas ou 5 grupos, 80% de algum limite, gasto acima de US$ 5 por dois meses, perda de dados ou pausa).
- A `targetSdk` acompanha a exigência anual da Play (RNF02).
