import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:voleiin/core/links/invite_links.dart';
import 'package:voleiin/features/auth/presentation/auth_providers.dart';

import '../../helpers/groups_fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/invite_fixtures.dart';
import '../../helpers/test_app.dart';

/// Cenário S102 de docs/testes-referencia.md, seção 16.5: a abertura por link
/// e a retomada depois do login (docs/ui/telas.md, 11.1), com o `app_links`
/// trocado por um dublê.
void main() {
  late TestHarness h;

  const praiaInvite = InviteLink(InviteKind.game, praiaCode);

  setUp(() {
    h = TestHarness();
    when(
      () => h.games.previewGameInvite(praiaCode),
    ).thenAnswer((_) async => praiaPreview());
    when(
      () => h.groups.previewInvite(any()),
    ).thenAnswer((_) async => preview());
  });

  /// Volta uma tela, como o voltar do Android.
  Future<void> back(WidgetTester tester) async {
    h.router.pop();
    await tester.pumpAndSettle();
  }

  group('S102: abertura por link e retomada', () {
    testWidgets('link de jogo sem sessão: o login com o aviso, e o convite '
        'guardado', (tester) async {
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester);

      expect(h.location, '/login');
      expect(find.text(l10nPt.inviteLoginNotice), findsOneWidget);
      expect(h.pendingInvite, praiaInvite);
    });

    testWidgets('link sem sessão, com o app aberto no login', (tester) async {
      await h.pumpApp(tester);
      expect(find.text(l10nPt.inviteLoginNotice), findsNothing);

      h.incoming.open(gameLink(praiaCode));
      await tester.pumpAndSettle();

      expect(h.location, '/login');
      expect(find.text(l10nPt.inviteLoginNotice), findsOneWidget);
      expect(h.pendingInvite, praiaInvite);
    });

    testWidgets('login com o convite guardado: /games com a prévia por cima, '
        'e o provider limpo', (tester) async {
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester);

      await h.signInNow(tester);

      expect(h.location, '/j/$praiaCode');
      expect(find.text(l10nPt.inviteGameTitle), findsOneWidget);
      expect(h.pendingInvite, isNull);
      await back(tester);
      expect(h.location, '/games');
    });

    testWidgets('com os termos faltando, passa por /terms antes', (
      tester,
    ) async {
      h.incoming.launch = gameLink(praiaCode);
      h.termsAccepted(current: '2.0', accepted: '1.0');
      await h.pumpApp(tester);

      await h.signInNow(tester);

      expect(h.location, '/terms');
      expect(h.pendingInvite, praiaInvite);

      // O aceite grava a versão vigente e refaz a conferência.
      h.termsAccepted(current: '2.0', accepted: '2.0');
      h.container.invalidate(termsStatusProvider);
      await tester.pumpAndSettle();

      expect(h.location, '/j/$praiaCode');
      expect(h.pendingInvite, isNull);
    });

    testWidgets('outro link antes do login: vale o último', (tester) async {
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester);

      h.incoming.open(groupLink(quintaCode));
      await tester.pumpAndSettle();
      expect(h.pendingInvite, const InviteLink(InviteKind.group, quintaCode));

      await h.signInNow(tester);
      expect(h.location, '/g/$quintaCode');
    });

    testWidgets('Sair com o convite guardado: o provider fica vazio', (
      tester,
    ) async {
      h.signedIn(userId: diegoId);
      h.termsAccepted(current: '2.0', accepted: '1.0');
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester);
      expect(h.location, '/terms');
      expect(h.pendingInvite, praiaInvite);

      await h.signOutNow(tester);

      expect(h.location, '/login');
      expect(h.pendingInvite, isNull);
      expect(find.text(l10nPt.inviteLoginNotice), findsNothing);
    });

    testWidgets('link com sessão e o app fechado: /games com a prévia por '
        'cima', (tester) async {
      h.signedIn(userId: diegoId);
      h.incoming.launch = gameLink(praiaCode);
      await h.pumpApp(tester);

      expect(h.location, '/j/$praiaCode');
      expect(h.pendingInvite, isNull);
      await back(tester);
      expect(h.location, '/games');
    });

    testWidgets('link com sessão e o app aberto em Cobranças: a prévia '
        'empilhada sobre Cobranças', (tester) async {
      h.signedIn(userId: diegoId);
      await h.pumpApp(tester, location: '/charges');

      h.incoming.open(gameLink(praiaCode));
      await tester.pumpAndSettle();

      expect(h.location, '/j/$praiaCode');
      await back(tester);
      expect(h.location, '/charges');
    });

    testWidgets('link que não é de convite: ignorado', (tester) async {
      h.signedIn(userId: diegoId);
      await h.pumpApp(tester, location: '/charges');

      h.incoming.open(Uri.parse('https://convite.voleiin.com.br/x/abc'));
      await tester.pumpAndSettle();

      expect(h.location, '/charges');
      expect(h.pendingInvite, isNull);
    });
  });
}
