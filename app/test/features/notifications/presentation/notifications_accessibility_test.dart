import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/core/push/push_messaging.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/notification_fakes.dart';
import '../../../helpers/test_app.dart';

/// Cenários S96 e S97 de docs/testes-referencia.md, seção 15.6, com as telas
/// da etapa A (o sino, Notificações e Preferências): fonte do sistema em
/// 150% num celular pequeno, sem overflow (RNF05), e a leitura pelo TalkBack.
void main() {
  late TestHarness h;
  const small = Size(360, 640);

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
    h.notifications.items.addAll([
      notification(
        title: 'Quadra Poliesportiva do Sesc Parnaíba, ao lado da praça · qui, 19/11',
        body:
            'Ana Souza de Oliveira Albuquerque passou a ser o recebedor. Sua '
            'parte: R\$ 20,84. Confira o rateio e pague pelo Pix.',
      ),
      notification(
        id: 'n-read',
        type: 'game_confirmed',
        body: 'A lista encheu. O jogo está confirmado.',
        readAt: thursdayNight,
        createdAt: thursdayNight.subtract(const Duration(days: 2)),
      ),
    ]);
  });

  group('S96: fonte em 150%', () {
    for (final tab in const ['/games', '/groups', '/charges', '/profile']) {
      testWidgets('o topo de $tab com o sino', (tester) async {
        await h.pumpApp(tester, location: tab, textScale: 1.5, size: small);
        expect(tester.takeException(), isNull);
        expect(find.byTooltip(l10nPt.notificationsUnreadLabel), findsOneWidget);
      });
    }

    testWidgets('Notificações', (tester) async {
      await h.pumpApp(
        tester,
        location: '/notifications',
        textScale: 1.5,
        size: small,
      );
      expect(tester.takeException(), isNull);
      expect(find.text(l10nPt.notificationsMarkAllRead), findsOneWidget);
    });

    testWidgets('Notificações vazia', (tester) async {
      h.notifications.items.clear();
      await h.pumpApp(
        tester,
        location: '/notifications',
        textScale: 1.5,
        size: small,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Preferências, com o aviso de permissão', (tester) async {
      h.messaging.permissionState = PushPermission.denied;
      await h.pumpApp(
        tester,
        location: '/profile/notifications',
        textScale: 1.5,
        size: small,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text(l10nPt.notificationCategoryPaymentsHint),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('S97: TalkBack', () {
    testWidgets('o sino diz se há novas, com 48 x 48', (tester) async {
      final semantics = tester.ensureSemantics();
      await h.pumpApp(tester, location: '/games');

      expect(
        find.bySemanticsLabel(l10nPt.notificationsUnreadLabel),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('cada linha é lida inteira, com Não lida quando for o caso', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await h.pumpApp(tester, location: '/notifications');

      final time = l10nPt.notificationsTime(
        formatShortDate(thursdayNight),
        formatTime(thursdayNight),
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            'Quadra Poliesportiva.*\n?.*Ana Souza.*$time.*'
            '${l10nPt.notificationsUnread}',
            dotAll: true,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('A lista encheu.*', dotAll: true)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp('A lista encheu.*${l10nPt.notificationsUnread}', dotAll: true),
        ),
        findsNothing,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    testWidgets('interruptores com o rótulo e a linha de apoio', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await h.pumpApp(tester, location: '/profile/notifications');

      expect(
        find.bySemanticsLabel(
          RegExp(
            '${l10nPt.notificationCategoryGroups}.*'
            '${l10nPt.notificationCategoryGroupsHint}',
            dotAll: true,
          ),
        ),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  });
}
