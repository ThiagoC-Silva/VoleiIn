# Estrutura do RTS, seção por seção

Sumário: [Pré-textuais](#pré-textuais) · [1 Introdução](#1-introdução) · [1.1 Objetivos](#11-objetivos) · [1.2 Metodologia](#12-metodologia-de-desenvolvimento) · [1.3 Organização](#13-organização-do-trabalho) · [2 Tecnologias](#2-tecnologias-envolvidas) · [3 Modelagem](#3-modelagem-do-projeto) · [3.1 Requisitos](#31-levantamento-de-requisitos) · [3.2 Casos de uso](#32-diagramas-de-casos-de-uso) · [3.3 Classes](#33-diagramas-de-classe) · [3.4 Arquitetura](#34-arquitetura-do-sistema) · [3.5 DER](#35-diagrama-de-entidades-relacionamentos) · [3.6 Interface](#36-interface) · [4 Software](#4-software) · [4.1 Implantação](#41-implantação) · [4.2 Testes](#42-testes) · [5 Considerações finais](#5-considerações-finais) · [Referências](#referências) · [Apêndices e anexos](#apêndices-e-anexos)

Os tamanhos são faixas observadas nos RTS aprovados (corpo textual de 30 a 50 páginas). São orientação, não meta: densidade vale mais que volume.

A ordem de escrita recomendada não é a ordem do documento: **2 → 3 → 4 → 1.2 → 1 e 1.1 → 5 → resumo/abstract** por último. A introdução e o resumo dependem do que foi efetivamente construído e medido.

---

## Pré-textuais

Ordem (NBR 14724 + modelo): capa → folha de rosto → folha de aprovação → resumo → abstract → lista de ilustrações → lista de quadros → lista de abreviaturas e siglas → sumário. Dedicatória, agradecimentos e epígrafe são opcionais (vários exemplos usam; o modelo do VoleiIn não os inclui — só acrescente se o autor pedir, entre a folha de aprovação e o resumo).

**Título.** Fórmula do professor: *nome do software + o quê + plataforma + para quem*. Ex. do professor: "NotaFácil: Aplicação Web para Lançamento de Notas e Consulta de Boletim no Ensino Técnico do IFPI". Evitar genéricos ("Sistema de Vôlei"). O mesmo título na capa, na folha de rosto e na folha de aprovação. Proponha 2 ou 3 opções e deixe o autor escolher.

**Folha de aprovação.** Não é assinada pela banca (Manual IFPI, Nota 04); só a data de aprovação. Banca: orientador (e/ou coorientador) + dois professores.

**Resumo** (NBR 6028; Manual IFPI, seção 4):
- parágrafo único, sem recuo, 150 a 500 palavras (alvo: 200 a 300), voz ativa, terceira pessoa;
- a primeira frase apresenta o tema e o tipo do trabalho ("Este relatório técnico de software apresenta o desenvolvimento do VoleiIn, …");
- sequência do modelo VoleiIn: problema dos grupos de vôlei → o VoleiIn → tecnologias e arquitetura (regras no servidor) → leitura de comprovantes por IA com conferência exata → metodologia de desenvolvimento → implantação → números dos testes (seção 4.2.3) → conclusão;
- sem citações, sem siglas não explicadas, sem fórmulas;
- "Palavras-chave:" em negrito, 3 a 5 termos, separados por ponto e vírgula, terminados por ponto, inicial minúscula exceto nomes próprios. Ex.: "Palavras-chave: aplicativo móvel; Flutter; Supabase; rateio de despesas; leitura de comprovantes."

O resumo tem números concretos — é o que os bons exemplos fazem ("31 participantes … SUS … 88,31 pontos"). Sem número, o resumo vira propaganda.

**Abstract.** Tradução fiel do resumo, com "Keywords:" correspondentes. Não traduza nomes de funcionalidades que aparecem em português na interface sem explicar.

**Listas.** Ilustrações (figuras), quadros e tabelas separadas quando houver mais de 5 itens de um tipo. Siglas em ordem alfabética, só as que aparecem no texto.

---

## 1 INTRODUÇÃO

**Contém.** Técnica do funil em 3 a 6 parágrafos (o Manual IFPI, 5.2.2.1, exige problema, objetivos e justificativa):
1. **Contexto amplo** — o vôlei recreativo, a organização dos grupos por WhatsApp, quem aluga a quadra paga e depois cobra os demais, o Pix como meio de pagamento (estatística do Banco Central, com citação).
2. **Problema real, com dados** — lista de presença manual, desistências de última hora, rateio e multas calculados à mão, comprovantes conferidos um a um, cobrança constrangedora.
3. **Justificativa e solução** — por que um software resolve e o que o VoleiIn faz; dizer também o que ele **não** faz (não processa pagamentos).

**Tamanho.** 1,5 a 3 páginas.

**Fontes.** `CLAUDE.md` (primeiro parágrafo), glossário de `docs/regras-negocio.md`, `docs/requisitos.md` (visão dos módulos), estatísticas oficiais (Banco Central) e literatura de engenharia de software do PPC.

**Modelo de abertura do parágrafo 3** (adaptar):
> Nesse contexto, este relatório técnico apresenta o VoleiIn, aplicativo Android que organiza os jogos e a lista de presença de grupos de vôlei, calcula o rateio e as multas na conclusão de cada jogo e acompanha os pagamentos por Pix entre os participantes, com leitura automática dos comprovantes. O aplicativo não processa pagamentos: ele registra quem deve a quem e confere os comprovantes enviados.

**Erros comuns.** Contexto sem citação; problema descrito só com adjetivos ("muito difícil"); começar pela solução; contar a história do autor em primeira pessoa; citar funcionalidades em excesso (isso é a seção 3.1).

---

## 1.1 OBJETIVOS

### 1.1.1 Geral

Uma única frase, começando por verbo no infinitivo: **verbo + o quê + para quem + para quê**. Nunca "Este trabalho tem como objetivo…" (aparece em exemplos aprovados, mas o professor proíbe).

No VoleiIn deve dizer: tipo de aplicativo (Android), para quem (grupos de vôlei de Parnaíba) e para quê (organizar jogos, calcular rateio e multas, acompanhar pagamentos via Pix).

> Desenvolver um aplicativo Android para grupos de vôlei recreativo de Parnaíba (PI), com o propósito de organizar os jogos e a lista de presença, calcular o rateio e as multas de cada jogo e acompanhar os pagamentos por Pix entre os participantes.

### 1.1.2 Específicos

4 a 7 objetivos, em alíneas, na ordem das fases do projeto, cada um começando por verbo. **Objetivo é etapa, não funcionalidade** ("fazer a tela de login" é requisito). Verbos por fase (aula do professor): requisitos — levantar, identificar, elicitar; modelagem — modelar, projetar, estruturar; implementação — desenvolver, implementar; qualidade — testar, validar, avaliar, homologar.

Fases a cobrir no VoleiIn: requisitos e regras de negócio; modelagem do banco e das políticas de acesso (RLS); regras no servidor; aplicativo Flutter; leitura de comprovantes por IA com conferência determinística; implantação; testes (e usabilidade, se houver SUS).

Formato ABNT de alínea: letra minúscula + parêntese, texto em minúscula, ponto e vírgula, último com ponto final.

> a) levantar os requisitos funcionais, os requisitos não funcionais e as regras de negócio da organização de jogos e do rateio de despesas;
> b) modelar o banco de dados relacional e as políticas de acesso por linha (RLS) que restringem cada usuário aos seus grupos e jogos;
> …
> f) validar as regras de maior risco por meio de testes automatizados no banco, nas funções do servidor e no aplicativo.

