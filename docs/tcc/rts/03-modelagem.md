# 3 MODELAGEM DO PROJETO

Esta seção apresenta a modelagem do VoleiIn. A seção 3.1 descreve os requisitos funcionais, os requisitos não funcionais e as regras de negócio, e as seções 3.2 e 3.3, os diagramas de casos de uso e de classes. As seções 3.4, 3.5 e 3.6 tratam da arquitetura, do modelo de dados e da interface. A modelagem foi registrada em documentos do repositório, escritos e aprovados antes do código de cada fatia (seção 1.2), e esses documentos prevalecem sobre a implementação até serem atualizados.

## 3.1 LEVANTAMENTO DE REQUISITOS

<!-- [Texto da subseção.] — pendente: origem dos requisitos e questionário com jogadores (Apêndice A) -->

### 3.1.1 Requisitos funcionais

Segundo Sommerville (2011), os requisitos funcionais descrevem os serviços que o sistema deve oferecer, como ele reage a entradas específicas e como se comporta em determinadas situações. No VoleiIn, os 108 requisitos funcionais estão identificados de RF01 a RF108 e organizados em oito módulos, que correspondem às pastas de funcionalidades do aplicativo. O Quadro 3 apresenta os módulos, os identificadores de cada um e as principais funcionalidades.

Quadro 3 – Requisitos funcionais por módulo

| Módulo | Requisitos | Principais funcionalidades |
|--------|------------|----------------------------|
| Autenticação e conta | RF01–RF13, RF101, RF105–RF108 | Cadastro com e-mail e senha ou com a conta Google, confirmação por código, sessão, perfil com apelido, foto, telefone e chave Pix, aceite dos termos e exclusão da conta com anonimização |
| Grupos e membros | RF14–RF25, RF102, RF103 | Criação de grupos, convite por código, solicitações de entrada, admins do grupo, saída, remoção e exclusão do grupo |
| Jogos | RF26–RF45 | Jogos de grupo e avulsos, local, valor total, limite de vagas, prazo de cancelamento, recebedor, admins do jogo, status, cancelamento e conclusão manual e automática |
| Lista de presença | RF46–RF55 | Entrada na lista de presença e na lista de espera, saída, disputa da vaga liberada e alteração do limite de vagas |
| Cancelamentos, faltas e multas | RF56–RF65 | Cancelamento no prazo e fora dele, isenção automática, faltas, multas e isenção manual |
| Rateio | RF66–RF76 | Parte por vaga, valores a pagar e seus status, rateio do jogo e totais a pagar e a receber |
| Pagamentos e comprovantes | RF77–RF87 | Chave Pix do recebedor, envio e leitura automática do comprovante, análise manual, marcação manual como pago e retenção dos arquivos |
| Notificações e compartilhamento | RF88–RF100, RF104 | Notificações push, lembretes, cobrança diária, preferências por categoria, histórico de notificações e lista de presença em texto |

Fonte: elaborado pelo autor (2026), com base em docs/requisitos.md.

Os módulos de jogos, lista de presença, multas, rateio e pagamentos reúnem os requisitos que definem quanto cada participante paga e se um pagamento é aceito. O Quadro 4 apresenta esses requisitos, ligados às regras de maior risco do projeto (seção 3.1.3); a lista completa está no Apêndice B.

Quadro 4 – Principais requisitos funcionais

