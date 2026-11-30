import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voleiin/core/errors/error_code.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenário S93 de docs/testes-referencia.md, seção 15.6 (docs/ui/telas.md,
/// 10.5; profile-notificacoes.png): a linha Notificações de Meu perfil e o
/// Sair, que tira o token do aparelho antes de encerrar a sessão.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn();
  });

  /// O que o Sair fez, sem o registro do token na abertura.
  List<String> exitSteps() =>
      h.pushLog.where((e) => !e.startsWith('registerDeviceToken:')).toList();

  Future<void> tapSignOut(WidgetTester tester) async {
    final signOut = find.text(l10nPt.authLogout);
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();
  }

  testWidgets('S93: a linha Notificações, depois de Chave Pix, abre as '
      'preferências', (tester) async {
    await h.pumpApp(tester, location: '/profile');

    final row = find.text(l10nPt.profileNotifications);
    expect(row, findsOneWidget);
    expect(
      tester.getTopLeft(row).dy,
      greaterThan(tester.getTopLeft(find.text(l10nPt.profilePix)).dy),
    );

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(h.location, '/profile/notifications');
  });

  testWidgets('S93: Sair apaga o token, chama deleteToken e encerra a sessão, '
      'nessa ordem', (tester) async {
    await h.pumpApp(tester, location: '/profile');

    await tapSignOut(tester);

    expect(exitSteps(), [
      'removeDeviceToken:tok-device',
      'deleteToken',
      'signOut',
    ]);
  });

  testWidgets('S93: Sair sem conexão encerra a sessão mesmo com as duas '
      'falhas', (tester) async {
    h.notifications.removeTokenError = const AppException(
      ErrorCode.noConnection,
    );
    h.messaging.deleteTokenError = Exception('SERVICE_NOT_AVAILABLE');
    await h.pumpApp(tester, location: '/profile');

    await tapSignOut(tester);

    expect(exitSteps(), [
      'removeDeviceToken:tok-device',
      'deleteToken',
      'signOut',
    ]);
    expect(find.byType(SnackBar), findsNothing);
  });
}
