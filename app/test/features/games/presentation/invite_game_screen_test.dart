import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/features/games/domain/game_models.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/invite_fixtures.dart';
import '../../../helpers/test_app.dart';

/// Cenário S100 de docs/testes-referencia.md, seção 16.5: o convite de jogo
/// por link (RF48, RN50; docs/ui/telas.md, 11.3; inviteGame.png,
/// inviteGame-espera.png e inviteGame-invalido.png), visto pelo Diego.
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: diegoId);
    when(
      () => h.games.previewGameInvite(praiaCode),
    ).thenAnswer((_) async => praiaPreview());
    when(
      () => h.games.joinGame(any(), inviteCode: any(named: 'inviteCode')),
    ).thenAnswer((_) async {});
    when(
      () => h.games.joinWaitlist(any(), inviteCode: any(named: 'inviteCode')),
    ).thenAnswer((_) async {});
    // O detalhe que abre depois da entrada.
    h.game(
      () => game1(
        viewerId: diegoId,
        id: praiaId,
        groupId: null,
        groupName: null,
        locationName: 'Praia do Coqueiro',
        isGroupMember: false,
      ),
    );
  });

  Future<void> open(WidgetTester tester, [String code = praiaCode]) async {
    await h.pumpApp(tester, location: '/games');
    await h.push(tester, '/j/$code');
  }

  Future<void> tapPrimary(WidgetTester tester, String label) async {
    await tester.tap(buttonWithText<FilledButton>(label));
    await tester.pumpAndSettle();
  }

  group('S100: convite de jogo', () {
    testWidgets('Aberto, fora das listas: mostra o jogo e entra na lista', (
      tester,
    ) async {
      await open(tester);

      expect(find.text(l10nPt.inviteGameTitle), findsOneWidget);
      expect(find.text(l10nPt.gameStandalone), findsOneWidget);
      expect(find.text('Praia do Coqueiro'), findsOneWidget);
      expect(find.text(l10nPt.gameListTitle('2', '4')), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Brunão'), findsOneWidget);

      await tapPrimary(tester, l10nPt.gameJoin);

      verify(() => h.games.joinGame(praiaId, inviteCode: praiaCode)).called(1);
      expect(h.location, '/games/$praiaId');
      expect(find.text(l10nPt.gameJoined), findsOneWidget);
      // A prévia não volta.
      h.router.pop();
      await tester.pumpAndSettle();
      expect(h.location, '/games');
    });

    testWidgets('Confirmado: a frase da lista cheia e a espera, com o código', (
      tester,
    ) async {
      when(() => h.games.previewGameInvite(praiaCode)).thenAnswer(
        (_) async => praiaPreview(status: GameStatus.confirmed, slotLimit: 2),
      );
      await open(tester);

      expect(find.text(l10nPt.gameFullHint), findsOneWidget);
      await tapPrimary(tester, l10nPt.gameJoinWaitlist);

      verify(
        () => h.games.joinWaitlist(praiaId, inviteCode: praiaCode),
      ).called(1);
      expect(h.location, '/games/$praiaId');
      expect(find.text(l10nPt.gameJoinedWaitlist), findsOneWidget);
    });

    testWidgets('is_participant: a frase e Abrir o jogo', (tester) async {
      when(
        () => h.games.previewGameInvite(praiaCode),
      ).thenAnswer((_) async => praiaPreview(isParticipant: true));
      await open(tester);

      expect(find.text(l10nPt.inviteGameAlreadyIn), findsOneWidget);
      await tapPrimary(tester, l10nPt.inviteGameOpen);

      expect(h.location, '/games/$praiaId');
      verifyNever(
        () => h.games.joinGame(any(), inviteCode: any(named: 'inviteCode')),
      );
    });

    testWidgets('on_waitlist: a frase da espera', (tester) async {
      when(
        () => h.games.previewGameInvite(praiaCode),
      ).thenAnswer((_) async => praiaPreview(onWaitlist: true));
      await open(tester);

      expect(find.text(l10nPt.inviteGameAlreadyWaiting), findsOneWidget);
      expect(
        buttonWithText<FilledButton>(l10nPt.inviteGameOpen),
        findsOneWidget,
      );
    });

    testWidgets('depois do início: o aviso, sem botão', (tester) async {
      h.now = DateTime.utc(2026, 12, 5, 21, 30);
      await open(tester);

      expect(find.text(l10nPt.inviteGameStarted), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('Cancelado: a frase, sem lista e sem botão', (tester) async {
      when(
        () => h.games.previewGameInvite(praiaCode),
      ).thenAnswer((_) async => praiaPreview(status: GameStatus.cancelled));
      await open(tester);

      expect(find.text(l10nPt.inviteGameCancelled), findsOneWidget);
      expect(find.textContaining('Lista ·'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('Concluído: a frase, sem botão', (tester) async {
      when(
        () => h.games.previewGameInvite(praiaCode),
      ).thenAnswer((_) async => praiaPreview(status: GameStatus.completed));
      await open(tester);

      expect(find.text(l10nPt.inviteGameCompleted), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('INVITE_INVALID na prévia: o estado de convite inválido', (
      tester,
    ) async {
      when(() => h.games.previewGameInvite(praiaCode)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.inviteInvalid),
      );
      await open(tester);

      expect(find.text(l10nPt.inviteInvalidTitle), findsOneWidget);
      expect(find.text(l10nPt.inviteGameInvalidBody), findsOneWidget);
      await tester.tap(
        buttonWithText<OutlinedButton>(l10nPt.inviteGoToGames),
      );
      await tester.pumpAndSettle();
      expect(h.location, '/games');
    });

    testWidgets('código abc: o mesmo estado, sem chamar o servidor', (
      tester,
    ) async {
      await open(tester, 'abc');

      expect(find.text(l10nPt.inviteInvalidTitle), findsOneWidget);
      verifyNever(() => h.games.previewGameInvite(any()));
    });

    testWidgets('GAME_FULL ao entrar: SnackBar e a prévia relida, com o pé '
        'da espera', (tester) async {
      var preview = praiaPreview();
      when(
        () => h.games.previewGameInvite(praiaCode),
      ).thenAnswer((_) async => preview);
      when(
        () => h.games.joinGame(praiaId, inviteCode: praiaCode),
      ).thenAnswer((_) async {
        preview = praiaPreview(status: GameStatus.confirmed, slotLimit: 2);
        throw const AppException(ErrorCode.gameFull);
      });
      await open(tester);

      await tapPrimary(tester, l10nPt.gameJoin);

      expect(find.text(l10nPt.errorGameFull), findsOneWidget);
      expect(h.location, '/j/$praiaCode');
      expect(
        buttonWithText<FilledButton>(l10nPt.gameJoinWaitlist),
        findsOneWidget,
      );
    });

    testWidgets('INVITE_INVALID ao entrar: o estado de convite inválido', (
      tester,
    ) async {
      when(() => h.games.joinGame(praiaId, inviteCode: praiaCode)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.inviteInvalid),
      );
      await open(tester);

      await tapPrimary(tester, l10nPt.gameJoin);

      expect(find.text(l10nPt.inviteInvalidTitle), findsOneWidget);
    });

    testWidgets('ALREADY_PARTICIPANT ao entrar: o detalhe, sem SnackBar', (
      tester,
    ) async {
      when(() => h.games.joinGame(praiaId, inviteCode: praiaCode)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.alreadyParticipant),
      );
      await open(tester);

      await tapPrimary(tester, l10nPt.gameJoin);

      expect(h.location, '/games/$praiaId');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('sem conexão: o estado de sem conexão', (tester) async {
      when(() => h.games.previewGameInvite(praiaCode)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.noConnection),
      );
      await open(tester);

      expect(find.text(l10nPt.errorNoConnection), findsOneWidget);
      expect(find.text(l10nPt.commonTryAgain), findsOneWidget);
    });
  });
}
