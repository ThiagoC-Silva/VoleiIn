# Rastreabilidade

Liga cada requisito funcional (RF) às regras (RN), à fatia, ao banco, às telas, aos testes e ao status (`plan-docs.md`, seção 5.4). Serve para responder "o que ainda não tem teste?".

- **Fonte:** os RFs vêm de `requisitos.md`, a fatia de `plano-implementacao.md` e as RNs da última coluna de `regras-negocio.md`. Os IDs de teste são os cenários de `testes-referencia.md`.
- **Preenchimento:** banco, telas e testes entram ao fechar cada fatia. As fatias ainda não feitas têm só RN e fatia.
- **Status:** *Pendente*; *Em andamento*, com parte do RF feita e testada numa etapa da fatia e o resto numa etapa seguinte; *Feito no local*, com os testes automáticos verdes e o fluxo conferido no emulador; *Falta Mxx*, à espera da conferência manual; *Concluído*, depois da conferência na produção (M03 e M04, na fatia 2).
- **Critério** (`plan-docs.md`, 5.4): nenhum RF sem fatia; nenhum RF concluído sem teste.

A fatia 1 (Fundação) não tem RF: ela entrega o schema, o RLS e o CI, cobertos por `supabase/tests/database/` e pelas seções 1 a 8 de `testes-referencia.md`.

**Fatia 2, em 13/11/2026:** RFs com testes automáticos verdes e L06 a L11 nas APIs 29 e 36. M01 e M02 conferidos no celular contra o Supabase local, e M03 e M04 na produção, em 13/11/2026. Os 16 RFs da fatia estão concluídos.

**Fatia 3, em 16/11/2026:** RFs com testes automáticos verdes e L12 a L14 nas APIs 29 e 36, com as migrações e a `preview-invite` na produção. M05 conferido no celular, com o build da produção, em 16/11/2026. Os 12 RFs da fatia estão concluídos. RF15 e RF16 cobrem o código de convite: abrir o convite por link fica para a fatia 8 (`plano-implementacao.md`). RF22 e RF102, os efeitos da saída do grupo sobre os jogos, ficam para a fatia 4.

**Fatia 4, etapa A, em 17/11/2026:** criar, ver e editar o jogo, entrar na lista e na espera. Testes automáticos verdes e L15 (sem o cancelamento) nas APIs 29 e 36, com as 4 migrações na produção. M06 conferido no celular, com o build da produção, em 17/11/2026, no Wi-Fi em vez do 4G (`specs/003-jogo-etapa-a/tasks.md`). Os RFs da etapa ficam *Em andamento* até a etapa C, que fecha a fatia com a saída, a espera, o cancelamento e os efeitos da saída do grupo (RF22, RF102).

**Fatia 4, em 18/11/2026:** etapas B (saídas, remoção e espera) e C (admins do jogo, cancelamento, saída do grupo com jogos e telefone visível) com testes automáticos verdes e L15 a L19 nas APIs 29 e 36, e as migrações das três etapas na produção (`setup.md`, 9.6 a 9.8). M07 conferido no celular em 18/11/2026: **Abrir no Maps** com o build da produção, e **Ligar** e **WhatsApp** com o build do Supabase local (`env/device.json`), porque a produção só tem uma conta e o próprio perfil não abre pela interface. Os 27 RFs da fatia estão concluídos.

**Fatia 5, etapa A, em 18/11/2026:** conclusão manual e automática e rateio. Testes automáticos verdes e L20 nas APIs 29 e 36, com as 2 migrações na produção (`setup.md`, 9.9). Os RFs da etapa ficam *Em andamento* até a etapa C, que fecha a fatia: as faltas, as multas e as isenções (RF60 a RF63, RF69, RF70) entram na etapa B, e a troca de recebedor (RF33) e as Cobranças (RF75, RF76) na etapa C. O RF42 espera o M08 na produção.

