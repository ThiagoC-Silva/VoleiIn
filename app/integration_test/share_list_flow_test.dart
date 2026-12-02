import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voleiin/app.dart';
import 'package:voleiin/core/env.dart';
import 'package:voleiin/core/format/date_time.dart';
import 'package:voleiin/core/router/app_router.dart';
import 'package:voleiin/core/share.dart';

import '../test/helpers/test_app.dart';

/// Cenário L29 de docs/testes-referencia.md, seção 15.6
/// (specs/013-notificacoes-etapa-b). O jogo `L29` é preparado pelo teste,
/// com clientes do Supabase da Ana e da Carla: o Vôlei de Quinta só tem três
/// membros no seed, então a lista fica com dois e a espera com um (decisão
/// de 01/12/2026). O compartilhamento do Android vira um dublê que guarda o
/// texto.
///
/// ```bash
/// scripts/integration-test.sh integration_test/share_list_flow_test.dart
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const password = 'voleiin123';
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

  Future<SupabaseClient> signIn(String email) async {
    final client = SupabaseClient(
      Env.supabaseUrl,
      Env.supabasePublishableKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.signInWithPassword(email: email, password: password);
    return client;
  }

  testWidgets('L29: Bruno compartilha a lista do jogo L29', (tester) async {
    final bruno = Supabase.instance.client;
    await bruno.auth.signOut();
    await bruno.auth.signInWithPassword(
      email: 'bruno@voleiin.test',
      password: password,
    );
    final ana = await signIn('ana@voleiin.test');
    final carla = await signIn('carla@voleiin.test');
    try {
      // Depois de amanhã, na hora cheia. Com 2 vagas, a Ana (que cria) e o
      // Bruno enchem a lista, e a Carla entra na espera. Com 3 vagas, o jogo
      // volta a Aberto, e a Carla continua na espera.
      final now = DateTime.now().toUtc();
      final start = DateTime.utc(now.year, now.month, now.day + 2, now.hour);
      final end = start.add(const Duration(hours: 2));
      final created = await ana.rpc(
        'create_game',
        params: {
          'p_group_id': quintaGroup,
          'p_location_name': 'L29',
          'p_maps_url': null,
          'p_cancellation_deadline': start
              .subtract(const Duration(hours: 3))
              .toIso8601String(),
          'p_starts_at': start.toIso8601String(),
          'p_ends_at': end.toIso8601String(),
          'p_total_cents': 9000,
          'p_slot_limit': 2,
        },
      );
      final gameId = (created as Map)['game_id'] as String;
      await bruno.rpc('join_game', params: {'p_game_id': gameId});
      await carla.rpc('join_waitlist', params: {'p_game_id': gameId});
      final raised = await ana.rpc(
        'set_slot_limit',
        params: {'p_game_id': gameId, 'p_slot_limit': 3},
      );
      expect((raised as Map)['status'], 'open');

      final sharer = _RecordingSharer();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharerProvider.overrideWithValue(sharer)],
          child: const VoleiInApp(),
        ),
      );
      await tester.pumpAndSettle();
      ProviderScope.containerOf(tester.element(find.byType(VoleiInApp)))
          .read(routerProvider)
          .push('/games/$gameId');

      final share = find.byTooltip(l10nPt.gameShareList);
      await pumpUntil(tester, share.hitTestable());
      await tester.tap(share);
      await tester.pumpAndSettle();

      expect(sharer.texts, [
        '*L29*\n'
            'Vôlei de Quinta · ${formatShortDate(start)} · '
            '${formatTime(start)} às ${formatTime(end)}\n'
            '2 de 3 vagas\n'
            '\n'
            '1. Ana\n'
            '2. Brunão\n'
            '\n'
            'Lista de espera\n'
            '1. Carlinha',
      ]);
    } finally {
      for (final client in [ana, carla]) {
        await client.auth.signOut();
        await client.dispose();
      }
    }
  });
}

/// O dublê do compartilhamento: guarda cada texto.
class _RecordingSharer implements Sharer {
  final texts = <String>[];

  @override
  Future<void> shareText(String text) async => texts.add(text);
}
