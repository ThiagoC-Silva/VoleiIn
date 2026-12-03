import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/clock.dart';
import '../../../core/errors/error_code.dart';
import '../../../core/link_opener.dart';
import '../../../core/links/invite_links.dart';
import '../../../core/router/routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/hero_parts.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/inner_app_bar.dart';
import '../../../shared/widgets/list_card.dart';
import '../../../shared/widgets/snack.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/game_invite.dart';
import 'game_controllers.dart';
import 'game_hero.dart';
import 'game_trio.dart';
import 'games_providers.dart';

/// Convite de jogo por link (RF48, RN50; docs/ui/telas.md, 11.3;
/// inviteGame.png, inviteGame-espera.png e inviteGame-invalido.png): o jogo
/// antes de entrar, e a entrada na lista ou na espera pelo código, mesmo sem
/// ser do grupo. Fora das abas. Sem Realtime: relê a prévia depois de cada
/// recusa do servidor.
class InviteGameScreen extends ConsumerStatefulWidget {
  const InviteGameScreen({required this.code, super.key});

  final String code;

  @override
  ConsumerState<InviteGameScreen> createState() => _InviteGameScreenState();
}

class _InviteGameScreenState extends ConsumerState<InviteGameScreen> {
  /// O código foi regenerado depois da prévia (`INVITE_INVALID` ao entrar).
  bool _invalid = false;

  String get _code => widget.code;

  void _openGame(String gameId) =>
      context.goNamed(Routes.game, pathParameters: {'gameId': gameId});

  Future<void> _enter(
    GameInvitePreview preview, {
    required bool waitlist,
  }) async {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(gameActionsControllerProvider.notifier);
    final error = waitlist
        ? await actions.joinWaitlist(preview.gameId, inviteCode: _code)
        : await actions.join(preview.gameId, inviteCode: _code);
    if (!mounted) return;
    // O SnackBar do sucesso aparece sobre o detalhe, que substitui esta tela.
    final messenger = ScaffoldMessenger.of(context);
    switch (error?.code) {
      case null:
        _openGame(preview.gameId);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                waitlist ? l10n.gameJoinedWaitlist : l10n.gameJoined,
              ),
            ),
          );
      // Outro aparelho da pessoa entrou antes.
      case ErrorCode.alreadyParticipant || ErrorCode.alreadyOnWaitlist:
        _openGame(preview.gameId);
      case ErrorCode.inviteInvalid:
        setState(() => _invalid = true);
      case ErrorCode.gameFull ||
          ErrorCode.gameNotFull ||
          ErrorCode.gameStarted ||
          ErrorCode.gameNotOpen:
        showErrorSnack(context, error!);
        ref.invalidate(gameInvitePreviewProvider(_code));
      default:
        showErrorSnack(context, error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Mantém o controller vivo durante a entrada.
    ref.watch(gameActionsControllerProvider);
    if (_invalid || !isInviteCodeFormat(_code)) {
      return _Bare(title: l10n.inviteGameTitle, child: const _InvalidInvite());
    }
    final preview = ref.watch(gameInvitePreviewProvider(_code));
    return switch (preview) {
      AsyncValue(:final value?) => Scaffold(
        body: _PreviewBody(
          preview: value,
          onEnter: (waitlist) => _enter(value, waitlist: waitlist),
          onOpen: () => _openGame(value.gameId),
        ),
      ),
      AsyncError(:final error) when error.hasInviteInvalid => _Bare(
        title: l10n.inviteGameTitle,
        child: const _InvalidInvite(),
      ),
      AsyncError(:final error) => _Bare(
        title: l10n.inviteGameTitle,
        child: ErrorStateView(
          error: error,
          onRetry: () => ref.invalidate(gameInvitePreviewProvider(_code)),
        ),
      ),
      _ => _Bare(title: l10n.inviteGameTitle, child: const LoadingState()),
    };
  }
}

extension on Object {
  bool get hasInviteInvalid {
    final error = this;
    return error is AppException && error.code == ErrorCode.inviteInvalid;
  }
}

/// A barra interna com o título, nos estados sem prévia.
class _Bare extends StatelessWidget {
  const _Bare({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: InnerAppBar(title: title),
    body: child,
  );
}

/// Estado de convite inválido (design-system.md, 7.16): o link foi trocado
/// ou não tem o formato.
class _InvalidInvite extends StatelessWidget {
  const _InvalidInvite();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Symbols.link_off,
      title: l10n.inviteInvalidTitle,
      body: l10n.inviteGameInvalidBody,
      action: OutlinedButton(
        onPressed: () => context.goNamed(Routes.games),
        child: Text(l10n.inviteGoToGames, textAlign: TextAlign.center),
      ),
    );
  }
}

