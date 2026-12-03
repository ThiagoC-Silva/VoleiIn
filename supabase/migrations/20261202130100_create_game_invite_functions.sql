-- Fatia 8 - Convites por link. Funções do app.
-- Documentos: docs/contratos-api.md (seção 4: join_game, join_waitlist,
-- regenerate_game_invite e get_game_invite), docs/rls-matriz.md (fatia 8),
-- research R2 a R4 de specs/014-convites. Cenários CV01 a CV16 e C20 de
-- docs/testes-referencia.md, seção 16.

-- Auxiliar de entrada ---------------------------------------------------------

-- Bloqueia o jogo e confere o acesso de quem entra na lista ou na espera, na
-- ordem do contrato de join_game (decisão de 02/12/2026):
--   1. jogo que não existe: NOT_FOUND;
--   2. membro do grupo do jogo: passa, e o código é ignorado;
--   3. com p_waitlist_enters (só join_game), quem está na espera passa;
--   4. sem código: NOT_FOUND se não vê o jogo, NO_GAME_ACCESS se vê;
--   5. código diferente do jogo (com a caixa): INVITE_INVALID;
--   6. código certo: passa.
-- O código é comparado com a linha já bloqueada: uma regeneração simultânea
-- fica antes ou depois, nunca no meio (C20).
create or replace function private.lock_game_for_entry(
  p_game_id uuid,
  p_uid uuid,
  p_invite_code text,
  p_waitlist_enters boolean
)
returns public.games
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game public.games;
begin
  select * into v_game from public.games where id = p_game_id for update;
  if not found then
    perform private.raise_error('NOT_FOUND');
  end if;

  if v_game.group_id is not null and private.is_group_member(v_game.group_id, p_uid) then
    return v_game;
  end if;

  if p_waitlist_enters and exists (
    select 1 from public.game_waitlist w
    where w.game_id = p_game_id and w.user_id = p_uid and w.left_at is null
  ) then
    return v_game;
  end if;

  if p_invite_code is null then
    if not private.can_view_game(p_game_id, p_uid) then
      perform private.raise_error('NOT_FOUND');
    end if;
    perform private.raise_error('NO_GAME_ACCESS');
  end if;

  if p_invite_code is distinct from v_game.invite_code then
    perform private.raise_error('INVITE_INVALID');
  end if;

  return v_game;
end;
$$;

revoke all on function private.lock_game_for_entry(uuid, uuid, text, boolean)
  from public, anon, authenticated;

