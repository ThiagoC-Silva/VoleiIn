import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/links/invite_link_listener.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/presentation/push_listener.dart';
import 'l10n/app_localizations.dart';

/// Raiz do app. Sem `darkTheme`: o app é sempre escuro (ADR 0013).
class VoleiInApp extends ConsumerWidget {
  const VoleiInApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: appTheme,
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      // O push abre rotas e registra o token (docs/ui/telas.md, 10.3 e 10.6),
      // e o link do convite abre a prévia (11.1).
      builder: (context, child) =>
          PushListener(child: InviteLinkListener(child: child!)),
    );
  }
}
