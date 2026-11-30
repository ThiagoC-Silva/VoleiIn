-- Agendamento da limpeza do Storage (fatia 6, etapa C). Cenário SC07 de
-- docs/testes-referencia.md, seção 14.4 (RN91). SC01 a SC06 ficam em
-- supabase/functions/storage-cleanup/index_test.ts.

begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(2);

select is(
  (select count(*)::int from cron.job where jobname = 'storage-cleanup' and active),
  1, 'SC07a: uma tarefa ativa de storage-cleanup no pg_cron'
);
select is(
  (select schedule from cron.job where jobname = 'storage-cleanup'),
  '0 7 * * *', 'SC07b: diária, às 7h UTC (4h em America/Fortaleza)'
);

select * from finish();
rollback;
