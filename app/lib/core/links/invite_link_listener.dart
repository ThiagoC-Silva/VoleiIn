import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../router/app_router.dart';
import '../router/routes.dart';
import 'incoming_links.dart';
import 'invite_links.dart';
import 'pending_invite.dart';

/// Os links de convite no app (docs/ui/telas.md, 11.1). Fica por cima do
/// roteador, montado uma vez, como o push:
///
/// - com sessão, os termos aceitos e o app aberto, empilha a rota do convite
///   sobre a tela atual;
/// - no link que abriu o app, sem sessão ou com os termos faltando, guarda o
///   convite e, ao chegar às abas, abre `/games` e empilha a rota por cima.
class InviteLinkListener extends ConsumerStatefulWidget {
  const InviteLinkListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<InviteLinkListener> createState() => _InviteLinkListenerState();
}

class _InviteLinkListenerState extends ConsumerState<InviteLinkListener> {
  StreamSubscription<Uri>? _subscription;

  @override
  void initState() {
    super.initState();
    final links = ref.read(incomingLinksProvider);
    _subscription = links.openedLinks.listen(
      (uri) => _received(uri, launch: false),
      onError: (Object _) {},
    );
    // O login, a conferência dos termos e o aceite.
    ref.listenManual(sessionUserIdProvider, (_, _) => _openPending());
    ref.listenManual(termsStatusProvider, (_, _) => _openPending());
    unawaited(_readLaunch(links));
  }

  Future<void> _readLaunch(IncomingLinks links) async {
    try {
      final uri = await links.launchLink();
      if (uri != null) _received(uri, launch: true);
    } catch (_) {
      // Sem o link, o app abre normalmente.
    }
  }

  bool get _ready =>
      ref.read(authRepositoryProvider).hasSession &&
      (ref.read(termsStatusProvider).value?.upToDate ?? false);

  void _received(Uri uri, {required bool launch}) {
    if (!mounted) return;
    // Outro link é ignorado, e o app segue normalmente.
    final invite = parseInviteUri(uri);
    if (invite == null) return;
    if (!launch && _ready) {
      ref.read(routerProvider).push(invite.location);
      return;
    }
    ref.read(pendingInviteProvider.notifier).save(invite);
    _openPending();
  }

  Future<void> _openPending() async {
    final invite = ref.read(pendingInviteProvider);
    if (invite == null || !mounted || !_ready) return;
    ref.read(pendingInviteProvider.notifier).clear();
    final router = ref.read(routerProvider)..go(Routes.gamesPath);
    // A rota do convite entra por cima da aba Jogos, depois que ela monta.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) unawaited(router.push(invite.location));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