---

## 1.2 METODOLOGIA DE DESENVOLVIMENTO

Opcional no PPC, recomendada no VoleiIn (aparece em vários RTS aprovados). Se o orientador preferir, o conteúdo migra para a 3.1.

**Contém.** O processo seguido e por quê: desenvolvimento incremental em fatias verticais, divididas em etapas e sessões (documentação → servidor → app → validação); especificação com o Spec Kit (ADR 0010); testes antes do código (TDD); branches, pull requests e CI no GitHub Actions; decisões registradas em ADRs; período do desenvolvimento (histórico do Git). Quadro "Fatias de desenvolvimento do VoleiIn" (fatia, escopo, data de conclusão).

**Uso de IA.** Descrever com transparência o papel do agente (Claude Code) e o papel do autor, conforme `docs/trabalho-com-agente.md`, seção 1: o autor decide regras e escopo, aprova documentos, revisa os PRs, confere os fluxos e faz os testes com contas reais; o agente escreve documentos quando pedido, especifica, escreve testes e código e não decide regra. A forma de apresentar é decisão a combinar com o orientador — registre como pendência se ainda não houver orientação.

**Fontes.** `docs/plano-implementacao.md`, `docs/trabalho-com-agente.md`, `docs/adr/0010-spec-kit.md`, `docs/plano-lancamento.md`, `git log`.

