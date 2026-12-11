# 1 INTRODUÇÃO

<!-- [Contexto.] [Problema.] [Justificativa e solução.] — a escrever (ordem recomendada: depois das seções 2, 3, 4 e 1.2) -->

## 1.1 OBJETIVOS

Esta seção apresenta o objetivo geral do trabalho e os objetivos específicos que o desdobram nas fases do projeto.

### 1.1.1 Geral

Desenvolver um aplicativo Android para grupos de vôlei de Parnaíba (PI) que organize os jogos e a lista de presença, calcule, na conclusão de cada jogo, o rateio e as multas dos participantes e acompanhe os pagamentos por Pix entre eles, com leitura automática dos comprovantes.

### 1.1.2 Específicos

Para alcançar o objetivo geral, definiram-se os seguintes objetivos específicos, na ordem das fases do projeto:

a) levantar os requisitos funcionais, os requisitos não funcionais e as regras de negócio da organização dos jogos, do rateio, das multas e dos pagamentos entre os participantes;
b) modelar o banco de dados relacional e as políticas de segurança em nível de linha, que limitam o acesso de cada usuário aos dados dos seus grupos e jogos;
c) implementar as regras de negócio em funções do servidor, que decidem a conclusão dos jogos, o rateio, as multas e a situação de cada valor a pagar;
d) desenvolver o aplicativo Android em Flutter, responsável pela interface e pela chamada às funções do servidor;
e) integrar a leitura automática dos comprovantes de Pix por inteligência artificial, com a conferência do valor feita por código, e não pelo modelo;
f) implantar o servidor em ambiente de produção e distribuir o aplicativo para teste;
g) validar as regras de maior risco com testes automatizados no banco de dados, nas funções do servidor e no aplicativo, e com testes manuais no celular.

## 1.2 METODOLOGIA DE DESENVOLVIMENTO

O VoleiIn foi desenvolvido de forma incremental, em fatias verticais. Cada fatia é um incremento que entrega uma funcionalidade de ponta a ponta, do banco de dados à tela, com os respectivos testes. Cada requisito funcional (RF) e cada regra de negócio (RN) pertence a exatamente uma fatia, aquela em que o seu critério de pronto é verificado. A ordem das fatias segue as dependências entre os requisitos: a primeira cria o banco de dados completo, com o acesso bloqueado por padrão, e as funcionalidades que dependem de jogos e de valores a pagar vêm depois das que tratam de contas e grupos.

Cada fatia percorre as mesmas etapas: conferência das dependências; documentação das telas, dos textos, das políticas de acesso e dos cenários de teste; especificação; testes escritos antes do código; implementação; conferência com a especificação; e fechamento. A documentação e o código são feitos em rodadas separadas, e os documentos da fatia são aprovados antes de qualquer linha de código. O trabalho de cada fatia se divide em quatro sessões (documentação, servidor, aplicativo e validação), e as fatias 4 a 7, as maiores, foram divididas em etapas, cada uma com as suas próprias sessões de servidor, aplicativo e validação.

Os testes seguem o desenvolvimento orientado a testes, ou *Test-Driven Development* (TDD): os testes de cada tarefa são escritos e executados antes da implementação e precisam falhar pelo motivo esperado, isto é, porque a função ainda não existe ou não faz o que a regra exige. Só então o código é escrito, até os testes passarem. Todo erro corrigido ganha um teste que o reproduz, e o resultado esperado de um cenário de teste vem da regra de negócio, nunca do comportamento do código.

As decisões de arquitetura são registradas em documentos curtos chamados registros de decisão de arquitetura, ou *Architecture Decision Records* (ADR). Cada um traz o contexto, a decisão, as alternativas descartadas e as consequências. O projeto tem 21 ADRs, numerados de 0001 a 0021. Uma decisão registrada só muda por um ADR novo que substitui o anterior, como o ADR 0021, que substitui o 0009. As seções 2 e 3 usam esses registros como justificativa das escolhas técnicas.

A especificação de cada fatia, ou de cada etapa nas fatias grandes, usa o Spec Kit, conjunto de ferramentas de código aberto do GitHub para o desenvolvimento orientado por especificação (GitHub, 2026b). Para cada fatia, ele gera a especificação, o plano técnico e a lista de tarefas. A especificação cita os identificadores dos requisitos e das regras em vez de copiar o texto deles, de modo que os documentos do projeto continuam sendo a única referência das regras (ADR 0010).

O código fica num repositório Git hospedado no GitHub. Cada tarefa é feita num *branch* próprio e chega à linha principal por *pull request*, depois de passar pela integração contínua, ou *Continuous Integration* (CI). O CI executa a análise estática, os testes do aplicativo, a validação das migrações, os testes do banco de dados e os testes das funções do servidor. As migrações e as funções da produção não são publicadas pela integração contínua: elas são aplicadas manualmente, depois de um ensaio com uma cópia dos dados da produção (seção 4.1).

