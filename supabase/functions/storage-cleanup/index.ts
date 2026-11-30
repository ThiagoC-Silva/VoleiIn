// storage-cleanup (docs/contratos-api.md, seção 8). Monta o handler pelo
// ambiente (docs/setup.md, seção 5.2). Chamada uma vez por dia pelo pg_cron,
// com a chave interna no cabeçalho x-internal-key, e não pelo app: verify_jwt =
// false no config.toml (research R8 de specs/011-pagamentos-etapa-c).
import { createHandler } from './handler.ts';

Deno.serve(
  createHandler({
    supabaseUrl: Deno.env.get('SUPABASE_URL')!,
    serviceKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    internalKey: Deno.env.get('INTERNAL_FUNCTION_KEY') ?? '',
  }),
);
