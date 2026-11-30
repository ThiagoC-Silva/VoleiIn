import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/errors/error_code.dart';

import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenários S86 a S89 (Excluir conta) de docs/testes-referencia.md, seção 14.8
/// (docs/ui/telas.md, 9.6; profileDelete*.png).
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn();
    when(() => h.profiles.deleteAccount()).thenAnswer((_) async {});
    when(() => h.auth.signOutAfterDeletion()).thenAnswer((_) async {
      h.signedOut();
    });
  });

  const allReasons = [
    'pending_charges',
    'pending_receivables',
    'last_group_admin',
    'game_sole_admin',
    'game_receiver',
    'unfinished_game',
  ];

  List<String> reasonTexts() => [
    l10nPt.deleteBlockedPendingCharges,
    l10nPt.deleteBlockedPendingReceivables,
    l10nPt.deleteBlockedLastGroupAdmin,
    l10nPt.deleteBlockedGameSoleAdmin,
    l10nPt.deleteBlockedGameReceiver,
    l10nPt.deleteBlockedUnfinishedGame,
  ];

  void blocked([List<String> reasons = allReasons]) {
    when(
      () => h.profiles.deleteAccount(),
    ).thenThrow(AppException(ErrorCode.accountDeleteBlocked, reasons: reasons));
  }

  Future<void> open(WidgetTester tester, {double textScale = 1.0}) async {
    await h.pumpApp(tester, location: '/profile', textScale: textScale);
    await h.push(tester, '/profile/delete');
  }

  Future<void> tapDelete(WidgetTester tester) async {
    await tester.tap(find.text(l10nPt.deleteAction));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tapDelete(tester);
    await tester.tap(find.text(l10nPt.deleteConfirmAction));
    await tester.pumpAndSettle();
  }

  group('S86: Excluir conta', () {
    testWidgets('a linha do Perfil abre a tela, com os dois avisos', (
      tester,
    ) async {
      await h.pumpApp(tester, location: '/profile');

      final row = find.text(l10nPt.deleteAccount);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(h.location, '/profile/delete');
      expect(find.text(l10nPt.deleteLosesTitle), findsOneWidget);
      expect(find.text(l10nPt.deleteLoses), findsOneWidget);
      expect(find.text(l10nPt.deleteKeepsTitle), findsOneWidget);
      expect(find.text(l10nPt.deleteKeeps), findsOneWidget);
      expect(find.text(l10nPt.deleteNoUndo), findsOneWidget);
      expect(find.text(l10nPt.deleteBlockedTitle), findsNothing);
    });

    testWidgets('Excluir minha conta e Voltar: nada é chamado', (tester) async {
      await open(tester);
      await tapDelete(tester);

      expect(find.text(l10nPt.deleteConfirmTitle), findsOneWidget);
      expect(find.text(l10nPt.deleteConfirmBody), findsOneWidget);

      await tester.tap(find.text(l10nPt.commonBack));
      await tester.pumpAndSettle();

      expect(find.text(l10nPt.deleteConfirmTitle), findsNothing);
      expect(h.location, '/profile/delete');
      verifyNever(() => h.profiles.deleteAccount());
    });

    testWidgets(
      'confirma: delete_account, encerra a sessão e o login mostra accountDeleted',
      (tester) async {
        await open(tester);
        await confirm(tester);

        verify(() => h.profiles.deleteAccount()).called(1);
        verify(() => h.auth.signOutAfterDeletion()).called(1);
        expect(h.location, '/login');
        expect(find.text(l10nPt.accountDeleted), findsOneWidget);
      },
    );

    testWidgets('sem conexão: o erro, e a conta continua', (tester) async {
      when(() => h.profiles.deleteAccount())
          .thenThrow(const AppException(ErrorCode.noConnection));
      await open(tester);
      await confirm(tester);

      expect(find.text(l10nPt.errorNoConnection), findsOneWidget);
      expect(h.location, '/profile/delete');
      verifyNever(() => h.auth.signOutAfterDeletion());
    });
  });

  group('S87: exclusão bloqueada', () {
    testWidgets('o título e as seis linhas, na ordem do servidor', (
      tester,
    ) async {
      blocked();
      await open(tester);
      await confirm(tester);

      expect(find.text(l10nPt.deleteBlockedTitle), findsOneWidget);
      final texts = reasonTexts();
      for (var i = 0; i < texts.length; i++) {
        expect(find.text(texts[i]), findsOneWidget, reason: allReasons[i]);
        if (i > 0) {
          expect(
            tester.getTopLeft(find.text(texts[i])).dy,
            greaterThan(tester.getTopLeft(find.text(texts[i - 1])).dy),
            reason: '${allReasons[i]} depois de ${allReasons[i - 1]}',
          );
        }
      }
      // O botão fica desativado enquanto o bloqueio está na tela
      // (profileDelete-bloqueada.png).
      expect(
        tester
            .widget<OutlinedButton>(
              find.ancestor(
                of: find.text(l10nPt.deleteAction),
                matching: find.byType(OutlinedButton),
              ),
            )
            .onPressed,
        isNull,
      );
      verifyNever(() => h.auth.signOutAfterDeletion());
    });

    testWidgets('a ordem é a do servidor, não a da tabela', (tester) async {
      blocked(['unfinished_game', 'pending_charges']);
      await open(tester);
      await confirm(tester);

      expect(find.text(l10nPt.deleteBlockedPendingReceivables), findsNothing);
      expect(
        tester.getTopLeft(find.text(l10nPt.deleteBlockedPendingCharges)).dy,
        greaterThan(
          tester.getTopLeft(find.text(l10nPt.deleteBlockedUnfinishedGame)).dy,
        ),
      );
    });

    for (final (index, destination) in [
      (0, '/charges'),
      (1, '/charges'),
      (2, '/groups'),
      (3, '/games'),
      (4, '/games'),
      (5, '/games'),
    ]) {
      testWidgets('${allReasons[index]} leva a $destination', (tester) async {
        blocked();
        await open(tester);
        await confirm(tester);

        final line = find.text(reasonTexts()[index]);
        await tester.ensureVisible(line);
        await tester.pumpAndSettle();
        await tester.tap(line);
        await tester.pumpAndSettle();

        expect(h.location, destination);
      });
    }
  });

  group('S88: fonte em 150%', () {
    testWidgets('a tela, sem overflow', (tester) async {
      await open(tester, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a confirmação, sem overflow', (tester) async {
      await open(tester, textScale: 1.5);
      await tapDelete(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bloqueada com os seis motivos, sem overflow', (tester) async {
      blocked();
      await open(tester, textScale: 1.5);
      await confirm(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('S89: TalkBack', () {
    testWidgets('o título, e os botões com rótulo e 48 dp', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);

      expect(find.bySemanticsLabel(l10nPt.deleteAccount), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('bloqueada: as linhas com rótulo e 48 dp', (tester) async {
      final semantics = tester.ensureSemantics();
      blocked();
      await open(tester);
      await confirm(tester);

      for (final text in reasonTexts()) {
        expect(find.bySemanticsLabel(text), findsOneWidget);
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  });
}
