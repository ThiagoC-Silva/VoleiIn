// Concorrência nos lembretes (RN111), fatia 7, etapa B. Cenário C19 de
// docs/testes-referencia.md, seção 15.5.
//
// Cada repetição cria um jogo novo da conc-00 com mais duas contas na lista,
// leva o prazo para dentro da janela de 2 horas por uma conexão de postgres e
// dispara juntas duas rodadas de send_game_reminders(), cada uma na sua
// conexão. Outros jogos do banco local (o seed e o pg_cron) podem gerar
// lembretes nas mesmas rodadas: eles são contados à parte e descontados da
// soma dos retornos (research R6 de specs/013-notificacoes-etapa-b).
//
//   SUPABASE_DB_URL=... (padrão: o banco local) mais as variáveis de support.ts.
import { assertEquals } from '@std/assert';
import postgres from 'postgres';
import { concurrencyFixture, newGame } from './support.ts';

const REPETITIONS = 50;
const options = { sanitizeOps: false, sanitizeResources: false };
const dbUrl = Deno.env.get('SUPABASE_DB_URL') ??
  'postgresql://postgres:postgres@127.0.0.1:54322/postgres';

const REMINDER_TYPES = [
  'reminder_cancellation_deadline',
  'reminder_game_start',
  'reminder_complete_game',
];

Deno.test('C19: duas rodadas de lembretes ao mesmo tempo', options, async () => {
  const fixture = await concurrencyFixture();
  const fillers = fixture.accounts.slice(1, 3);
  const setup = postgres(dbUrl, { max: 1, onnotice: () => {} });
  const first = postgres(dbUrl, { max: 1, onnotice: () => {} });
  const second = postgres(dbUrl, { max: 1, onnotice: () => {} });

  const otherGames = async (gameId: string): Promise<number> => {
    const [row] = await setup`
      select count(*)::int as n from public.notifications
      where type::text = any(${REMINDER_TYPES}) and data ->> 'game_id' <> ${gameId}`;
    return row.n;
  };

  try {
    for (let i = 0; i < REPETITIONS; i++) {
      const gameId = await newGame(fixture, 10, fillers);
      const before = await otherGames(gameId);
      await setup`
        update public.games set cancellation_deadline = now() + interval '1 hour'
        where id = ${gameId}`;

      const [[a], [b]] = await Promise.all([
        first`select public.send_game_reminders() as n`,
        second`select public.send_game_reminders() as n`,
      ]);
      const others = (await otherGames(gameId)) - before;

      const perUser = await setup`
        select count(*)::int as n from public.notifications
        where type = 'reminder_cancellation_deadline' and data ->> 'game_id' = ${gameId}
        group by user_id`;
      assertEquals(
        perUser.map((row) => row.n),
        [1, 1, 1],
        `repetition ${i}: each participant has exactly one reminder`,
      );
      assertEquals(a.n + b.n - others, 3, `repetition ${i}: the returns add up to 3`);
    }
  } finally {
    await Promise.all([setup.end(), first.end(), second.end()]);
  }
});
