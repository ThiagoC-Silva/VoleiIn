// storage-cleanup (docs/contratos-api.md, seção 8). Cenários SC01 a SC06 de
// docs/testes-referencia.md, seção 14.4 (RN91, RN92), com o Supabase local e o
// handler no próprio processo do teste (research R8 de
// specs/011-pagamentos-etapa-c). As datas são gravadas direto pela conexão de
// postgres. A função vê o banco inteiro: os testes conferem cada arquivo, e não
// as contagens, salvo no SC05. Variáveis: as de process-receipt/test_support.ts.
import { assert, assertEquals } from '@std/assert';
import { createHandler } from './handler.ts';
import {
  closeWorld,
  newGame,
  receiptWorld,
  secretKey,
  supabaseUrl,
  upload,
  type World,
} from '../process-receipt/test_support.ts';

const options = { sanitizeOps: false, sanitizeResources: false };
const KEY = 'chave-interna-de-teste';
const JPEG = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 0, 16, 74, 70, 73, 70, 0, 1]);
const PNG = new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);

type Result = { status: number; body: Record<string, unknown> };

async function run(
  handler: (request: Request) => Promise<Response>,
  headers: Record<string, string> = { 'x-internal-key': KEY },
): Promise<Result> {
  const response = await handler(
    new Request('http://localhost/functions/v1/storage-cleanup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: '{}',
    }),
  );
  return { status: response.status, body: await response.json() };
}

async function exists(w: World, bucket: string, path: string): Promise<boolean> {
  const [row] = await w.sql`
    select count(*)::int as n from storage.objects where bucket_id = ${bucket} and name = ${path}`;
  return row.n === 1;
}

// Leva a criação do arquivo para o passado.
async function age(w: World, bucket: string, path: string, interval: string): Promise<void> {
  await w.sql`
    update storage.objects set created_at = now() - ${interval}::interval
    where bucket_id = ${bucket} and name = ${path}`;
}

type Receipt = { id: string; path: string };

// Comprovante do Fábio com o arquivo no bucket, decidido há `decidedAgo` (nulo
// para Em análise, criado há `createdAgo`).
async function receipt(
  w: World,
  status: 'approved' | 'rejected' | 'under_review',
  decidedAgo: string | null,
  rejection: 'duplicate_transaction' | 'receiver_rejected' | null = null,
  createdAgo = '0 seconds',
): Promise<Receipt> {
  const game = await newGame(w);
  const path = await upload(w, game.fabioCharge, JPEG, 'image/jpeg', 'jpg');
  const [row] = await w.sql`
    insert into public.receipts (
      charge_id, payer_id, receiver_id, storage_path, mime_type, size_bytes, status, auto_read,
      rejection_reason, receiver_note, decided_by, decided_at, created_at
    ) values (
      ${game.fabioCharge}, ${w.fabio.id}, ${w.ana.id}, ${path}, 'image/jpeg', ${JPEG.length},
      ${status}, true, ${rejection},
      ${rejection === 'receiver_rejected' ? 'Não é deste jogo.' : null},
      ${rejection === 'receiver_rejected' ? w.ana.id : null},
      ${decidedAgo === null ? null : w.sql`now() - ${decidedAgo}::interval`},
      now() - ${createdAgo}::interval
    ) returning id`;
  return { id: row.id, path };
}

async function receiptRow(w: World, id: string): Promise<Record<string, unknown>> {
  const [row] = await w.sql`select to_jsonb(r) as r from public.receipts r where r.id = ${id}`;
  return row.r;
}

// Sem os campos que a limpeza muda.
function withoutFile(row: Record<string, unknown>): Record<string, unknown> {
  const { storage_path: _path, file_deleted_at: _deleted, ...rest } = row;
  return rest;
}

async function avatar(w: World, path: string, ageInterval: string): Promise<string> {
  const { error } = await w.service.storage.from('avatars').upload(path, PNG, {
    contentType: 'image/png',
  });
  if (error) throw new Error(`Could not upload ${path}: ${error.message}`);
  await age(w, 'avatars', path, ageInterval);
  return path;
}

async function orphanReceipt(w: World, ageInterval: string): Promise<string> {
  const path = `${crypto.randomUUID()}/${crypto.randomUUID()}.jpg`;
  const { error } = await w.service.storage.from('receipts').upload(path, JPEG, {
    contentType: 'image/jpeg',
  });
  if (error) throw new Error(`Could not upload ${path}: ${error.message}`);
  await age(w, 'receipts', path, ageInterval);
  return path;
}