**Erros comuns.** Dizer "Scrum" sem sprints reais; esconder o uso de IA ou exagerá-lo; listar ferramentas (isso é a 2.4).

## 1.3 ORGANIZAÇÃO DO TRABALHO

Opcional. Um parágrafo dizendo o que cada seção apresenta, no presente: "A seção 2 apresenta as tecnologias…; a seção 3 descreve a modelagem…".

---

## 2 TECNOLOGIAS ENVOLVIDAS

**Contém.** Parágrafo de visão geral da pilha e, por camada, cada tecnologia com: o que é, versão, por que foi escolhida (justificativa arquitetural, citando o ADR e a documentação oficial, que entra nas referências) e como é usada no VoleiIn. Fechar com o quadro-resumo (camada, tecnologia, versão, finalidade/justificativa).

**Subseções do modelo VoleiIn:**
- 2.1 Aplicativo móvel — Flutter e Dart (ADR 0001); gerenciamento de estado (Riverpod); navegação (`go_router`); modelos imutáveis (`freezed`); formatação pt-BR e fuso (ADR 0007); bibliotecas de convite, compartilhamento, fotos e push.
- 2.2 Back-end e banco de dados — Supabase e a região (ADR 0002, ADR 0011); PostgreSQL, Auth, Storage, Realtime e Edge Functions; RLS e funções SQL (ADR 0004, ADR 0015); tarefas agendadas e push pelo banco (ADR 0020); dinheiro em centavos (ADR 0003).
- 2.3 Serviços externos — FCM; Claude API e a escolha do modelo (ADR 0005; `docs/comprovantes-ia.md`, seção 9); e-mails de autenticação (ADR 0017); login com Google; página de convite (ADR 0008).
- 2.4 Ferramentas de apoio — Git/GitHub e CI; Supabase CLI e Docker; emuladores Android; Spec Kit; Claude Code; ferramenta de desenho das telas.

**Tamanho.** 4 a 7 páginas. Um a três parágrafos por tecnologia principal; ferramentas de apoio podem ser alíneas curtas, mas com finalidade.

**Fontes.** `docs/stacks.md` (seções 2 a 10), `docs/adr/`, `app/pubspec.yaml` (versões), `docs/setup.md` (seção 3).

**Erros comuns.** Lista de compras ("Usamos React porque aprendemos na disciplina"); versão ausente ou inventada (confira no `pubspec.yaml`/`setup.md`); definição de manual copiada sem ligação com o projeto; nota de rodapé com URL no lugar de referência (os exemplos fazem isso; prefira citação autor-data + referência).

---

## 3 MODELAGEM DO PROJETO

**Abertura.** Um parágrafo introdutório: o que a seção apresenta e como a modelagem foi conduzida (documentos em `docs/` antes do código, especificação por fatia). Pode citar Sommerville ou Pressman sobre modelagem — uma citação basta.

**Regra de ouro.** Todo diagrama é anunciado antes e seguido de um parágrafo de análise. Legenda acima, fonte abaixo (tamanho 10), mesmo para produção própria. Diagramas grandes: visão resumida aqui e completa em apêndice.

