---
name: tcc-rts
description: Escreve, revisa e padroniza o TCC na modalidade Relatório Técnico de Software (RTS) do curso de TADS do IFPI Campus Parnaíba, em especial o RTS do VoleiIn (app Android de grupos de vôlei, Flutter + Supabase). Use esta skill sempre que o pedido envolver qualquer parte do TCC ou do RTS — redigir, reescrever, expandir, encurtar, revisar, conferir ABNT ou montar o resumo/abstract, a introdução, os objetivos, as tecnologias, os requisitos (RF, RNF, RN), os casos de uso, os diagramas de classe, a arquitetura, o DER, a interface, a implantação, os testes, as considerações finais, as referências, os apêndices ou os anexos — mesmo que a pessoa não diga "RTS" (ex.: "escreve a seção 2.2", "transforma o requisitos.md em texto do TCC", "revisa minha introdução", "isso está no padrão da banca?", "faz a análise desse diagrama"). Também vale para transformar documentos do repositório VoleiIn em texto acadêmico e para a checagem final antes de entregar à banca.
---

# Escrita do TCC (RTS) — VoleiIn / TADS IFPI Parnaíba

Esta skill concentra o que foi aprendido com o modelo final `RTS_VoleiIn.docx`, o template genérico do IFPI, o PPC de TADS (2023/2024), o Manual de Trabalhos Acadêmicos do IFPI (2024), a aula do professor de TCC ("Elaboração de Relatórios Técnicos de Software", `slides/guia-doc.pptx`) e 15 RTS aprovados no campus (2021–2026). O objetivo é que todo texto produzido tenha o mesmo tom, a mesma estrutura e o mesmo rigor, de modo que as seções escritas em dias diferentes pareçam escritas por uma só pessoa.

## Onde estão as coisas

A skill fica versionada no repositório do VoleiIn (`.claude/skills/tcc-rts/`) porque lê os fatos do software nele. **O repositório trata só do produto: nada do que esta skill escreve entra nele.** Isso vale para o texto do RTS, os rascunhos, os números, as pendências, o roteiro da demonstração e qualquer outro material do TCC. O texto do TCC fica no Google Drive do autor e é lido e editado pelos conectores do Google Docs e do Google Drive.

| O quê | Onde |
|-------|------|
| O RTS (modelo final, com as caixas de orientação, e o texto escrito) | Google Doc `rts_voleiin` |
| Números citados no RTS (data e comando de origem), pendências para o autor por seção e entregáveis da banca (demonstração, vídeo, registro do software, CEP) | Google Doc `rts_voleiin_apoio`, na mesma pasta do Drive |
| Fonte dos fatos do software | `docs/`, `docs/adr/`, `CLAUDE.md`, `app/pubspec.yaml`, `specs/` e `git log`, relativos à raiz do repositório (`git rev-parse --show-toplevel`) |
| Verificador automático | `.claude/skills/tcc-rts/scripts/verificar_rts.py` |

**Como achar os dois Docs:** use o link ou o ID que o autor passar no pedido. Se ele não passar, procure com `search_files` do Google Drive (`title contains 'rts_voleiin'`) e confirme com ele qual é o arquivo antes de editar. Não grave o ID nem o link dos Docs em nenhum arquivo do repositório.

Os materiais que deram origem à skill (PPC, Manual IFPI, os 15 RTS aprovados, slides da aula, template genérico) também **não estão no Git**. São de terceiros e ficam só com o autor, na pasta `tcc-regras`. A skill não depende deles, porque o que importa está resumido em `references/`.

Nenhum dos dois Docs pode conter segredo, referência do projeto Supabase, CPF, RG, matrícula ou outro dado pessoal além do que vai na capa do TCC (`references/voleiin.md`, seção 5). O trabalho no TCC não abre *branch*, *commit* nem PR. Só uma mudança na própria skill passa pelo Git, seguindo o `docs/trabalho-com-agente.md`.

## O formato do modelo é fixo

O Google Doc `rts_voleiin`, que nasceu do modelo `RTS_VoleiIn.docx`, define o formato do documento, e esse formato se mantém. Isso vale para:
- a ordem e a numeração das seções;
- os elementos pré-textuais;
- os quadros e as figuras previstos;
- os Apêndices A a F e os Anexos;
- os estilos, as margens e as fontes.

A skill preenche o modelo; não reorganiza, não renomeia, não cria nem remove seção, apêndice ou estilo por conta própria, nem por decisão registrada em outro documento do repositório. Só o autor tira ou acrescenta um elemento, e só quando pedir explicitamente. Até lá, um elemento ainda indefinido (por exemplo, o Apêndice A ou o F) fica no lugar, com `[decisão pendente: …]`.