| ID | Descrição | Prioridade |
|----|-----------|------------|
| RF33 | O sistema deve permitir que o admin do jogo troque o recebedor a qualquer momento, inclusive após a conclusão, com a troca bloqueada enquanto houver valor Em análise. | [decisão pendente: prioridade] |
| RF38 | O sistema deve passar o jogo de Aberto para Confirmado quando a lista de presença atingir o limite de vagas e de volta para Aberto quando uma vaga for liberada. | [decisão pendente: prioridade] |
| RF40 | O sistema deve permitir que o admin do jogo conclua o jogo após a sua realização, podendo editar o valor total; a conclusão gera o rateio e é definitiva. | [decisão pendente: prioridade] |
| RF42 | O sistema deve concluir automaticamente o jogo 1 hora após o horário de fim, se não houver conclusão manual, mantendo o valor total e sem registrar novas faltas. | [decisão pendente: prioridade] |
| RF51 | O sistema deve deixar a vaga liberada aberta a qualquer usuário e entregá-la ao primeiro que confirmar. | [decisão pendente: prioridade] |
| RF57 | O sistema deve gerar multa para o participante que cancelar depois do prazo de cancelamento e antes do início do jogo, sujeita à isenção automática. | [decisão pendente: prioridade] |
| RF58 | O sistema deve isentar automaticamente, na conclusão, as multas por cancelamento fora do prazo dos primeiros a cancelar, conforme as vagas ociosas no início do jogo. | [decisão pendente: prioridade] |
| RF61 | O sistema deve gerar multa para o participante registrado como faltoso. | [decisão pendente: prioridade] |
| RF67 | O sistema deve calcular, na conclusão, a parte por vaga: o valor total dividido pelo limite de vagas, arredondado para cima ao centavo. | [decisão pendente: prioridade] |
| RF71 | O sistema deve tornar todos os valores a pagar de um jogo devidos ao recebedor, sem valor a pagar do recebedor para si mesmo. | [decisão pendente: prioridade] |
| RF79 | O sistema deve ler automaticamente o comprovante enviado, extraindo valor, data e hora, destinatário e identificador da transação. | [decisão pendente: prioridade] |
| RF80 | O sistema deve validar automaticamente o comprovante, conferindo valor, destinatário e data e hora com o valor a pagar e com o início do jogo. | [decisão pendente: prioridade] |
| RF81 | O sistema deve recusar o comprovante cujo identificador de transação já esteja num comprovante Aprovado ou Em análise de outro valor a pagar. | [decisão pendente: prioridade] |
| RF83 | O sistema deve enviar para a análise manual do recebedor o comprovante que não puder ser lido ou que não conferir, com o valor a pagar Em análise. | [decisão pendente: prioridade] |
| RF87 | O sistema deve guardar os comprovantes de forma privada, acessíveis apenas ao pagador e ao recebedor, e apagar o arquivo 30 dias após a decisão sobre ele. | [decisão pendente: prioridade] |

Fonte: elaborado pelo autor (2026), com base em docs/requisitos.md.

### 3.1.2 Requisitos não funcionais

Os requisitos não funcionais definem restrições e qualidades do sistema como um todo, como desempenho, segurança e plataforma, em vez de serviços específicos (Sommerville, 2011). O VoleiIn tem 11 requisitos não funcionais, apresentados no Quadro 5. Sempre que possível, eles têm metas mensuráveis. O RNF04, por exemplo, fixa os tempos de abertura do aplicativo, de carregamento da lista de presença e de leitura do comprovante, que devem ser cumpridos em ao menos 9 de cada 10 medições num celular intermediário com Android 10 e internet 4G. Outros registram riscos aceitos, e não metas: o RNF08 não fixa meta de disponibilidade, e o RNF09 registra que o banco não tem *backup*, o que levou à regra de ensaiar toda migração com uma cópia dos dados da produção antes de aplicá-la (seção 4.1).

Quadro 5 – Requisitos não funcionais

| ID | Categoria | Descrição |
|----|-----------|-----------|
| RNF01 | Plataforma | Versão mínima do Android 10 (nível de API 29). |
| RNF02 | Plataforma | Versão alvo no nível de API 36 ou superior, conforme a exigência vigente da Google Play. |
| RNF03 | Escala | Até 100 pessoas e 5 grupos nos primeiros 12 meses, com até 2 jogos por semana em cada grupo. |
| RNF04 | Desempenho | Abrir o aplicativo em até 3 s, carregar a lista de presença em até 2 s e ler o comprovante em até 30 s, em ao menos 9 de cada 10 medições. |
| RNF05 | Acessibilidade | Fonte do sistema até 150% sem cortar texto, contraste mínimo de 4,5:1, status sempre com texto, áreas de toque de 48 × 48 dp e rótulos para o leitor de tela TalkBack. |
| RNF06 | Idioma e formatos | Somente pt-BR, valores em reais calculados em centavos inteiros e horários exibidos no fuso America/Fortaleza. |
| RNF07 | Uso sem internet | Nada funciona sem conexão; nenhum dado é guardado no aparelho para consulta e nenhuma ação fica em fila. |
| RNF08 | Disponibilidade | Sem meta formal; quando o servidor não responde, o aplicativo mostra o erro com a opção de tentar de novo. |
| RNF09 | Backup | Sem *backup* do banco (risco aceito), com ensaio de cada migração sobre uma cópia dos dados da produção. |
| RNF10 | Custo | Até US$ 5 por mês após o lançamento, com alerta quando o gasto com a Claude API chegar a US$ 4. |
| RNF11 | Privacidade | Visibilidade dos dados pessoais controlada pelo RLS, retenção limitada dos comprovantes, anonimização na exclusão da conta e proteção contra abuso. |

Fonte: elaborado pelo autor (2026), com base em docs/requisitos-nao-funcionais.md.

### 3.1.3 Regras de negócio