**O que já existe e o que falta.** Já existe o DER em Mermaid (`docs/modelo-dados.md`, seção 2). A produzir: casos de uso, classes, arquitetura e implantação. Os PNGs de `docs/ui/referencias/` são referências de desenho; na 3.6 use capturas do app real. Quando o diagrama ainda não existir, escreva a análise com base nos documentos, deixe o marcador `[Inserir figura: …]` com a descrição do que o diagrama deve conter, e registre na lista de pendências.

---

## 3.1 LEVANTAMENTO DE REQUISITOS

**Contém.** Como os requisitos foram obtidos, com quem e quantas pessoas. Instrumentos (questionário, roteiro) vão em apêndice.

**No VoleiIn — honestidade.** Não houve questionário nem entrevista (decisão do autor, 18/12/2026). A origem real é a observação participante num grupo de vôlei de Parnaíba, do qual o autor é só jogador: conversas durante os jogos, o grupo do WhatsApp e a experiência dele. O tamanho do grupo e o período estão no Doc de apoio. A v0 não entra na 3.1. A técnica é aproximada da etnografia de Sommerville (2011). O exemplo aprovado LembreMédi (2026) faz exatamente isso: "Diferentemente de projetos tradicionais que iniciam com entrevistas…, neste trabalho os requisitos foram definidos com base em: necessidade prática identificada pelo autor; análise de aplicativos similares; restrições técnicas da plataforma."

### 3.1.1 Requisitos funcionais

Definição curta com citação (Sommerville) + como estão organizados. Use os IDs do repositório (RF01…). Em `docs/requisitos.md` os requisitos estão divididos em 8 módulos: no corpo, um quadro-resumo por módulo (módulo, faixa de IDs, principais funcionalidades) e um quadro com os principais requisitos (ID, descrição "O sistema deve…", prioridade); a lista completa vai no Apêndice A. Os documentos não definem prioridade: atribua uma com o autor (alta = será cobrado na defesa) ou retire a coluna.

### 3.1.2 Requisitos não funcionais

Descrevem como o sistema se comporta; sempre que possível, mensuráveis ("tempo de resposta ≤ 2 s"). Use a tabela-resumo da seção 1 de `docs/requisitos-nao-funcionais.md` e o detalhe das seções seguintes.

### 3.1.3 Regras de negócio

Subseção acrescentada no VoleiIn pelo volume de regras de `docs/regras-negocio.md`. Apresente as de maior risco, que são as mais testadas (`docs/stacks.md`, seção 11): relógio do servidor, rateio e arredondamento, isenção automática, conclusão automática, troca de recebedor e conferência do comprovante. Um parágrafo explica por que essas foram escolhidas; o quadro traz ID e regra.

**Erros comuns.** Requisito sem ID; requisito escrito como tela ("Tela de login"); RNF vago ("o sistema deve ser rápido"); copiar o `requisitos.md` inteiro no corpo.

---

## 3.2 DIAGRAMAS DE CASOS DE USO

**Contém.** Fronteira do sistema, atores (pessoas e sistemas externos), casos de uso com verbo no infinitivo, `<<include>>` (comportamento obrigatório) e `<<extend>>` (opcional ou exceção). Depois de cada figura, a análise: quem são os atores, quais os casos centrais, o que significam os include e extend.

**No VoleiIn.** Um diagrama por grupo de módulos. Atores possíveis: visitante, membro do grupo, admin do grupo, participante, admin do jogo e recebedor; sistemas externos e tempo: Google, Claude API, FCM e o agendador. Relações a explorar: envio de comprovante e leitura automática (include); conferência manual quando a leitura falha (extend); saída da lista e multa depois do prazo (extend). Descrever ao menos um caso de uso em quadro (sugerido: envio de comprovante, `docs/comprovantes-ia.md`, seção 1) com ator, pré-condição, fluxo principal, fluxo alternativo, pós-condição e requisitos relacionados.

**Modelo de análise** (padrão da aula):
> O diagrama apresenta três atores: participante, recebedor e Claude API. O caso de uso central, Enviar comprovante, iniciado pelo participante, mantém relação `<<include>>` com Ler comprovante automaticamente, indicando que todo envio passa pela leitura do serviço externo. O caso Conferir comprovante manualmente estende Ler comprovante automaticamente, pois só ocorre quando a leitura falha ou quando os dados extraídos não conferem com o valor a pagar (RN88).

