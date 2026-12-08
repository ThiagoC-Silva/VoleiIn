# TCC: banca do VoleiIn

> Estrutura da sessão L1 (08/12/2026), ajustada ao PPC do curso no mesmo dia. O conteúdo é escrito na sessão **Banca** (*branch* `tcc/banca`), depois da L4 (`plano-lancamento.md`, seções 6 e 7). Apresentação no começo de janeiro de 2027.

## O que o PPC pede

Fonte: Projeto Pedagógico do Curso Superior de Tecnologia em Análise e Desenvolvimento de Sistemas do IFPI, Campus Parnaíba (setembro de 2024), seções 2.13, 2.14 e 2.20. O PDF fica só na máquina do responsável, em `docs/tcc/`, fora do Git.

- **Formato:** monografia, artigo científico ou **Relatório Técnico de Software (RTS)**. O VoleiIn segue o RTS, que tem roteiro fixo (abaixo). Monografia segue o manual de trabalhos acadêmicos do IFPI.
- **Prazos:** a versão final vai ao orientador e à banca **até 15 dias antes da defesa**. A defesa é pública, com **até 30 minutos** de apresentação e até 30 de arguição. O documento final, com as mudanças pedidas pela banca, sai **em até 30 dias** para o orientador e o professor da disciplina, que o mandam à biblioteca.
- **Banca:** o orientador (e/ou coorientador) e mais dois professores. Nota = (50 × orientador + 25 × membro 2 + 25 × membro 3) / 100.
- **Anexos obrigatórios do RTS:** declaração de entrega do código-fonte à coordenação do curso e declaração de submissão do software ao Núcleo de Inovação Tecnológica (NIT) da Reitoria.
- **Comitê de Ética (CEP/IFPI):** pesquisa com seres humanos passa pelo CEP, pela Plataforma Brasil. A documentação usa só medições do responsável e métricas do sistema, sem questionário ou dado dos testadores (`plano-lancamento.md`, seção 6, decisão do responsável de 08/12/2026).

## Arquivos

| Arquivo | Conteúdo | Quem | Estado |
|---------|----------|------|--------|
| `rts.md` | O Relatório Técnico de Software, nas seções abaixo | A, revisado pelo R | A escrever |
| `demonstracao.md` | Roteiro da apresentação em até 30 minutos, com as contas de demonstração, o que dizer em cada tela e o plano B (vídeo de reserva) | A, ensaiado pelo R | A escrever |
| `registro-software.md` | O que vai à coordenação e ao NIT: *tag*, resumo *hash* do código-fonte e lista de arquivos | A gera o *hash*, R entrega | A escrever |
| `numeros.md` | Os números citados no RTS, com a data e o comando que os gerou, para conferir antes da banca | A | A escrever |

## RTS: seções do PPC e fontes

O RTS resume e aponta para os documentos de `docs/`, sem copiá-los. Os diagramas que o PPC pede e que ainda não existem (casos de uso e classes) são gerados na sessão Banca a partir dos RFs e do código.

| Seção do PPC | Conteúdo | Fontes |
|--------------|----------|--------|
| Capa | Título, autor, matrícula, orientador, coorientador (opcional), data, local (Parnaíba, PI) | R |
| 1.0 Introdução; 1.1 Objetivos (geral e específicos) | O problema dos grupos de vôlei, o que o app faz e o que não faz (não processa pagamentos) | `requisitos.md`, `regras-negocio.md` (glossário) |
| 2.0 Tecnologias envolvidas | Flutter, Riverpod, Supabase (Postgres, Auth, Storage, Edge Functions, Realtime), `pg_cron`, FCM, Claude API, Resend, Cloudflare, Crashlytics, GitHub Actions | `stacks.md`, ADRs |
| 3.1 Levantamento de requisitos | RFs, RNs e RNFs, com a rastreabilidade | `requisitos.md`, `regras-negocio.md`, `requisitos-nao-funcionais.md`, `rastreabilidade.md` |
| 3.2 Diagramas de casos de uso | Atores (participante, admin, recebedor, sistema agendado) e casos por fatia | A gerar, dos RFs |
| 3.3 Diagramas de classe | Modelos do domínio do app (`freezed`) | A gerar, de `app/lib/features/*/domain/` |
| 3.4 Arquitetura do sistema | App, servidor e serviços, regras no servidor, RLS, Edge Functions e o push pelo `pg_net` | `arquitetura-app.md`, `stacks.md`, ADRs 0004, 0015, 0019, 0020 |
| 3.5 Diagrama entidade-relacionamento | As tabelas e os relacionamentos | `modelo-dados.md` |
| 3.6 Interface | As telas principais, com os PNGs de referência e capturas do app | `docs/ui/telas.md`, `docs/ui/referencias/` |
| 4.1 Implantação | Ambientes, produção, migrações com ensaio, distribuição pelo Firebase | `setup.md`, `release.md` |
| 4.2 Testes | Testes por nível (unitário, widget, pgTAP, Deno, integração), cenários de referência, M01 a M14, RNF04 | `testes-referencia.md`, `setup.md` (seção 9), `numeros.md` |
| 5.0 Considerações finais | Resultados (RNF04, custo por leitura da Claude API, M09), o processo com o agente e o Spec Kit, limitações (só Android, sem uso sem internet, sem backup) e próximos passos (Google Play) | `comprovantes-ia.md` (9 e 10), `trabalho-com-agente.md`, `plano-lancamento.md` |
| 6.0 Referências (opcional) | Documentação das tecnologias e a LGPD | — |
| 7.0 Anexos | 7.1 Declaração de entrega do código-fonte à coordenação; 7.2 Declaração de submissão ao NIT | R |

## Dados de demonstração

Duas contas, um grupo, um jogo aberto com lista e espera, um jogo concluído com valores Pendente, Pago e Em análise e um comprovante lido, na produção, criados pelas funções do servidor na sessão L3 (`plano-lancamento.md`, seção 6). As credenciais ficam com o responsável, fora do repositório. A mesma conta serve depois à revisão da Google Play.
