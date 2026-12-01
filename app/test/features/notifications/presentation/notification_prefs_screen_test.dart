import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/core/push/push_messaging.dart';
import 'package:voleiin/features/notifications/domain/notification_models.dart';
import 'package:voleiin/shared/widgets/bottom_nav.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenário S92 de docs/testes-referencia.md, seção 15.6 (docs/ui/telas.md,
/// 10.4; profileNotifications.png e profileNotifications-permissao.png): as
/// seis categorias e o aviso de permissão do Android.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
  });

  const path = '/profile/notifications';

  Finder switchOf(String label) => find.descendant(
    of: find.byKey(Key('notificationCategory-$label')),
    matching: find.byType(Switch),
  );

  bool isOn(WidgetTester tester, String label) =>
      tester.widget<Switch>(switchOf(label)).value;

  final rows = [
    (
      NotificationCategory.groups,
      l10nPt.notificationCategoryGroups,
      l10nPt.notificationCategoryGroupsHint,
    ),
    (
      NotificationCategory.games,
      l10nPt.notificationCategoryGames,
      l10nPt.notificationCategoryGamesHint,
    ),
    (
      NotificationCategory.gameReminders,
      l10nPt.notificationCategoryReminders,
      l10nPt.notificationCategoryRemindersHint,
    ),
    (
      NotificationCategory.completion,
      l10nPt.notificationCategoryCompletion,
      l10nPt.notificationCategoryCompletionHint,
    ),
    (
      NotificationCategory.chargeReminder,
      l10nPt.notificationCategoryChargeReminder,
      l10nPt.notificationCategoryChargeReminderHint,
    ),
    (
      NotificationCategory.payments,
      l10nPt.notificationCategoryPayments,
      l10nPt.notificationCategoryPaymentsHint,
    ),
  ];

  testWidgets('S92: sem linhas, seis interruptores ligados, na ordem', (
    tester,
  ) async {
    await h.pumpApp(tester, location: path);

    expect(find.text(l10nPt.notificationPrefsIntro), findsOneWidget);
    expect(find.byType(VoleiBottomNav), findsOneWidget);
    double? previous;
    for (final (category, label, hint) in rows) {
      // "Grupos" e "Jogos" também estão na barra inferior.
      Finder inRow(String text) => find.descendant(
        of: find.byKey(Key('notificationCategory-${category.value}')),
        matching: find.text(text),
      );
      expect(inRow(label), findsOneWidget, reason: label);
      expect(inRow(hint), findsOneWidget, reason: hint);
      expect(isOn(tester, category.value), isTrue, reason: label);
      final y = tester.getTopLeft(inRow(label)).dy;
      if (previous != null) expect(y, greaterThan(previous), reason: label);
      previous = y;
    }
    expect(find.text(l10nPt.notificationPrefsSystemOff), findsNothing);
  });

  testWidgets('S92: a linha gravada desligada aparece desligada', (
    tester,
  ) async {
    h.notifications.preferences[NotificationCategory.chargeReminder] = false;
    h.notifications.preferences[NotificationCategory.games] = true;

    await h.pumpApp(tester, location: path);

    expect(isOn(tester, 'charge_reminder'), isFalse);
    expect(isOn(tester, 'games'), isTrue);
    expect(isOn(tester, 'groups'), isTrue);
  });

  testWidgets('S92: desligar Cobrança diária grava (charge_reminder, false)', (
    tester,
  ) async {
    await h.pumpApp(tester, location: path);

    await tester.ensureVisible(switchOf('charge_reminder'));
    await tester.pumpAndSettle();
    await tester.tap(switchOf('charge_reminder'));
    await tester.pumpAndSettle();

    expect(h.pushLog, contains('setPreference:charge_reminder:false'));
    expect(isOn(tester, 'charge_reminder'), isFalse);
    expect(find.byType(FilledButton), findsNothing);
  });

  // Achado da sessão 4 (L28 instável): cada toque grava em dois passos, e
  // dois toques seguidos chegavam ao servidor fora de ordem.
  testWidgets('S92: dois toques seguidos, o servidor fica com o último', (
    tester,
  ) async {
    h.notifications.holdPreferences = true;
    await h.pumpApp(tester, location: path);

    await tester.ensureVisible(switchOf('charge_reminder'));
    await tester.pumpAndSettle();
    await tester.tap(switchOf('charge_reminder'));
    await tester.pump();
    await tester.tap(switchOf('charge_reminder'));
    await tester.pump();
    expect(isOn(tester, 'charge_reminder'), isTrue);

    // O servidor responde sempre à gravação mais nova antes das outras.
    final held = h.notifications.heldPreferences;
    for (var round = 0; round < 10 && held.isNotEmpty; round++) {
      held.removeLast().complete();
      await tester.pumpAndSettle();
    }
    expect(held, isEmpty);

    expect(
      h.notifications.preferences[NotificationCategory.chargeReminder],
      isTrue,
    );
    expect(isOn(tester, 'charge_reminder'), isTrue);
  });

  testWidgets('S92: a gravação falha, o interruptor volta e o SnackBar', (
    tester,
  ) async {
    h.notifications.preferenceError = const AppException(
      ErrorCode.noConnection,
    );
    await h.pumpApp(tester, location: path);

    await tester.ensureVisible(switchOf('charge_reminder'));
    await tester.pumpAndSettle();
    await tester.tap(switchOf('charge_reminder'));
    await tester.pumpAndSettle();

    expect(isOn(tester, 'charge_reminder'), isTrue);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(l10nPt.errorNoConnection),
      ),
      findsOneWidget,
    );
  });

  testWidgets('S92: permissão negada, o aviso com Permitir notificações', (
    tester,
  ) async {
    h.messaging.permissionState = PushPermission.denied;
    h.messaging.requestResult = PushPermission.granted;
    await h.pumpApp(tester, location: path);

    expect(find.text(l10nPt.notificationPrefsSystemOff), findsOneWidget);
    final allow = find.text(l10nPt.notificationPrefsAllow);
    expect(allow, findsOneWidget);

    await tester.tap(allow);
    await tester.pumpAndSettle();

    expect(h.messaging.permissionRequests, 1);
    expect(find.text(l10nPt.notificationPrefsSystemOff), findsNothing);
  });

  testWidgets('S92: negada de vez, o aviso das configurações, sem botão', (
    tester,
  ) async {
    h.messaging.permissionState = PushPermission.denied;
    h.messaging.requestResult = PushPermission.blocked;
    await h.pumpApp(tester, location: path);

    await tester.tap(find.text(l10nPt.notificationPrefsAllow));
    await tester.pumpAndSettle();

    expect(find.text(l10nPt.notificationPrefsSystemBlocked), findsOneWidget);
    expect(find.text(l10nPt.notificationPrefsSystemOff), findsNothing);
    expect(find.text(l10nPt.notificationPrefsAllow), findsNothing);
  });

  testWidgets('S92: no Android 12, desligadas nas configurações', (
    tester,
  ) async {
    h.messaging.permissionState = PushPermission.blocked;
    await h.pumpApp(tester, location: path);

    expect(find.text(l10nPt.notificationPrefsSystemBlocked), findsOneWidget);
    expect(find.text(l10nPt.notificationPrefsAllow), findsNothing);
  });

  testWidgets('S92: erro ao ler, com Tentar de novo', (tester) async {
    h.notifications.fetchError = const AppException(ErrorCode.noConnection);
    await h.pumpApp(tester, location: path);

    expect(find.text(l10nPt.commonTryAgain), findsOneWidget);
  });
}