**Fontes.** `docs/requisitos.md`, `docs/ui/telas.md`, `docs/comprovantes-ia.md`, `docs/regras-negocio.md` (papéis, seção 3).

---

## 3.3 DIAGRAMAS DE CLASSE

**Contém.** Atributos privados (−) e métodos públicos (+); na análise, os termos técnicos: herança, associação, agregação, composição, multiplicidade, encapsulamento, polimorfismo (o professor diz: "termos técnicos = pontos na avaliação").

**No VoleiIn — explique a escolha.** O app não tem regra de negócio nas classes: o servidor decide (`docs/arquitetura-app.md`, seção 1). O diagrama mais fiel é o do modelo de domínio (classes `freezed`, enums de status, associações e multiplicidades), que pode vir acompanhado das camadas de uma feature. Explique por que não há camada de casos de uso (`docs/arquitetura-app.md`, seção 2) — isso é uma decisão de projeto e deve ser defendida, não escondida. Como os modelos são imutáveis e sem métodos de regra, diga isso na análise em vez de inventar métodos para cumprir o formato.

**Fonte.** `app/lib/features/*/domain/`.

---

## 3.4 ARQUITETURA DO SISTEMA

**Contém.** Padrão ou estilo arquitetural, por que foi escolhido e o fluxo de dados de ponta a ponta, incluindo serviços externos. Quadro com as principais decisões (ADR, decisão, motivo).

**No VoleiIn.** O princípio "o app exibe, o servidor decide" (ADR 0004); as camadas do app; como o app lê (select limitado pelo RLS, Realtime) e como muda estado (funções SQL e Edge Functions); as tarefas agendadas (`pg_cron`); os serviços externos. Fluxo sugerido: o envio de comprovante, do app até a notificação do recebedor (`docs/comprovantes-ia.md`, seção 1).

**Modelo de fluxo** (estrutura da aula, adaptada — confira cada passo no repositório antes de afirmar):
> O participante seleciona a imagem do comprovante na tela Enviar comprovante; o aplicativo envia o arquivo ao Storage e chama a função de registro, que valida no servidor se o valor a pagar pertence ao usuário. Em seguida, a Edge Function de leitura solicita à Claude API a extração dos dados do Pix em JSON; a conferência com o valor esperado é feita por código determinístico, e não pelo modelo (ADR 0005). O resultado altera o estado do valor a pagar e gera a notificação ao recebedor, entregue pelo FCM e exibida em tempo real pelo Realtime.

**Fontes.** `docs/arquitetura-app.md`, `docs/stacks.md` (seção 4), `docs/comprovantes-ia.md` (seção 1), `docs/contratos-api.md`, `docs/adr/`.

**Erros comuns.** Desenhar MVC genérico que não corresponde ao código; não dizer onde fica a regra de negócio; omitir os serviços externos.

---

## 3.5 DIAGRAMA DE ENTIDADES-RELACIONAMENTOS

**Contém.** Chaves primárias e estrangeiras, cardinalidades (1:1, 1:N, N:M), tabelas associativas, normalização (até a 3FN), tipos de dados críticos. Deixar claro que o DER é diferente do diagrama de classes (entidades persistidas × objetos em memória).

**No VoleiIn.** Renderizar o Mermaid de `docs/modelo-dados.md`, seção 2 (Mermaid Live Editor ou mermaid-cli). Mostrar aqui por módulo e o completo no Apêndice B. Comentar: chaves `uuid`, tabelas associativas, dinheiro em centavos inteiros (ADR 0003 — o equivalente, no VoleiIn, ao "DECIMAL para valores monetários" da aula), datas em `timestamptz` UTC, RLS em todas as tabelas, anonimização (ADR 0006) e migrações versionadas.