-- join_game ------------------------------------------------------------------
-- RF47, RF48, RF51, RF55, RN03, RN50 a RN54, RN56. Só o acesso muda em relação
-- à fatia 4: o resto (estado, lista, efeitos e retorno) é o mesmo.
create or replace function public.join_game(p_game_id uuid, p_invite_code text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_game public.games := private.lock_game_for_entry(p_game_id, v_uid, p_invite_code, true);
  v_participant_id uuid;
  v_status public.game_status;
begin
  perform private.require_game_before_start(v_game);

  if exists (
    select 1 from public.game_participants p
    where p.game_id = p_game_id and p.user_id = v_uid and p.status in ('active', 'left_after_start')
  ) then
    perform private.raise_error('ALREADY_PARTICIPANT');
  end if;
  if private.occupied_slots(p_game_id) >= v_game.slot_limit then
    perform private.raise_error('GAME_FULL');
  end if;

  -- RN56: quem volta anula o cancelamento anterior e vai para o fim da ordem.
  update public.game_participants
  set cancellation_voided_at = now()
  where game_id = p_game_id and user_id = v_uid
    and status = 'cancelled' and cancellation_voided_at is null;

  begin
    insert into public.game_participants (game_id, user_id)
    values (p_game_id, v_uid)
    returning id into v_participant_id;
  exception when unique_violation then
    perform private.raise_error('ALREADY_PARTICIPANT');
  end;

  -- RN54: quem entra na lista sai da espera.
  update public.game_waitlist
  set left_at = now()
  where game_id = p_game_id and user_id = v_uid and left_at is null;

  v_status := private.refresh_game_status(p_game_id);
  if v_game.status = 'open' and v_status = 'confirmed' then
    perform private.notify_active_participants(p_game_id, 'game_confirmed', v_uid);
  end if;

  return jsonb_build_object('participant_id', v_participant_id, 'status', v_status);
end;
$$;

-- join_waitlist --------------------------------------------------------------
-- RF49, RN51, RN54. O acesso é o de join_game, sem a passagem pela espera.
create or replace function public.join_waitlist(p_game_id uuid, p_invite_code text default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_game public.games := private.lock_game_for_entry(p_game_id, v_uid, p_invite_code, false);
begin
  perform private.require_game_before_start(v_game);

  if exists (
    select 1 from public.game_participants p
    where p.game_id = p_game_id and p.user_id = v_uid and p.status in ('active', 'left_after_start')
  ) then
    perform private.raise_error('ALREADY_PARTICIPANT');
  end if;
  -- RN51: a espera exige o jogo Confirmado.
  if v_game.status <> 'confirmed' then
    perform private.raise_error('GAME_NOT_FULL');
  end if;
  if exists (
    select 1 from public.game_waitlist w
    where w.game_id = p_game_id and w.user_id = v_uid and w.left_at is null
  ) then
    perform private.raise_error('ALREADY_ON_WAITLIST');
  end if;

  insert into public.game_waitlist (game_id, user_id)
  values (p_game_id, v_uid)
  on conflict (game_id, user_id) do update
  set left_at = null, joined_at = now();

  return jsonb_build_object('game_id', p_game_id);
end;
$$;

-- A auxiliar da fatia 4 deixa de ser usada.
drop function private.require_game_access(public.games, uuid, text);

-- regenerate_game_invite -----------------------------------------------------
-- RF43, RN55. Aceito depois do início, até a conclusão: o código novo só não
-- serve para entrar, porque as listas fecharam (RN51). Não notifica.
create or replace function public.regenerate_game_invite(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_game public.games := private.lock_game(p_game_id, v_uid);
  v_code text;
begin
  perform private.require_game_admin(p_game_id, v_uid);
  if v_game.status not in ('open', 'confirmed') then
    perform private.raise_error('GAME_NOT_OPEN');
  end if;

  -- Como em create_game: nova tentativa se colidir com outro jogo, e nunca o
  -- mesmo código de antes.
  for v_attempt in 1 .. 5 loop
    v_code := private.generate_invite_code();
    continue when v_code = v_game.invite_code;
    begin
      update public.games set invite_code = v_code where id = p_game_id;
      return jsonb_build_object('invite_code', v_code);
    exception when unique_violation then
      null;
    end;
  end loop;
  perform private.raise_error('INTERNAL_ERROR');
  return null;
end;
$$;

revoke execute on function public.regenerate_game_invite(uuid) from public, anon;
grant execute on function public.regenerate_game_invite(uuid) to authenticated;

-- get_game_invite ------------------------------------------------------------
-- RF43, RN55. Só quem está na lista (passagem active) e os admins do jogo leem
-- o código, que authenticated não lê mais em games (docs/rls-matriz.md, fatia 8).
-- Não é stable: require_uid e raise_error são voláteis (supabase db lint).
create or replace function public.get_game_invite(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_uid();
  v_code text;
begin
  select g.invite_code into v_code from public.games g where g.id = p_game_id;
  if not found or not private.can_view_game(p_game_id, v_uid) then
    perform private.raise_error('NOT_FOUND');
  end if;

  if not private.is_game_admin(p_game_id, v_uid) and not exists (
    select 1 from public.game_participants p
    where p.game_id = p_game_id and p.user_id = v_uid and p.status = 'active'
  ) then
    perform private.raise_error('NOT_PARTICIPANT');
  end if;

  return jsonb_build_object('invite_code', v_code);
end;
$$;

revoke execute on function public.get_game_invite(uuid) from public, anon;
grant execute on function public.get_game_invite(uuid) to authenticated;