O desenvolvimento contou com o apoio de duas ferramentas de inteligência artificial (IA) da Anthropic. O Claude Code é um agente de programação que lê o repositório, edita arquivos e executa comandos no terminal (Anthropic, 2026b), e o Claude Design gera protótipos visuais de telas a partir de instruções em linguagem natural (Anthropic, 2026c). Esses usos são distintos do uso de IA no próprio aplicativo, a leitura dos comprovantes pela Claude API, descrita na seção 2.3. A divisão de papéis foi definida antes da primeira fatia. O autor, responsável pelo produto e único desenvolvedor, decide as regras de negócio, o escopo e as decisões de arquitetura e aprova os documentos de cada fatia. Cabe também ao autor revisar os *pull requests* e executar os testes manuais no celular, com contas reais (seção 4.2). O agente redige os documentos quando solicitado, gera a especificação com o Spec Kit, escreve os testes e o código e abre os *pull requests*, mas não decide regra de negócio.

Para gerar as telas de referência de cada fatia, o autor anexou ao pedido no Claude Design o *briefing* visual de cada tela, redigido na sessão de documentação, e validou o protótipo gerado antes de salvá-lo no repositório. Nenhuma tela é implementada sem essa referência, de modo que a interface segue a mesma sequência do restante do projeto: documento, protótipo validado e código.

O limite imposto ao agente é assegurado pelo processo descrito nesta seção, e não pela confiança no código gerado. As regras de trabalho do agente ficam escritas no repositório: diante de documentos divergentes, de regra ambígua ou de tarefa fora do escopo da fatia, ele interrompe o trabalho e pergunta ao autor, com o cenário concreto e uma recomendação. Os resultados esperados dos testes vêm dos documentos e não podem ser alterados para o código passar. Os testes escritos antes do código, a integração contínua e o ensaio antes de cada mudança na produção valem para todo o código, inclusive o escrito pelo agente. A divisão de cada fatia em quatro sessões também decorre do uso da ferramenta: o contexto do agente é resumido quando a conversa fica longa, e cada resumo perde detalhe. Por isso, cada sessão começa numa conversa nova, a partir dos documentos e do registro deixado pela sessão anterior. O agente também apoiou a redação deste relatório a partir dos documentos do repositório; o autor revisou o texto e responde pelo conteúdo, pelas decisões e pelos resultados apresentados.

O primeiro *commit* do repositório data de 09/11/2026, e as primeiras decisões de arquitetura, de 06/11/2026. As oito fatias foram concluídas entre 12/11/2026 e 03/12/2026. Depois delas, a fase de lançamento, organizada nas sessões L1 a L6, trata dos textos legais, da identidade visual, da assinatura do aplicativo, da conferência da produção e da distribuição. O Quadro 1 apresenta as fatias, o escopo de cada uma e a data de conclusão. As fatias 4 e 5 reúnem 52 dos 108 requisitos funcionais e 61 das 95 regras de negócio e, por isso, o plano já as previa divididas em três etapas. [decisão pendente: data de corte do escopo, que fecha o período do desenvolvimento.]

Quadro 1 – Fatias de desenvolvimento do VoleiIn

| Fatia | Escopo | Situação / data de conclusão |
|-------|--------|------------------------------|
| 1 | Fundação: banco de dados completo, com o acesso bloqueado por padrão, integração contínua, ambiente local e produção | Concluída em 12/11/2026 |
| 2 | Conta e perfil: cadastro, confirmação por código, login com Google, perfil e chave Pix | Concluída em 13/11/2026 |
| 3 | Grupos: criação, convite por código, solicitações de entrada e admins do grupo | Concluída em 16/11/2026 |
| 4 | Jogo e lista de presença: jogos, recebedor, admins do jogo, lista de presença e lista de espera (etapas A, B e C) | Concluída em 18/11/2026 |
| 5 | Conclusão, multas e rateio: conclusão manual e automática, faltas, isenções, troca de recebedor e cobranças (etapas A, B e C) | Concluída em 24/11/2026 |
| 6 | Pagamentos, comprovantes e exclusão de conta: marcação manual, leitura de comprovantes, limpeza dos arquivos e exclusão da conta (etapas A, B e C) | Concluída em 30/11/2026 |
| 7 | Notificações e tarefas agendadas: push, histórico, preferências, lembretes, cobrança diária e lista em texto (etapas A e B) | Concluída em 02/12/2026 |
| 8 | Convites por link: links de convite de grupo e de jogo e página de convite | Concluída em 03/12/2026 |
| Lançamento | Textos legais, identidade visual, assinatura do aplicativo, conferência da produção, distribuição e teste fechado (sessões L1 a L6) | L1 a L3 concluídas até 09/12/2026 [a preencher: situação de L4 a L6 na data de corte] |