**Modelo de análise:**
> A entidade `games` (PK `id`, do tipo `uuid`) relaciona-se com `profiles` em cardinalidade N:M por meio da entidade associativa […], que guarda a ordem de entrada na lista de presença. Os valores monetários são armazenados em centavos, como inteiros, o que elimina os erros de arredondamento de ponto flutuante no rateio (ADR 0003).

(Confira nomes de tabelas e colunas em `docs/modelo-dados.md` antes de usar.)

---

## 3.6 INTERFACE

**Contém.** Não é galeria de prints: cada tela tem justificativa de UI/UX — paleta (contraste, identidade), tipografia, arquitetura da informação e fluxo de navegação, responsividade, acessibilidade — e cita a ferramenta de prototipação e a fidelidade do protótipo. Telas principais aqui; as demais no Apêndice C.

**No VoleiIn.** O modo escuro herdado do v0 (ADR 0013); cores por significado e selos de status; acessibilidade (RNF05); navegação pela barra inferior; o processo de desenhar as telas antes da implementação. Capturas do app real (não os PNGs de referência).

**Padrão por tela:** anúncio → figura → análise que liga a tela aos requisitos que ela atende (RF) e às decisões de design.

**Fontes.** `docs/ui/design-system.md`, `docs/ui/telas.md`, `docs/requisitos-nao-funcionais.md` (seção 5).

---

## 4 SOFTWARE

Parágrafo introdutório curto: o que a seção apresenta (implantação e testes).

## 4.1 IMPLANTAÇÃO

**Contém.** Escrito como manual de DevOps, para outra pessoa reproduzir: pré-requisitos com versões exatas, infraestrutura, diagrama de implantação UML, comandos de build e execução, variáveis de ambiente (nomes, nunca valores), endereço de acesso e repositório.

**No VoleiIn.** Os dois ambientes (local e produção, ADR 0011); as migrações aplicadas com ensaio antes do `db push` (`docs/setup.md`, seção 9.2); o deploy das Edge Functions; onde ficam os segredos (Vault, secrets do GitHub — dizer o mecanismo, não o conteúdo); o domínio próprio e as páginas no Cloudflare Pages; o CI (`.github/workflows/ci.yml`) e o `release.yml`; como o app é gerado e distribuído. Dizer com clareza a situação na Google Play na data de corte (`docs/plano-lancamento.md`, `docs/release.md`).

Comandos em bloco de código (estilo `Codigo`), com comentário curto do que cada um faz. Os comandos de referência estão em `CLAUDE.md` (seção Comandos) e `docs/setup.md`.

**Nunca** coloque a referência do projeto Supabase, chaves, tokens, URLs com chave, impressões digitais de assinatura ou e-mails pessoais.

## 4.2 TESTES

O PPC exige que se defina o tipo de teste. Sempre: ferramenta + cenário crítico + resultado medido.

### 4.2.1 Tipo de teste e metodologia
Tipos a apresentar no VoleiIn: unitário e de widget (`flutter_test`); banco (pgTAP); concorrência e Edge Functions (Deno test); integração no emulador (APIs 29 e 36); leitura de comprovantes com a API real (conjunto fixo CF01–CF26); testes manuais em produção (M01…); e, se houver, usabilidade (SUS). Quadro "Estratégia de testes": tipo, foco, ferramenta, volume.

### 4.2.2 Casos de teste
Cada caso associado a um requisito ou regra (rastreabilidade com a 3.1). Priorizar os de maior risco: rateio e arredondamento, multas e isenções, disputa de vagas, RLS, conferência de comprovantes, além dos tempos do RNF04 e do custo do RNF10. Quadro: ID, requisito, cenário, resultado esperado, resultado obtido.

### 4.2.3 Resultados
Números e interpretação: quantidade de testes por nível na data de corte, cenários de referência aprovados, tempos medidos, custo por comprovante, acerto da leitura no conjunto fixo. Se houver SUS: explique o cálculo (0 a 100), número de respondentes, média, comparação com a referência de 68 pontos e a escala adjetiva de Bangor, Kortum e Miller (2009). Inclua os problemas encontrados e as soluções (ADRs, `docs/setup.md`, `research.md` de `specs/` — ex.: ADR 0014; `docs/setup.md`, seção 3.1).

