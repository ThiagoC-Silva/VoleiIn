import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/features/notifications/domain/notification_route.dart';

/// Cenário U16 de docs/testes-referencia.md, seção 15.6: a rota de cada
/// notificação, pela tabela de docs/ui/telas.md (10.3), com o `data` mínimo.
void main() {
  const groupId = '00000000-0000-0000-0000-000000000101';
  const game = '00000000-0000-0000-0000-000000000201';
  const charge = '00000000-0000-0000-0000-000000000501';
  const receipt = '00000000-0000-0000-0000-000000000601';

  group('U16: grupos', () {
    test('group_join_requested abre os pedidos do grupo', () {
      expect(
        notificationRoute('group_join_requested', {'group_id': groupId}),
        '/groups/$groupId/requests',
      );
    });

    test('group_join_decided aprovado abre o grupo', () {
      expect(
        notificationRoute('group_join_decided', {
          'group_id': groupId,
          'approved': true,
        }),
        '/groups/$groupId',
      );
    });

    test('group_join_decided recusado não tem rota', () {
      expect(
        notificationRoute('group_join_decided', {
          'group_id': groupId,
          'approved': false,
        }),
        isNull,
      );
    });

    test('removed_from_group não tem rota', () {
      expect(
        notificationRoute('removed_from_group', {'group_id': groupId}),
        isNull,
      );
    });
  });

  group('U16: jogos', () {
    for (final type in const [
      'game_confirmed',
      'game_updated',
      'game_cancelled',
      'waitlist_slot_opened',
      'removed_from_game',
      'reminder_cancellation_deadline',
      'reminder_game_start',
      'reminder_complete_game',
      'receiver_changed',
    ]) {
      test('$type abre o detalhe do jogo', () {
        expect(notificationRoute(type, {'game_id': game}), '/games/$game');
      });
    }

    test('game_completed abre o Rateio', () {
      expect(
        notificationRoute('game_completed', {'game_id': game}),
        '/games/$game/split',
      );
    });
  });

  group('U16: valores e comprovantes', () {
    for (final type in const [
      'charge_created',
      'charge_paid',
      'charge_back_to_pending',
    ]) {
      test('$type abre o valor a pagar', () {
        expect(
          notificationRoute(type, {'game_id': game, 'charge_id': charge}),
          '/charges/$charge',
        );
      });
    }

    test('penalty_waived com charge_id abre o valor a pagar', () {
      expect(
        notificationRoute('penalty_waived', {
          'game_id': game,
          'charge_id': charge,
        }),
        '/charges/$charge',
      );
    });

    test('penalty_waived sem charge_id (isenção automática) abre o jogo', () {
      expect(
        notificationRoute('penalty_waived', {'game_id': game}),
        '/games/$game',
      );
    });

    test('charge_reminder abre Cobranças', () {
      expect(
        notificationRoute('charge_reminder', {
          'total_cents': 4168,
          'games_count': 2,
        }),
        '/charges',
      );
    });

    for (final type in const ['receipt_needs_review', 'payment_received']) {
      test('$type abre o comprovante', () {
        expect(
          notificationRoute(type, {
            'game_id': game,
            'charge_id': charge,
            'receipt_id': receipt,
          }),
          '/receipts/$receipt',
        );
      });
    }
  });

  test('U16: tipo que o app não conhece não tem rota', () {
    expect(notificationRoute('new_type_from_v2', {'game_id': game}), isNull);
  });

  test('U16: data sem o id que a rota pede não tem rota', () {
    expect(notificationRoute('charge_created', const {}), isNull);
  });
}
