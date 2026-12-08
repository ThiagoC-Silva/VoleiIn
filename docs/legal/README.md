# Textos legais

> Decisões D10, D11, D14 e D15 (`plano-lancamento.md`, seção 3). Conteúdo mínimo: `plan-docs.md`, 6.1, e `plano-lancamento.md`, 5.1.

O responsável escreve os textos com o Claude, sem advogado (D10, risco aceito no `stacks.md`, seção 14). Os dois arquivos daqui são a fonte; o app e as páginas públicas mostram cópias iguais.

| Documento | Fonte | No app | Na web |
|-----------|-------|--------|--------|
| Termos de Uso (`terms_of_use`) | `docs/legal/terms_of_use.md` | `app/assets/legal/terms_of_use.md`, na `/terms/terms_of_use` (`telas.md`, 5.6) | `voleiin.com.br/termos`, que lê `web/legal/terms_of_use.md` |
| Política de Privacidade (`privacy_policy`) | `docs/legal/privacy_policy.md` | `app/assets/legal/privacy_policy.md`, na `/terms/privacy_policy` | `voleiin.com.br/privacidade`, que lê `web/legal/privacy_policy.md` |

Os nomes dos arquivos são os valores do enum `legal_document` (`modelo-dados.md`, seção 3), como o `:document` da rota.

## Formato (D14)

Markdown simples, que o leitor do app (`app/lib/features/terms/`) e o da página (`web/legal.js`) desenham do mesmo jeito. Só isto:

| Linha | Vira |
|-------|------|
| `# Título` | Título do documento (só a primeira linha) |
| `Versão X.Y · em vigor desde dd/mm/aaaa` | Subtítulo, logo abaixo do título (a terceira linha do arquivo) |
| `## Seção` | Título de seção |
| `### Subseção` | Título de subseção |
| `- item` | Item de lista |
| Linha em branco | Fim do parágrafo ou da lista |
| Qualquer outra linha | Texto do parágrafo; linhas seguidas se juntam num parágrafo só |

Sem negrito, itálico, link, tabela, imagem ou HTML: o leitor mostra esses sinais como texto. Endereço de e-mail ou de site vai escrito por extenso.

**Notas de quem escreve:** linhas que começam com `> ` são orientações do esqueleto, para quem escreve. Elas saem antes da publicação: o teste da seção abaixo recusa arquivo com linha `> ` ou com o marcador `[A ESCREVER]`.

## Versão (D15)

- A versão vigente de cada documento é a de `current_terms_versions()` (`contratos-api.md`, seção 9), hoje `1.0` para os dois. A frase provisória também era a `1.0`, mas a produção é limpa antes da distribuição (D4), e nenhum aceite dela sobrevive.
- **Mudou o texto, sobe a versão.** Correção de digitação que não muda sentido pode ficar na mesma versão; qualquer mudança de conteúdo sobe (`1.1`, `1.2`…) e pede: o arquivo com a versão nova na terceira linha, uma migração que recria `current_terms_versions()` com o valor novo, o seed junto (`setup.md`, seção 8) e um build novo do app. Com a versão nova no servidor, todos aceitam de novo na `/terms` (RF105).
- **Ordem na produção:** primeiro o build do app com o texto novo chega aos testadores, depois a migração da versão, porque o app antigo mostraria o texto antigo pedindo o aceite da versão nova.

## Cópias e teste

- `scripts/sync-legal.sh` copia os dois arquivos de `docs/legal/` para `app/assets/legal/` e `web/legal/`. Rodar depois de cada mudança, no mesmo *commit*.
- Um teste do app (`flutter test`) confere que: as três cópias de cada documento são iguais byte a byte; a terceira linha traz a versão que a última migração de `current_terms_versions()` define; e não sobrou linha `> ` nem `[A ESCREVER]`. Assim, o app e a página nunca mostram versões diferentes.

## Decisões dos textos (08/12/2026)

Escolhas do responsável para a versão 1.0, escrita pelo agente:

| Ponto | Escolha |
|-------|---------|
| Controlador | Thiago Carvalho da Silva, pessoa física. O IFPI, Campus Parnaíba, aparece só como contexto do TCC, com a frase de que não opera o app nem trata os dados: ser dono de direitos sobre o projeto não o torna controlador (LGPD, art. 5º, VI) |
| Encarregado | Não indicado; o `contato@voleiin.com.br` é o canal (Resolução CD/ANPD nº 2/2022, art. 11). O VoleiIn é agente de pequeno porte: pessoa natural (art. 2º) e sem tratamento de alto risco, que pede um critério geral (larga escala ou efeito significativo sobre direitos) além de um específico (art. 4º). A leitura por IA é um critério específico, mas nenhum geral se aplica a um grupo de até 100 pessoas |
| Prazo de resposta | 15 dias, o do art. 19, II, da LGPD, sem usar o prazo em dobro que a Resolução nº 2 permite (art. 14) |
| Foro | Domicílio do usuário |
| Responsabilidade | Limitação moderada, sem afastar os direitos do consumidor |
| Gratuidade | Cobrança ou anúncio no futuro só com versão nova e novo aceite |
| Backup | Citada a falta de cópia de segurança (D12), de forma neutra |
| Vigência | A data em que o primeiro build com os textos vai aos testadores pelo Firebase: antes dela, ninguém aceita os textos, porque a produção é limpa antes da distribuição (D4). O agente preenche na L2 a meta da L4, **17/12/2026**, porque o teste das cópias recusa o `[A ESCREVER]`; se a distribuição atrasar, corrige a data antes do build que vai ao Firebase. Trocar só a data não muda o conteúdo nem sobe a versão |

**Fatos de terceiros**, conferidos pelo agente em 08/12/2026 (rever a cada versão):

| Serviço | O que a Política afirma | Fonte |
|---------|-------------------------|-------|
| Anthropic (Claude API) | Entradas e saídas não treinam modelos e são apagadas em até 30 dias, salvo exigência legal ou violação da política de uso | `privacy.claude.com`, artigos "How long do you store my organization's data?" (01/07/2026) e "Is my data used for model training?" (18/08/2026); Commercial Terms, seção B |
| Firebase Crashlytics | Registros apagados em 90 dias; coleta modelo, sistema, memória, espaço e identificadores da instalação | `firebase.google.com/support/privacy` (16/11/2026) |
| Firebase App Distribution | Nome e e-mail dos testadores, guardados até o pedido de exclusão | A mesma página |
| Resend | Dados da conta, inclusive o conteúdo dos e-mails, guardados nos Estados Unidos | `resend.com/docs/dashboard/domains/regions` e a política de privacidade (27/08/2026) |
| Cloudflare | O contrato do plano grátis não restringe uso comercial; dados guardados principalmente nos Estados Unidos e no Espaço Econômico Europeu | Self-Serve Subscription Agreement (12/09/2025); política de privacidade (04/11/2025) |
| Supabase Auth | A tabela `auth.audit_log_entries` da produção está vazia: o IP fica só nas sessões, apagadas no Sair e na exclusão | Consulta à produção em 08/12/2026 |

**Riscos que ficam** (D10): a transferência internacional cita as garantias contratuais dos serviços, sem conferir a adequação delas às cláusulas-padrão da ANPD; e o texto não teve revisão jurídica.

## Estado

| Documento | Estado |
|-----------|--------|
| Termos de Uso | Versão 1.0 escrita pelo agente e revisada pelo responsável em 08/12/2026. Falta a data de vigência, na L2 |
| Política de Privacidade | Versão 1.0 escrita pelo agente e revisada pelo responsável em 08/12/2026. Falta a data de vigência, na L2 |
