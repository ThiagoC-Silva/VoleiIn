# VoleiIn: fontes, termos e cuidados

Repositório: a raiz do Git onde esta skill está (`.claude/skills/tcc-rts/`); os caminhos abaixo são relativos a ela. Os documentos de `docs/` são a fonte da verdade do projeto e mudam ao longo do tempo: leia sempre a versão atual em vez de confiar neste resumo.

## 1 O que o VoleiIn é (e não é)

App Android para grupos de vôlei de Parnaíba (PI). Organiza jogos e listas de presença, calcula o rateio e as multas ao concluir o jogo e acompanha os pagamentos por Pix entre os participantes, com leitura automática de comprovantes. **O app não processa pagamentos** — não movimenta dinheiro, não integra com banco; registra quem deve a quem e confere comprovantes. Diga isso explicitamente na introdução e na arquitetura, porque a banca vai perguntar.

Pilha: Flutter (Android), Riverpod, `go_router`, `freezed`; Supabase (PostgreSQL, Auth, Storage, Edge Functions em Deno, Realtime), `pg_cron`, `pg_net`; FCM; Claude API; Resend; Cloudflare Pages; GitHub Actions; Crashlytics. Testes com `flutter_test`, pgTAP e Deno test. Versões: `app/pubspec.yaml` e `docs/setup.md` (seção 3).

## 2 Mapa seção do RTS → fontes no repositório

| Seção | Fontes |
|-------|--------|
| 1 Introdução | `CLAUDE.md` (1º parágrafo), `docs/regras-negocio.md` (seção 1, glossário), `docs/requisitos.md` (módulos) |
| 1.2 Metodologia | `docs/plano-implementacao.md`, `docs/trabalho-com-agente.md` (seções 1, 3, 5, 6), `docs/adr/0010-spec-kit.md`, `docs/plano-lancamento.md`, `specs/`, `git log` |
| 2 Tecnologias | `docs/stacks.md` (seções 2 a 10), `docs/adr/`, `app/pubspec.yaml`, `docs/setup.md` (seção 3) |
| 3.1 Requisitos | `docs/requisitos.md`, `docs/requisitos-nao-funcionais.md` (seção 1 = resumo), `docs/regras-negocio.md` |
| 3.1.3 Regras de maior risco | `docs/stacks.md` (seção 11), `docs/testes-referencia.md` (seções 3 a 8) |
| 3.2 Casos de uso | `docs/requisitos.md`, `docs/ui/telas.md`, `docs/regras-negocio.md` (seção 3, papéis), `docs/comprovantes-ia.md` (seção 1) |
| 3.3 Classes | `app/lib/features/*/domain/`, `docs/arquitetura-app.md` (seções 1, 2 e 4) |
| 3.4 Arquitetura | `docs/arquitetura-app.md`, `docs/stacks.md` (seção 4), `docs/contratos-api.md`, `docs/comprovantes-ia.md` (seção 1), `docs/adr/0004-regras-no-servidor.md` |
| 3.5 DER | `docs/modelo-dados.md` (seção 2 = Mermaid; seções 1, 4, 8 e 9), `docs/rls-matriz.md`, `supabase/migrations/` |
| 3.6 Interface | `docs/ui/design-system.md`, `docs/ui/telas.md`, `docs/copy.md`, `docs/adr/0013-modo-escuro-e-visual-do-v0.md` |
| 4.1 Implantação | `docs/setup.md` (seções 9 e 10), `docs/release.md`, `docs/plano-lancamento.md`, `.github/workflows/`, `CLAUDE.md` (Comandos), `docs/adr/0011-um-projeto-supabase.md` |
| 4.2 Testes | `docs/stacks.md` (seção 11), `docs/testes-referencia.md`, `docs/rastreabilidade.md`, `docs/comprovantes-ia.md` (seções 7 e 9), `docs/setup.md` (seção 9, registros de validação), `app/test/`, `supabase/tests/`, `supabase/functions/**/test*` |
| 5 Considerações | `docs/stacks.md` (seção 14, pendências e riscos aceitos), ADRs 0001, 0009 e 0013 (portas abertas), `docs/plano-lancamento.md` |
| Apêndice D | `docs/rastreabilidade.md` |
| Anexo B (NIT) | pasta "Registro de Software - NIT" do autor; Doc de apoio, seção 3 (registro do software) |

Os ADRs (`docs/adr/0001` a `0021`) são a melhor fonte de justificativa: cada um traz contexto, decisão e consequências. Para a seção 2 e o Quadro 8 (decisões de arquitetura), leia o ADR inteiro, não só o título.

## 3 Siglas prováveis

ABNT, ADR, API, CI, CPF (só se necessário), DER, FCM, IA, IFPI, JSON, LGPD, LLM, NIT, PI, Pix (é nome, não sigla), PR, RF, RLS, RN, RNF, SQL, SUAP, SUS (se aplicado), TADS, TCC, TDD, UML, URL, UTC. Mantenha a lista sincronizada com o texto: só entra o que aparece.

