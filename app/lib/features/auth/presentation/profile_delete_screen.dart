import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/errors/error_code.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/icon_square.dart';
import '../../../shared/widgets/inner_app_bar.dart';
import '../../../shared/widgets/snack.dart';
import '../data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../domain/delete_block_reason.dart';
import '../../notifications/presentation/notifications_providers.dart';

/// Excluir conta (RF13; docs/ui/telas.md, 9.6; profileDelete*.png). O app não
/// antecipa os bloqueios: mostra os que o servidor devolver (RN103).
class ProfileDeleteScreen extends ConsumerStatefulWidget {
  const ProfileDeleteScreen({super.key});

  @override
  ConsumerState<ProfileDeleteScreen> createState() =>
      _ProfileDeleteScreenState();
}

class _ProfileDeleteScreenState extends ConsumerState<ProfileDeleteScreen> {
  bool _busy = false;

  /// Os motivos do último `ACCOUNT_DELETE_BLOCKED`. Enquanto estão na tela, o
  /// botão fica desativado (profileDelete-bloqueada.png).
  List<DeleteBlockReason>? _blocked;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: l10n.deleteConfirmTitle,
      body: l10n.deleteConfirmBody,
      confirmLabel: l10n.deleteConfirmAction,
    );
    if (!confirmed || !mounted) return;

    // O aviso sai pelo mensageiro do app, que continua depois da troca de
    // tela, e a ida ao login não depende do contexto desta tela.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(profileRepositoryProvider).deleteAccount();
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error.code == ErrorCode.accountDeleteBlocked) {
          _blocked = DeleteBlockReason.fromCodes(error.reasons);
        }
      });
      if (error.code != ErrorCode.accountDeleteBlocked) {
        showErrorSnack(context, error);
      }
      return;
    }

    // A conta já foi excluída: a saída local não tem como voltar atrás. O
    // servidor já apagou os tokens; o Firebase descarta o do aparelho
    // (docs/ui/telas.md, 10.5).
    await ref.read(pushDeviceProvider).discard();
    try {
      await ref.read(authRepositoryProvider).signOutAfterDeletion();
    } on AppException {
      // A sessão guardada já não vale no servidor.
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
    router.goNamed(Routes.login);
  }

  /// Leva ao lugar de resolver o motivo, e a tela volta ao estado inicial.
  void _resolve(DeleteBlockReason reason) {
    setState(() => _blocked = null);
    context.goNamed(switch (reason) {
      DeleteBlockReason.pendingCharges ||
      DeleteBlockReason.pendingReceivables => Routes.charges,
      DeleteBlockReason.lastGroupAdmin => Routes.groups,
      DeleteBlockReason.gameSoleAdmin ||
      DeleteBlockReason.gameReceiver ||
      DeleteBlockReason.unfinishedGame => Routes.games,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final blocked = _blocked;
    return Scaffold(
      appBar: InnerAppBar(title: l10n.deleteAccount),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (blocked != null) ...[
                    _BlockedCard(reasons: blocked, onTap: _resolve),
                    const SizedBox(height: 12),
                  ],
                  _InfoCard(
                    icon: Symbols.delete_forever,
                    background: theme.colorScheme.error.withValues(alpha: 0.2),
                    foreground: theme.colorScheme.error,
                    title: l10n.deleteLosesTitle,
                    text: l10n.deleteLoses,
                  ),
                  const SizedBox(height: 12),
                  _InfoCard(
                    icon: Symbols.history,
                    title: l10n.deleteKeepsTitle,
                    text: l10n.deleteKeeps,
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Symbols.warning,
                            fill: 1,
                            color: theme.colorScheme.error,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.deleteNoUndo,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Pé fixo (telas.md, 9.6).
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: DestructiveOutlinedButton(
                label: l10n.deleteAction,
                onPressed: _busy || blocked != null ? null : _delete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card com o quadrado de ícone, o título e o texto (profileDelete.png).
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
    this.background,
    this.foreground,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconSquare(
            icon: icon,
            background: background,
            foreground: foreground,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Antes de excluir, resolva:", com uma linha por motivo, na ordem do
/// servidor (profileDelete-bloqueada.png).
class _BlockedCard extends StatelessWidget {
  const _BlockedCard({required this.reasons, required this.onTap});

  final List<DeleteBlockReason> reasons;
  final void Function(DeleteBlockReason) onTap;

  String _text(AppLocalizations l10n, DeleteBlockReason reason) =>
      switch (reason) {
        DeleteBlockReason.pendingCharges => l10n.deleteBlockedPendingCharges,
        DeleteBlockReason.pendingReceivables =>
          l10n.deleteBlockedPendingReceivables,
        DeleteBlockReason.lastGroupAdmin => l10n.deleteBlockedLastGroupAdmin,
        DeleteBlockReason.gameSoleAdmin => l10n.deleteBlockedGameSoleAdmin,
        DeleteBlockReason.gameReceiver => l10n.deleteBlockedGameReceiver,
        DeleteBlockReason.unfinishedGame => l10n.deleteBlockedUnfinishedGame,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = VoleiColors.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.owe, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                IconSquare(
                  icon: Symbols.error,
                  background: colors.owe,
                  foreground: colors.onBlock,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    l10n.deleteBlockedTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < reasons.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: theme.dividerColor,
              ),
            InkWell(
              onTap: () => onTap(reasons[i]),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _text(l10n, reasons[i]),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      const SizedBox(width: 12),
                      ExcludeSemantics(
                        child: Icon(Symbols.arrow_forward, color: colors.game),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
