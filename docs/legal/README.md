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

## Estado

| Documento | Estado |
|-----------|--------|
| Termos de Uso | Esqueleto (L1, 08/12/2026). Texto com o responsável |
| Política de Privacidade | Esqueleto (L1, 08/12/2026). Texto com o responsável |
