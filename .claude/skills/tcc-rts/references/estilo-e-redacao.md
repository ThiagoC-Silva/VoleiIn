# Estilo e redação do RTS

Sumário: 1 Voz e pessoa · 2 Tempo verbal · 3 Clareza e densidade · 4 Modelos de parágrafo · 5 Vocabulário · 6 Frases proibidas e substituições · 7 Antes e depois

O padrão aqui sai de três fontes: o que a banca cobra (aula do professor), o que os 15 RTS aprovados têm em comum (impessoalidade, anúncio de figura, quadro com fonte) e o que eles têm de pior (enchimento, falta de número), que deve ser evitado.

---

## 1 Voz e pessoa

- **Terceira pessoa, impessoal.** Nos 15 RTS aprovados não há primeira pessoa no corpo do texto. Use: sujeito = o software, o documento, a seção, a etapa ("O VoleiIn calcula…", "Esta seção apresenta…"); voz passiva analítica ("os requisitos foram organizados em…"); ou partícula *se* ("adotou-se", "optou-se por").
- **Alterne as três formas** para o texto não ficar mecânico. Uma página inteira em "foi…foram…foi" cansa; outra inteira em "-se" também.
- **"O autor"** só quando for indispensável separar o papel humano do papel da ferramenta (ex.: seção 1.2, uso de IA; origem dos requisitos na vivência do autor). Não use como disfarce de primeira pessoa em todo parágrafo.
- **Resumo:** voz ativa e terceira pessoa (NBR 6028): "Este relatório apresenta…", "O aplicativo calcula…".

## 2 Tempo verbal

| Situação | Tempo | Exemplo |
|----------|-------|---------|
| Descrever o software, a arquitetura, as regras | presente | "O servidor decide o rateio; o aplicativo apenas exibe o resultado." |
| Descrever o próprio documento | presente | "O Quadro 4 apresenta os principais requisitos funcionais." |
| Fatos concluídos e datados do processo | pretérito perfeito | "A medição com a API real foi executada em 25/11/2026." |
| Resultados medidos | pretérito perfeito ou presente | "Os 26 casos do conjunto fixo foram lidos corretamente." / "O tempo médio é de…" |
| Trabalhos futuros (só na seção 5) | futuro do presente ou perífrase | "Como trabalho futuro, propõe-se…" |

Nunca "o sistema irá fazer" (radar de armadilhas do professor): "o sistema faz". Nunca "será desenvolvido" para algo que já existe — o RTS descreve um software pronto.

## 3 Clareza e densidade

- **Uma ideia por parágrafo**, de 3 a 7 linhas. Primeira frase diz do que o parágrafo trata.
- **Frases de até ~35 palavras.** Os exemplos aprovados têm frases de 60+ palavras com três gerúndios encadeados; quebre-as.
- **Fato no lugar de adjetivo.** "robusto", "eficiente", "moderno", "intuitivo", "significativo" só passam se vierem acompanhados da evidência. Melhor ainda: troque pela evidência.
- **Gerúndio de efeito** ("…, garantindo maior confiabilidade e segurança ao sistema") é o vício mais repetido nos exemplos. Corte ou transforme em frase com sujeito e evidência.
- **Termo técnico em inglês:** em itálico na primeira ocorrência quando não for nome próprio (*branch*, *pull request*, *deep link*, *token*); nomes de produtos e bibliotecas sem itálico (Flutter, Supabase, Riverpod). Identificadores de código em fonte monoespaçada no rascunho (`complete_game`) — no `.docx`, mantenha a convenção escolhida pelo autor de forma uniforme.
- **Explique uma vez, na primeira vez.** Conceito técnico (RLS, Edge Function, Realtime) é definido em uma frase na primeira ocorrência, de preferência na seção 2, e depois usado sem redefinir.
- **Números:** vírgula decimal ("88,31 pontos"), ponto de milhar ("1.570"), moeda "R$ 12,50", datas "dd/mm/aaaa" ou "25 de novembro de 2026". Unidades com espaço ("2 s", "500 ms").
- **Referências internas:** "seção 3.4", "Quadro 6", "Figura 2", "Apêndice B" — com inicial maiúscula para Figura/Quadro/Tabela/Apêndice/Anexo seguidos de número. Não use "abaixo"/"acima"; use o número.
- **Citar o repositório.** O leitor do TCC não tem o repositório aberto. Não escreva "conforme docs/stacks.md" no corpo; transforme a informação em texto. Caminhos de arquivo entram só quando são o próprio objeto (estrutura de pastas, comando, arquivo de CI) ou na linha de fonte ("Fonte: elaborado pelo autor (2026), com base em docs/requisitos.md" — convenção do modelo VoleiIn).

