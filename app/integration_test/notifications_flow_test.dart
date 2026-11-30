import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voleiin/app.dart';
import 'package:voleiin/core/env.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/shared/widgets/bottom_nav.dart';

import '../test/helpers/test_app.dart';

/// Cenários L27 e L28 de docs/testes-referencia.md, seção 15.6
/// (specs/012-notificacoes-etapa-a). O FCM não entra: o sino chega pelo
/// Realtime, e o push é conferido no M11. A mudança feita pela Ana usa um
/// segundo cliente do Supabase, com a sessão dela.
///
/// ```bash
/// scripts/integration-test.sh integration_test/notifications_flow_test.dart
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const password = 'voleiin123';
  const brunoId = '00000000-0000-0000-0000-00000000000b';
  const quintaGroup = '00000000-0000-0000-0000-000000000101';

  setUpAll(() async {
    Env.ensureComplete();
    initTimeZones();
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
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

  Future<void> pumpUntilGone(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isEmpty) return;
    }
    throw TestFailure('Não sumiu em ${timeout.inSeconds} s: $finder');
  }

  Future<void> tapReady(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await pumpUntil(tester, finder);
    await tester.ensureVisible(finder);
    await pumpUntil(tester, finder.hitTestable());
    await tester.tap(finder);
  }

  Future<void> openAsBruno(WidgetTester tester) async {
    final auth = Supabase.instance.client.auth;
    await auth.signOut();
    await auth.signInWithPassword(
      email: 'bruno@voleiin.test',
      password: password,
    );
    await tester.pumpWidget(Container());
    await tester.pumpWidget(const ProviderScope(child: VoleiInApp()));
    await tester.pumpAndSettle();
  }

  Finder dot() => find.byKey(const Key('notificationsUnreadDot'));

  testWidgets('L27: a Ana cancela o jogo, o sino do Bruno acende e abre o '
      'detalhe Cancelado', (tester) async {
    final bruno = Supabase.instance.client;
    await bruno.auth.signOut();
    await bruno.auth.signInWithPassword(
      email: 'bruno@voleiin.test',
      password: password,
    );
    // O seed tem notificações não lidas do Bruno: o ponto começa apagado.
    await bruno
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('user_id', brunoId)
        .isFilter('read_at', null);

    final ana = SupabaseClient(
      Env.supabaseUrl,
      Env.supabasePublishableKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    try {
      await ana.auth.signInWithPassword(
        email: 'ana@voleiin.test',
        password: password,
      );
      // O jogo L27, depois de amanhã, com o Bruno na lista.
      final start = DateTime.now().toUtc().add(const Duration(days: 2));
      final created = await ana.rpc(
        'create_game',
        params: {
          'p_group_id': quintaGroup,
          'p_location_name': 'L27',
          'p_maps_url': null,
          'p_cancellation_deadline': start
              .subtract(const Duration(hours: 3))
              .toIso8601String(),
          'p_starts_at': start.toIso8601String(),
          'p_ends_at': start.add(const Duration(hours: 2)).toIso8601String(),
          'p_total_cents': 12000,
          'p_slot_limit': 12,
        },
      );
      final gameId = (created as Map)['game_id'] as String;
      await bruno.rpc('join_game', params: {'p_game_id': gameId});

      await openAsBruno(tester);
      await pumpUntil(tester, find.byTooltip(l10nPt.notificationsTitle));
      expect(dot(), findsNothing);

      await ana.rpc('cancel_game', params: {'p_game_id': gameId});

      // O ponto acende sem recarregar (Realtime).
      await pumpUntil(tester, dot());

      await tapReady(tester, find.byTooltip(l10nPt.notificationsUnreadLabel));
      // A mais nova fica no topo; uma rodada anterior do L27 deixa outra.
      final title = 'L27 · ${formatShortDate(start)}';
      await pumpUntil(tester, find.text(title));
      final cancelled = find.text('O jogo foi cancelado.');
      expect(cancelled, findsWidgets);

      await tapReady(tester, cancelled.first);
      await pumpUntil(tester, find.text(l10nPt.gameStatusCancelled));
      expect(find.text('L27'), findsWidgets);

      // De volta à raiz da aba, o ponto sumiu.
      await tapReady(
        tester,
        find.descendant(
          of: find.byType(VoleiBottomNav),
          matching: find.text(l10nPt.navGames),
        ),
      );
      await pumpUntil(tester, find.byTooltip(l10nPt.notificationsTitle));
      await pumpUntilGone(tester, dot());
    } finally {
      await ana.auth.signOut();
      await ana.dispose();
    }
  });

  testWidgets('L28: Cobrança diária desligada continua desligada', (
    tester,
  ) async {
    await openAsBruno(tester);
    final client = Supabase.instance.client;

    Finder chargeReminder() => find.descendant(
      of: find.byKey(const Key('notificationCategory-charge_reminder')),
      matching: find.byType(Switch),
    );

    Future<void> openPrefs() async {
      await tapReady(
        tester,
        find.descendant(
          of: find.byType(VoleiBottomNav),
          matching: find.text(l10nPt.navProfile),
        ),
      );
      await tapReady(tester, find.text(l10nPt.profileNotifications));
      await pumpUntil(tester, chargeReminder());
    }

    bool isOn() => tester.widget<Switch>(chargeReminder()).value;

    await openPrefs();
    // O seed já a deixa desligada para o Bruno: liga antes, para o teste
    // desligar pela tela.
    if (!isOn()) {
      await tapReady(tester, chargeReminder());
      await tester.pumpAndSettle();
      expect(isOn(), isTrue);
    }

    await tapReady(tester, chargeReminder());
    await tester.pumpAndSettle();
    expect(isOn(), isFalse);

    // Volta ao Perfil, reabre o app e entra de novo na tela.
    await tapReady(tester, find.byTooltip(l10nPt.commonBack));
    await pumpUntil(tester, find.text(l10nPt.profileNotifications));
    await tester.pumpWidget(Container());
    await tester.pumpWidget(const ProviderScope(child: VoleiInApp()));
    await tester.pumpAndSettle();
    await openPrefs();
    expect(isOn(), isFalse);

    final rows = await client
        .from('notification_preferences')
        .select('category, enabled')
        .eq('user_id', brunoId)
        .eq('category', 'charge_reminder');
    expect(rows, [
      {'category': 'charge_reminder', 'enabled': false},
    ]);
  });
}