**Fatia 5, etapa B, em 18/11/2026:** faltas, multas e isenções, automática e manual, e o histórico da pessoa no jogo. Testes automáticos verdes e L21 nas APIs 29 e 36, com a migração `create_waive_penalty` na produção (`setup.md`, 9.10). Os RFs da etapa (RF56 a RF65, RF69, RF70) ficam *Em andamento* até a etapa C, que fecha a fatia.

**Fatia 5, em 24/11/2026:** etapa C (troca de recebedor e Cobranças) com testes automáticos verdes e L22 nas APIs 29 e 36, e as migrações das três etapas na produção (`setup.md`, 9.9 a 9.11). M08 conferido no banco da produção em 24/11/2026. Os 25 RFs da fatia estão concluídos.

**Fatia 6, etapa B, sessão 2 (servidor), em 25/11/2026:** `record_receipt`, `review_receipt`, a leitura de `receipts`, o bucket e a Edge Function `process-receipt`, com o conjunto fixo CF01 a CF26 e a medição com a API real, que escolheu o `claude-haiku-5-5` (`comprovantes-ia.md`, seção 9). RF78 a RF83 e RF86 ficam *Em andamento* até as telas (sessão 3) e a validação (sessão 4).

**Fatia 6, etapa B, sessão 3 (app), em 26/11/2026:** Enviar comprovante, Comprovante, **Para conferir** em Cobranças e **Conferir comprovante** no Rateio, com U14, S77 a S85, S88, S89 e E15 verdes. L24 e L25 escritos, para rodar na sessão 4.

**Fatia 6, etapa B, em 29/11/2026:** L24 e L25 nas APIs 29 e 36, as 2 migrações e a `process-receipt` na produção (`setup.md`, 9.13) e o M09 no celular do responsável, com a API real: três comprovantes de bancos diferentes lidos como estão no arquivo, em até 7,8 s cada. RF77 a RF83 e RF86 ficam *Em andamento* até a etapa C, que fecha a fatia.

**Fatia 6, em 30/11/2026:** etapa C (limpeza do Storage e exclusão de conta) com testes automáticos verdes e L26 nas APIs 29 e 36, as 2 migrações, os segredos e a `storage-cleanup` na produção (`setup.md`, 9.14), com o caminho `pg_cron` → `pg_net` → função conferido na produção. M10 conferido no celular do responsável em 30/11/2026, com o build da produção. Os 12 RFs da fatia estão concluídos.

**Fatia 6, etapa A, em 25/11/2026:** valor a pagar com a chave Pix, marcar como pago e reverter. Testes automáticos verdes e L23 nas APIs 29 e 36, com a migração `create_manual_payment` na produção (`setup.md`, 9.12). RF84 e RF85 ficam *Em andamento* até a etapa C, que fecha a fatia.

**Fatia 7, etapa A, sessões 2 e 3, em 30/11/2026:** no servidor, os textos finais, a preferência por categoria, o pedido de push pelo `pg_net`, `register_device_token`, um aviso por pessoa na conclusão e na troca e a `send-push` com o dublê do FCM; no app, o sino, Notificações, as preferências, a permissão, o registro do token e a abertura da rota, com U16, S90 a S94, S96 e S97 verdes e L27 e L28 verdes na API 36 (`specs/012-notificacoes-etapa-a/tasks.md`). RF88, RF89, RF90, RF91, RF95, RF97, RF98, RF99 e RF104 ficam *Em andamento* até a sessão 4 (API 29, produção e M11); os lembretes e a cobrança diária (RF92 a RF94, RF96) e a lista em texto (RF100) são da etapa B.

**Fatia 7, etapa A, em 01/12/2026:** L27 e L28 nas APIs 29 e 36, as 2 migrações e a `send-push` na produção (`setup.md`, 9.15), com o caminho `pg_net` → `send-push` → FCM conferido, e o M11 no celular do responsável, com o build da produção. Os RFs da etapa A ficam *Em andamento* até a etapa B, que fecha a fatia.

