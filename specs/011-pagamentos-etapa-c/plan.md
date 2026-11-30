# Implementation Plan: Pagamentos, etapa C (fatia 6)

**Branch**: `fatia-6/servidor-c` e `fatia-6/app-c` | **Date**: 2026-11-30 | **Spec**: [spec.md](./spec.md)

## Summary

Duas migrações: `create_delete_account` (`require_uid` com conta ativa, as três políticas da etapa C, `delete_account` e a `change_receiver` sem valor para conta excluída, research R1 a R6) e `create_storage_cleanup` (`list_storage_cleanup`, `mark_receipts_file_deleted`, `pg_net` e o agendamento, research R7 e R9). A Edge Function `storage-cleanup` (R8) e os segredos do Vault no `seed.sql`. No app (sessão 3): a tela Excluir conta da seção 9 do `docs/ui/telas.md`.

## Technical Context

Igual ao das etapas anteriores, mais o `pg_net` (já disponível no Supabase local e na produção). Testes:
- pgTAP: EX01 a EX12 em `delete_account.test.sql`; RS09 e RS10 em `receipt_security.test.sql`; SC07 em `storage_cleanup.test.sql`; B03, B06a e B06c em `base_security.test.sql`.
- Deno: SC01 a SC06 em `storage-cleanup/index_test.ts`; C17 em `_tests/concurrency/payments_test.ts`.

## Constitution Check

| Princípio | Situação |
|-----------|----------|
| I. Documentos como fonte | Passa: R1 a R9 só interpretam os documentos, sem mudar resultado esperado |
| II. Uma fatia por vez | Passa: push dos eventos fica na fatia 7 |
| III. Testes antes | Passa: *commit* só de testes, com a saída da falha |
| IV. O servidor decide | Passa: bloqueios e anonimização numa função SQL, em transação única |
| V. Produção | Passa: com o ensaio, na sessão 4 |

## Complexity Tracking

Sem violações.