## 4 Modelos de parágrafo

Use como estrutura, não como texto pronto. Todo fato entre colchetes deve ser conferido no repositório.

### 4.1 Ilustração (figura de diagrama ou tela)

1. Frase de anúncio antes da figura: "A Figura N apresenta [o quê], [com qual recorte]."
2. Legenda acima: "Figura N – Título" (travessão, sem ponto final).
3. A figura.
4. "Fonte: elaborado pelo autor (2026)."
5. Análise (1 a 3 parágrafos): elementos → relações → decisão de projeto que a figura evidencia → ligação com requisitos.

> A Figura 5 apresenta a arquitetura do VoleiIn, com as camadas do aplicativo, os serviços do Supabase e os serviços externos.
>
> Figura 5 – Arquitetura do VoleiIn
> [figura]
> Fonte: elaborado pelo autor (2026).
>
> A arquitetura segue o princípio de que o aplicativo exibe e o servidor decide (ADR 0004). O aplicativo lê os dados diretamente das tabelas, com o acesso limitado pelas políticas de RLS, e recebe as mudanças pelo Realtime; toda alteração de estado, por outro lado, passa por funções SQL ou Edge Functions, que validam as regras de negócio no servidor. Essa separação impede que um cliente modificado conclua um jogo, altere o rateio ou marque um pagamento sem respeitar as regras RN[xx]…

### 4.2 Tecnologia

O quê → versão → por que (contexto do VoleiIn + ADR + documentação oficial) → como é usada.

> O Supabase é uma plataforma de back-end como serviço construída sobre o PostgreSQL, que oferece autenticação, armazenamento de arquivos, funções sem servidor e atualização em tempo real (Supabase, 2026). No VoleiIn, a escolha se deve à possibilidade de concentrar as regras de negócio no próprio banco, por meio de funções SQL e de políticas de segurança por linha, sem manter um servidor de aplicação próprio (ADR 0004). O projeto de produção fica na região de São Paulo, para reduzir a latência dos usuários de Parnaíba (ADR 0002).

Contraexemplo (aula do professor): "Usamos React porque aprendemos na disciplina."

### 4.3 Requisito e regra de negócio

Parágrafo de contexto (definição com citação + como o VoleiIn organiza) → anúncio do quadro → quadro → comentário do que o quadro revela (módulos mais densos, requisitos de maior risco).

Formato da descrição do RF: "O sistema deve permitir que [ator] [ação] [objeto] [condição]." Formato do RNF: mensurável ("O tempo entre o envio do comprovante e o resultado da leitura deve ser de até [N] s em [condição]").

### 4.4 Teste

Tipo → ferramenta → cenário crítico com ID → resultado medido → interpretação.

> As regras de rateio são verificadas por testes de banco escritos com pgTAP, que executam a função de conclusão sobre cenários fixos de `docs/testes-referencia.md`. No cenário [R03], um jogo de R$ [100,00] com limite de [7] vagas gera parte por vaga de R$ [14,29], arredondada para cima ao centavo (RN[7x]); o teste confirma que a soma dos valores a pagar mais a parte do recebedor cobre o valor total. Na data de corte, os [N] testes de banco são executados no CI a cada *pull request*, sem falhas.

Contraexemplo: "Os testes foram realizados e o sistema funcionou corretamente."

### 4.5 Retomada de objetivo (seção 5)

> O primeiro objetivo específico, [levantar os requisitos…], foi alcançado com a definição de [N] requisitos funcionais, [N] não funcionais e [N] regras de negócio, apresentados na seção 3.1. O quinto objetivo foi alcançado parcialmente: [o que faltou], porque [motivo objetivo: prazo, escopo, dependência externa].

## 5 Vocabulário

**Do domínio (glossário de `docs/regras-negocio.md`, seção 1)** — use sempre a mesma palavra para o mesmo conceito: grupo, admin do grupo, jogo de grupo, jogo avulso, admin do jogo, recebedor, lista de presença, participante, lista de espera, limite de vagas, prazo de cancelamento, cancelamento, falta, multa, isenção, parte por vaga, vaga coberta, valor a pagar, comprovante. Na primeira ocorrência de um termo do domínio no texto, defina-o em uma oração.

**Do processo VoleiIn:** fatia (incremento vertical de funcionalidade), etapa, sessão, ADR (registro de decisão de arquitetura), especificação, data de corte. Defina "fatia" e "ADR" na seção 1.2.

