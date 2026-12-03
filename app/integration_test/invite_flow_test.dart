import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voleiin/app.dart';
import 'package:voleiin/core/env.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/core/links/incoming_links.dart';
import 'package:voleiin/core/router/app_router.dart';

import '../test/helpers/invite_fixtures.dart';
import '../test/helpers/test_app.dart';

/// Cenários L30 a L32 de docs/testes-referencia.md, seção 16.5
/// (specs/014-convites). O link chega ao app pelo dublê do `app_links`, como
/// o Android o entregaria: a verificação do domínio e a abertura pelo Android
/// ficam no M13.
///
/// ```bash
/// supabase db reset
/// scripts/integration-test.sh integration_test/invite_flow_test.dart
/// ```
///
/// O L32 gera um código novo para o Quinta Aberto, que o app não consegue
/// devolver a `JogoAberto01`: rode o `supabase db reset` antes de repetir o
/// L32 e antes do Q13 (`supabase/functions/preview-invite/index_test.ts`).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const password = 'voleiin123';
  const quintaId = '00000000-0000-0000-0000-000000000101';
  const quintaAbertoId = '00000000-0000-0000-0000-000000000201';

  setUpAll(() async {
    Env.ensureComplete();
    initTimeZones();
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  });

  GoTrueClient auth() => Supabase.instance.client.auth;

  setUp(() async {
    await auth().signOut();
  });

  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Não apareceu em ${timeout.inSeconds} s: $finder');
  }

  Future<void> tapReady(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await pumpUntil(tester, finder);
    await tester.ensureVisible(finder);
    await pumpUntil(tester, finder.hitTestable());
    await tester.tap(finder);
  }

  Finder button<T extends Widget>(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(T));

  Future<SupabaseClient> signIn(String email) async {
    final client = SupabaseClient(
      Env.supabaseUrl,
      Env.supabasePublishableKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.signInWithPassword(email: email, password: password);
    return client;
  }

  /// Abre o app do zero com o dublê do `app_links`.
  Future<FakeIncomingLinks> pumpApp(WidgetTester tester, {Uri? launch}) async {
    final links = FakeIncomingLinks()..launch = launch;
    await tester.pumpWidget(Container());
    await tester.pumpWidget(
      ProviderScope(
        // Como no main.dart: sem a repetição automática do Riverpod, o erro
        // INVITE_INVALID chega à tela em vez de refazer a prévia (L32).
        retry: (_, _) => null,
        overrides: [incomingLinksProvider.overrideWithValue(links)],
        child: const VoleiInApp(),
      ),
    );
    await tester.pumpAndSettle();
    return links;
  }

  testWidgets('L30: Diego entra no avulso da Ana pelo link', (tester) async {
    await auth().signInWithPassword(
      email: 'diego@voleiin.test',
      password: password,
    );
    try {
      final links = await pumpApp(tester);
      await pumpUntil(tester, find.text(l10nPt.navGames));

      links.open(gameLink(praiaCode));
      await pumpUntil(tester, find.text(l10nPt.inviteGameTitle));
      await pumpUntil(tester, find.text('Praia do Coqueiro'));
      expect(find.text(l10nPt.gameStandalone), findsOneWidget);
      expect(find.text(l10nPt.gameListTitle('1', '4')), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);

      await tapReady(tester, button<FilledButton>(l10nPt.gameJoin));
      await pumpUntil(tester, find.text(l10nPt.groupMemberYou('Diego')));
      // A chave CPF da Ana, formatada, no card do recebedor.
      await pumpUntil(tester, find.text('CPF · 529.982.247-25'));
    } finally {
      await Supabase.instance.client.rpc(
        'leave_game',
        params: {'p_game_id': praiaId},
      );
    }
  });

  testWidgets('L31: sem sessão, o link do grupo espera o login do Diego', (
    tester,
  ) async {
    final ana = await signIn('ana@voleiin.test');
    try {
      await pumpApp(tester, launch: groupLink('VoleiQuinta1'));
      await pumpUntil(tester, find.text(l10nPt.inviteLoginNotice));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'diego@voleiin.test');
      await tester.enterText(fields.at(1), password);
      await tapReady(tester, button<FilledButton>(l10nPt.authLoginButton));

      await pumpUntil(tester, find.text('Vôlei de Quinta'));
      await tapReady(tester, button<FilledButton>(l10nPt.groupJoinRequest));
      await pumpUntil(tester, find.text(l10nPt.groupJoinPending));
    } finally {
      // A Ana recusa o pedido, e o Diego volta a não ter contexto (RN107).
      final requests = await ana
          .from('group_join_requests')
          .select('id')
          .eq('group_id', quintaId)
          .eq('status', 'pending');
      for (final request in requests) {
        await ana.rpc(
          'decide_join_request',
          params: {'p_request_id': request['id'], 'p_approve': false},
        );
      }
      await ana.auth.signOut();
      await ana.dispose();
    }
  });

  testWidgets('L32: Ana gera um novo link, e o antigo deixa de valer', (
    tester,
  ) async {
    await auth().signInWithPassword(
      email: 'ana@voleiin.test',
      password: password,
    );
    final links = await pumpApp(tester);
    await pumpUntil(tester, find.text(l10nPt.navGames));
    ProviderScope.containerOf(tester.element(find.byType(VoleiInApp)))
        .read(routerProvider)
        .push('/games/$quintaAbertoId');

    await tapReady(tester, find.byTooltip(l10nPt.gameInvite));
    await pumpUntil(tester, find.text('convite.voleiin.com.br/j/JogoAberto01'));
    await tapReady(tester, button<TextButton>(l10nPt.gameInviteRegenerate));
    await tapReady(tester, button<FilledButton>(l10nPt.gameInviteRegenerate));
    await pumpUntil(tester, find.text(l10nPt.gameInviteRegenerated));

    final link = find.textContaining('convite.voleiin.com.br/j/');
    expect(link, findsOneWidget);
    expect(
      tester.widget<Text>(link).data,
      isNot('convite.voleiin.com.br/j/JogoAberto01'),
    );

    // Fecha a sheet e recebe o link antigo.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    links.open(gameLink('JogoAberto01'));
    await pumpUntil(tester, find.text(l10nPt.inviteInvalidTitle));
  });
}
