import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'core/format/date_time.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Para aqui se faltar variável de ambiente (docs/setup.md, seção 5.1).
  Env.ensureComplete();

  // Fuso America/Fortaleza, usado em toda exibição de data e hora (RN01).
  initTimeZones();

  // FCM (docs/setup.md, seção 7; docs/ui/telas.md, 10.6).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Crashlytics só no build de release, sem dado pessoal (ADR 0021).
  await _setUpCrashlytics();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // Sem repetição automática das leituras que falham: quem tenta de novo é a
  // pessoa, no botão "Tentar de novo" (research R4).
  runApp(ProviderScope(retry: (_, _) => null, child: const VoleiInApp()));
}

/// Build de teste da falha forçada (plano-lancamento.md, 5.5): só com
/// `--dart-define=CRASHLYTICS_TEST=true`, nunca no build distribuído.
const _crashlyticsTest = bool.fromEnvironment('CRASHLYTICS_TEST');

Future<void> _setUpCrashlytics() async {
  final crashlytics = FirebaseCrashlytics.instance;
  await crashlytics.setCrashlyticsCollectionEnabled(kReleaseMode);
  if (!kReleaseMode) return;

  FlutterError.onError = crashlytics.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };

  if (_crashlyticsTest) {
    Future<void>.delayed(const Duration(seconds: 5), () {
      throw StateError('Falha forçada do teste do Crashlytics (ADR 0021)');
    });
  }
}