Deno.test('storage-cleanup (SC01 a SC06)', options, async (t) => {
  const w = await receiptWorld();
  const handler = createHandler({ supabaseUrl, serviceKey: secretKey, internalKey: KEY });

  try {
    await t.step('SC06: sem a chave, com a chave errada ou com o JWT da Ana', async () => {
      const orphan = await orphanReceipt(w, '25 hours');
      const calls = [
        await run(handler, {}),
        await run(handler, { 'x-internal-key': 'chave-errada' }),
        await run(handler, { Authorization: `Bearer ${w.ana.token}` }),
      ];
      for (const call of calls) {
        assertEquals(call.status, 401);
        assertEquals((call.body.error as { code: string }).code, 'NOT_AUTHENTICATED');
      }
      assert(await exists(w, 'receipts', orphan), 'nothing is deleted');
      // Sem INTERNAL_FUNCTION_KEY no ambiente, nenhuma chave vale.
      const unset = createHandler({ supabaseUrl, serviceKey: secretKey, internalKey: '' });
      assertEquals((await run(unset, { 'x-internal-key': '' })).status, 401);
      assert(await exists(w, 'receipts', orphan), 'nothing is deleted');
    });

    await t.step('SC01: aprovado há 30 dias e 1 min; há 29 dias e 23 h', async () => {
      const old = await receipt(w, 'approved', '30 days 1 minute');
      const recent = await receipt(w, 'approved', '29 days 23 hours');
      const before = await receiptRow(w, old.id);
      const result = await run(handler);
      assertEquals(result.status, 200);

      assert(!(await exists(w, 'receipts', old.path)), 'the old file is deleted');
      const after = await receiptRow(w, old.id);
      assertEquals(after.storage_path, null);
      assert(after.file_deleted_at, 'file_deleted_at is set');
      assertEquals(withoutFile(after), withoutFile(before), 'the other fields are kept');

      assert(await exists(w, 'receipts', recent.path), 'the recent file is kept');
      assertEquals((await receiptRow(w, recent.id)).storage_path, recent.path);
    });

    await t.step('SC02: Em análise há 60 dias; recusados há 31 dias', async () => {
      const review = await receipt(w, 'under_review', null, null, '60 days');
      const duplicate = await receipt(w, 'rejected', '31 days', 'duplicate_transaction');
      const rejected = await receipt(w, 'rejected', '31 days', 'receiver_rejected');
      assertEquals((await run(handler)).status, 200);

      assert(await exists(w, 'receipts', review.path), 'under review is kept (RN92)');
      assertEquals((await receiptRow(w, review.id)).storage_path, review.path);
      for (const gone of [duplicate, rejected]) {
        assert(!(await exists(w, 'receipts', gone.path)), `${gone.path} is deleted`);
        const row = await receiptRow(w, gone.id);
        assertEquals(row.storage_path, null);
        assert(row.file_deleted_at, 'file_deleted_at is set');
      }
    });

    await t.step('SC03: arquivo sem registro de 25 h e de 23 h', async () => {
      const old = await orphanReceipt(w, '25 hours');
      const recent = await orphanReceipt(w, '23 hours');
      assertEquals((await run(handler)).status, 200);
      assert(!(await exists(w, 'receipts', old)), 'the 25 h orphan is deleted');
      assert(await exists(w, 'receipts', recent), 'the 23 h orphan is kept');
    });

    await t.step('SC04: fotos em avatars', async () => {
      const ana = `profiles/${w.ana.id}`;
      const oldPhoto = await avatar(w, `${ana}/${crypto.randomUUID()}.png`, '25 hours');
      const current = await avatar(w, `${ana}/${crypto.randomUUID()}.png`, '25 hours');
      await w.sql`update public.profiles set photo_path = ${current} where id = ${w.ana.id}`;

      const [group] = await w.sql`
        insert into public.groups (name, created_by, archived_at, archived_by)
        values ('Grupo arquivado', ${w.ana.id}, now(), ${w.ana.id})
        returning id`;
      const groupPhoto = await avatar(
        w,
        `groups/${group.id}/${crypto.randomUUID()}.png`,
        '25 hours',
      );
      await w.sql`update public.groups set photo_path = ${groupPhoto} where id = ${group.id}`;

      // A conta "gone" é a excluída, anonimizada: photo_path nulo.
      await w.sql`update public.profiles set photo_path = null where id = ${w.gone.id}`;
      const deletedPhoto = await avatar(
        w,
        `profiles/${w.gone.id}/${crypto.randomUUID()}.png`,
        '25 hours',
      );
      const fresh = await avatar(w, `${ana}/${crypto.randomUUID()}.png`, '1 hour');

      try {
        assertEquals((await run(handler)).status, 200);
        assert(!(await exists(w, 'avatars', oldPhoto)), 'the old photo is deleted');
        assert(!(await exists(w, 'avatars', groupPhoto)), 'the archived group photo is deleted');
        assert(!(await exists(w, 'avatars', deletedPhoto)), 'the deleted account photo is deleted');
        assert(await exists(w, 'avatars', current), 'the current photo is kept');
        assert(await exists(w, 'avatars', fresh), 'the 1 h photo is kept');
      } finally {
        await w.sql`update public.profiles set photo_path = null where id = ${w.ana.id}`;
        await w.service.storage.from('avatars').remove([current, fresh]);
      }
    });

    await t.step('SC05: duas execuções seguidas', async () => {
      await receipt(w, 'approved', '31 days');
      await orphanReceipt(w, '25 hours');
      await avatar(w, `profiles/${w.ana.id}/${crypto.randomUUID()}.png`, '25 hours');
      const first = await run(handler);
      assertEquals(first.status, 200);
      for (const key of ['receipts_deleted', 'orphans_deleted', 'photos_deleted']) {
        assert((first.body[key] as number) >= 1, `first run: ${key}`);
      }
      const second = await run(handler);
      assertEquals(second.status, 200);
      assertEquals(second.body, { receipts_deleted: 0, orphans_deleted: 0, photos_deleted: 0 });
    });
  } finally {
    await closeWorld();
  }
});
