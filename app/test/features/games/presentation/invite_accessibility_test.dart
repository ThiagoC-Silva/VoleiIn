import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/errors/error_code.dart';
import 'package:voleiin/features/games/domain/game_invite.dart';
import 'package:voleiin/features/games/domain/game_models.dart';

import '../../../helpers/games_fixtures.dart';
import '../../../helpers/groups_fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/invite_fixtures.dart';
import '../../../helpers/test_app.dart';

/// Cenário S104 de docs/testes-referencia.md, seção 16.5, com as telas da
/// seção 11 de docs/ui/telas.md: fonte do sistema em 150% num celular
/// pequeno, sem overflow (RNF05), e a leitura pelo TalkBack.
void main() {
  late TestHarness h;
  const small = Size(360, 640);
  const code = 'JogoAberto01';

  /// Nomes e local longos, para o pior caso.
  GameInvitePreview longPreview({
    GameStatus status = GameStatus.open,
    bool isParticipant = false,
  }) =>
      praiaPreview(
        status: status,
        isParticipant: isParticipant,
        participants: const [
          InvitePreviewPerson(displayName: 'Ana Souza de Oliveira Albuquerque'),
          InvitePreviewPerson(
            displayName: 'Bruno Henrique Carvalho dos Santos',
          ),
        ],
      ).copyWith(
        locationName: 'Quadra Poliesportiva do Sesc Parnaíba, ao lado da praça',
      );

  setUp(() {
    h = TestHarness();
    h.signedIn(userId: brunoId);
    when(() => h.games.fetchGameInvite(any())).thenAnswer((_) async => code);
    when(() => h.games.previewGameInvite(praiaCode))
        .thenAnswer((_) async => longPreview());
    when(() => h.groups.previewInvite(any()))
        .thenAnswer((_) async => preview());
    h.game(() => game1(viewerId: brunoId));
  });

  group('S104: fonte em 150%', () {
    Future<void> pumpSmall(WidgetTester tester, String location) async {
      await h.pumpApp(tester, location: '/games', textScale: 1.5, size: small);
      await h.push(tester, location);
    }

    for (final (label, build) in [
      ('Entrar na lista', () => longPreview()),
      ('a espera', () => longPreview(status: GameStatus.confirmed)),
      ('já na lista', () => longPreview(isParticipant: true)),
      ('cancelado', () => longPreview(status: GameStatus.cancelled)),
    ]) {
      testWidgets('convite de jogo, $label', (tester) async {
        when(() => h.games.previewGameInvite(praiaCode))
            .thenAnswer((_) async => build());
        await pumpSmall(tester, '/j/$praiaCode');

        expect(tester.takeException(), isNull);
        expect(find.text(l10nPt.inviteGameTitle), findsOneWidget);
      });
    }

    testWidgets('convite de jogo inválido', (tester) async {
      when(() => h.games.previewGameInvite(praiaCode)).thenAnswer(
        (_) async => throw const AppException(ErrorCode.inviteInvalid),
      );
      await pumpSmall(tester, '/j/$praiaCode');

      expect(tester.takeException(), isNull);
      expect(find.text(l10nPt.inviteGoToGames), findsOneWidget);
    });

    testWidgets('convite de grupo', (tester) async {
      await pumpSmall(tester, '/g/$quintaCode');

      expect(tester.takeException(), isNull);
      expect(find.text(l10nPt.groupJoinRequest), findsOneWidget);
    });

    testWidgets('sheet Convite do jogo, da admin', (tester) async {
      h.signedIn(userId: anaId);
      h.game(() => game1(viewerId: anaId));
      await pumpSmall(tester, '/games/$game1Id');
      await tester.tap(find.byTooltip(l10nPt.gameInvite));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(l10nPt.gameInviteRegenerate), findsOneWidget);
    });

    testWidgets('login com o aviso do convite', (tester) async {
      h.signedOut();
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester, textScale: 1.5, size: small);

      expect(tester.takeException(), isNull);
      expect(find.text(l10nPt.inviteLoginNotice), findsOneWidget);
    });
  });

  group('S104: TalkBack', () {
    testWidgets('o botão Convidar, rotulado, com 48 x 48', (tester) async {
      final semantics = tester.ensureSemantics();
      await h.pumpApp(tester, location: '/games');
      await h.push(tester, '/games/$game1Id');

      final button = find.byTooltip(l10nPt.gameInvite);
      expect(
        tester.getSemantics(button),
        isSemantics(tooltip: l10nPt.gameInvite, isButton: true),
      );
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('o link da sheet, lido inteiro', (tester) async {
      final semantics = tester.ensureSemantics();
      await h.pumpApp(tester, location: '/games');
      await h.push(tester, '/games/$game1Id');
      await tester.tap(find.byTooltip(l10nPt.gameInvite));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('convite.voleiin.com.br/j/$code'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('o pé da prévia, com a frase e o botão', (tester) async {
      final semantics = tester.ensureSemantics();
      when(() => h.games.previewGameInvite(praiaCode))
          .thenAnswer((_) async => longPreview(status: GameStatus.confirmed));
      await h.pumpApp(tester, location: '/games');
      await h.push(tester, '/j/$praiaCode');

      expect(find.bySemanticsLabel(l10nPt.gameFullHint), findsOneWidget);
      expect(
        tester.getSemantics(
          buttonWithText<FilledButton>(l10nPt.gameJoinWaitlist),
        ),
        isSemantics(label: l10nPt.gameJoinWaitlist, isButton: true),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });
  });
}