class _PreviewBody extends ConsumerWidget {
  const _PreviewBody({
    required this.preview,
    required this.onEnter,
    required this.onOpen,
  });

  final GameInvitePreview preview;
  final ValueChanged<bool> onEnter;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final mapsUrl = preview.mapsUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GameHero(
                  title: l10n.inviteGameTitle,
                  status: preview.status,
                  groupName: preview.groupName,
                  startsAt: preview.startsAt,
                  endsAt: preview.endsAt,
                  locationName: preview.locationName,
                  occupiedSlots: preview.occupiedSlots,
                  slotLimit: preview.slotLimit,
                  now: now,
                  onBack: () => context.canPop()
                      ? context.pop()
                      : context.goNamed(Routes.games),
                  trailing: (background, foreground) => [
                    if (mapsUrl != null)
                      HeroCircleButton(
                        icon: Symbols.map,
                        tooltip: l10n.gameOpenMaps,
                        background: background,
                        foreground: foreground,
                        onPressed: () async {
                          final opened = await ref
                              .read(linkOpenerProvider)
                              .open(Uri.parse(mapsUrl));
                          if (!opened && context.mounted) {
                            showSnack(context, l10n.commonCannotOpenLink);
                          }
                        },
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GameUpcomingTrio(
                        occupiedSlots: preview.occupiedSlots,
                        slotLimit: preview.slotLimit,
                        totalCents: preview.totalCents,
                        cancellationDeadline: preview.cancellationDeadline,
                      ),
                      // Cancelado ou concluído: a resposta vem sem a lista.
                      if (preview.status.isActive) ...[
                        const SizedBox(height: 24),
                        _PreviewList(preview: preview),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          child: _Footer(
            state: inviteGameFooterState(preview, now),
            onEnter: onEnter,
            onOpen: onOpen,
          ),
        ),
      ],
    );
  }
}

/// A lista, numerada na ordem recebida, sem toque: a prévia não abre perfil.
class _PreviewList extends StatelessWidget {
  const _PreviewList({required this.preview});

  final GameInvitePreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final people = preview.participants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.gameListTitle(
            '${preview.occupiedSlots}',
            '${preview.slotLimit}',
          ),
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (people.isNotEmpty)
          ListCard(
            children: [
              for (var i = 0; i < people.length; i++)
                ListRow(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${i + 1}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontSize: 24,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      VoleiAvatar(
                        id: '$i-${people[i].displayName}',
                        name: people[i].displayName,
                        imageUrl: people[i].photoUrl,
                      ),
                    ],
                  ),
                  title: people[i].displayName,
                ),
            ],
          ),
      ],
    );
  }
}

/// O pé fixo (telas.md, 11.3).
class _Footer extends ConsumerWidget {
  const _Footer({
    required this.state,
    required this.onEnter,
    required this.onOpen,
  });

  final InviteGameFooter state;
  final ValueChanged<bool> onEnter;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy = ref.watch(gameActionsControllerProvider).isLoading;
    final hint = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget withPhrase(String phrase, Widget button) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(phrase, style: hint, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        button,
      ],
    );

    Text phrase(String text) =>
        Text(text, style: hint, textAlign: TextAlign.center);

    return switch (state) {
      InviteGameFooter.join => PrimaryButton(
        label: l10n.gameJoin,
        loading: busy,
        onPressed: () => onEnter(false),
      ),
      InviteGameFooter.joinWaitlist => withPhrase(
        l10n.gameFullHint,
        PrimaryButton(
          label: l10n.gameJoinWaitlist,
          loading: busy,
          onPressed: () => onEnter(true),
        ),
      ),
      InviteGameFooter.alreadyIn => withPhrase(
        l10n.inviteGameAlreadyIn,
        PrimaryButton(label: l10n.inviteGameOpen, onPressed: onOpen),
      ),
      InviteGameFooter.alreadyWaiting => withPhrase(
        l10n.inviteGameAlreadyWaiting,
        PrimaryButton(label: l10n.inviteGameOpen, onPressed: onOpen),
      ),
      InviteGameFooter.started => InlineNotice(
        icon: Symbols.lock,
        color: theme.colorScheme.surfaceContainerHigh,
        iconColor: theme.colorScheme.onSurface,
        text: l10n.inviteGameStarted,
      ),
      InviteGameFooter.cancelled => phrase(l10n.inviteGameCancelled),
      InviteGameFooter.completed => phrase(l10n.inviteGameCompleted),
    };
  }
}
