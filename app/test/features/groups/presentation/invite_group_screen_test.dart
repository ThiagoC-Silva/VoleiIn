import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/features/groups/domain/group_models.dart';

import '../../../helpers/groups_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenário S101 de docs/testes-referencia.md, seção 16.5: o convite de grupo
/// por link, na tela Entrar com código aberta na etapa 2 (RF16;
/// docs/ui/telas.md, 11.2).
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: diegoId);
    h.group(() => quinta(myRole: GroupRole.member));
    when(
      () => h.groups.previewInvite(any()),
    ).thenAnswer((_) async => preview());
    when(() => h.groups.requestJoin(any())).thenAnswer((_) async {});
  });

  Future<void> open(WidgetTester tester, [String code = quintaCode]) async {
    await h.pumpApp(tester, location: '/games');
    await h.push(tester, '/g/$code');
  }

  group('S101: convite de grupo', () {
    testWidgets('com VoleiQuinta1: chama a prévia e mostra a etapa 2', (
      tester,
    ) async {
      await open(tester);

      verify(() => h.groups.previewInvite(quintaCode)).called(1);
      expect(find.text(quintaName), findsOneWidget);
      expect(
        buttonWithText<FilledButton>(l10nPt.groupJoinRequest),
        findsOneWidget,
      );
    });

    testWidgets('com INVITE_INVALID: a etapa 1, com o código no campo e o '
        'erro', (tester) async {
      when(() => h.groups.previewInvite(any())).thenAnswer(
        (_) async => throw const AppException(ErrorCode.inviteInvalid),
      );
      await open(tester);

      expect(find.text(l10nPt.errorInviteInvalid), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, quintaCode);
    });

    testWidgets('código fora do formato: a etapa 1 com o erro, sem chamar a '
        'prévia', (tester) async {
      await open(tester, 'abc');

      expect(find.text(l10nPt.errorInviteInvalid), findsOneWidget);
      verifyNever(() => h.groups.previewInvite(any()));
    });

    testWidgets('voltar na etapa 2 aberta pelo link fecha a tela', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(find.byTooltip(l10nPt.commonBack));
      await tester.pumpAndSettle();

      expect(h.location, '/games');
    });

    testWidgets('Usar outro código leva à etapa 1, com o campo limpo', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(find.text(l10nPt.groupJoinOtherCode));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
      expect(h.location, '/g/$quintaCode');
    });

    testWidgets('sem conexão na prévia: o estado e Tentar de novo', (
      tester,
    ) async {
      var calls = 0;
      when(() => h.groups.previewInvite(any())).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const AppException(ErrorCode.noConnection);
        return preview();
      });
      await open(tester);

      expect(find.text(l10nPt.errorNoConnection), findsOneWidget);
      await tester.tap(find.text(l10nPt.commonTryAgain));
      await tester.pumpAndSettle();

      expect(find.text(quintaName), findsOneWidget);
    });
  });
}
