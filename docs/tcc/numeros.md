# Números citados no RTS

Cada número que entra no texto do RTS, com a data em que foi levantado, a origem (comando ou arquivo) e a seção que o usa. Conferir todos de novo na data de corte do escopo, antes da banca.

| Número | Valor | Data | Origem | Seção do RTS |
|--------|-------|------|--------|--------------|
| Requisitos funcionais | 108 (RF01 a RF108) | 11/12/2026 | `grep -c "^| RF[0-9]" docs/requisitos.md`; total da tabela da seção 1 de `docs/plano-implementacao.md` | 1.2, 3.1.1 |
| Regras de negócio | 95 (IDs de RN01 a RN115) | 11/12/2026 | `grep -c "^| RN[0-9]" docs/regras-negocio.md`; total de `docs/plano-implementacao.md`, seção 1 | 1.2, 3.1.3 |
| Requisitos não funcionais | 11 (RNF01 a RNF11) | 11/12/2026 | `docs/requisitos-nao-funcionais.md`, seção 1 | 3.1.2 |
| RFs e RNs das fatias 4 e 5 | 52 RFs (27 + 25) e 61 RNs (34 + 27) | 11/12/2026 | `docs/plano-implementacao.md`, seção 1 | 1.2 |
| ADRs | 21 (0001 a 0021) | 11/12/2026 | `ls docs/adr/00*.md` | 1.2 |
| Primeiro *commit* | 09/11/2026 | 11/12/2026 | `git log --reverse --format=%ad --date=short \| head -1` | 1.2 |
| Primeiras decisões (ADRs 0001 a 0010) | 06/11/2026 | 11/12/2026 | campo Data dos ADRs | 1.2 |
| Conclusão das fatias | 1: 12/11; 2: 13/11; 3: 16/11; 4: 18/11; 5: 24/11; 6: 30/11; 7: 02/12; 8: 03/12/2026 | 11/12/2026 | `CLAUDE.md` (Estado atual) e o *merge* do PR #1 (fatia 1) | 1.2, Quadro 1 |
| Sessões de lançamento | L1 a L3 feitas até 09/12/2026 | 11/12/2026 | `docs/plano-lancamento.md`, seção 7.1 | Quadro 1 |
| Flutter e Dart | 3.47.7 e 3.13.5 (texto: 3.47 e 3.13) | 11/12/2026 | `flutter --version`; `docs/setup.md`, seção 3 | 2.1, Quadro 2 |
| Versões das bibliotecas | flutter_riverpod 3.5.0; go_router 18.1.4; app_links 7.2.2; freezed 4.0.3; json_serializable 6.15.2; intl 0.20.3; timezone 0.11.2; supabase_flutter 2.18.3; firebase_messaging 17.1.0; flutter_local_notifications 23.0.4; firebase_crashlytics 6.1.0 | 11/12/2026 | `app/pubspec.lock` | 2.1, Quadro 2 |
| PostgreSQL | 17 | 11/12/2026 | `supabase/config.toml` (`major_version`) | 2.2, Quadro 2 |
| Supabase CLI | 2.122.1 | 11/12/2026 | `.github/workflows/ci.yml`; `docs/setup.md`, seção 3 | 2.4, Quadro 2 |
| Deno | 2 (CI: `v2.x`) | 11/12/2026 | `.github/workflows/ci.yml` | 2.4, Quadro 2 |
| Spec Kit | 1.4 ou superior | 11/12/2026 | `docs/setup.md`, seção 3 | Quadro 2 |
| Edge Functions | 4 | 11/12/2026 | `ls supabase/functions` (sem `_shared` e `_tests`) | 2.2 |
| Medição da Claude API | Haiku 5.5: 0 aprovações indevidas (CF11 a CF24) e 1 de 10 válidos em análise (CF09) nas três execuções; tempo mediano 1,8 s; custo médio US$ 0,00057 por leitura | 25/11/2026 | `docs/comprovantes-ia.md`, seção 9 (`deno task receipts:live`) | 2.3 |
| Conjunto fixo de comprovantes | 26 (CF01 a CF26); 14 que devem ir para análise (CF11 a CF24); 10 válidos (CF01 a CF10) | 11/12/2026 | `docs/comprovantes-ia.md`, seção 7 | 2.3 |
| Resend, plano gratuito | 3.000 e-mails por mês e 100 por dia | 06/11/2026 | `docs/requisitos-nao-funcionais.md`, seção 9 | 2.3 |
| Metas do RNF04 | 3 s, 2 s e 30 s, em 9 de cada 10 medições | 06/11/2026 | `docs/requisitos-nao-funcionais.md`, seção 4 | 3.1.2, Quadro 5 |
