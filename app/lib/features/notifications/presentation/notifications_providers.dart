import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/error_code.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/push/push_messaging.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_models.dart';

/// Quantas notificações não lidas a pessoa tem, para o ponto do sino
/// (docs/ui/telas.md, 10.1). Relê a cada evento do Realtime (inserção ou
/// leitura) e quando o sino pede, ao voltar ao primeiro plano, sem refazer a
/// assinatura.
class UnreadNotificationsNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    final userId = ref.watch(sessionUserIdProvider);
    if (userId == null) return 0;
    final repository = ref.watch(notificationsRepositoryProvider);
    ref.onDispose(repository.watch(userId, recount));
    return repository.countUnread();
  }

  Future<void> recount() async {
    try {
      final count = await ref
          .read(notificationsRepositoryProvider)
          .countUnread();
      if (ref.mounted) state = AsyncData(count);
    } catch (_) {
      // Sem conexão, o ponto fica como estava até a próxima contagem.
    }
  }
}

final unreadNotificationsProvider =
    AsyncNotifierProvider.autoDispose<UnreadNotificationsNotifier, int>(
      UnreadNotificationsNotifier.new,
    );

/// A lista do sino, de 30 em 30 (telas.md, 10.2).
class NotificationsPage {
  const NotificationsPage({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.moreError,
  });

  final List<AppNotification> items;

  /// A última leitura veio cheia: pode haver mais.
  final bool hasMore;
  final bool loadingMore;

  /// A falha ao carregar a página seguinte, mostrada no fim da lista.
  final Object? moreError;

  NotificationsPage copyWith({
    List<AppNotification>? items,
    bool? hasMore,
    bool? loadingMore,
    Object? moreError,
  }) => NotificationsPage(
    items: items ?? this.items,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: moreError,
  );
}

class NotificationsListNotifier extends AsyncNotifier<NotificationsPage> {
  NotificationsRepository get _repository =>
      ref.read(notificationsRepositoryProvider);

  @override
  Future<NotificationsPage> build() async {
    final userId = ref.watch(sessionUserIdProvider);
    if (userId == null) throw const AppException(ErrorCode.notAuthenticated);
    final repository = ref.watch(notificationsRepositoryProvider);
    // O Realtime é só o sinal para reler (arquitetura-app.md, seção 6). A
    // releitura cobre tudo o que já foi carregado, para a lista não encolher.
    ref.onDispose(repository.watch(userId, _reloadLoaded));
    return _read(notificationsPageSize);
  }

  Future<NotificationsPage> _read(int limit) async {
    final items = await _repository.fetchPage(limit: limit);
    return NotificationsPage(items: items, hasMore: items.length >= limit);
  }

  Future<void> _reloadLoaded() async {
    final loaded = state.value?.items.length ?? 0;
    try {
      final page = await _read(math.max(notificationsPageSize, loaded));
      if (ref.mounted) state = AsyncData(page);
    } catch (_) {
      // Sem conexão, a lista fica como estava até a próxima releitura.
    }
  }

  /// Puxar para baixo relê a primeira página (telas.md, 10.2).
  Future<void> refresh() async {
    try {
      state = AsyncData(await _read(notificationsPageSize));
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loadingMore || !current.hasMore) return;
    if (current.items.isEmpty) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final more = await _repository.fetchPage(after: current.items.last);
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...more],
          hasMore: more.length >= notificationsPageSize,
        ),
      );
    } catch (error) {
      state = AsyncData(current.copyWith(moreError: error));
    }
  }

  /// Grava `read_at`, se ainda não lida (telas.md, 10.2). O erro sobe para a
  /// tela mostrar o `SnackBar`.
  Future<void> markRead(AppNotification notification) async {
    if (!notification.isUnread) return;
    await _repository.markRead(notification.id);
    await ref.read(unreadNotificationsProvider.notifier).recount();
    await _reloadLoaded();
  }

  Future<void> markAllRead() async {
    await _repository.markAllRead();
    await ref.read(unreadNotificationsProvider.notifier).recount();
    await _reloadLoaded();
  }
}

final notificationsListProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationsListNotifier,
      NotificationsPage
    >(NotificationsListNotifier.new);

