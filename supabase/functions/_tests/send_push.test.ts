// send-push (docs/contratos-api.md, seção 8). Cenários SP01 a SP06 de
// docs/testes-referencia.md, seção 15.3 (RF88, RN110), com as contas e o jogo
// de process-receipt/test_support.ts e o dublê do FCM de fcm_stub.ts (research
// R10 de specs/012-notificacoes-etapa-a).
//
// SP01 a SP05 rodam o handler no processo do teste, com o dublê também aqui.
// O SP06 confere o caminho real (pg_net → gateway → Edge Runtime → dublê) e
// roda só com FCM_STUB_URL definida: o endereço, no host, do dublê que o
// scripts/functions-serve-stub.sh sobe junto com o `supabase functions serve`.
import { assert, assertEquals } from '@std/assert';
import { createClient } from '@supabase/supabase-js';
import { createHandler } from '../send-push/handler.ts';
import {
  closeWorld,
  newGame,
  publishableKey,
  receiptWorld,
  secretKey,
  supabaseUrl,
  type World,
} from '../process-receipt/test_support.ts';
import { fakeServiceAccount, type FcmMessage, type FcmStub, startFcmStub } from './fcm_stub.ts';

const options = { sanitizeOps: false, sanitizeResources: false };
const KEY = 'chave-interna-de-teste';
const stubUrl = Deno.env.get('FCM_STUB_URL');

type Result = { status: number; body: Record<string, unknown> };
type Handler = (request: Request) => Promise<Response>;

async function call(
  handler: Handler,
  body: unknown,
  headers: Record<string, string> = { 'x-internal-key': KEY },
): Promise<Result> {
  const response = await handler(
    new Request('http://localhost/functions/v1/send-push', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: typeof body === 'string' ? body : JSON.stringify(body),
    }),
  );
  return { status: response.status, body: await response.json() };
}

function code(result: Result): unknown {
  return (result.body.error as { code?: string } | undefined)?.code;
}

// Uma notificação do Fábio, gravada direto, com o texto pronto.
async function notification(w: World): Promise<{ id: string; data: Record<string, unknown> }> {
  const data = {
    game_id: crypto.randomUUID(),
    group_name: null,
    location_name: 'Quadra do Sesc',
    starts_at: '2026-11-19T23:00:00+00:00',
    charge_id: crypto.randomUUID(),
    amount_cents: 2084,
    paid_via: 'manual',
    receipt_id: null,
  };
  const [row] = await w.sql`
    insert into public.notifications (user_id, type, title, body, data)
    values (
      ${w.fabio.id}, 'charge_paid', 'Quadra do Sesc · qui, 19/11',
      ${'Ana Souza Lima marcou o seu valor de R$ 20,84 como pago.'}, ${w.sql.json(data)}
    ) returning id`;
  return { id: row.id, data };
}

// Troca os tokens do Fábio pelos prefixos dados (o sufixo os faz únicos).
async function tokens(w: World, prefixes: string[]): Promise<string[]> {
  await w.sql`delete from public.device_tokens where user_id = ${w.fabio.id}`;
  const list = prefixes.map((prefix) => `${prefix}${crypto.randomUUID()}`);
  for (const token of list) {
    await w.sql`
      insert into public.device_tokens (user_id, token, platform)
      values (${w.fabio.id}, ${token}, 'android')`;
  }
  return list;
}

async function pushSentAt(w: World, id: string): Promise<Date | null> {
  const [row] = await w.sql`select push_sent_at from public.notifications where id = ${id}`;
  return row.push_sent_at;
}

async function tokenCount(w: World, list: string[]): Promise<number> {
  const [row] = await w.sql`
    select count(*)::int as n from public.device_tokens where token = any(${list}::text[])`;
  return row.n;
}

let stub: FcmStub;
let handler: Handler;

async function setup(): Promise<World> {
  if (!handler) {
    stub = startFcmStub();
    handler = createHandler({
      supabaseUrl,
      serviceKey: secretKey,
      internalKey: KEY,
      serviceAccount: await fakeServiceAccount(`${stub.url}/token`),
      fcmBaseUrl: stub.url,
      googleTokenUrl: `${stub.url}/token`,
    });
  }
  stub.reset();
  return await receiptWorld();
}

Deno.test('SP01: dois tokens aceitos', options, async () => {
  const w = await setup();
  const n = await notification(w);
  const list = await tokens(w, ['ok-', 'ok-']);
  const result = await call(handler, { notification_id: n.id });
  assertEquals(result.status, 200);
  assertEquals(result.body, { sent: 2, failed: 0, tokens_removed: 0 });
  assert((await pushSentAt(w, n.id)) !== null, 'push_sent_at preenchido');
  assertEquals(stub.received.map((m) => m.token).sort(), [...list].sort());
  for (const message of stub.received as FcmMessage[]) {
    assertEquals(message.notification, {
      title: 'Quadra do Sesc · qui, 19/11',
      body: 'Ana Souza Lima marcou o seu valor de R$ 20,84 como pago.',
    });
    assertEquals(message.android?.notification?.channel_id, 'voleiin');
    assertEquals(message.android?.priority, 'HIGH');
    assertEquals(message.data?.notification_id, n.id);
    assertEquals(message.data?.type, 'charge_paid');
    assertEquals(JSON.parse(message.data?.data ?? 'null'), n.data);
  }
});