## Hierarquia das fontes

Quando duas fontes divergem, vale a de cima:

1. **PPC de TADS (item 2.14)** — define as seções obrigatórias (1 a 5, 3.1 a 3.6, 4.1, 4.2, Anexos 7.1 e 7.2). Não se remove nem se renumera seção obrigatória.
2. **Manual IFPI 2024 + ABNT vigente** (NBR 14724:2024, 6023:2025, 10520:2023, 6028:2021, 6024:2012, 6027:2012) — forma: citação, referência, legenda, sigla, alínea. O Manual IFPI é anterior à NBR 14724:2024 e à NBR 6023:2025; onde ele estiver desatualizado, vale a norma (detalhes em `references/abnt-ifpi.md`, seção 0).
3. **Aula do professor de TCC** — o que a banca cobra: título em fórmula, funil, objetivo com verbo, tecnologia justificada, diagrama seguido de análise, teste com número.
4. **Modelo do RTS (o Google Doc `rts_voleiin`)** — adaptações do VoleiIn (subseções da seção 2, a 3.1.3 Regras de negócio, os apêndices) e as caixas verdes que dizem de onde tirar cada conteúdo.
5. **RTS aprovados** — só referência de tom e de estrutura de parágrafo. Eles têm vícios recorrentes (enchimento, tecnologia sem justificativa, teste vago, "Fonte" sem ano); não os copie.

Para os **fatos** do software (o que o app faz, regras, números, decisões), a fonte é sempre o repositório do VoleiIn. Os documentos de `docs/` prevalecem sobre a memória e sobre suposições. Nunca invente número de teste, quantidade de participantes, versão, data ou resultado: se o dado não está no repositório nem foi dado pelo autor, deixe um campo `[a preencher: …]` e registre a pendência. Todo número que entrar no texto (quantidade de testes, medições do RNF04, custo da Claude API, M09) é registrado também na tabela de números do Doc de apoio (`rts_voleiin_apoio`), com a data, o comando ou arquivo de origem e a seção do RTS que o usa, para ser conferido antes da banca.

## Fluxo para escrever uma seção

1. **Localize a seção** em `references/estrutura-secoes.md`: o que ela precisa conter, o tamanho esperado, as fontes no repositório e os erros comuns.
2. **Leia as fontes indicadas** no repositório (os arquivos citados nas caixas verdes do modelo). Leia o trecho relevante, não só o título. Anote IDs (RF, RNF, RN, ADR, cenários de teste) para citar no texto.
3. **Confira o que já foi escrito** no Doc `rts_voleiin` (termos, siglas já definidas, numeração de figuras e quadros, referências já usadas), para manter a coerência. A primeira menção de uma sigla é por extenso só uma vez no documento inteiro.
4. **Redija** seguindo `references/estilo-e-redacao.md` (tom, tempo verbal, padrões de parágrafo) e `references/abnt-ifpi.md` (citação, legenda, quadro, referência).
5. **Revise** com o script e com o checklist do fim deste arquivo.
6. **Entregue** no formato de saída abaixo, com a lista de pendências para o autor.

Quando o pedido for **revisar** um texto do autor, não reescreva tudo: aponte os problemas por categoria (estrutura, tom, ABNT, fato não comprovado), mostre o trecho original e a proposta, e preserve as escolhas do autor que estão corretas.

## Voz e tom (resumo)

O detalhe e os exemplos estão em `references/estilo-e-redacao.md`. O essencial:

- **Impessoal, terceira pessoa.** Nenhum dos RTS aprovados usa primeira pessoa; a banca espera "o aplicativo realiza", "os requisitos foram organizados", "adotou-se". Nada de "eu", "nós", "desenvolvi", "nosso app".
- **Presente do indicativo para descrever o software e o documento** ("O VoleiIn calcula o rateio no servidor"; "A seção 3 apresenta a modelagem"). **Pretérito perfeito** só para fatos concluídos e datados do processo ("o teste foi executado em 02/12/2026"; "a fatia 5 foi concluída em…"). **Futuro nunca** ("irá", "será feito"), exceto nos trabalhos futuros das Considerações Finais.
- **Técnico e direto.** Cada frase carrega uma informação verificável. Corte o enchimento típico dos exemplos ("de forma robusta e eficiente", "garantindo maior confiabilidade", "significativamente"): no lugar do adjetivo, ponha o fato (número, mecanismo, ID).
- **Justificar, não listar.** Toda escolha técnica vem com o porquê (o ADR correspondente é a justificativa natural). "Usamos X" sem motivo é o erro mais cobrado pelo professor.
- **Rastreável.** Sempre que citar comportamento, cite o identificador: RF, RNF, RN, ADR, caso de teste. A rastreabilidade RF → teste é o que transforma o RTS em documento de engenharia.
- **Honesto.** Requisitos que vieram da vivência do autor são descritos assim, sem simular pesquisa com usuários. Limitações e o que ficou de fora são ditos com clareza. O uso de agente de IA no desenvolvimento é declarado com transparência (seção 1.2), na forma combinada com o orientador.
- **Vocabulário do domínio fixo.** Use os termos do glossário de `docs/regras-negocio.md` (seção 1) sempre do mesmo jeito: recebedor, valor a pagar, parte por vaga, lista de presença, lista de espera, admin do jogo, comprovante, rateio, multa, isenção. Não alterne sinônimos ("pagador", "cobrança", "débito") para o mesmo conceito.

