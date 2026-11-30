import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/push/push_messaging.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/inner_app_bar.dart';
import '../../../shared/widgets/snack.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/notification_models.dart';
import 'notifications_providers.dart';

/// Preferências de notificação (RF98; docs/ui/telas.md, 10.4;
/// profileNotifications.png e profileNotifications-permissao.png). Na aba
/// Perfil, com a barra inferior.
class NotificationPrefsScreen extends ConsumerStatefulWidget {
  const NotificationPrefsScreen({super.key});

  @override
  ConsumerState<NotificationPrefsScreen> createState() =>
      _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState
    extends ConsumerState<NotificationPrefsScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A pessoa pode ter mudado a permissão nas configurações do Android.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(pushPermissionProvider),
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
    final prefs = ref.watch(notificationPrefsProvider);
    return Scaffold(
      appBar: InnerAppBar(title: l10n.notificationPrefsTitle),
      body: prefs.when(
        loading: () => const LoadingState(),
        error: (error, _) => ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(notificationPrefsProvider),
        ),
        data: (values) => _PrefsView(values: values),
      ),
    );
  }
}

class _PrefsView extends ConsumerWidget {
  const _PrefsView({required this.values});

  final Map<NotificationCategory, bool> values;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    NotificationCategory category,
    bool enabled,
  ) async {
    final error = await ref
        .read(notificationPrefsProvider.notifier)
        .toggle(category, enabled);
    if (error != null && context.mounted) showErrorSnack(context, error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final permission = ref.watch(pushPermissionProvider).value;
    final rows = [
      for (final category in NotificationCategory.values)
        _CategorySwitch(
          category: category,
          label: categoryLabel(l10n, category),
          hint: categoryHint(l10n, category),
          // Sem linha = ligada (RF98).
          value: values[category] ?? true,
          onChanged: (enabled) => _toggle(context, ref, category, enabled),
        ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (permission == PushPermission.denied ||
            permission == PushPermission.blocked) ...[
          _PermissionNotice(blocked: permission == PushPermission.blocked),
          const SizedBox(height: 24),
        ],
        Text(
          l10n.notificationPrefsIntro,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: theme.colorScheme.outlineVariant,
                  ),
                rows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// O aviso em linha quando o Android não deixa o VoleiIn mostrar
/// notificações (telas.md, 10.4).
class _PermissionNotice extends ConsumerWidget {
  const _PermissionNotice({required this.blocked});

  final bool blocked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return InlineNotice(
      icon: Symbols.notifications_off,
      color: VoleiColors.of(context).owe,
      text: blocked
          ? l10n.notificationPrefsSystemBlocked
          : l10n.notificationPrefsSystemOff,
      action: blocked
          ? null
          : Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 44),
                child: TextButton(
                  onPressed: () =>
                      ref.read(pushPermissionProvider.notifier).request(),
                  child: Text(l10n.notificationPrefsAllow),
                ),
              ),
            ),
    );
  }
}

/// O interruptor com a linha de apoio (briefing da fatia 7). O TalkBack lê o
/// nome, a linha de apoio e o estado juntos.
class _CategorySwitch extends StatelessWidget {
  const _CategorySwitch({
    required this.category,
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final NotificationCategory category;
  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      key: Key('notificationCategory-${category.value}'),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

String categoryLabel(AppLocalizations l10n, NotificationCategory category) =>
    switch (category) {
      NotificationCategory.groups => l10n.notificationCategoryGroups,
      NotificationCategory.games => l10n.notificationCategoryGames,
      NotificationCategory.gameReminders => l10n.notificationCategoryReminders,
      NotificationCategory.completion => l10n.notificationCategoryCompletion,
      NotificationCategory.chargeReminder =>
        l10n.notificationCategoryChargeReminder,
      NotificationCategory.payments => l10n.notificationCategoryPayments,
    };

String categoryHint(
  AppLocalizations l10n,
  NotificationCategory category,
) => switch (category) {
  NotificationCategory.groups => l10n.notificationCategoryGroupsHint,
  NotificationCategory.games => l10n.notificationCategoryGamesHint,
  NotificationCategory.gameReminders => l10n.notificationCategoryRemindersHint,
  NotificationCategory.completion => l10n.notificationCategoryCompletionHint,
  NotificationCategory.chargeReminder =>
    l10n.notificationCategoryChargeReminderHint,
  NotificationCategory.payments => l10n.notificationCategoryPaymentsHint,
};
