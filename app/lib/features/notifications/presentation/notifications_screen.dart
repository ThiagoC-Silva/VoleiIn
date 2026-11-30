import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/errors/error_text.dart';
import '../../../core/format/date_time.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/icon_square.dart';
import '../../../shared/widgets/inner_app_bar.dart';
import '../../../shared/widgets/snack.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/notification_models.dart';
import '../domain/notification_route.dart';
import 'notifications_providers.dart';

/// Notificações (RF99, RF104; docs/ui/telas.md, 10.2; notifications.png e
/// notifications-vazio.png). Fora das abas: cobre a barra inferior.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(notificationsListProvider);
    final hasUnread = (ref.watch(unreadNotificationsProvider).value ?? 0) > 0;

    Future<void> markAll() async {
      try {
        await ref.read(notificationsListProvider.notifier).markAllRead();
      } catch (error) {
        if (context.mounted) showErrorSnack(context, error);
      }
    }

    return Scaffold(
      appBar: InnerAppBar(
        title: l10n.notificationsTitle,
        actions: [
          if (hasUnread && page.hasValue)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ConstrainedBox(
                // O botão quebra em duas linhas, sem empurrar o título.
                constraints: const BoxConstraints(maxWidth: 156),
                child: TextButton(
                  onPressed: markAll,
                  child: Text(
                    l10n.notificationsMarkAllRead,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: page.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const LoadingState(),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(notificationsListProvider),
        ),
        data: (data) => data.items.isEmpty
            ? EmptyState(
                icon: Symbols.notifications,
                title: l10n.notificationsEmpty,
                body: l10n.notificationsEmptyHint,
              )
            : _NotificationsList(page: data),
      ),
    );
  }
}

class _NotificationsList extends ConsumerWidget {
  const _NotificationsList({required this.page});

  final NotificationsPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(notificationsListProvider.notifier);
    final footer = page.hasMore || page.moreError != null;
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: page.items.length + (footer ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == page.items.length) {
            return _ListFooter(
              error: page.moreError,
              onLoad: notifier.loadMore,
            );
          }
          return _NotificationRow(
            notification: page.items[index],
            divider: index < page.items.length - 1,
          );
        },
      ),
    );
  }
}

/// O fim da lista: carrega a página seguinte ao aparecer, ou mostra a falha
/// com Tentar de novo (telas.md, 10.2).
class _ListFooter extends StatefulWidget {
  const _ListFooter({required this.error, required this.onLoad});

  final Object? error;
  final Future<void> Function() onLoad;

  @override
  State<_ListFooter> createState() => _ListFooterState();
}

class _ListFooterState extends State<_ListFooter> {
  @override
  void initState() {
    super.initState();
    if (widget.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onLoad());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = widget.error;
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Column(
        children: [
          Text(
            errorTextFor(l10n, error),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextButton(
            onPressed: widget.onLoad,
            child: Text(l10n.commonTryAgain),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends ConsumerWidget {
  const _NotificationRow({required this.notification, required this.divider});

  final AppNotification notification;
  final bool divider;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final route = notificationRoute(notification.type, notification.data);
    try {
      await ref.read(notificationsListProvider.notifier).markRead(notification);
    } catch (error) {
      if (context.mounted) showErrorSnack(context, error);
      return;
    }
    // A aba da rota fica ativa, com a tela por cima da raiz (telas.md, 10.3).
    if (route != null && context.mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final unread = notification.isUnread;
    final time = l10n.notificationsTime(
      formatShortDate(notification.createdAt),
      formatTime(notification.createdAt),
    );
    final (icon, color, foreground) = categoryLook(
      context,
      notification.category,
      unread: unread,
    );
    final label = [
      notification.title,
      notification.body,
      time,
      if (unread) l10n.notificationsUnread,
    ].join('\n');

    return Semantics(
      key: Key('notification-${notification.id}'),
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        // Não lida: o fundo um tom acima, em `surfaceHigh` (telas.md, 10.2;
        // design-system.md, seção 3).
        color: unread
            ? theme.colorScheme.surfaceContainerHigh
            : Colors.transparent,
        child: InkWell(
          onTap: () => _open(context, ref),
          child: Container(
            decoration: divider
                ? BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  )
                : null,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconSquare(
                  icon: icon,
                  background: color,
                  foreground: foreground,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        time,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 24,
                  child: unread
                      ? Padding(
                          padding: const EdgeInsets.only(top: 6, left: 14),
                          child: Container(
                            key: const Key('notificationUnreadDot'),
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O ícone e as cores de cada categoria (telas.md, 10.2; notifications.png):
/// as cores de significado do app, e o tipo que o app não conhece com o sino.
/// O quadrado neutro é `surfaceHigh` sobre o fundo da tela e `surface` sobre a
/// linha não lida, que já é `surfaceHigh`.
(IconData, Color, Color) categoryLook(
  BuildContext context,
  NotificationCategory? category, {
  bool unread = false,
}) {
  final theme = Theme.of(context);
  final colors = VoleiColors.of(context);
  final navy = theme.colorScheme.onPrimary;
  final neutral = unread
      ? theme.colorScheme.surface
      : theme.colorScheme.surfaceContainerHigh;
  return switch (category) {
    NotificationCategory.groups => (
      Symbols.groups,
      neutral,
      theme.colorScheme.onSurface,
    ),
    NotificationCategory.games => (
      Symbols.sports_volleyball,
      colors.wait,
      navy,
    ),
    NotificationCategory.gameReminders => (Symbols.alarm, colors.split, navy),
    NotificationCategory.completion => (
      Symbols.request_quote,
      colors.owe,
      navy,
    ),
    NotificationCategory.chargeReminder => (
      Symbols.payments,
      colors.game,
      navy,
    ),
    NotificationCategory.payments => (
      Symbols.receipt_long,
      colors.receive,
      navy,
    ),
    null => (Symbols.notifications, neutral, theme.colorScheme.onSurface),
  };
}
