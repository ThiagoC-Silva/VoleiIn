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

<!-- 1.2 METODOLOGIA DE DESENVOLVIMENTO — a escrever -->
<!-- 1.3 ORGANIZAÇÃO DO TRABALHO — a escrever -->

---
<!-- PENDÊNCIAS PARA O AUTOR (não copiar para o .docx) -->
- Sigla nova: PI (Piauí) → acrescentar na lista de siglas, se o orientador exigir siglas de unidade da federação.
- O objetivo não usa "IA" de propósito: a IA só extrai os dados do comprovante, e a conferência com o valor a pagar é feita por código (RN88). A forma "leitura automática" evita sugerir que a IA valida o pagamento; a leitura por IA entra nos objetivos específicos e na seção 3.4.
- Título escolhido em 10/12/2026 (00-pre-textuais.md): usa os mesmos termos do objetivo geral (aplicativo Android, organização de jogos, rateio, pagamentos, grupos de vôlei de Parnaíba).
- Opção a decidir: acrescentar "recreativo" ("grupos de vôlei recreativo de Parnaíba (PI)"). O termo não aparece nos documentos do repositório; só entra se o autor confirmar que descreve o público.
- 1.1.2: sete objetivos, na ordem das fases (requisitos, modelagem, servidor, aplicativo, comprovantes, implantação, testes). Não há objetivo de usabilidade (SUS): o `plano-lancamento.md` (seção 6) registra que a documentação técnica não usa dados dos testadores, para não depender do CEP. Se o autor decidir aplicar o SUS (Apêndice F), acrescentar um objetivo de avaliação.
- 1.1.2: as siglas RLS e IA ficam de fora dos objetivos de propósito (o texto usa "segurança em nível de linha" e "inteligência artificial" por extenso); a primeira definição de cada sigla entra na seção 2.
- 1.1.2 f): a distribuição pelo Firebase App Distribution (sessão L4) ainda não rodou em 10/12/2026. Na seção 5, dizer se o objetivo foi alcançado conforme o estado na data de corte.