Deno.test('SP02: o token que o FCM recusa como UNREGISTERED sai', options, async () => {
  const w = await setup();
  const n = await notification(w);
  const [good, bad] = await tokens(w, ['ok-', 'unregistered-']);
  const result = await call(handler, { notification_id: n.id });
  assertEquals(result.status, 200);
  assertEquals(result.body.sent, 1);
  assertEquals(result.body.tokens_removed, 1);
  assertEquals(await tokenCount(w, [bad]), 0);
  assertEquals(await tokenCount(w, [good]), 1);
});

Deno.test('SP03: o FCM falha com 500 nos dois', options, async () => {
  const w = await setup();
  const n = await notification(w);
  const list = await tokens(w, ['fail-', 'fail-']);
  const result = await call(handler, { notification_id: n.id });
  assertEquals(result.status, 200);
  assertEquals(result.body, { sent: 0, failed: 2, tokens_removed: 0 });
  assertEquals(await pushSentAt(w, n.id), null);
  assertEquals(await tokenCount(w, list), 2);
});

Deno.test('SP04: usuário sem token', options, async () => {
  const w = await setup();
  const n = await notification(w);
  await tokens(w, []);
  const result = await call(handler, { notification_id: n.id });
  assertEquals(result.status, 200);
  assertEquals(result.body, { sent: 0, failed: 0, tokens_removed: 0 });
  assertEquals(await pushSentAt(w, n.id), null);
  assertEquals(stub.received.length, 0);
});

Deno.test('SP05: chave, corpo e notificação inexistente', options, async () => {
  const w = await setup();
  const n = await notification(w);
  const none = await call(handler, { notification_id: n.id }, {});
  assertEquals([none.status, code(none)], [401, 'NOT_AUTHENTICATED']);
  const wrong = await call(handler, { notification_id: n.id }, { 'x-internal-key': 'outra' });
  assertEquals([wrong.status, code(wrong)], [401, 'NOT_AUTHENTICATED']);
  for (const body of [{}, { notification_id: 'abc' }, 'não é json']) {
    const invalid = await call(handler, body);
    assertEquals([invalid.status, code(invalid)], [422, 'INVALID_INPUT'], JSON.stringify(body));
  }
  const missing = await call(handler, { notification_id: crypto.randomUUID() });
  assertEquals([missing.status, code(missing)], [404, 'NOT_FOUND']);
  assertEquals(stub.received.length, 0);
});

Deno.test({
  name: 'SP06: marcar como pago chega ao FCM pelo pg_net',
  ignore: !stubUrl,
  ...options,
  fn: async () => {
    const w = await receiptWorld();
    const game = await newGame(w);
    const [token] = await tokens(w, ['sp06-']);
    const [{ t0 }] = await w.sql`select now() as t0`;
    await fetch(`${stubUrl}/_received`, { method: 'DELETE' }).then((r) => r.body?.cancel());

    const ana = createClient(supabaseUrl, publishableKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: `Bearer ${w.ana.token}` } },
    });
    const { error } = await ana.rpc('mark_charge_paid', { p_charge_id: game.fabioCharge });
    assertEquals(error, null);
    const [row] = await w.sql`
      select id from public.notifications
      where user_id = ${w.fabio.id} and type = 'charge_paid'
        and data ->> 'charge_id' = ${game.fabioCharge}`;

    let message: FcmMessage | undefined;
    let response: { status_code: number } | undefined;
    for (let i = 0; i < 40 && !(message && response); i++) {
      await new Promise((resolve) => setTimeout(resolve, 250));
      const received = await (await fetch(`${stubUrl}/_received`)).json() as FcmMessage[];
      message = received.find((m) => m.data?.notification_id === row.id);
      [response] = await w.sql`
        select status_code from net._http_response
        where created >= ${t0} and status_code = 200 and content like '%"sent":1%'`;
    }
    await w.sql`delete from public.device_tokens where user_id = ${w.fabio.id}`;
    assert(message, 'o dublê recebeu a mensagem do charge_paid em até 10 s');
    assertEquals(message.token, token);
    assertEquals(message.data?.type, 'charge_paid');
    assert(response, 'net._http_response registra 200 da send-push');
    assert((await pushSentAt(w, row.id)) !== null, 'push_sent_at preenchido');
  },
});

Deno.test('fecha o dublê e a conexão', options, async () => {
  const w = await receiptWorld();
  await w.sql`delete from public.device_tokens where user_id = ${w.fabio.id}`;
  await stub?.close();
  await closeWorld();
});