As regras de negócio detalham como os requisitos funcionam: prazos, cálculos, estados e permissões. O VoleiIn tem 95 regras de negócio, identificadas de RN01 a RN115 e organizadas por tema, acompanhadas de um glossário que fixa o significado de cada termo do domínio, como recebedor, parte por vaga e vaga coberta. O Quadro 6 apresenta as regras de maior risco: as que definem quanto cada participante paga e se um pagamento é aceito, e as que dependem de horários decididos pelo servidor. São também as mais testadas no projeto, com cenários de referência cujo resultado esperado vem da própria regra e é conferido pelos testes automatizados (seção 4.2).

Quadro 6 – Principais regras de negócio

| ID | Regra |
|----|-------|
| RN02 | Toda comparação de tempo, como "dentro do prazo" ou "antes do início", usa o relógio do servidor no momento em que a operação é gravada, nunca o do aparelho. |
| RN31 | Troca de recebedor após a conclusão: fica bloqueada enquanto houver valor Em análise; os valores Pagos continuam com o antigo recebedor, os Pendentes passam a ser devidos ao novo, o valor a pagar do novo recebedor passa para Isento e, em regra, o antigo recebedor passa a dever a parte por vaga ao novo. |
| RN46 | A conclusão manual e a automática usam a mesma função do servidor, numa única transação. |
| RN49 | A conclusão automática, 1 hora após o fim, mantém o valor total e o limite de vagas, não registra faltas novas e mantém as faltas já registradas pela saída após o início. |
| RN53 | A vaga liberada fica com o primeiro usuário que confirmar; a lista de espera não tem prioridade e apenas recebe o aviso. A disputa é resolvida no banco, com transação e bloqueio de linha. |
| RN62 | Isenção automática, calculada na conclusão: com L igual ao menor limite de vagas vigente entre o prazo de cancelamento e o início, as vagas ociosas são max(0, L − participantes no início); mantêm-se as multas dos últimos a cancelar, até o número de vagas ociosas, e os primeiros a cancelar são isentados. |
| RN71 | Parte por vaga = ⌈valor total em centavos ÷ limite final⌉, sendo o limite final o vigente no início do jogo. |
| RN72 | Geram valor a pagar igual à parte por vaga: cada participante presente, cada faltoso e cada cancelamento com multa mantida. Não geram: o recebedor, os isentos automaticamente e quem cancelou no prazo. |
| RN75 | A sobra do arredondamento, de até limite − 1 centavos, fica com o recebedor. |
| RN86 | São até 3 leituras automáticas por valor a pagar; os envios seguintes vão direto para Em análise, e uma falha da API não conta como leitura. |
| RN88 | O comprovante só é aprovado automaticamente com o valor exato, o destinatário conferido com o recebedor do valor a pagar, a data e a hora iguais ou posteriores ao início do jogo, comparadas no minuto, e o identificador de transação no formato do Pix e sem uso. |
| RN89 | O envio é recusado se o identificador da transação já estiver num comprovante Aprovado ou Em análise de outro valor a pagar; a unicidade é garantida por uma restrição no banco. |

Fonte: elaborado pelo autor (2026), com base em docs/regras-negocio.md.

<!-- 3.2 a 3.6 — a escrever -->

---
<!-- PENDÊNCIAS PARA O AUTOR (não copiar para o .docx) -->
- [decisão pendente] 3.1: texto da origem dos requisitos. Depende de o questionário com jogadores ter sido aplicado (Apêndice A): se foi, quantas respostas, se é anônimo e se o orientador exige o CEP. Sem ele, a origem é a vivência do autor como jogador e organizador, a versão anterior do app (v0) e as decisões registradas em `docs/`.
- [decisão pendente] Quadro 4: a coluna Prioridade. Os documentos não definem prioridade; o modelo manda atribuir uma ou retirar a coluna, e a decisão é do autor. Os 15 requisitos foram escolhidos por estarem ligados às regras de maior risco (`docs/stacks.md`, seção 11).
- Quadro 4: as descrições foram reescritas no formato "O sistema deve…", resumindo o texto de `docs/requisitos.md`; conferir se nenhuma perdeu uma condição importante (por exemplo, o RF33 omite o detalhe dos valores Pagos e Pendentes, que está na RN31 do Quadro 6).
- Quadro 6, RN31: "em regra" cobre as exceções da RN31.5 (o antigo recebedor que já tem valor Pago no jogo, ou que excluiu a conta, não passa a dever).
- 3.1.3: o número 95 é o total de linhas de regra em `docs/regras-negocio.md` e bate com o total do `docs/plano-implementacao.md` (seção 1). Os IDs vão até RN115 porque a numeração não é contínua.
- Referência nova: SOMMERVILLE (2011) → 06-referencias.md. Citação indireta, sem página; conferir no livro se o orientador pedir a página.
- 3.1.1: "correspondem às pastas de funcionalidades do aplicativo" = `app/lib/features/` (auth, groups, games, attendance, penalties, splits, payments, notifications).
