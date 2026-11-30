import 'package:firebase_core/firebase_core.dart';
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

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  // Sem repetição automática das leituras que falham: quem tenta de novo é a
  // pessoa, no botão "Tentar de novo" (research R4).
  runApp(ProviderScope(retry: (_, _) => null, child: const VoleiInApp()));
}
