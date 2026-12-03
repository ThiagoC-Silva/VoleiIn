import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/errors/error_code.dart';
import '../../../core/errors/error_text.dart';
import '../../../core/links/invite_links.dart';
import '../../../core/share.dart';
import '../../../core/submit_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/snack.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/game_models.dart';
import 'game_controllers.dart';
import 'game_invite_text.dart';
import 'games_providers.dart';

/// Abre a sheet do convite sobre o detalhe (docs/ui/telas.md, 11.4). Se a
/// sheet fecha por um erro que muda o jogo, mostra o `SnackBar` e relê o
/// detalhe.
Future<void> showGameInviteSheet(BuildContext context, GameDetail game) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final message = await showVoleiSheet<String>(
    context,
    (context) => GameInviteSheet(game: game),
  );
  if (message == null || !context.mounted) return;
  showSnack(context, message);
  container.invalidate(gameDetailProvider(game.id));
}

/// Convite do jogo (RF43, RN55; gameInvite.png): o link, Compartilhar,
/// Copiar link e, para os admins, Gerar novo link. O código é pedido a
/// `get_game_invite` a cada abertura e fica só aqui, em memória.
class GameInviteSheet extends ConsumerStatefulWidget {
  const GameInviteSheet({required this.game, super.key});

  final GameDetail game;

  @override
  ConsumerState<GameInviteSheet> createState() => _GameInviteSheetState();
}

class _GameInviteSheetState extends ConsumerState<GameInviteSheet> {
  /// O código novo, depois de Gerar novo link.
  String? _regenerated;

  GameDetail get _game => widget.game;

  /// Fecha a sheet com o texto do `SnackBar` (showGameInviteSheet).
  void _close(String message) => Navigator.of(context).pop(message);

  Future<void> _share(String code) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(sharerProvider)
          .shareText(buildGameInviteShareText(l10n, _game, code));
    } catch (_) {
      if (mounted) {
        showErrorSnack(context, const AppException(ErrorCode.internalError));
      }
    }
  }

  Future<void> _copy(String code) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(text: inviteLink(InviteKind.game, code)),
    );
    if (mounted) showSnack(context, l10n.gameInviteLinkCopied);
  }

  Future<void> _regenerate() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: l10n.gameInviteRegenerateTitle,
      body: l10n.gameInviteRegenerateBody,
      confirmLabel: l10n.gameInviteRegenerate,
    );
    if (!confirmed || !mounted) return;
    final (code, error) = await ref
        .read(gameInviteControllerProvider.notifier)
        .regenerate(_game.id);
    if (!mounted) return;
    if (error == null) {
      setState(() => _regenerated = code);
      showSnack(context, l10n.gameInviteRegenerated);
    } else if (error.hasCode(ErrorCode.notGameAdmin) ||
        error.hasCode(ErrorCode.gameNotOpen)) {
      // O papel ou o jogo mudou em outro aparelho.
      _close(errorText(l10n, error.code));
    } else {
      showErrorSnack(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final provider = gameInviteCodeProvider(_game.id);
    // A pessoa saiu da lista ou deixou de ser admin em outro aparelho.
    ref.listen(provider, (_, next) {
      final error = next.error;
      if (error is AppException &&
          (error.code == ErrorCode.notParticipant ||
              error.code == ErrorCode.notFound)) {
        _close(l10n.gameInviteNoAccess);
      }
    });
    final read = ref.watch(provider);
    final busy = ref.watch(gameInviteControllerProvider).isLoading;
    final code = _regenerated ?? read.value;

    final header = [
      Text(l10n.gameInviteTitle, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 12),
      Text(
        _game.groupId == null
            ? l10n.gameInviteIntroStandalone
            : l10n.gameInviteIntro,
        style: theme.textTheme.bodyLarge,
      ),
      const SizedBox(height: 20),
    ];

    if (code == null && read.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...header,
          ErrorStateView(
            error: read.error!,
            onRetry: () => ref.invalidate(provider),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...header,
        _LinkBox(code: code),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: code == null || busy ? null : () => _share(code),
          icon: const Icon(Symbols.share),
          label: Text(l10n.gameInviteShare),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: code == null ? null : () => _copy(code),
          icon: const Icon(Symbols.content_copy),
          label: Text(l10n.gameInviteCopyLink),
        ),
        if (_game.isAdmin) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: code == null || busy ? null : _regenerate,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: Text(l10n.gameInviteRegenerate),
            ),
          ),
        ],
      ],
    );
  }
}

/// O link em destaque, sem o `https://`, selecionável. Roboto 700 16, nunca
/// Bebas Neue, que apagaria a diferença entre maiúsculas e minúsculas do
/// código (telas.md, 11.4). Sem o código, o indicador de carregando.
class _LinkBox extends StatelessWidget {
  const _LinkBox({required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = code;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: value == null
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            )
          : SelectionArea(
              child: Text(
                inviteLinkWithoutScheme(InviteKind.game, value),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}
