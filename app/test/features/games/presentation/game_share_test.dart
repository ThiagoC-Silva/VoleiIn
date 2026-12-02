import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/features/games/domain/game_models.dart';
import 'package:voleiin/features/games/presentation/share_list_text.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/test_app.dart';

/// Cenário S95 de docs/testes-referencia.md, seção 15, e o botão de
/// compartilhar no S96 e no S97: o botão `gameShareList` no detalhe do jogo
/// (RF100; docs/ui/telas.md, 10.7; game-compartilhar.png).
void main() {
  late TestHarness h;

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
  });

  Future<void> open(WidgetTester tester, String gameId) async {
    await h.pumpApp(tester, location: '/games');
    await h.push(tester, '/games/$gameId');
  }

  Finder shareButton() => find.byTooltip(l10nPt.gameShareList);

  group('S95: quem vê o botão', () {
    testWidgets('Bruno na lista de um jogo Aberto: toca e compartilha', (
      tester,
    ) async {
      final game = game1(viewerId: brunoId, waitlist: [waiting(eduId, 'Edu')]);
      h.game(() => game);
      await open(tester, game1Id);

      expect(shareButton(), findsOneWidget);
      await tester.tap(shareButton());
      await tester.pumpAndSettle();

      verify(() => h.sharer.shareText(buildShareListText(l10nPt, game)))
          .called(1);
    });

    testWidgets('Bruno na lista de um jogo Confirmado', (tester) async {
      h.game(
        () => game1(
          viewerId: brunoId,
          slotLimit: 3,
          status: GameStatus.confirmed,
        ),
      );
      await open(tester, game1Id);

      expect(shareButton(), findsOneWidget);
    });

    testWidgets('Edu só na espera: sem botão', (tester) async {
      h.signedIn(userId: eduId);
      h.game(() => game2(viewerId: eduId, waitlist: [waiting(eduId, 'Edu')]));
      await open(tester, game2Id);

      expect(find.textContaining('Edu'), findsOneWidget);
      expect(shareButton(), findsNothing);
    });

    testWidgets('Diego, membro fora da lista: sem botão', (tester) async {
      h.signedIn(userId: diegoId);
      h.game(() => game1(viewerId: diegoId));
      await open(tester, game1Id);

      expect(find.text(l10nPt.gameJoin), findsOneWidget);
      expect(shareButton(), findsNothing);
    });

    testWidgets('jogo Cancelado, com o Bruno na lista: sem botão', (
      tester,
    ) async {
      h.game(() => game1(viewerId: brunoId, status: GameStatus.cancelled));
      await open(tester, game1Id);

      expect(find.text(l10nPt.gameStatusCancelled), findsWidgets);
      expect(shareButton(), findsNothing);
    });
  });

  testWidgets('S96: com a fonte em 150% num celular pequeno, sem overflow', (
    tester,
  ) async {
    h.game(() => game1(viewerId: anaId));
    h.signedIn(userId: anaId);
    await h.pumpApp(
      tester,
      location: '/games',
      textScale: 1.5,
      size: const Size(360, 640),
    );
    await h.push(tester, '/games/$game1Id');

    expect(tester.takeException(), isNull);
    expect(shareButton(), findsOneWidget);
    expect(find.byTooltip(l10nPt.gameMenuLabel), findsOneWidget);
  });

  testWidgets('S97: o botão rotulado, com 48 x 48', (tester) async {
    final semantics = tester.ensureSemantics();
    h.game(() => game1(viewerId: brunoId));
    await open(tester, game1Id);

    // Como o do Maps, o rótulo chega ao TalkBack pelo tooltip.
    expect(
      tester.getSemantics(shareButton()),
      isSemantics(tooltip: l10nPt.gameShareList, isButton: true),
    );
    final size = tester.getSize(shareButton());
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