**Fontes.** `docs/stacks.md` (seção 11), `docs/testes-referencia.md`, `docs/rastreabilidade.md`, `docs/comprovantes-ia.md` (seções 7 e 9), `docs/setup.md` (seção 9). Conte os testes no repositório na data de corte (ex.: contar arquivos e casos) em vez de estimar, e diga como contou.

**Erros comuns.** "Testamos o sistema e funcionou"; print do terminal sem interpretação; número sem data de corte; SUS sem número de participantes.

---

## 5 CONSIDERAÇÕES FINAIS

**Contém.** Três eixos (aula do professor), sem citações nem discussões novas (Manual IFPI, 5.2.2.3):
1. **Retomar os objetivos** — geral e específicos, dizendo quais foram alcançados totalmente ou em parte, com a evidência (seção onde está) e a justificativa das limitações.
2. **Desafios e superação** — o principal obstáculo técnico e como foi resolvido. No VoleiIn: concorrência por vagas, isenção automática, confiabilidade da IA (extração separada da decisão), segurança com RLS, desenvolvimento com agente.
3. **Trabalhos futuros** — o que fica para versões seguintes: pendências de `docs/stacks.md` (seção 14) e ADRs que deixam portas abertas (0001, 0009, 0013). Aqui o futuro verbal é aceitável ("pretende-se", "como trabalho futuro, propõe-se").

**Tamanho.** 1 a 2 páginas.

**Erros comuns.** Reflexão pessoal genérica ("o projeto contribuiu para meu amadurecimento profissional" — aparece em exemplos, mas não acrescenta nada à avaliação técnica); dados novos que não apareceram antes; repetir o resumo.

---

## REFERÊNCIAS

Obrigatórias sempre que houver citação (o PPC diz "opcional", mas a NBR 14724 e o Manual IFPI exigem). Só obras citadas no texto; toda citação com referência. Modelos em `references/abnt-ifpi.md`.

Referências prováveis do VoleiIn: documentações oficiais das tecnologias da seção 2; bibliografia de engenharia de software do PPC (Sommerville, Pressman e Maxim); LGPD (Lei nº 13.709/2018); Lei do Software (Lei nº 9.609/1998); estatísticas do Pix do Banco Central; NBRs citadas; Bangor, Kortum e Miller (se SUS).

---

## APÊNDICES E ANEXOS

**Apêndice = produzido pelo autor; anexo = produzido por terceiros** ("se você fez, é apêndice"). Cada um começa em nova página: "APÊNDICE A – TÍTULO", em maiúsculas e negrito. Paginação contínua. Apague os não usados e reordene as letras. Pela NBR 14724:2024, as referências de um **anexo** ficam no próprio anexo (nota de rodapé ou lista específica depois do último anexo), e não na lista de Referências do trabalho.

Apêndices do modelo VoleiIn (o do questionário de levantamento saiu em 18/12/2026, por decisão do autor): A – lista completa dos requisitos funcionais (quadros por módulo); B – DER completo (paisagem ou dividido se ilegível); C – telas complementares; D – matriz de rastreabilidade (resumo de `docs/rastreabilidade.md`: requisito, regras, fatia, telas, testes); E – questionário SUS (só se aplicado).

Anexos obrigatórios pelo PPC (itens 7.1 e 7.2):
- **Anexo A** – Declaração de entrega do código-fonte à coordenação do curso (assinada pela coordenação; o modelo traz uma sugestão de texto).
- **Anexo B** – Declaração de submissão do software ao NIT – Reitoria: comprovante do processo eletrônico no SUAP (tipo "Inovação: Análise de invenção – Patente", hipótese legal "Inovação – Registro de Software", destino CONIT-IFPI), com os três documentos (formulário de registro com linguagens, data final do desenvolvimento e hash do código-fonte; dados dos inventores; termo de cessão). **Ocultar CPF, RG, data de nascimento e endereço** antes de anexar: o TCC vai para o acervo público.

Confirme com o orientador se as declarações entram como anexo ou apêndice (um RTS de Parnaíba de 2025 as colocou como apêndices).