## Padrões de parágrafo obrigatórios

São o que mais pesa na avaliação. Modelos completos em `references/estilo-e-redacao.md`, seção 4.

- **Ilustração:** anuncia no texto ("A Figura 5 apresenta…") → legenda acima ("Figura 5 – Título") → imagem → "Fonte: elaborado pelo autor (ano)." → **parágrafo de análise** (o que o leitor deve ver, com os termos técnicos). Diagrama sem análise é entrega incompleta.
- **Tecnologia:** o que é → versão → por que foi escolhida no contexto do VoleiIn (citando o ADR e a documentação oficial) → como é usada no projeto.
- **Teste:** tipo → ferramenta → cenário crítico (com ID do requisito/regra) → resultado medido (número). "Testamos e funcionou" vale zero.
- **Quadro:** anunciado no texto, legenda acima, fonte abaixo, e o texto comenta o que o quadro mostra (não repete o quadro inteiro).

## Formato de saída

O texto vai direto para o Doc `rts_voleiin`, no lugar da seção. Nenhum arquivo é criado no repositório, nem como rascunho.

**Antes de editar**, leia o Doc. `read_file_content`, do Google Drive, devolve o texto em Markdown e serve para conferir o que já foi escrito. `read_doc`, do Google Docs, devolve a estrutura com os índices e a formatação. Ela passa do limite de resposta e é salva num arquivo: consulte o arquivo com `python3` ou `jq` e não leia tudo para o contexto.

**Como editar** (`update_doc`, que recebe as requisições do `documents.batchUpdate`):

- Edite direto, com `writeControl.writeMode: "EDIT"`, nos dois Docs. Nunca use `"SUGGEST"`: o autor não quer aceitar uma sugestão de cada vez (decisão de 18/12/2026), e a API não aceita sugestões, de modo que aplicar uma depois exige apagar o texto e inseri-lo de novo. Passe `requiredRevisionId` com a revisão lida, para não sobrescrever uma edição feita no meio-tempo, e diga na resposta o que mudou, seção por seção, para o autor revisar no próprio Doc.
- Para preencher um campo, troque o próprio texto entre colchetes com `replaceAllText` (por exemplo, `[Texto da subseção.]`). O parágrafo mantém a formatação.
- Para um parágrafo novo, insira o texto com `insertText` no fim de um parágrafo do mesmo tipo, começando com `\n`, e confira a formatação com o `read_doc`. Os índices são em UTF-16 e mudam a cada inserção: aplique as requisições do fim do documento para o começo, ou leia o Doc de novo entre um lote e outro.
- O Google Docs não guarda os estilos próprios do `.docx` (Texto, Caption, Fonte, Orientacao). Eles viraram formatação direta sobre o NORMAL_TEXT, e só os títulos usam HEADING_1 a HEADING_3. Ao criar um parágrafo, copie a formatação de um do mesmo tipo já no Doc (corpo, legenda, fonte, referência), com `updateParagraphStyle` e `updateTextStyle`, e não invente valores. Nunca mude margens, fontes nem os estilos nomeados.
- Ao preencher uma seção, tire dela as caixas de orientação (as que começam com **ORIENTAÇÃO:** ou **NO VOLEIIN:**, com fundo colorido) e os destaques amarelos dos campos preenchidos.

As convenções do texto continuam as mesmas, porque o verificador depende delas:

```text
1.2 METODOLOGIA DE DESENVOLVIMENTO                                ← título com o número da seção, como no modelo
Quadro 2 – Tecnologias utilizadas no desenvolvimento do VoleiIn   ← legenda acima, com travessão (–)
Fonte: elaborado pelo autor (2026).                               ← fonte abaixo do quadro ou da figura
Figura 5 – Arquitetura do VoleiIn
[Inserir figura: diagrama de arquitetura — descrição do que deve conter]
Fonte: elaborado pelo autor (2026).
```