**Fatia 7, etapa B, sessão 2 (servidor), em 01/12/2026:** `send_game_reminders` e `send_charge_reminders`, com o log e as três tarefas do `pg_cron`, com LM01 a LM10, CB01 a CB03, C19 e o B06d verdes (`specs/013-notificacoes-etapa-b/tasks.md`). RF92 a RF94 e RF96 ficam *Em andamento* até a sessão 4 (produção e M12); a lista em texto (RF100) é da sessão 3.

**Fatia 7, etapa B, sessão 3 (app), em 01/12/2026:** o botão de compartilhar a lista no detalhe do jogo, com `buildShareListText`, e U17, S95 e o botão no S96 e no S97 verdes; o L29 escrito, para a sessão 4 (`specs/013-notificacoes-etapa-b/tasks.md`). RF100 fica *Em andamento* até o L29 nas APIs 29 e 36 e o M12.

**Fatia 7, etapa B, sessão 4 (validação), em 01/12/2026:** L29 nas APIs 29 e 36 e a migração `create_scheduled_notifications` na produção, com o ensaio (`setup.md`, 9.16): as três tarefas do `pg_cron` já rodam lá. RF92 a RF94, RF96 e RF100 ficam *Em andamento* até o M12, que depende do celular do responsável.

**Fatia 7, em 02/12/2026:** etapa B (lembretes, cobrança diária e lista em texto) com testes automáticos verdes e L29 nas APIs 29 e 36, e as migrações das duas etapas e a `send-push` na produção (`setup.md`, 9.15 e 9.16), com as três tarefas novas do `pg_cron` rodando lá. M12 conferido no celular do responsável em 02/12/2026, com o build da produção: a lista no WhatsApp, os dois lembretes, as duas conclusões e a cobrança das 20:00, com o push (`specs/013-notificacoes-etapa-b/tasks.md`, T012). Os 14 RFs da fatia estão concluídos.

**Fatia 8, sessão 2 (servidor), em 02/12/2026:** `games.invite_code` fora do `select` de `authenticated`, `get_game_invite`, `regenerate_game_invite`, a ordem de acesso de `join_game` e `join_waitlist` com o código e `kind: game` na `preview-invite`, com CV01 a CV16, C20, Q05, Q08 a Q13, RT01, B04 e B06 verdes (`specs/014-convites/tasks.md`). RF43 e RF48 ficam *Em andamento* até a sessão 4 (produção e M13).

**Fatia 8, sessão 3 (app e página de convite), em 03/12/2026:** o `app_links`, as rotas `/g/:code` e `/j/:code`, a prévia do convite de jogo, a sheet Convite do jogo, o link no convite do grupo, a retomada depois do login e a pasta `web/`, com U18 a U20, S98 a S104 e WP01 a WP05 verdes e o L30 a L32 escritos (`specs/014-convites/tasks.md`).

**Fatia 8, sessão 4 (validação), em 03/12/2026:** o Cloudflare Pages com `convite.voleiin.com.br`, L30 a L32 nas APIs 29 e 36, o ensaio, as 2 migrações na produção, o deploy da `preview-invite` e o M13 no celular (`setup.md`, 9.17). RF43 e RF48 concluídos. **A fatia 8 está concluída.**

