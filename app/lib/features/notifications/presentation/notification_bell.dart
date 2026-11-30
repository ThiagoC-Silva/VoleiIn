import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../l10n/app_localizations.dart';
import 'notifications_providers.dart';

/// O sino das raízes das abas (docs/ui/telas.md, 10.1; games-sino.png):
/// botão circular de 48, com o ponto `primary` de 10 quando há não lida.
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Ao voltar ao primeiro plano, conta de novo (telas.md, 10.1).
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(unreadNotificationsProvider.notifier).recount(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unread = (ref.watch(unreadNotificationsProvider).value ?? 0) > 0;
    final label = unread
        ? l10n.notificationsUnreadLabel
        : l10n.notificationsTitle;
    // O rótulo do TalkBack diz se há novas (S97); a dica do toque longo é a
    // mesma, sem ser lida duas vezes.
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        label: label,
        button: true,
        // Sem a semântica do botão de dentro, o toque do TalkBack vem daqui.
        onTap: () => _open(context),
        excludeSemantics: true,
        child: _button(context, theme, unread),
      ),
    );
  }

  void _open(BuildContext context) => context.pushNamed(Routes.notifications);

  Widget _button(BuildContext context, ThemeData theme, bool unread) {
    return IconButton(
      style: IconButton.styleFrom(
        backgroundColor: theme.colorScheme.surface,
        minimumSize: const Size(48, 48),
      ),
      onPressed: () => _open(context),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Symbols.notifications),
          if (unread)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                key: const Key('notificationsUnreadDot'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  // O anel na cor do fundo separa o ponto do sino.
                  border: Border.all(
                    color: theme.colorScheme.surface,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
