// Realtime de `games` sem o código de convite (fatia 8). Cenário RT01 de
// docs/testes-referencia.md, seção 16.3; docs/rls-matriz.md, fatia 8.
//
// Roda contra o Supabase local, com o seed (docs/setup.md, seção 8). A Carla,
// membro do Quinta, assina as mudanças do Quinta Aberto, e a Ana regenera o
// código. O evento chega só com as colunas que authenticated lê. No fim, a chave
// secreta devolve o código do seed (JogoAberto01), com que o Q13 e o L32 contam
// (research R7 de specs/014-convites).
//
//   SUPABASE_URL=... SUPABASE_PUBLISHABLE_KEY=... SUPABASE_SECRET_KEY=... \
//     deno test --allow-net --allow-env
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { assert, assertEquals } from '@std/assert';

const url = Deno.env.get('SUPABASE_URL') ?? 'http://127.0.0.1:54321';
const key = Deno.env.get('SUPABASE_PUBLISHABLE_KEY');
const secretKey = Deno.env.get('SUPABASE_SECRET_KEY');
if (!key || !secretKey) {
  throw new Error(
    'Missing SUPABASE_PUBLISHABLE_KEY or SUPABASE_SECRET_KEY (see docs/setup.md, section 5).',
  );
}

const QUINTA_ABERTO = '00000000-0000-0000-0000-000000000201';
const SEED_CODE = 'JogoAberto01';
const PASSWORD = 'voleiin123';
const clientOptions = { auth: { persistSession: false, autoRefreshToken: false } };
const options = { sanitizeOps: false, sanitizeResources: false };

async function signIn(email: string): Promise<SupabaseClient> {
  const client = createClient(url, key!, clientOptions);
  const { data, error } = await client.auth.signInWithPassword({ email, password: PASSWORD });
  if (error) throw new Error(`Could not sign in ${email}: ${error.message}`);
  await client.realtime.setAuth(data.session.access_token);
  return client;
}

function withTimeout<T>(promise: Promise<T>, ms: number, what: string): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  const timeout = new Promise<never>((_, reject) => {
    timer = setTimeout(() => reject(new Error(`Timed out after ${ms} ms: ${what}`)), ms);
  });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
}

Deno.test('RT01: o evento de games chega sem invite_code', options, async () => {
  const ana = await signIn('ana@voleiin.test');
  const carla = await signIn('carla@voleiin.test');
  const service = createClient(url, secretKey!, clientOptions);

  let resolveEvent: (record: Record<string, unknown>) => void;
  const event = new Promise<Record<string, unknown>>((resolve) => (resolveEvent = resolve));
  // O Realtime avisa, por uma mensagem de sistema, quando a assinatura de
  // postgres_changes fica pronta no banco. O SUBSCRIBED do canal vem antes
  // disso, e logo depois de um reset a diferença passa de segundos.
  let resolveReady: () => void;
  const ready = new Promise<void>((resolve) => (resolveReady = resolve));

  const channel = carla
    .channel(`rt01-${crypto.randomUUID()}`)
    .on(
      'postgres_changes',
      { event: 'UPDATE', schema: 'public', table: 'games', filter: `id=eq.${QUINTA_ABERTO}` },
      (payload) => resolveEvent(payload.new as Record<string, unknown>),
    )
    .on('system', {}, (payload: { extension?: string; status?: string }) => {
      if (payload.extension === 'postgres_changes' && payload.status === 'ok') resolveReady();
    })
    .subscribe();

  try {
    await withTimeout(ready, 30_000, 'postgres_changes subscription');

    const { error } = await ana.rpc('regenerate_game_invite', { p_game_id: QUINTA_ABERTO });
    assertEquals(error, null);

    const record = await withTimeout(event, 10_000, 'games update event');
    assertEquals(record.id, QUINTA_ABERTO);
    assert('status' in record, 'the new record has status');
    assert(!('invite_code' in record), 'the new record has no invite_code');
  } finally {
    await carla.removeChannel(channel);
    const { error } = await service
      .from('games')
      .update({ invite_code: SEED_CODE })
      .eq('id', QUINTA_ABERTO);
    if (error) console.error(`Could not restore the seed code: ${error.message}`);
    await ana.auth.signOut();
    await carla.auth.signOut();
  }
});
