-- Fatia 8 - Convites por link. O código de convite do jogo sai da leitura de
-- authenticated (decisão de 02/12/2026, docs/rls-matriz.md, fatia 8; research
-- R1 de specs/014-convites). Cenários CV04, CV13, RT01 e B04.
--
-- Até a fatia 7, quem via o jogo lia games.invite_code: o membro do grupo fora
-- da lista, quem está na espera e quem saiu ou foi removido. Com o código
-- valendo para entrar, o código passa a sair só por get_game_invite. As
-- políticas não mudam. Uma coluna nova em games precisa entrar nesta lista.

revoke select on public.games from authenticated;

grant select (
  id, group_id, created_by, location_name, maps_url, cancellation_deadline, starts_at,
  ends_at, total_cents, slot_limit, status, receiver_id, share_cents, completed_at,
  completion_mode, completed_by, cancelled_at, cancelled_by, created_at, updated_at
) on public.games to authenticated;
