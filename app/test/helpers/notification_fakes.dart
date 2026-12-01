import 'dart:async';

import 'package:voleiin/core/push/push_messaging.dart';
import 'package:voleiin/features/notifications/data/notifications_repository.dart';
import 'package:voleiin/features/notifications/domain/notification_models.dart';

/// Quinta, 19/11/2026, 22:05 em Fortaleza: a conclusão do jogo do briefing
/// (docs/ui/referencias/fatia-7/telas-fatia-7.md).
final thursdayNight = DateTime.utc(2026, 11, 20, 1, 5);

const chargeNotificationId = '00000000-0000-0000-0000-000000000901';

/// Uma notificação como o servidor a grava: o texto já vem pronto
/// (docs/ui/telas.md, seção 10).
AppNotification notification({
  String id = chargeNotificationId,
  String type = 'charge_created',
  String title = 'Quadra do Sesc · qui, 19/11',
  String body = 'Jogo concluído. Sua parte: R\$ 20,84.',
  Map<String, dynamic> data = const {
    'game_id': '00000000-0000-0000-0000-000000000201',
    'charge_id': '00000000-0000-0000-0000-000000000501',
    'origin': 'completion',
  },
  DateTime? readAt,
  DateTime? createdAt,
}) => AppNotification(
  id: id,
  type: type,
  title: title,
  body: body,
  data: data,
  readAt: readAt,
  createdAt: createdAt ?? thursdayNight,
);

/// O repositório das notificações em memória: guarda a lista, as preferências
/// e os tokens, e anota no [log] cada escrita, na ordem (S93).
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository(this.log);

  final List<String> log;

  /// As notificações de quem está logado, em qualquer ordem.
  final items = <AppNotification>[];

  /// As linhas de `notification_preferences` de quem está logado.
  final preferences = <NotificationCategory, bool>{};

  /// Erros que a próxima chamada de cada método levanta.
  Object? fetchError;
  Object? fetchMoreError;
  Object? preferenceError;
  Object? removeTokenError;

  /// Quantas leituras de página houve (a primeira e as seguintes).
  int pageReads = 0;

  final _watchers = <void Function()>[];

  bool get isWatched => _watchers.isNotEmpty;

  List<AppNotification> get _sorted =>
      [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<AppNotification>> fetchPage({
    AppNotification? after,
    int limit = notificationsPageSize,
  }) async {
    pageReads++;
    final sorted = _sorted;
    if (after == null) {
      if (fetchError != null) throw fetchError!;
      return sorted.take(limit).toList();
    }
    if (fetchMoreError != null) throw fetchMoreError!;
    final start = sorted.indexWhere((n) => n.id == after.id) + 1;
    return sorted.skip(start).take(limit).toList();
  }

  @override
  Future<int> countUnread() async => items.where((n) => n.isUnread).length;

  @override
  Future<void> markRead(String id) async {
    log.add('markRead:$id');
    final index = items.indexWhere((n) => n.id == id);
    if (index >= 0 && items[index].isUnread) {
      items[index] = items[index].copyWithReadAt(thursdayNight);
    }
  }

  @override
  Future<void> markAllRead() async {
    log.add('markAllRead');
    for (var i = 0; i < items.length; i++) {
      if (items[i].isUnread) items[i] = items[i].copyWithReadAt(thursdayNight);
    }
  }

  @override
  void Function() watch(String userId, void Function() onChange) {
    _watchers.add(onChange);
    return () => _watchers.remove(onChange);
  }

  /// O Realtime avisa que chegou uma notificação nova.
  void realtimeInsert(AppNotification notification) {
    items.add(notification);
    for (final watcher in [..._watchers]) {
      watcher();
    }
  }

  @override
  Future<Map<NotificationCategory, bool>> fetchPreferences() async {
    if (fetchError != null) throw fetchError!;
    return Map.of(preferences);
  }

  @override
  Future<void> setPreference(
    NotificationCategory category,
    bool enabled,
  ) async {
    log.add('setPreference:${category.value}:$enabled');
    if (holdPreferences) {
      final gate = Completer<void>();
      heldPreferences.add(gate);
      await gate.future;
    }
    if (preferenceError != null) throw preferenceError!;
    preferences[category] = enabled;
  }

  /// Com [holdPreferences], cada gravação de preferência espera a sua vez em
  /// [heldPreferences], para o teste decidir a ordem em que o servidor
  /// responde.
  bool holdPreferences = false;
  final heldPreferences = <Completer<void>>[];

  @override
  Future<void> registerDeviceToken(String token) async {
    log.add('registerDeviceToken:$token');
  }

  @override
  Future<void> removeDeviceToken(String token) async {
    log.add('removeDeviceToken:$token');
    if (removeTokenError != null) throw removeTokenError!;
  }
}

/// O Firebase e o Android trocados por um dublê (docs/testes-referencia.md,
/// seção 15.6). Por padrão, o aparelho tem o token `tok-device`, a permissão
/// já foi dada e o pedido automático não cabe (Android 12 ou já pedido).
class FakePushMessaging implements PushMessaging {
  FakePushMessaging(this.log);

  final List<String> log;

  String? currentToken = 'tok-device';
  Object? deleteTokenError;

  /// O push que abriu o app, com o app fechado.
  PushOpen? launch;

  /// O estado da permissão de notificações no Android.
  PushPermission permissionState = PushPermission.granted;

  /// O que o próximo pedido de permissão devolve.
  PushPermission requestResult = PushPermission.granted;

  /// Android 13 ou mais novo, sem a permissão e sem pedido anterior.
  bool autoRequestAvailable = false;

  int permissionRequests = 0;
  String? channelName;

  final _refreshes = StreamController<String>.broadcast();
  final _opened = StreamController<PushOpen>.broadcast();

  /// O FCM troca o token do aparelho.
  void refreshToken(String token) {
    currentToken = token;
    _refreshes.add(token);
  }

  /// A pessoa toca no push com o app em segundo plano, ou na notificação do
  /// sistema com o app aberto.
  void tap(PushOpen message) => _opened.add(message);

  @override
  Future<void> setUp({
    required String channelName,
    required String channelDescription,
  }) async {
    this.channelName = channelName;
  }

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenRefreshes => _refreshes.stream;

  @override
  Future<void> deleteToken() async {
    log.add('deleteToken');
    if (deleteTokenError != null) throw deleteTokenError!;
  }

  @override
  Future<PushOpen?> launchMessage() async => launch;

  @override
  Stream<PushOpen> get opened => _opened.stream;

  @override
  Future<PushPermission> permission() async => permissionState;

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    autoRequestAvailable = false;
    permissionState = requestResult;
    return requestResult;
  }

  @override
  Future<bool> canAutoRequest() async => autoRequestAvailable;
}