Formas por extenso sugeridas: Architecture Decision Record (ADR); Application Programming Interface (API); Continuous Integration (CI); Firebase Cloud Messaging (FCM); Lei Geral de Proteção de Dados Pessoais (LGPD); Large Language Model (LLM); Núcleo de Inovação Tecnológica (NIT); Row Level Security (RLS); Requisito Funcional (RF); Requisito Não Funcional (RNF); Regra de Negócio (RN); System Usability Scale (SUS); Test-Driven Development (TDD); Unified Modeling Language (UML).

## 4 Decisões em aberto (perguntar ao autor, não presumir)

Da primeira página do Doc `rts_voleiin` ("Decisões a tomar antes de escrever"):
- **data de corte do escopo** — também a "data final do desenvolvimento" do formulário do NIT; todos os números de testes e o estado das fatias devem se referir a ela;
- ~~levantamento de requisitos e questionário com jogadores~~ — **decidido em 18/12/2026:** sem questionário. Os requisitos vieram da observação participante do autor, que é só jogador, num grupo de vôlei de Parnaíba; o tamanho do grupo e o período estão no Doc de apoio (seção 1 e pendências da 3.1). A v0 não entra na 3.1. O Apêndice A do questionário saiu, e os apêndices passaram a ser A a E;
- se haverá **teste de usabilidade (SUS)** com usuários reais (Apêndice E);
- quais **diagramas** produzir (casos de uso, classes, arquitetura e implantação; o DER já existe);
- como declarar o **uso de IA** no desenvolvimento (seção 1.2), combinado com o orientador;
- **prioridade** dos requisitos (os documentos não definem);
- se as declarações entram como **anexo ou apêndice**;
- **título** final.

Contexto de prazo (Doc de apoio `rts_voleiin_apoio`, seção 3): defesa no começo de janeiro de 2027, até 30 minutos + 30 de arguição; a versão final vai ao orientador e à banca até 15 dias antes.

Sobre pesquisa com pessoas: o Doc de apoio (`rts_voleiin_apoio`, seção 3) registra a decisão de 08/12/2026 de não usar dados dos testadores, para não depender do Comitê de Ética (CEP/IFPI). Isso **não** muda o formato do documento: o Apêndice E (SUS) continua no modelo e só o autor decide se fica. O questionário de levantamento saiu por decisão do autor (18/12/2026). Se o SUS entrar, lembre-o de confirmar com o orientador se ele precisa passar pelo CEP. A Resolução CNS nº 510/2016, art. 1º, parágrafo único, inciso I, dispensa a "pesquisa de opinião pública com participantes não identificados".

Quando uma dessas decisões afetar o texto e ainda não tiver sido tomada, escreva a versão mais provável, marque o trecho com `[decisão pendente: …]` e liste a pendência — não trave a redação inteira por causa dela.

## 5 Dados sensíveis — nunca no texto, nas figuras ou nos anexos

- referência/ID do projeto Supabase, URLs `*.supabase.co`, chaves (`anon`, `service_role`, publishable), `INTERNAL_FUNCTION_KEY`, chave da Claude API (`sk-ant-…`), conta de serviço do FCM, tokens JWT (`eyJ…`), segredos do GitHub e do Vault;
- impressões digitais SHA da chave de assinatura, conteúdo do `assetlinks.json`;
- CPF, RG, data de nascimento, endereço, telefone e e-mail pessoal (o do autor e de terceiros) — inclusive nos prints de telas e nos comprovantes de Pix usados como exemplo (os comprovantes do conjunto fixo CF01–CF26 só entram se forem fictícios ou anonimizados);
- nomes reais de jogadores em capturas de tela: use os dados do seed de demonstração.

Nomes de variáveis de ambiente podem aparecer (ex.: `SUPABASE_URL`), mas nunca seus valores. O domínio público `voleiin.com.br` e o endereço do repositório (se público) podem aparecer.

## 6 Termos que exigem cuidado

- **"Determinístico"** na leitura de comprovantes: a IA só **extrai** os dados; a **conferência** com o valor a pagar é feita por código (RN88; `docs/comprovantes-ia.md`, seção 5). Não escreva que "a IA valida o pagamento".
- **"Tempo real"**: refere-se ao Supabase Realtime (atualização da interface), não a processamento de pagamento.
- **"Conclusão automática"**: feita pelo `pg_cron` no servidor, no horário de Fortaleza (ADR 0007, fuso único).
- **"Admin"**: há admin do grupo e admin do jogo, com poderes diferentes (RN15). Sempre qualificar.
- **"Usuário"**: prefira o papel (participante, recebedor, admin do jogo) quando o papel importa.
- **"Fatia"**: incremento vertical (banco + servidor + app + testes) de uma funcionalidade; defina na 1.2.
- **Agente de IA**: "agente de programação Claude Code"; o papel do autor (decide regras, aprova, revisa, testa) vem sempre junto.
