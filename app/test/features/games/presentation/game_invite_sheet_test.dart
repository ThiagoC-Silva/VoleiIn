import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/features/games/domain/game_models.dart';
import 'package:voleiin/features/games/presentation/game_invite_text.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenários S98 e S99 de docs/testes-referencia.md, seção 16.5: o botão
/// Convidar no detalhe do jogo e a sheet Convite do jogo (RF43, RN55;
/// docs/ui/telas.md, 11.4; gameInvite.png e game-convidar.png).
void main() {
  late TestHarness h;

  const code = 'JogoAberto01';
  const newCode = 'NovoConvite2';

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
    when(() => h.games.fetchGameInvite(any())).thenAnswer((_) async => code);
  });

  Future<void> open(WidgetTester tester, String gameId) async {
    await h.pumpApp(tester, location: '/games');
    await h.push(tester, '/games/$gameId');
  }

  Finder inviteButton() => find.byTooltip(l10nPt.gameInvite);

  Future<void> openSheet(WidgetTester tester) async {
    await open(tester, game1Id);
    await tester.tap(inviteButton());
    await tester.pumpAndSettle();
    expect(find.text(l10nPt.gameInviteTitle), findsOneWidget);
  }

  group('S98: quem vê o botão', () {
    testWidgets('Bruno na lista de um jogo Aberto', (tester) async {
      h.game(() => game1(viewerId: brunoId));
      await open(tester, game1Id);

      expect(inviteButton(), findsOneWidget);
    });

    testWidgets('Ana, admin', (tester) async {
      h.signedIn(userId: anaId);
      h.game(() => game1(viewerId: anaId));
      await open(tester, game1Id);

      expect(inviteButton(), findsOneWidget);
    });

    testWidgets('Carla, membro fora da lista: sem botão', (tester) async {
      h.signedIn(userId: carlaId);
      h.game(
        () => game1(
          viewerId: carlaId,
          participants: [
            participant(anaId, 'Ana'),
            participant(brunoId, 'Brunão', minute: 5),
          ],
        ),
      );
      await open(tester, game1Id);

      expect(find.text(l10nPt.gameJoin), findsOneWidget);
      expect(inviteButton(), findsNothing);
    });

    testWidgets('Edu só na espera: sem botão', (tester) async {
      h.signedIn(userId: eduId);
      h.game(() => game2(viewerId: eduId, waitlist: [waiting(eduId, 'Edu')]));
      await open(tester, game2Id);

      expect(find.textContaining('Edu'), findsOneWidget);
      expect(inviteButton(), findsNothing);
    });

    testWidgets('jogo Cancelado: sem botão', (tester) async {
      h.game(() => game1(viewerId: brunoId, status: GameStatus.cancelled));
      await open(tester, game1Id);

      expect(find.text(l10nPt.gameStatusCancelled), findsWidgets);
      expect(inviteButton(), findsNothing);
    });

    testWidgets('jogo em andamento: sem botão', (tester) async {
      h.now = game1Start.add(const Duration(minutes: 30));
      h.game(() => game1(viewerId: brunoId));
      await open(tester, game1Id);

      expect(find.byTooltip(l10nPt.gameShareList), findsOneWidget);
      expect(inviteButton(), findsNothing);
    });
  });

  group('S99: sheet Convite do jogo', () {
    testWidgets('aberta pelo Bruno: pede o código e mostra o link, sem Gerar '
        'novo link', (tester) async {
      h.game(() => game1(viewerId: brunoId));
      await openSheet(tester);

      verify(() => h.games.fetchGameInvite(game1Id)).called(1);
      expect(find.text('convite.voleiin.com.br/j/$code'), findsOneWidget);
      expect(find.text(l10nPt.gameInviteIntro), findsOneWidget);
      expect(find.text(l10nPt.gameInviteRegenerate), findsNothing);
    });

    testWidgets('Compartilhar manda o texto do convite', (tester) async {
      final game = game1(viewerId: brunoId);
      h.game(() => game);
      await openSheet(tester);

      await tester.tap(buttonWithText<FilledButton>(l10nPt.gameInviteShare));
      await tester.pumpAndSettle();

      verify(
        () => h.sharer.shareText(buildGameInviteShareText(l10nPt, game, code)),
      ).called(1);
    });

    testWidgets('Copiar link copia o link completo', (tester) async {
      final copied = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String?);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      h.game(() => game1(viewerId: brunoId));
      await openSheet(tester);

      await tester.tap(
        buttonWithText<OutlinedButton>(l10nPt.gameInviteCopyLink),
      );
      await tester.pumpAndSettle();

      expect(copied, ['https://convite.voleiin.com.br/j/$code']);
      expect(find.text(l10nPt.gameInviteLinkCopied), findsOneWidget);
    });

    testWidgets('aberta pela Ana: Gerar novo link, com a confirmação', (
      tester,
    ) async {
      h.signedIn(userId: anaId);
      h.game(() => game1(viewerId: anaId));
      when(
        () => h.games.regenerateGameInvite(game1Id),
      ).thenAnswer((_) async => newCode);
      await openSheet(tester);

      expect(
        buttonWithText<TextButton>(l10nPt.gameInviteRegenerate),
        findsOneWidget,
      );
      await tester.tap(
        buttonWithText<TextButton>(l10nPt.gameInviteRegenerate),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10nPt.gameInviteRegenerateTitle), findsOneWidget);
      expect(find.text(l10nPt.gameInviteRegenerateBody), findsOneWidget);
      await tester.tap(
        buttonWithText<FilledButton>(l10nPt.gameInviteRegenerate),
      );
      await tester.pumpAndSettle();

      verify(() => h.games.regenerateGameInvite(game1Id)).called(1);
      expect(find.text('convite.voleiin.com.br/j/$newCode'), findsOneWidget);
      expect(find.text('convite.voleiin.com.br/j/$code'), findsNothing);
      expect(find.text(l10nPt.gameInviteRegenerated), findsOneWidget);
    });

    testWidgets('no avulso, a frase sem o grupo', (tester) async {
      h.game(
        () => game1(
          viewerId: brunoId,
          groupId: null,
          groupName: null,
          isGroupMember: false,
        ),
      );
      await openSheet(tester);

      expect(find.text(l10nPt.gameInviteIntroStandalone), findsOneWidget);
    });

    testWidgets('NOT_PARTICIPANT ao abrir: a sheet fecha, e o detalhe relê', (
      tester,
    ) async {
      h.game(() => game1(viewerId: brunoId));
      when(() => h.games.fetchGameInvite(game1Id)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.notParticipant),
      );
      await open(tester, game1Id);
      clearInteractions(h.games);

      await tester.tap(inviteButton());
      await tester.pumpAndSettle();

      expect(find.text(l10nPt.gameInviteTitle), findsNothing);
      expect(find.text(l10nPt.gameInviteNoAccess), findsOneWidget);
      verify(() => h.games.fetchGame(game1Id)).called(1);
    });

    testWidgets('sem conexão ao abrir: o erro e Tentar de novo na sheet', (
      tester,
    ) async {
      var calls = 0;
      h.game(() => game1(viewerId: brunoId));
      when(() => h.games.fetchGameInvite(game1Id)).thenAnswer((_) async {
        calls++;
        if (calls == 1) throw const AppException(ErrorCode.noConnection);
        return code;
      });
      await openSheet(tester);

      expect(find.text(l10nPt.errorNoConnection), findsOneWidget);
      await tester.tap(find.text(l10nPt.commonTryAgain));
      await tester.pumpAndSettle();

      expect(find.text('convite.voleiin.com.br/j/$code'), findsOneWidget);
    });

    testWidgets('GAME_NOT_OPEN ao gerar: SnackBar, a sheet fecha, e o detalhe '
        'relê', (tester) async {
      h.signedIn(userId: anaId);
      h.game(() => game1(viewerId: anaId));
      when(() => h.games.regenerateGameInvite(game1Id)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.gameNotOpen),
      );
      await openSheet(tester);
      clearInteractions(h.games);

      await tester.tap(
        buttonWithText<TextButton>(l10nPt.gameInviteRegenerate),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        buttonWithText<FilledButton>(l10nPt.gameInviteRegenerate),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10nPt.gameInviteTitle), findsNothing);
      expect(find.text(l10nPt.errorGameNotOpen), findsOneWidget);
      verify(() => h.games.fetchGame(game1Id)).called(1);
    });
  });
}
