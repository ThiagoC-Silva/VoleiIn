import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/push/push_messaging.dart';
import '../../../core/router/app_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_route.dart';
import 'notifications_providers.dart';

/// O push no app (docs/ui/telas.md, 10.3 e 10.6): cria o canal, registra o
/// token com sessão e a cada troca, e abre a rota do push tocado. Fica por
/// cima do roteador, montado uma vez.
class PushListener extends ConsumerStatefulWidget {
  const PushListener({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PushListener> createState() => _PushListenerState();
}

class _PushListenerState extends ConsumerState<PushListener> {
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// O push que abriu o app fechado, à espera da conferência dos termos.
  PushOpen? _pending;

  @override
  void initState() {
    super.initState();
    final messaging = ref.read(pushMessagingProvider);
    _subscriptions
      ..add(messaging.opened.listen(_open))
      ..add(
        messaging.tokenRefreshes.listen((token) {
          if (ref.read(authRepositoryProvider).hasSession) {
            ref.read(pushDeviceProvider).register(token);
          }
        }),
      );

    final l10n = lookupAppLocalizations(const Locale('pt'));
    unawaited(
      messaging
          .setUp(
            channelName: l10n.notificationChannelName,
            channelDescription: l10n.notificationChannelDescription,
          )
          .catchError((Object _) {}),
    );

    // A cada abertura com sessão e logo depois de cada login.
    ref.listenManual(sessionUserIdProvider, (_, userId) {
      if (userId != null) ref.read(pushDeviceProvider).register();
    }, fireImmediately: true);

    ref.listenManual(termsStatusProvider, (_, _) => _openPending());
    unawaited(_readLaunch(messaging));
  }

  Future<void> _readLaunch(PushMessaging messaging) async {
    try {
      final launch = await messaging.launchMessage();
      // Sem sessão, o push é ignorado e o app segue para o login.
      if (launch == null || !ref.read(authRepositoryProvider).hasSession) {
        return;
      }
      _pending = launch;
      _openPending();
    } catch (_) {
      // Sem o push, o app abre na aba Jogos.
    }
  }

  void _openPending() {
    final pending = _pending;
    if (pending == null || !mounted) return;
    final upToDate = ref.read(termsStatusProvider).value?.upToDate ?? false;
    if (!upToDate) return;
    _pending = null;
    _open(pending);
  }

  /// Grava `read_at` pelo `notification_id` da mensagem e vai para a rota
  /// (telas.md, 10.3).
  void _open(PushOpen push) {
    if (!mounted || !ref.read(authRepositoryProvider).hasSession) return;
    unawaited(
      ref
          .read(notificationsRepositoryProvider)
          .markRead(push.notificationId)
          .then((_) {
            if (mounted) {
              ref.read(unreadNotificationsProvider.notifier).recount();
            }
          })
          .catchError((Object _) {}),
    );
    final route = notificationRoute(push.type, push.data);
    if (route != null) ref.read(routerProvider).go(route);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
