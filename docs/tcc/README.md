# TCC: banca do VoleiIn

> Estrutura da sessão L1 (08/12/2026). O conteúdo é escrito na sessão **Banca** (*branch* `tcc/banca`), depois da L4 (`plano-lancamento.md`, seções 6 e 7). Apresentação no começo de janeiro de 2027.

A banca vê três coisas: a **demonstração**, a **documentação técnica** e o **registro do software**. Esta pasta reúne o material, **sem copiar** os documentos de `docs/`: cada arquivo resume e aponta para a fonte, que continua valendo. O formato final (ABNT, modelo da instituição) fica com o responsável.

## Arquivos

| Arquivo | Conteúdo | Quem | Estado |
|---------|----------|------|--------|
| `demonstracao.md` | Roteiro de 10 a 15 minutos, passo a passo, com as contas de demonstração, o que dizer em cada tela e o plano B (vídeo de reserva) | A, ensaiado pelo R | A escrever |
| `documentacao-tecnica.md` | O texto técnico, nas seções abaixo | A, revisado pelo R | A escrever |
| `registro-software.md` | O pedido de registro: *tag*, resumo *hash* do código-fonte e lista de arquivos | A gera o *hash*, R faz o pedido | A escrever |
| `numeros.md` | Os números citados na documentação, com a data e o comando que os gerou, para conferir antes da banca | A | A escrever |

## Documentação técnica: seções e fontes

| Seção | Fontes em `docs/` |
|-------|-------------------|
| 1. Visão geral: o problema dos grupos de vôlei, o que o app faz e o que não faz (não processa pagamentos) | `requisitos.md`, `regras-negocio.md` (glossário) |
| 2. Arquitetura: app Flutter, Supabase (Postgres, Auth, Storage, Edge Functions, Realtime), `pg_cron`, FCM, Claude API, Resend e Cloudflare, com um diagrama | `stacks.md`, `arquitetura-app.md`, ADRs 0001 a 0021 |
| 3. Modelo de dados | `modelo-dados.md` |
| 4. Regras de maior risco: rateio e arredondamento em centavos, multas, concorrência das vagas, troca de recebedor, leitura e conferência de comprovantes | `regras-negocio.md`, `testes-referencia.md`, `comprovantes-ia.md`, ADRs 0003 a 0005 |
| 5. Segurança e LGPD: RLS por tabela, funções no servidor, segredos, anonimização na exclusão, retenção dos comprovantes | `rls-matriz.md`, `stacks.md` (12 e 13), `docs/legal/`, ADRs 0006 e 0015 |
| 6. Estratégia de testes, com os números: testes por nível (unitário, widget, pgTAP, Deno, integração), cenários de referência, testes manuais M01 a M14 | `testes-referencia.md`, `setup.md` (seção 9), `numeros.md` |
| 7. Processo: fatias verticais, Spec Kit, trabalho com o agente, definição de pronto, CI | `plano-implementacao.md`, `trabalho-com-agente.md`, `specs/`, ADR 0010 |
| 8. Resultados medidos: RNF04 (tempos no 4G), custo por leitura da Claude API, M09 com comprovantes reais, uso do plano grátis | `requisitos-nao-funcionais.md`, `comprovantes-ia.md` (9 e 10), `setup.md` (9.13 e o registro da L4) |
| 9. Limitações e próximos passos: só Android, sem uso sem internet, sem backup, teste fechado e Google Play | `plano-lancamento.md`, `stacks.md` (seção 14) |

## Dados de demonstração

Duas contas, um grupo, um jogo aberto com lista e espera, um jogo concluído com valores Pendente, Pago e Em análise e um comprovante lido, na produção, criados pelas funções do servidor na sessão L3 (`plano-lancamento.md`, seção 6). As credenciais ficam com o responsável, fora do repositório. A mesma conta serve depois à revisão da Google Play.
