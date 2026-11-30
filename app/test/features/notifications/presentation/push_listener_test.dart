import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/push/push_messaging.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/notification_fakes.dart';
import '../../../helpers/test_app.dart';

/// Cenário S94 de docs/testes-referencia.md, seção 15.6 (docs/ui/telas.md,
/// 10.3 e 10.6): o app aberto por um push, o toque no push, o pedido de
/// permissão e o registro do token.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
  });

  const gameId = '00000000-0000-0000-0000-000000000201';
  const chargeId = '00000000-0000-0000-0000-000000000501';

  const chargePush = PushOpen(
    notificationId: chargeNotificationId,
    type: 'charge_created',
    data: {'game_id': gameId, 'charge_id': chargeId, 'origin': 'completion'},
  );

  testWidgets('S94: aberto por um push de charge_created, com sessão, vai '
      'para o valor e grava read_at', (tester) async {
    h.signedIn(userId: brunoId);
    h.messaging.launch = chargePush;

    await h.pumpApp(tester);

    expect(h.location, '/charges/$chargeId');
    expect(h.pushLog, contains('markRead:$chargeNotificationId'));
  });

  testWidgets('S94: o push espera a conferência dos termos', (tester) async {
    h.signedIn(userId: brunoId);
    h.termsAccepted(current: '2.0', accepted: '1.0');
    h.messaging.launch = chargePush;

    await h.pumpApp(tester);

    expect(h.location, '/terms');
    expect(h.pushLog, isNot(contains('markRead:$chargeNotificationId')));
  });

  testWidgets('S94: aberto por um push sem sessão, vai para o login', (
    tester,
  ) async {
    h.signedOut();
    h.messaging.launch = chargePush;

    await h.pumpApp(tester);

    expect(h.location, '/login');
    expect(h.pushLog, isNot(contains('markRead:$chargeNotificationId')));
  });

  testWidgets('S94: push tocado com o app em segundo plano vai para a rota', (
    tester,
  ) async {
    h.signedIn(userId: brunoId);
    await h.pumpApp(tester, location: '/groups');

    h.messaging.tap(
      const PushOpen(
        notificationId: 'n-cancelled',
        type: 'game_cancelled',
        data: {'game_id': gameId},
      ),
    );
    await tester.pumpAndSettle();

    expect(h.location, '/games/$gameId');
    expect(h.pushLog, contains('markRead:n-cancelled'));
  });

  testWidgets('S94: push sem rota só grava read_at', (tester) async {
    h.signedIn(userId: brunoId);
    await h.pumpApp(tester, location: '/groups');

    h.messaging.tap(
      const PushOpen(
        notificationId: 'n-removed',
        type: 'removed_from_group',
        data: {'group_id': '00000000-0000-0000-0000-000000000101'},
      ),
    );
    await tester.pumpAndSettle();

    expect(h.location, '/groups');
    expect(h.pushLog, contains('markRead:n-removed'));
  });

  testWidgets('S94: na primeira chegada às abas no Android 13, o pedido de '
      'permissão aparece uma vez', (tester) async {
    h.signedIn();
    h.messaging.autoRequestAvailable = true;
    h.messaging.permissionState = PushPermission.denied;
    h.messaging.requestResult = PushPermission.denied;

    await h.pumpApp(tester);
    expect(h.location, '/games');
    expect(h.messaging.permissionRequests, 1);

    // Segunda chegada: outra aba, a tela de fora das abas e a volta.
    await h.go(tester, '/groups');
    await h.push(tester, '/notifications');
    await h.go(tester, '/games');
    expect(h.messaging.permissionRequests, 1);
  });

  testWidgets('S94: com o pedido já feito antes, não aparece de novo', (
    tester,
  ) async {
    h.signedIn();
    h.messaging.autoRequestAvailable = false;
    h.messaging.permissionState = PushPermission.denied;

    await h.pumpApp(tester);

    expect(h.location, '/games');
    expect(h.messaging.permissionRequests, 0);
  });

  testWidgets('S94: sem sessão, nem pedido de permissão nem registro', (
    tester,
  ) async {
    h.signedOut();
    h.messaging.autoRequestAvailable = true;

    await h.pumpApp(tester);

    expect(h.messaging.permissionRequests, 0);
    expect(
      h.pushLog.where((e) => e.startsWith('registerDeviceToken:')),
      isEmpty,
    );
  });

  testWidgets('S94: register_device_token na abertura e de novo com o token '
      'novo', (tester) async {
    h.signedIn();

    await h.pumpApp(tester);
    expect(h.pushLog, contains('registerDeviceToken:tok-device'));

    h.messaging.refreshToken('tok-new');
    await tester.pumpAndSettle();

    expect(h.pushLog, contains('registerDeviceToken:tok-new'));
  });

  testWidgets('S94: o canal voleiin é criado com o nome do copy.md', (
    tester,
  ) async {
    await h.pumpApp(tester);

    expect(h.messaging.channelName, l10nPt.notificationChannelName);
  });
}
