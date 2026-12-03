// Prévia do convite (docs/contratos-api.md, seção 8).
// Fatia 3: grupos. Fatia 8: jogos (research R5 de specs/014-convites).
//
// Quem chama ainda não é membro nem está no jogo, então a leitura e as URLs
// assinadas das fotos usam a chave de serviço (docs/rls-matriz.md, fatias 3 e
// 8). O JWT é conferido aqui dentro, com `verify_jwt = false` no config.toml
// (research R5 de specs/002-grupos). O código é procurado só no tipo pedido e
// nunca volta na resposta. A função não grava nada.
import { createClient } from '@supabase/supabase-js';
import { bearerToken, errorResponse, jsonResponse, log } from '../_shared/http.ts';

const PHOTO_URL_SECONDS = 600;

const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

const service = createClient(supabaseUrl, serviceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

type GroupRow = { id: string; name: string; photo_path: string | null };

type GameRow = {
  id: string;
  group_id: string | null;
  location_name: string;
  maps_url: string | null;
  cancellation_deadline: string;
  starts_at: string;
  ends_at: string;
  total_cents: number;
  slot_limit: number;
  status: string;
};

type PassageRow = {
  user_id: string;
  status: string;
  profile: { display_name: string; photo_path: string | null } | null;
};

// No Supabase local, o Edge Runtime vê a API como http://kong:8000, endereço
// que o app não alcança. A URL assinada passa a usar o endereço que o cliente
// chamou (127.0.0.1 no teste, 10.0.2.2 no emulador), que o gateway repassa nos
// cabeçalhos x-forwarded-*. Na produção, SUPABASE_URL já é o endereço público,
// e a URL fica como veio.
function reachableUrl(signedUrl: string, request: Request): string {
  const internal = new URL(supabaseUrl);
  const host = request.headers.get('x-forwarded-host');
  if (internal.hostname !== 'kong' || !host) return signedUrl;

  const url = new URL(signedUrl);
  if (url.origin !== internal.origin) return signedUrl;
  url.protocol = request.headers.get('x-forwarded-proto') ?? 'http';
  url.hostname = host;
  url.port = request.headers.get('x-forwarded-port') ?? '';
  return url.toString();
}

export async function handler(request: Request): Promise<Response> {
  if (request.method !== 'POST') {
    return errorResponse('INVALID_INPUT', 422);
  }

  const token = bearerToken(request);
  const { data: auth, error: authError } = token
    ? await service.auth.getUser(token)
    : { data: { user: null }, error: null };
  const userId = auth.user?.id;
  if (authError || !userId) {
    return errorResponse('NOT_AUTHENTICATED', 401);
  }

  let body: { code?: unknown; kind?: unknown };
  try {
    body = await request.json();
  } catch {
    return errorResponse('INVALID_INPUT', 422);
  }
  const { code, kind } = body ?? {};
  if (typeof code !== 'string' || code.length === 0 || (kind !== 'group' && kind !== 'game')) {
    return errorResponse('INVALID_INPUT', 422);
  }

  if (kind === 'game') return await previewGame(code, userId, request);

  try {
    // O código é comparado exatamente, com maiúsculas e minúsculas. Grupo
    // arquivado tem o código nulo.
    const { data: group, error } = await service
      .from('groups')
      .select('id, name, photo_path')
      .eq('invite_code', code)
      .is('archived_at', null)
      .maybeSingle<GroupRow>();
    if (error) throw error;
    if (!group) {
      log('preview_invite', { kind, result: 'invite_invalid' });
      return errorResponse('INVITE_INVALID', 404);
    }

    const [member, pending, photo] = await Promise.all([
      service
        .from('group_members')
        .select('user_id', { count: 'exact', head: true })
        .eq('group_id', group.id)
        .eq('user_id', userId),
      service
        .from('group_join_requests')
        .select('id', { count: 'exact', head: true })
        .eq('group_id', group.id)
        .eq('user_id', userId)
        .eq('status', 'pending'),
      group.photo_path
        ? service.storage.from('avatars').createSignedUrl(group.photo_path, PHOTO_URL_SECONDS)
        : Promise.resolve({ data: null, error: null }),
    ]);
    if (member.error) throw member.error;
    if (pending.error) throw pending.error;
    if (photo.error) throw photo.error;

    log('preview_invite', { kind, group_id: group.id, result: 'ok' });
    return jsonResponse({
      kind: 'group',
      group_id: group.id,
      name: group.name,
      photo_url: photo.data?.signedUrl ? reachableUrl(photo.data.signedUrl, request) : null,
      is_member: (member.count ?? 0) > 0,
      has_pending_request: (pending.count ?? 0) > 0,
    });
  } catch (error) {
    log('preview_invite', { kind, result: 'internal_error', message: String(error) });
    return errorResponse('INTERNAL_ERROR', 500);
  }
}

// Prévia do convite de jogo (fatia 8): dados, vagas, status e a lista com
// nome e foto, sem telefone, chave Pix, espera nem o código (RN107).
async function previewGame(code: string, userId: string, request: Request): Promise<Response> {
  const kind = 'game';
  try {
    const { data: game, error } = await service
      .from('games')
      .select(
        'id, group_id, location_name, maps_url, cancellation_deadline, starts_at, ends_at, ' +
          'total_cents, slot_limit, status',
      )
      .eq('invite_code', code)
      .maybeSingle<GameRow>();
    if (error) throw error;
    if (!game) {
      log('preview_invite', { kind, result: 'invite_invalid' });
      return errorResponse('INVITE_INVALID', 404);
    }

    const [group, passages, waitlist] = await Promise.all([
      game.group_id
        ? service.from('groups').select('name').eq('id', game.group_id).single<
          { name: string }
        >()
        : Promise.resolve({ data: null, error: null }),
      service
        .from('game_participants')
        .select(
          'user_id, status, profile:profiles!game_participants_user_id_fkey(display_name, photo_path)',
        )
        .eq('game_id', game.id)
        .in('status', ['active', 'left_after_start'])
        .order('joined_at', { ascending: true })
        .order('id', { ascending: true })
        .returns<PassageRow[]>(),
      service
        .from('game_waitlist')
        .select('user_id', { count: 'exact', head: true })
        .eq('game_id', game.id)
        .eq('user_id', userId)
        .is('left_at', null),
    ]);
    if (group.error) throw group.error;
    if (passages.error) throw passages.error;
    if (waitlist.error) throw waitlist.error;

    const rows = passages.data ?? [];
    const active = rows.filter((row) => row.status === 'active');
    const listed = ['cancelled', 'completed'].includes(game.status) ? [] : active;

    const photoPaths = listed
      .map((row) => row.profile?.photo_path)
      .filter((path): path is string => Boolean(path));
    const signed = new Map<string, string>();
    if (photoPaths.length > 0) {
      const { data, error: photoError } = await service.storage
        .from('avatars')
        .createSignedUrls(photoPaths, PHOTO_URL_SECONDS);
      if (photoError) throw photoError;
      for (const item of data ?? []) {
        if (item.path && item.signedUrl) {
          signed.set(item.path, reachableUrl(item.signedUrl, request));
        }
      }
    }

    log('preview_invite', { kind, game_id: game.id, result: 'ok' });
    return jsonResponse({
      kind: 'game',
      game_id: game.id,
      group_name: group.data?.name ?? null,
      location_name: game.location_name,
      maps_url: game.maps_url,
      cancellation_deadline: game.cancellation_deadline,
      starts_at: game.starts_at,
      ends_at: game.ends_at,
      total_cents: game.total_cents,
      slot_limit: game.slot_limit,
      occupied_slots: rows.length,
      status: game.status,
      is_participant: active.some((row) => row.user_id === userId),
      on_waitlist: (waitlist.count ?? 0) > 0,
      participants: listed.map((row) => {
        const path = row.profile?.photo_path;
        return {
          display_name: row.profile?.display_name ?? '',
          photo_url: path ? signed.get(path) ?? null : null,
        };
      }),
    });
  } catch (error) {
    log('preview_invite', { kind, result: 'internal_error', message: String(error) });
    return errorResponse('INTERNAL_ERROR', 500);
  }
}

Deno.serve(handler);