/// As preferências de push por categoria (telas.md, 10.4). Categoria sem
/// linha está ligada.
class NotificationPrefsNotifier
    extends AsyncNotifier<Map<NotificationCategory, bool>> {
  @override
  Future<Map<NotificationCategory, bool>> build() =>
      ref.watch(notificationsRepositoryProvider).fetchPreferences();

  /// A gravação anterior. Cada uma tem dois passos no servidor, e duas ao
  /// mesmo tempo podiam terminar fora de ordem (L28): a próxima só sai
  /// depois desta.
  Future<void> _writes = Future.value();

  /// Muda na hora e grava, depois das gravações anteriores. Na falha, a
  /// categoria volta à posição anterior, se nenhum toque mais novo a mudou, e
  /// o erro vai para o `SnackBar`.
  Future<AppException?> toggle(
    NotificationCategory category,
    bool enabled,
  ) async {
    final before = state.value;
    if (before == null) return null;
    state = AsyncData({...before, category: enabled});
    final repository = ref.read(notificationsRepositoryProvider);
    final write = _writes.then(
      (_) => repository.setPreference(category, enabled),
    );
    _writes = write.then((_) {}, onError: (_) {});
    try {
      await write;
      return null;
    } catch (error) {
      final current = state.value;
      if (current != null && current[category] == enabled) {
        state = AsyncData({...current, category: before[category] ?? true});
      }
      return toAppException(error);
    }
  }
}

final notificationPrefsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationPrefsNotifier,
      Map<NotificationCategory, bool>
    >(NotificationPrefsNotifier.new);

/// Se o pedido do sistema já voltou negado sem aparecer, nesta abertura do
/// app. O Android não diz isso antes do pedido (research R13), e o app não
/// guarda nada no aparelho (RNF07).
class PermissionBlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void block() => state = true;
}

final permissionBlockedProvider =
    NotifierProvider<PermissionBlockedNotifier, bool>(
      PermissionBlockedNotifier.new,
    );

/// O estado da permissão para o aviso das preferências (telas.md, 10.4),
/// conferido ao abrir a tela e ao voltar ao primeiro plano.
class PushPermissionNotifier extends AsyncNotifier<PushPermission> {
  @override
  Future<PushPermission> build() async {
    final permission = await ref.watch(pushMessagingProvider).permission();
    if (permission == PushPermission.denied &&
        ref.watch(permissionBlockedProvider)) {
      return PushPermission.blocked;
    }
    return permission;
  }

  /// O botão Permitir notificações repete o pedido do sistema.
  Future<void> request() async {
    final result = await ref.read(pushMessagingProvider).requestPermission();
    if (result == PushPermission.blocked) {
      ref.read(permissionBlockedProvider.notifier).block();
    }
    state = AsyncData(result);
  }
}

final pushPermissionProvider =
    AsyncNotifierProvider.autoDispose<PushPermissionNotifier, PushPermission>(
      PushPermissionNotifier.new,
    );

/// O pedido automático da primeira chegada às abas (telas.md, 10.6). O
/// Android diz se já houve pedido nesta instalação (`canAutoRequest`); a
/// marca em memória evita repetir o pedido na mesma abertura.
class AutoPermissionNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> requestOnce() async {
    if (state) return;
    state = true;
    try {
      final messaging = ref.read(pushMessagingProvider);
      if (await messaging.canAutoRequest()) {
        await messaging.requestPermission();
      }
    } catch (_) {
      // Sem o pedido, o aviso das preferências continua disponível.
    }
  }
}

final autoPermissionProvider = NotifierProvider<AutoPermissionNotifier, bool>(
  AutoPermissionNotifier.new,
);

/// O token deste aparelho no servidor (telas.md, 10.5 e 10.6). Nenhuma falha
/// aparece na tela: o registro se repete na próxima abertura, e a saída
/// segue mesmo sem conexão.
class PushDevice {
  PushDevice(this._messaging, this._repository);

  final PushMessaging _messaging;
  final NotificationsRepository _repository;

  Future<void> register([String? token]) async {
    try {
      final value = token ?? await _messaging.token();
      if (value != null) await _repository.registerDeviceToken(value);
    } catch (_) {
      // Repete na próxima abertura.
    }
  }

  /// Antes de Sair: apaga a linha do token e descarta o token no Firebase,
  /// nessa ordem. Se a linha ficar, o próximo login no aparelho a transfere,
  /// e o FCM recusa o token descartado, que a `send-push` apaga.
  Future<void> unregister() async {
    try {
      final token = await _messaging.token();
      if (token != null) await _repository.removeDeviceToken(token);
    } catch (_) {
      // Segue para o deleteToken.
    }
    await discard();
  }

  /// Depois de Excluir conta, em que o servidor já apagou os tokens.
  Future<void> discard() async {
    try {
      await _messaging.deleteToken();
    } catch (_) {
      // A saída segue.
    }
  }
}

final pushDeviceProvider = Provider<PushDevice>(
  (ref) => PushDevice(
    ref.watch(pushMessagingProvider),
    ref.watch(notificationsRepositoryProvider),
  ),
);
