// storage-cleanup (docs/contratos-api.md, seção 8). Apaga pela API do Storage
// os arquivos que list_storage_cleanup lista e só depois grava
// mark_receipts_file_deleted, para que uma falha no meio se repita sem erro na
// próxima execução (research R8 de specs/011-pagamentos-etapa-c).
//
// O handler recebe a URL e as chaves prontas: o index.ts as lê do ambiente, e
// os testes passam as do Supabase local.
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { errorResponse, jsonResponse, log } from '../_shared/http.ts';

export type Deps = {
  supabaseUrl: string;
  serviceKey: string;
  // INTERNAL_FUNCTION_KEY. Vazia, nenhuma chamada passa.
  internalKey: string;
};

type Reason = 'receipt_expired' | 'receipt_orphan' | 'photo_orphan';
type Item = { reason: Reason; bucket: string; path: string; receipt_id: string | null };

// A API do Storage apaga até 1.000 arquivos por chamada.
const BATCH = 1000;

// Comparação em tempo constante, para a chave não vazar pelo tempo de resposta.
function sameKey(given: string, expected: string): boolean {
  const a = new TextEncoder().encode(given);
  const b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return diff === 0;
}

async function remove(service: SupabaseClient, bucket: string, paths: string[]): Promise<void> {
  for (let i = 0; i < paths.length; i += BATCH) {
    const { error } = await service.storage.from(bucket).remove(paths.slice(i, i + BATCH));
    if (error) throw new Error(`remove from ${bucket}: ${error.message}`);
  }
}

export function createHandler(deps: Deps): (request: Request) => Promise<Response> {
  return async (request) => {
    const given = request.headers.get('x-internal-key') ?? '';
    if (!deps.internalKey || !sameKey(given, deps.internalKey)) {
      return errorResponse('NOT_AUTHENTICATED', 401);
    }

    const service = createClient(deps.supabaseUrl, deps.serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    try {
      const { data, error } = await service.rpc('list_storage_cleanup');
      if (error) throw new Error(`list_storage_cleanup: ${error.message}`);
      const items = (data ?? []) as Item[];
      const of = (reason: Reason) => items.filter((item) => item.reason === reason);

      const expired = of('receipt_expired');
      let receiptsDeleted = 0;
      if (expired.length > 0) {
        await remove(service, 'receipts', expired.map((item) => item.path));
        const marked = await service.rpc('mark_receipts_file_deleted', {
          p_receipt_ids: expired.map((item) => item.receipt_id),
        });
        if (marked.error) throw new Error(`mark_receipts_file_deleted: ${marked.error.message}`);
        receiptsDeleted = marked.data as number;
      }

      const orphans = of('receipt_orphan');
      await remove(service, 'receipts', orphans.map((item) => item.path));
      const photos = of('photo_orphan');
      await remove(service, 'avatars', photos.map((item) => item.path));

      const result = {
        receipts_deleted: receiptsDeleted,
        orphans_deleted: orphans.length,
        photos_deleted: photos.length,
      };
      log('storage_cleanup', result);
      return jsonResponse(result);
    } catch (error) {
      log('storage_cleanup_failed', { message: (error as Error).message });
      return errorResponse('INTERNAL_ERROR', 500);
    }
  };
}
