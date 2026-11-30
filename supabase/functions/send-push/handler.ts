// send-push (docs/contratos-api.md, seção 8; ADR 0020). Chamada pelo pg_net a
// pedido de emit_notification, depois do commit, com a chave interna. Envia a
// notificação a cada aparelho do usuário pelo FCM, apaga os tokens que o FCM
// recusa como inválidos e grava push_sent_at com ao menos um envio aceito. A
// preferência já foi conferida no SQL (research R9 de
// specs/012-notificacoes-etapa-a).
//
// O handler recebe a URL, as chaves e os endereços prontos: o index.ts os lê
// do ambiente, e os testes passam os do Supabase local e do dublê do FCM.
import { createClient } from '@supabase/supabase-js';
import { errorResponse, jsonResponse, log } from '../_shared/http.ts';
import { AccessTokens, parseServiceAccount, send, type ServiceAccount } from './fcm.ts';

export type Deps = {
  supabaseUrl: string;
  serviceKey: string;
  // INTERNAL_FUNCTION_KEY. Vazia, nenhuma chamada passa.
  internalKey: string;
  // FCM_SERVICE_ACCOUNT, em base64.
  serviceAccount: string;
  fcmBaseUrl: string;
  googleTokenUrl: string;
};

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

// Comparação em tempo constante, como na storage-cleanup.
function sameKey(given: string, expected: string): boolean {
  const a = new TextEncoder().encode(given);
  const b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return diff === 0;
}

export function createHandler(deps: Deps): (request: Request) => Promise<Response> {
  // A conta de serviço e o token de acesso ficam na memória da instância.
  let google: { account: ServiceAccount; tokens: AccessTokens } | undefined;

  return async (request) => {
    const given = request.headers.get('x-internal-key') ?? '';
    if (!deps.internalKey || !sameKey(given, deps.internalKey)) {
      return errorResponse('NOT_AUTHENTICATED', 401);
    }

    let id: unknown;
    try {
      id = (await request.json())?.notification_id;
    } catch {
      id = undefined;
    }
    if (typeof id !== 'string' || !UUID.test(id)) {
      return errorResponse('INVALID_INPUT', 422);
    }

    const service = createClient(deps.supabaseUrl, deps.serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    try {
      const { data: notification, error } = await service
        .from('notifications')
        .select('id, user_id, type, title, body, data')
        .eq('id', id)
        .maybeSingle();
      if (error) throw new Error(`notifications: ${error.message}`);
      if (!notification) return errorResponse('NOT_FOUND', 404);

      const listed = await service
        .from('device_tokens')
        .select('token')
        .eq('user_id', notification.user_id);
      if (listed.error) throw new Error(`device_tokens: ${listed.error.message}`);
      const tokens = (listed.data ?? []).map((row) => row.token as string);
      if (tokens.length === 0) {
        return jsonResponse({ sent: 0, failed: 0, tokens_removed: 0 });
      }

      if (!google) {
        const account = parseServiceAccount(deps.serviceAccount);
        google = { account, tokens: new AccessTokens(account, deps.googleTokenUrl) };
      }
      const accessToken = await google.tokens.get();
      const data = {
        notification_id: notification.id,
        type: notification.type,
        data: JSON.stringify(notification.data ?? {}),
      };
      const results = await Promise.all(
        tokens.map((token) =>
          send(deps.fcmBaseUrl, google!.account.project_id, accessToken, {
            token,
            title: notification.title,
            body: notification.body,
            data,
          })
        ),
      );

      const invalid = tokens.filter((_, i) => results[i].outcome === 'invalid_token');
      if (invalid.length > 0) {
        const removed = await service.from('device_tokens').delete().in('token', invalid);
        if (removed.error) throw new Error(`device_tokens delete: ${removed.error.message}`);
      }
      const sent = results.filter((r) => r.outcome === 'sent').length;
      if (sent > 0) {
        const updated = await service
          .from('notifications')
          .update({ push_sent_at: new Date().toISOString() })
          .eq('id', notification.id);
        if (updated.error) throw new Error(`push_sent_at: ${updated.error.message}`);
      }

      const result = { sent, failed: tokens.length - sent, tokens_removed: invalid.length };
      // Sem o token nem o texto: só o id e as contagens (arquitetura-app.md, 14.5).
      log('send_push', {
        notification_id: notification.id,
        ...result,
        errors: results.filter((r) => r.outcome !== 'sent').map((r) =>
          `${r.status} ${r.code ?? ''}`
        ),
      });
      return jsonResponse(result);
    } catch (error) {
      log('send_push_failed', { notification_id: id, message: (error as Error).message });
      return errorResponse('INTERNAL_ERROR', 500);
    }
  };
}