Fonte: elaborado pelo autor (2026), com base em docs/plano-implementacao.md.

## 1.3 ORGANIZAÇÃO DO TRABALHO

Além desta introdução, o trabalho está organizado em quatro seções. A seção 2 apresenta as tecnologias usadas no desenvolvimento e a justificativa de cada escolha. A seção 3 descreve a modelagem do projeto: os requisitos funcionais, os requisitos não funcionais e as regras de negócio, os diagramas de casos de uso e de classes, a arquitetura, o modelo de dados e a interface. A seção 4 trata do software construído, com a implantação e os testes. A seção 5 apresenta as considerações finais, com a retomada dos objetivos, os desafios e os trabalhos futuros. Os apêndices trazem a lista completa dos requisitos funcionais, o diagrama entidade-relacionamento completo, as telas complementares e o resumo da matriz de rastreabilidade, e os anexos, as declarações exigidas pelo curso.

---
<!-- PENDÊNCIAS PARA O AUTOR (não copiar para o .docx) -->
- Sigla nova: PI (Piauí) → acrescentar na lista de siglas, se o orientador exigir siglas de unidade da federação.
- O objetivo não usa "IA" de propósito: a IA só extrai os dados do comprovante, e a conferência com o valor a pagar é feita por código (RN88). A forma "leitura automática" evita sugerir que a IA valida o pagamento; a leitura por IA entra nos objetivos específicos e na seção 3.4.
- Título escolhido em 10/12/2026 (00-pre-textuais.md): usa os mesmos termos do objetivo geral (aplicativo Android, organização de jogos, rateio, pagamentos, grupos de vôlei de Parnaíba).
- Opção a decidir: acrescentar "recreativo" ("grupos de vôlei recreativo de Parnaíba (PI)"). O termo não aparece nos documentos do repositório; só entra se o autor confirmar que descreve o público.
- 1.1.2: sete objetivos, na ordem das fases (requisitos, modelagem, servidor, aplicativo, comprovantes, implantação, testes). Não há objetivo de usabilidade (SUS): o `plano-lancamento.md` (seção 6) registra que a documentação técnica não usa dados dos testadores, para não depender do CEP. Se o autor decidir aplicar o SUS (Apêndice F), acrescentar um objetivo de avaliação.
- 1.1.2: as siglas RLS e IA ficam de fora dos objetivos de propósito (o texto usa "segurança em nível de linha" e "inteligência artificial" por extenso); a primeira definição de cada sigla entra na seção 2.
- 1.1.2 f): a distribuição pelo Firebase App Distribution (sessão L4) ainda não rodou em 10/12/2026. Na seção 5, dizer se o objetivo foi alcançado conforme o estado na data de corte.
- 1.2: os dois parágrafos do uso de IA foram escritos em 11/12/2026, a pedido do autor, com os fatos de `docs/trabalho-com-agente.md` (seções 1, 3.1, 7 e 9). Mostrar ao orientador antes da entrega, porque o modelo prevê combinar com ele a forma de declarar.
- 1.2: a última frase declara o apoio do agente na redação do RTS. Confirmar com o orientador se o IFPI pede declaração própria (por exemplo, nota ou anexo) e manter a frase de qualquer modo: a banca costuma perguntar.
- 1.2: o texto não diz que o agente faz o *merge* (decisão de 13/11/2026) para não sugerir que o *merge* dispensa a revisão; se a banca perguntar, a resposta é que o *merge* só acontece com o CI verde.
- Sigla nova: IA (primeira ocorrência agora na 1.2) → lista de siglas.
- 1.2: o Claude Design entrou em 11/12/2026, informado pelo autor (telas geradas na ferramenta e validadas por ele). O autor confirmou em 11/12/2026 que o *briefing* de cada tela ia anexado ao pedido no Claude Design como referência; o texto da 1.2 registra a cadeia documento → protótipo validado → código.
- Referência nova: ANTHROPIC (2026c), Claude Design → 06-referencias.md.
- 1.2: data de corte pendente. Ela fecha o período do desenvolvimento e a última linha do Quadro 1 (situação de L4 a L6).
- 1.2: o texto não diz "Scrum" nem "sprint": o processo do projeto é por fatias e sessões.
- 1.3: cita os Apêndices B a E. Se os Apêndices A (questionário) ou F (SUS) ficarem no trabalho, acrescentá-los à frase.
- Siglas novas: RF, RN, TDD, ADR, CI → lista de siglas.
- Referência nova: GITHUB (2026b), Spec Kit → 06-referencias.md.
