import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/notification_fakes.dart';
import '../../../helpers/test_app.dart';

/// Cenário S90 de docs/testes-referencia.md, seção 15.6 (docs/ui/telas.md,
/// 10.1; games-sino.png e profile-notificacoes.png): o sino no topo das
/// quatro abas, com o ponto de não lida.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn();
  });

  Finder bell() => find.byTooltip(l10nPt.notificationsTitle);
  Finder bellWithDot() => find.byTooltip(l10nPt.notificationsUnreadLabel);
  Finder dot() => find.byKey(const Key('notificationsUnreadDot'));

  for (final tab in const ['/games', '/groups', '/charges', '/profile']) {
    testWidgets('S90: em $tab, sem não lidas, o sino não tem ponto', (
      tester,
    ) async {
      h.notifications.items.add(notification(readAt: thursdayNight));

      await h.pumpApp(tester, location: tab);

      expect(bell(), findsOneWidget);
      expect(bellWithDot(), findsNothing);
      expect(dot(), findsNothing);
    });

    testWidgets('S90: em $tab, com uma não lida, o sino tem o ponto', (
      tester,
    ) async {
      h.notifications.items.add(notification());

      await h.pumpApp(tester, location: tab);

      expect(bellWithDot(), findsOneWidget);
      expect(dot(), findsOneWidget);
      expect(bell(), findsNothing);
    });
  }

  testWidgets('S90: um evento do Realtime acende o ponto sem recarregar', (
    tester,
  ) async {
    await h.pumpApp(tester, location: '/games');
    expect(dot(), findsNothing);
    expect(h.notifications.isWatched, isTrue);

    h.notifications.realtimeInsert(notification());
    await tester.pumpAndSettle();

    expect(dot(), findsOneWidget);
    expect(bellWithDot(), findsOneWidget);
  });

  testWidgets('S90: tocar no sino abre /notifications', (tester) async {
    await h.pumpApp(tester, location: '/charges');

    await tester.tap(bell());
    await tester.pumpAndSettle();

    expect(h.location, '/notifications');
    expect(
      find.widgetWithText(AppBar, l10nPt.notificationsTitle),
      findsOneWidget,
    );
  });

  testWidgets('S90: as telas internas não mostram o sino', (tester) async {
    h.notifications.items.add(notification());
    await h.pumpApp(tester, location: '/profile');

    await h.push(tester, '/profile/notifications');

    expect(bell(), findsNothing);
    expect(bellWithDot(), findsNothing);
  });
}
