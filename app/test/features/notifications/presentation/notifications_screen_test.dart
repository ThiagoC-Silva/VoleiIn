import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/core/theme/app_theme.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/notification_fakes.dart';
import '../../../helpers/test_app.dart';

/// Cenário S91 de docs/testes-referencia.md, seção 15.6 (docs/ui/telas.md,
/// 10.2; notifications.png e notifications-vazio.png): o histórico, da mais
/// nova para a mais antiga, com o texto que o servidor gravou.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
  });

  const chargeId = '00000000-0000-0000-0000-000000000501';
  const groupId = '00000000-0000-0000-0000-000000000101';

  /// As três do Fábio no briefing: o valor a pagar não lido, o jogo
  /// confirmado e a entrada no grupo, lidos.
  void three() {
    h.notifications.items.addAll([
      notification(
        id: 'n-group',
        type: 'group_join_decided',
        title: 'Vôlei de Quinta',
        body: 'Sua entrada no grupo foi aprovada.',
        data: const {'group_id': groupId, 'approved': true},
        createdAt: DateTime.utc(2026, 11, 16, 12, 10),
        readAt: DateTime.utc(2026, 11, 16, 13),
      ),
      notification(),
      notification(
        id: 'n-confirmed',
        type: 'game_confirmed',
        body: 'A lista encheu. O jogo está confirmado.',
        data: const {'game_id': '00000000-0000-0000-0000-000000000201'},
        createdAt: DateTime.utc(2026, 11, 17, 17, 32),
        readAt: DateTime.utc(2026, 11, 17, 18),
      ),
    ]);
  }

  Finder row(String id) => find.byKey(Key('notification-$id'));
  Finder dotIn(String id) => find.descendant(
    of: row(id),
    matching: find.byKey(const Key('notificationUnreadDot')),
  );
  Finder markAll() => find.text(l10nPt.notificationsMarkAllRead);

  testWidgets('S91: da mais nova para a mais antiga, o ponto só na não lida', (
    tester,
  ) async {
    three();
    await h.pumpApp(tester, location: '/notifications');

    final yCharge = tester.getTopLeft(row(chargeNotificationId)).dy;
    final yConfirmed = tester.getTopLeft(row('n-confirmed')).dy;
    final yGroup = tester.getTopLeft(row('n-group')).dy;
    expect(yCharge, lessThan(yConfirmed));
    expect(yConfirmed, lessThan(yGroup));

    expect(find.text('Jogo concluído. Sua parte: R\$ 20,84.'), findsOneWidget);
    expect(find.text('Quadra do Sesc · qui, 19/11'), findsNWidgets(2));
    expect(find.text('Vôlei de Quinta'), findsOneWidget);
    expect(find.text('Sua entrada no grupo foi aprovada.'), findsOneWidget);
    expect(
      find.text(
        l10nPt.notificationsTime(
          formatShortDate(thursdayNight),
          formatTime(thursdayNight),
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('qui, 19/11 · 22:05'), findsOneWidget);

    expect(dotIn(chargeNotificationId), findsOneWidget);
    expect(dotIn('n-confirmed'), findsNothing);
    expect(dotIn('n-group'), findsNothing);
    expect(markAll(), findsOneWidget);
  });

  testWidgets('S91: a não lida tem o fundo surfaceHigh; a lida, o da tela', (
    tester,
  ) async {
    three();
    await h.pumpApp(tester, location: '/notifications');

    Color? background(String id) => tester
        .widget<Material>(
          find.descendant(of: row(id), matching: find.byType(Material)).first,
        )
        .color;
    expect(
      background(chargeNotificationId),
      appTheme.colorScheme.surfaceContainerHigh,
    );
    expect(background('n-confirmed'), Colors.transparent);
  });

  testWidgets(
    'S91: tocar na não lida de charge_created grava read_at e abre o valor',
    (tester) async {
      three();
      await h.pumpApp(tester, location: '/notifications');

      await tester.tap(row(chargeNotificationId));
      await tester.pumpAndSettle();

      expect(h.pushLog, contains('markRead:$chargeNotificationId'));
      expect(h.location, '/charges/$chargeId');
    },
  );

  testWidgets('S91: tocar numa removed_from_group só grava read_at', (
    tester,
  ) async {
    h.notifications.items.add(
      notification(
        id: 'n-removed',
        type: 'removed_from_group',
        title: 'Vôlei de Quinta',
        body: 'Você foi removido do grupo.',
        data: const {'group_id': groupId},
      ),
    );
    await h.pumpApp(tester, location: '/notifications');

    await tester.tap(row('n-removed'));
    await tester.pumpAndSettle();

    expect(h.pushLog, contains('markRead:n-removed'));
    expect(h.location, '/notifications');
    expect(dotIn('n-removed'), findsNothing);
  });

  testWidgets('S91: Marcar todas como lidas faz um update e o botão some', (
    tester,
  ) async {
    three();
    h.notifications.items.add(
      notification(
        id: 'n-reminder',
        type: 'reminder_game_start',
        body: 'O jogo começa às 20:00.',
        data: const {'game_id': '00000000-0000-0000-0000-000000000201'},
        createdAt: DateTime.utc(2026, 11, 19, 21),
      ),
    );
    await h.pumpApp(tester, location: '/notifications');
    expect(dotIn('n-reminder'), findsOneWidget);

    await tester.tap(markAll());
    await tester.pumpAndSettle();

    expect(h.pushLog.where((e) => e == 'markAllRead'), hasLength(1));
    expect(h.pushLog.where((e) => e.startsWith('markRead:')), isEmpty);
    expect(markAll(), findsNothing);
    expect(dotIn(chargeNotificationId), findsNothing);
    expect(dotIn('n-reminder'), findsNothing);
  });

  testWidgets('S91: sem notificações, o estado vazio', (tester) async {
    await h.pumpApp(tester, location: '/notifications');

    expect(find.text(l10nPt.notificationsEmpty), findsOneWidget);
    expect(find.text(l10nPt.notificationsEmptyHint), findsOneWidget);
    expect(markAll(), findsNothing);
  });

  testWidgets('S91: com 31, rolar até o fim carrega a 31ª', (tester) async {
    for (var i = 1; i <= 31; i++) {
      h.notifications.items.add(
        notification(
          id: 'n$i',
          body: 'Aviso $i',
          readAt: thursdayNight,
          createdAt: thursdayNight.subtract(Duration(minutes: i)),
        ),
      );
    }
    await h.pumpApp(tester, location: '/notifications');
    expect(find.text('Aviso 31'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Aviso 31'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Aviso 31'), findsOneWidget);
    expect(h.notifications.pageReads, 2);
  });

  testWidgets('S91: a falha da página seguinte mostra a linha de erro', (
    tester,
  ) async {
    for (var i = 1; i <= 31; i++) {
      h.notifications.items.add(
        notification(
          id: 'n$i',
          body: 'Aviso $i',
          readAt: thursdayNight,
          createdAt: thursdayNight.subtract(Duration(minutes: i)),
        ),
      );
    }
    h.notifications.fetchMoreError = const AppException(ErrorCode.noConnection);
    await h.pumpApp(tester, location: '/notifications');

    final retry = find.text(l10nPt.commonTryAgain);
    await tester.scrollUntilVisible(
      retry,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Aviso 30'), findsOneWidget);

    h.notifications.fetchMoreError = null;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Aviso 31'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Aviso 31'), findsOneWidget);
  });

  testWidgets('S91: uma notificação pelo Realtime entra no topo', (
    tester,
  ) async {
    three();
    await h.pumpApp(tester, location: '/notifications');

    h.notifications.realtimeInsert(
      notification(
        id: 'n-new',
        type: 'game_cancelled',
        body: 'O jogo foi cancelado.',
        data: const {'game_id': '00000000-0000-0000-0000-000000000201'},
        createdAt: thursdayNight.add(const Duration(hours: 1)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('O jogo foi cancelado.'), findsOneWidget);
    expect(dotIn('n-new'), findsOneWidget);
    expect(
      tester.getTopLeft(row('n-new')).dy,
      lessThan(tester.getTopLeft(row(chargeNotificationId)).dy),
    );
  });

  testWidgets('S91: erro ao carregar, com Tentar de novo', (tester) async {
    h.notifications.fetchError = const AppException(ErrorCode.noConnection);
    await h.pumpApp(tester, location: '/notifications');

    expect(find.text(l10nPt.commonTryAgain), findsOneWidget);

    h.notifications.fetchError = null;
    three();
    await tester.tap(find.text(l10nPt.commonTryAgain));
    await tester.pumpAndSettle();

    expect(row(chargeNotificationId), findsOneWidget);
  });
}