**Pendências para o autor:** registre-as no Doc de apoio (`rts_voleiin_apoio`, seção 2, na subseção da seção do RTS) e repita-as na resposta. Elas nunca vão para o `rts_voleiin`. Os números novos entram na tabela da seção 1 do mesmo Doc. Exemplos de pendência:

- [a preencher] número de testes pgTAP na data de corte (docs/stacks.md, seção 11);
- referências novas usadas nesta seção: FLUTTER (2026), SUPABASE (2026), a acrescentar nas Referências;
- siglas novas: RLS, FCM, a acrescentar na lista de siglas;
- decisão do orientador: forma de declarar o uso de IA.

## Verificação

O verificador lê o texto do Doc salvo num arquivo `.md` temporário, sempre no scratchpad da sessão e nunca no repositório:

1. Leia o Doc com `read_file_content` (Google Drive).
2. Grave o valor de `fileContent` num `.md` do scratchpad. Se a resposta for grande, ela já vem salva num arquivo JSON: extraia o campo com `python3`.
3. Rode o verificador sobre esse arquivo:

```bash
python3 .claude/skills/tcc-rts/scripts/verificar_rts.py <scratchpad>/rts_voleiin.md
```

O script reconhece o texto do Google Doc pelos links do sumário. Ele tira o sumário, desfaz os escapes do Markdown e trata as caixas **ORIENTAÇÃO:** e **NO VOLEIIN:** como caixas de orientação. Ele também aceita um `.docx`, que pode ser o modelo original ou uma exportação, e textos Markdown nas convenções acima. O destaque amarelo só aparece no `.docx`: no texto do Doc, ele não é conferido.

Ele aponta: campos `[…]` não preenchidos, caixas de orientação esquecidas, numeração de figuras e quadros fora de ordem, ilustração sem "Fonte:" ou sem anúncio no texto, figura sem parágrafo de análise, verbo no futuro, primeira pessoa, frases proibidas, palavras de enchimento, tamanho do resumo e número de palavras-chave, objetivos fora do padrão, siglas sem definição e dados sensíveis (chave, token, referência do projeto Supabase, CPF). Trate os avisos como pistas: decida caso a caso e explique ao autor o que foi corrigido. Enquanto o modelo tiver seções em branco, os erros de campo e de caixa dessas seções são esperados; olhe os da seção que você escreveu. Campos `[Inserir figura: …]` aparecem como erro de propósito: são pendências até a figura existir.

Checklist final (do modelo e da aula do professor):

- [ ] título responde o quê + plataforma + para quem, igual na capa, na folha de rosto e na folha de aprovação;
- [ ] introdução em funil (contexto → problema com dados → justificativa e solução), com citações;
- [ ] objetivo geral em uma frase começando por verbo no infinitivo; 4 a 7 específicos, na ordem das fases;
- [ ] cada tecnologia tem justificativa técnica (e ADR, quando houver);
- [ ] cada diagrama tem anúncio antes e parágrafo de análise depois;
- [ ] cada requisito citado tem ID (RF, RNF, RN) e aparece nos testes;
- [ ] testes informam ferramenta, cenário e resultado medido;
- [ ] presente do indicativo, impessoal, sem futuro;
- [ ] nenhum segredo, referência do projeto Supabase, chave, CPF ou dado pessoal no texto ou nos anexos;
- [ ] resumo com 150 a 500 palavras, parágrafo único; 3 a 5 palavras-chave;
- [ ] toda citação tem referência e toda referência é citada;
- [ ] todas as caixas azuis e verdes e todos os destaques amarelos removidos.

## Arquivos de referência

Leia sob demanda, conforme a tarefa:

- `references/estrutura-secoes.md` — **seção por seção**: conteúdo obrigatório, tamanho, fontes do VoleiIn, modelo de parágrafo e erros comuns. Leia a parte da seção que vai escrever.
- `references/estilo-e-redacao.md` — tom, tempo verbal, vocabulário, frases proibidas, antes/depois e os modelos de parágrafo (ilustração, tecnologia, requisito, teste, considerações).
- `references/abnt-ifpi.md` — formatação, citação autor-data, legendas, quadro × tabela, siglas, alíneas, apêndice × anexo e modelos de referência NBR 6023.
- `references/voleiin.md` — mapa seção → arquivos do repositório, siglas prováveis, decisões em aberto, regras de dados sensíveis e o que o VoleiIn não faz.