**Nomes de telas e botões:** como aparecem no app (`docs/copy.md`), entre aspas ou em negrito de forma uniforme: a tela "Enviar comprovante", o botão "Concluir jogo".

**Preferências:**

| Evite | Prefira |
|-------|---------|
| utilizar (em excesso) | usar, empregar, adotar |
| realizar (genérico) | o verbo específico (executar, calcular, enviar) |
| a nível de | em, no âmbito de |
| o capítulo 3, neste capítulo | a seção 3, nesta seção (NBR 14724:2024: trabalho acadêmico não tem capítulos) |
| onde (sem lugar) | em que, no qual |
| sendo que | e, pois, porque |
| fazer uso de | usar |
| visando | para, com o objetivo de |
| o mesmo (pronome) | ele, este, o termo repetido |
| funcionalidade de… (repetido) | o nome da função |
| app (no corpo) | aplicativo (app é aceitável no título de seção e em nomes) |

## 6 Frases proibidas e substituições

| Proibida | Por quê | Substituir por |
|----------|---------|----------------|
| "Este trabalho tem como objetivo…" no objetivo geral | o professor exige começar pelo verbo | "Desenvolver…" |
| "O sistema irá…" | futuro em RTS de software pronto | "O sistema [verbo no presente]" |
| "Testamos e funcionou" / "funcionou corretamente" | teste sem ferramenta, cenário e número | ver 4.4 |
| "Usamos X porque aprendemos/conhecíamos" | justificativa não técnica | característica técnica + ADR |
| "Como podemos ver na imagem abaixo" | 1ª pessoa + referência espacial | "A Figura N apresenta…" |
| "Nos dias de hoje", "Hoje em dia", "Com o avanço da tecnologia" (abertura) | clichê sem informação | dado concreto com citação |
| "de suma importância", "extremamente", "muito" | ênfase vazia | o motivo da importância |
| "etc." em lista técnica | lista incompleta | lista completa ou "entre outros" com os principais |
| "O usuário/a gente/você" (tratamento direto) | informal | "o participante", "o admin do jogo" |

## 7 Antes e depois

**Tecnologia (padrão dos exemplos → padrão desta skill)**

Antes: "Para o armazenamento dos dados, foi utilizada a biblioteca X, que fornece uma camada de abstração robusta, promovendo maior organização e segurança no gerenciamento das informações da aplicação."

Depois: "Os modelos do aplicativo são classes imutáveis geradas pelo `freezed`, que cria automaticamente igualdade por valor, cópia com alteração e conversão de JSON. A imutabilidade impede que uma tela altere localmente um estado que só o servidor pode mudar, o que reforça a regra de que o aplicativo apenas exibe os dados (ADR 0004)."

**Introdução**

Antes: "Nos dias de hoje, com o avanço da tecnologia, os aplicativos estão cada vez mais presentes na vida das pessoas e o esporte não fica de fora."

Depois: "Em grupos de vôlei recreativo, a quadra costuma ser alugada por um dos jogadores, que paga o valor integral e depois cobra a parte de cada participante. [Dado com citação sobre o uso do Pix.] Nesse arranjo, a confirmação de presença, o cálculo das partes e a conferência dos pagamentos ficam a cargo de uma única pessoa, geralmente por mensagens em grupos de WhatsApp."

**Análise de diagrama**

Antes: "Na figura acima podemos ver o diagrama de classes do sistema, que mostra as classes e seus relacionamentos."

Depois: "O diagrama da Figura 4 representa o modelo de domínio do aplicativo. A classe `Game` associa-se a `Charge` em multiplicidade 1..* — cada jogo concluído gera um ou mais valores a pagar —, e o estado de cada valor é representado por um enum espelhado do `charge_status` do banco (Pendente, Em análise, Pago, Isento). Como as classes são imutáveis e não contêm regras de negócio, os métodos se limitam à conversão de dados; o cálculo dos valores ocorre no servidor." (conferir nomes reais em `app/lib/features/*/domain/`)

**Considerações finais**

Antes: "O desenvolvimento deste projeto foi muito importante para o meu crescimento profissional e pessoal."

Depois: "O principal desafio técnico foi garantir que duas pessoas não ocupassem a mesma última vaga ao entrarem na lista ao mesmo tempo. A solução foi [mecanismo], verificada pelos testes de concorrência [IDs], executados com [N] requisições simultâneas sem violação do limite de vagas."
