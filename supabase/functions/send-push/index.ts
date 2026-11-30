// send-push (docs/contratos-api.md, seção 8). Monta o handler pelo ambiente
// (docs/setup.md, seção 5.2). Chamada pelo pg_net a pedido de
// emit_notification, com a chave interna no cabeçalho x-internal-key, e não
// pelo app: verify_jwt = false no config.toml (ADR 0020). FCM_BASE_URL e
// GOOGLE_TOKEN_URL só existem nos testes, para o dublê do FCM.
import { createHandler } from './handler.ts';
import { DEFAULT_FCM_BASE_URL, DEFAULT_GOOGLE_TOKEN_URL } from './fcm.ts';

Deno.serve(
  createHandler({
    supabaseUrl: Deno.env.get('SUPABASE_URL')!,
    serviceKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    internalKey: Deno.env.get('INTERNAL_FUNCTION_KEY') ?? '',
    serviceAccount: Deno.env.get('FCM_SERVICE_ACCOUNT') ?? '',
    fcmBaseUrl: Deno.env.get('FCM_BASE_URL') || DEFAULT_FCM_BASE_URL,
    googleTokenUrl: Deno.env.get('GOOGLE_TOKEN_URL') || DEFAULT_GOOGLE_TOKEN_URL,
  }),
);