| RF | Fatia | RN | Banco e serviços | Telas | Testes | Status |
|----|-------|----|------------------|-------|--------|--------|
| RF01 | 2 | — | Auth; `profiles`, `profile_private` (`on_auth_user_confirmed`) | `/signup` | S01, S02, L08 | Concluído |
| RF02 | 2 | — | Auth, código de 6 dígitos (ADR 0017, ADR 0018) | `/confirm-email` | S03 a S06, L08 | Concluído |
| RF03 | 2 | — | Auth, Google | `/login` | S07, M01 | Concluído |
| RF04 | 2 | — | Auth | `/login` | L01 a L03, L06 | Concluído |
| RF05 | 2 | — | Auth (sessão persistida) | Roteador | S10, L06 | Concluído |
| RF06 | 2 | — | Auth, código de recuperação | `/forgot-password` | S08, L09 | Concluído |
| RF07 | 2 | — | Auth | `/profile` | L07 | Concluído |
| RF08 | 2 | RN100 | `profiles.nickname`, `display_name` | `/profile/edit`, `/profile` | P02, S17, L10 | Concluído |
| RF09 | 2 | RN106 | `profiles.photo_path`; Storage `avatars` | `/profile/edit` | P05, P15, P16, A01 a A06, S12 | Concluído |
| RF10 | 2 | RN101 | `profile_private.phone`, `phone_visible` | `/profile/edit` | P08, S12, U03, U04, L10 | Concluído |
| RF11 | 2 | RN102, RN105 | `profile_private.pix_key_type`, `pix_key`; `private.is_valid_cpf`, `private.is_valid_cnpj` | `/profile/pix` | X01 a X14, U01, U02, U05, U06, S13 | Concluído |
| RF12 | 2 | RN105 | `profiles`, `profile_private`; `profile_private_guard_pix_key_removal` | `/profile/edit`, `/profile/pix` | P01 a P09, N01 a N09, S12, S13, L10 | Concluído |
| RF13 | 6 | RN65, RN103, RN104 | `delete_account`, `require_uid`, `change_receiver` | `/profile`, `/profile/delete` | EX01 a EX12, RS10, C17, S86, S87, E17, L26, M10 | Concluído |
| RF14 | 3 | RN10, RN106 | `groups`, `group_members`; `create_group`; Storage `avatars` (`groups/<id>/`) | `/groups/new` | G01 a G03, S20, S21, L13 | Concluído |
| RF15 | 3 | RN11 | `groups.invite_code`; `regenerate_group_invite`, `invalidate_group_invite` | Sheet do convite em `/groups/:groupId` | G07 a G10, S27, S28, L13, M05 | Concluído |
| RF16 | 3 | RN12 | `group_join_requests`; `request_group_join`; Edge Function `preview-invite` | `/groups/join` | G11 a G14, Q01 a Q07, C13, S22 a S24, L12 | Concluído |
| RF17 | 3 | RN12, RN107 | `group_join_requests`; `decide_join_request`; leitura do perfil de quem pediu (RN107, exceção 2) | `/groups/:groupId/requests` | G15 a G18, C15, S32, L12 | Concluído |
| RF18 | 3 | RN106 | `update_group`; Storage `avatars` (`groups/<id>/`) | `/groups/:groupId/edit` | G04 a G06, A07, A08, A12, A13, S33 | Concluído |
| RF19 | 3 | RN107 | `group_members`; leitura de `profiles` por `private.shares_context` | `/groups/:groupId/members`, `/people/:userId` | K02, K07, S29, S30, S34, L12 | Concluído |
| RF20 | 3 | RN14 | `remove_group_member` | `/groups/:groupId/members` | G27 a G29, S31 | Concluído |
| RF21 | 3 | RN14 | `leave_group` | `/groups/:groupId` | G23, G26, K03, S26, L12 | Concluído |
| RF22 | 4 | RN14, RN16, RN65 | `leave_group`, `remove_group_member` (retirada das listas e de `game_admins`) | `/groups/:groupId`, `/groups/:groupId/members` | H01 a H03, H07, H08, H10, C16, S56, L19 | Concluído |
| RF23 | 3 | RN10 | `set_group_role` | `/groups/:groupId/members` | G19, G21, G22, S29, S31, L14 | Concluído |
| RF24 | 3 | RN13 | `set_group_role`, `leave_group`; invariante de admin da fatia 1 | `/groups/:groupId`, `/groups/:groupId/members` | G20, G24, G25, S26, S31 | Concluído |
| RF25 | 3 | — | `group_members`; leitura de `groups` pelo membro | `/groups` | K01, S18, S19 | Concluído |
| RF26 | 4 | RN06, RN15, RN20, RN21, RN23 | `games`; `create_game` | `/games/new`, `/groups/:groupId` | J01, J02, J05 a J08, S39 a S41, L15 | Concluído |
| RF27 | 4 | RN20 | `create_game` (sem rascunho) | `/games/new` | J01, J02, J05 a J08, S39 a S41, L15 | Concluído |
| RF28 | 4 | RN23 | `games.location_name`, `maps_url` | `/games/new`, `/games/:gameId` | J01, J02, J05 a J08, S39 a S41, L15 | Concluído |
| RF29 | 4 | RN05, RN24 | `games.total_cents`; estimativa no app (RN05) | `/games/new` | J07, U09, U11, S41 | Concluído |
| RF30 | 4 | RN23 | `games.starts_at`, `ends_at`, `cancellation_deadline` | `/games/new` | J01, J02, J05 a J08, S39 a S41, L15 | Concluído |
| RF31 | 4 | RN21, RN28 | `game_admins` (criador) | `/games/new` | J01, J04, S38 | Concluído |
| RF32 | 4 | RN22, RN28 | `games.receiver_id` | `/games/new` | J01, J04, S38 | Concluído |
| RF33 | 5 | RN29, RN30, RN31, RN94, RN115 | `change_receiver`; `receiver_changes` | `/games/:gameId` (Trocar recebedor) | V01 a V11, Z10 a Z15, Y04, S72, S73, L22 | Concluído |
| RF34 | 4 | RN15, RN25, RN27 | `add_game_admin`, `remove_game_admin`; `game_admins` | `/games/:gameId/admins` | J17 a J21, S54, L18 | Concluído |
| RF35 | 4 | RN16, RN25, RN26 | `remove_game_admin` (último admin) | `/games/:gameId/admins` | J17 a J21, S54, L18 | Concluído |
| RF36 | 4 | RN33, RN34, RN35 | `update_game` | `/games/:gameId/edit` | J09 a J13, S53 | Concluído |
| RF37 | 4 | RN40 | `games.slot_limit`; `game_limit_history` | `/games/new` | J03, O01, O02, O20, O21 | Concluído |
| RF38 | 4 | RN41, RN42 | `join_game` (limite) | `/games/:gameId` | J03, O01, O02, O20, O21 | Concluído |
| RF39 | 4 | RN43 | `cancel_game`; evento `game_cancelled` | `/games/:gameId` | J14 a J16, C07, S54, L15 | Concluído |
| RF40 | 5 | RN34, RN36, RN44, RN46, RN47, RN70 | `preview_complete_game`, `complete_game` | `/games/:gameId`, `/games/:gameId/complete` | T11, T12, Z01 a Z04, Z06, S62, S63, S66, L20 | Concluído |
| RF41 | 5 | RN34, RN48, RN74 | `preview_complete_game` (`owe`, valor por conta do recebedor) | `/games/:gameId/complete` | R04, R06, U13, S63 a S65, L20 | Concluído |
| RF42 | 5 | RN45, RN46, RN49 | `auto_complete_due_games` no `pg_cron`, a cada 5 min | — | T13 a T15, F03, F04, Z05, Z07, C08, M08 | Concluído |
| RF43 | 8 | RN55 | `get_game_invite`, `regenerate_game_invite`; `games.invite_code` fora da leitura de `authenticated` | `/games/:gameId` (sheet Convite do jogo), `/groups/:groupId` (sheet do convite) | CV01 a CV04, CV09, CV10, CV13, CV16, C20, RT01, U19, S98, S99, S103, S104, L32, M13 | Concluído |
| RF44 | 4 | — | `can_view_game`; RLS de `games` | `/games`, `/games/:gameId` | W01 a W04, W13, W14, S36, S37, S50 | Concluído |
| RF45 | 4 | RN102 | `get_profile_contact` (chave Pix) | `/games/:gameId` | W08 a W11, S42, S44 | Concluído |
| RF46 | 4 | RN52, RN107 | RLS de `game_participants`, `game_waitlist`; Realtime | `/games/:gameId` | W01 a W04, W13, W14, S36, S37, S50 | Concluído |
| RF47 | 4 | RN50 | `join_game`; `game_participants` | `/games/:gameId` | O01 a O07, T03 a T05, S42 | Concluído |
| RF48 | 8 | RN50, RN107 | `join_game`, `join_waitlist` com o código; `preview-invite` (`kind: game`) | `/j/:code`, `/g/:code`, `/login`; página de convite (`web/`) | CV05 a CV08, CV11 a CV15, Q05, Q08 a Q13, U18, U20, S100 a S102, WP01 a WP05, L30, L31, M13 | Concluído |
| RF49 | 4 | RN51, RN54 | `join_waitlist`, `leave_waitlist`; `game_waitlist` | `/games/:gameId` | O03, O04, O15, O16, T05, C03, S45, L16 | Concluído |
| RF50 | 4 | RN02, RN29, RN56, RN57 | `leave_game`; `game_participants` | `/games/:gameId` | O08 a O14, T01, T02, T06 a T10, C06, S43, S44, S47, L16, L17 | Concluído |
| RF51 | 4 | RN53 | `join_game` com trava por jogo (RN53) | `/games/:gameId` | C01, C02, C04, C05 | Concluído |
| RF52 | 4 | RN42, RN53, RN59 | `set_slot_limit` | `/games/:gameId/edit` | O20 a O23, C05, S53 | Concluído |
| RF53 | 4 | RN33, RN41, RN59 | `set_slot_limit` (redução) | `/games/:gameId/edit` | O20 a O23, C05, S53 | Concluído |
| RF54 | 4 | RN29, RN58 | `remove_participant`; `game_participants` | `/games/:gameId` | O17 a O19 | Concluído |
| RF55 | 4 | RN02, RN03, RN51 | `join_game` (prazo e início, RN03) | `/games/:gameId` | O01 a O07, T03 a T05, S42 | Concluído |
| RF56 | 5 | RN02, RN03, RN35, RN57, RN60 | `game_participants.left_at` e `late_cancellation`; `complete_game` sem valor | `/games/:gameId`, `/games/:gameId/split` | T16, S68, S71 | Concluído |
| RF57 | 5 | RN03, RN56, RN61 | `charges` (`late_cancellation_penalty`); `complete_game` | `/games/:gameId`, `/games/:gameId/split` | I01 a I12, F13, S71 | Concluído |
| RF58 | 5 | RN62 | `game_participants.late_cancellation_exempt`; `game_limit_history`; `complete_game` | `/games/:gameId/complete`, `/games/:gameId/split` | I01 a I12, Z09, S67, S68, S69 | Concluído |
| RF59 | 5 | RN58, RN65 | `removal_reason`; `complete_game` sem valor | `/games/:gameId/split` | F12, F14 | Concluído |
| RF60 | 5 | RN47, RN63 | `p_absent_user_ids`; `absence_source` | `/games/:gameId/complete` | F01, F02, F05, F08, S67, L21 | Concluído |
| RF61 | 5 | RN63 | `charges` (`absence_penalty`) | `/games/:gameId`, `/games/:gameId/split` | F01, F05, S71, L21 | Concluído |
| RF62 | 5 | RN64 | `amount_cents` = `share_cents` | `/games/:gameId/split` | F01, F05 | Concluído |
| RF63 | 5 | RN65 | `RECEIVER_CANNOT_BE_ABSENT`; `RECEIVER_LOCKED` | `/games/:gameId/complete` | F06, F07, S67 | Concluído |
| RF64 | 5 | RN36, RN66, RN93 | `waive_penalty`; `charge_events` | `/games/:gameId/split` | F09 a F11, R08, Z08, C09, S70, L21 | Concluído |
| RF65 | 5 | — | `game_participants` (as passagens de quem lê) | `/games/:gameId` (Sua participação) | S71 | Concluído |
| RF66 | 5 | RN67, RN70 | `complete_game` e `preview_complete_game` (`GAME_NOT_OPEN`) | — | Z04, V11 | Concluído |
| RF67 | 5 | RN04, RN71, RN75 | `games.share_cents`; `complete_game` | `/games/:gameId/complete`, `/games/:gameId/split` | R01 a R07, R09, R10, S63 | Concluído |
| RF68 | 5 | RN72 | `charges` (`share`) | `/games/:gameId/split` | R01 a R03, R05, R07, S68, L20 | Concluído |
| RF69 | 5 | RN72 | `charges` (`absence_penalty`, `late_cancellation_penalty`) | `/games/:gameId/split` | F01, F05, I01 a I12, S69 | Concluído |
| RF70 | 5 | RN72 | Sem valor com `late_cancellation_exempt` | `/games/:gameId/split` | I01 a I12, Z09, S68 | Concluído |
| RF71 | 5 | RN32, RN72, RN73 | `charges.receiver_id`; sem valor para o recebedor | `/games/:gameId/split` | R01, R09, S68, S69, L20 | Concluído |
| RF72 | 5 | RN73 | `charges.status`; `charge_events` | `/games/:gameId`, `/games/:gameId/split` | R10, F09, S61, S68 a S70, L21 | Concluído |
| RF73 | 5 | RN76 | RLS de `charges` (Y01 a Y03) | `/games/:gameId`, `/games/:gameId/split` | Y01 a Y03, S61, S68 | Concluído |
| RF74 | 5 | RN76 | RLS de `charges` (Y05 a Y07) | `/games/:gameId/split` | Y05 a Y07, S69, L20 | Concluído |
| RF75 | 5 | — | RLS de `charges` | `/charges` | S74 a S76, L22 | Concluído |
| RF76 | 5 | — | RLS de `charges` | `/charges` | S74 a S76, Y04 | Concluído |
| RF77 | 6 | RN102 | `charges`, `get_profile_contact` | `/charges/:chargeId` | S77, S85 | Concluído |
| RF78 | 6 | RN86, RN87 | `process-receipt`, Storage `receipts` | `/charges/:chargeId` (Enviar comprovante) | PR04 a PR06, PR09, RS06, RS07, CP17, CP21, S78, S79, L24 | Concluído |
| RF79 | 6 | — | `process-receipt` (Claude API) | `/charges/:chargeId` (Enviar comprovante) | PR01, PR07, PR08, NM01 a NM05, CF01 a CF26, S79, M09 | Concluído |
| RF80 | 6 | RN32, RN88 | `record_receipt` | `/charges/:chargeId`, `/receipts/:receiptId` | CP01 a CP14, CP23, C12, CF01 a CF24, U14, S80, S82, L24 | Concluído |
| RF81 | 6 | RN89 | `record_receipt`, `receipts_transaction_id_idx` | `/charges/:chargeId` (Enviar comprovante) | CP15, CP16, C10, CF22, S80 | Concluído |
| RF82 | 6 | RN80 | `record_receipt` | `/charges/:chargeId` (Enviar comprovante) | CP01, PR01, C11, S80, L24 | Concluído |
| RF83 | 6 | RN81, RN82, RN83 | `record_receipt`, `review_receipt` | `/receipts/:receiptId`, `/charges`, `/games/:gameId/split` | CP17 a CP20, RV01 a RV06, C18, S81 a S85, L25 | Concluído |
| RF84 | 6 | RN84 | `mark_charge_paid` | `/games/:gameId/split` | PG01 a PG03, C09, S84, L23 | Concluído |
| RF85 | 6 | RN85 | `revert_charge` | `/games/:gameId/split` | PG04 a PG07, S84, L23 | Concluído |
| RF86 | 6 | RN90 | `receipts` (RLS) | `/charges/:chargeId`, `/receipts/:receiptId` | RS01 a RS05, RS08, S77, S81 | Concluído |
| RF87 | 6 | RN91, RN92 | `storage-cleanup`, `list_storage_cleanup`, `mark_receipts_file_deleted`, `pg_cron` e `pg_net` | — | SC01 a SC07, S82 | Concluído |
| RF88 | 7 | RN110 | `emit_notification`, `request_send_push`, `send-push`, `register_device_token`, `device_tokens` | Sino nas abas, `/notifications` | EN01 a EN05, TK01 a TK05, SP01 a SP06, S93, S94, M11 | Concluído |
| RF89 | 7 | — | `notification_content` (`group_*`) | `/notifications` | NT01 a NT03, U16 | Concluído |
| RF90 | 7 | RN53 | `notification_content` (`waitlist_slot_opened`) | `/notifications` | NT01 a NT19, U16 | Concluído |
| RF91 | 7 | RN114 | `notification_content` (`game_*`), um aviso por pessoa na conclusão | `/notifications` | NT01 a NT19, CN01 a CN04, Z01, Z05, U16, L27 | Concluído |
| RF92 | 7 | RN111, RN112 | `send_game_reminders`, `scheduled_notifications_log`, `pg_cron` | `/notifications` | LM01 a LM06, LM10, C19 | Concluído |
| RF93 | 7 | RN111, RN112 | `send_game_reminders`, `scheduled_notifications_log`, `pg_cron` | `/notifications` | LM07, LM09, LM10 | Concluído |
| RF94 | 7 | RN111 | `send_game_reminders` (admins do jogo, até a RN45) | `/notifications` | LM08 | Concluído |
| RF95 | 7 | — | `notification_content` (`charge_created`, com `origin`) | `/notifications` | NT01 a NT19, CN01 a CN04, U16, S91 | Concluído |
| RF96 | 7 | RN01, RN113 | `send_charge_reminders`, `scheduled_notifications_log`, `pg_cron` | `/notifications` | CB01 a CB03, LM10 | Concluído |
| RF97 | 7 | RN115 | `notification_content` (`receipt_needs_review`, `payment_received`, `charge_*`, `receiver_changed`), `change_receiver` | `/notifications` | NT01 a NT19, Z15, U16 | Concluído |
| RF98 | 7 | RN110 | `notification_preferences` por categoria, `emit_notification` | `/profile/notifications` | EN02, NR05, NR06, S92, L28, M11 | Concluído |
| RF99 | 7 | RN110 | `notifications` (RLS, `read_at`, Realtime) | Sino nas abas, `/notifications` | EN06, NR01 a NR08, S90, S91, L27 | Concluído |
| RF100 | 7 | RN52 | — (o app monta o texto com o que o detalhe já lê) | `/games/:gameId` (botão `gameShareList`) | U17, S95, S96, S97, L29, M12 | Concluído |
| RF101 | 4 | RN101, RN107 | `get_profile_contact` (telefone) | `/people/:userId`, `/games/:gameId/people/:userId` | W12, U12, S58, M07 | Concluído |
| RF102 | 4 | RN16 | `leave_group`, `remove_group_member` (`MEMBER_IS_RECEIVER`, `MEMBER_IS_ONLY_GAME_ADMIN`, `detail.game_ids`) | `/groups/:groupId`, `/groups/:groupId/members` | H04 a H07, H09, E16, S56, S57, L19 | Concluído |
| RF103 | 3 | RN13, RN17 | `archive_group` | `/groups/:groupId/edit` | G30 a G33, K04, S33, L13 | Concluído |
| RF104 | 7 | RN17, RN58, RN66, RN80 | `notification_content` (`removed_*`, `penalty_waived`) | `/notifications` | NT01 a NT19, U16, S91 | Concluído |
| RF105 | 2 | — | `terms_acceptances`; `current_terms_versions()` | `/terms`, `/terms/:document` | P10 a P14, S09, S10, L08 | Concluído |
| RF106 | 2 | — | Auth, código no endereço novo | `/profile/email` | S11, S14, L11 | Concluído |
| RF107 | 2 | — | Auth | `/profile/password` | S11, S15 | Concluído |
| RF108 | 2 | — | Auth, vinculação de identidades | `/login`, `/profile` | U07, S11, M02 | Concluído |
