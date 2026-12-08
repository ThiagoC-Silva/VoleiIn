import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// O que o app precisa de um push tocado: a notificação e a rota dela
/// (docs/ui/telas.md, 10.3). Vem no `data` da mensagem que a `send-push`
/// monta (docs/contratos-api.md, seção 8).
class PushOpen {
  const PushOpen({
    required this.notificationId,
    required this.type,
    this.data = const {},
  });

  /// O `data` da mensagem do FCM: `notification_id`, `type` e o `data` da
  /// notificação em JSON. Nulo se faltar o id ou o tipo.
  static PushOpen? fromMessageData(Map<String, dynamic> message) {
    final id = message['notification_id'];
    final type = message['type'];
    if (id is! String || type is! String) return null;
    var data = const <String, dynamic>{};
    final raw = message['data'];
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) data = decoded.cast<String, dynamic>();
      } on FormatException {
        // Sem o data, o toque só marca como lida.
      }
    }
    return PushOpen(notificationId: id, type: type, data: data);
  }

  final String notificationId;
  final String type;
  final Map<String, dynamic> data;
}

/// Se o Android deixa o VoleiIn mostrar notificações (telas.md, 10.4).
enum PushPermission {
  granted,

  /// Sem a permissão, e o pedido do sistema ainda aparece.
  denied,

  /// O Android não mostra mais o pedido: a pessoa recusou de vez (API 33+) ou
  /// desligou as notificações do app nas configurações (API 29 a 32).
  blocked,
}

/// O Firebase Cloud Messaging, as notificações locais e a permissão do
/// Android atrás de uma interface, trocada por um dublê nos testes
/// (docs/testes-referencia.md, seção 15.6).
abstract class PushMessaging {
  /// Cria o canal `voleiin` e passa a mostrar o push que chega com o app
  /// aberto (telas.md, 10.3 e 10.6).
  Future<void> setUp({
    required String channelName,
    required String channelDescription,
  });

  /// O token do FCM deste aparelho, ou nulo se o FCM não respondeu.
  Future<String?> token();

  /// Os tokens novos que o FCM entrega.
  Stream<String> get tokenRefreshes;

  /// Pede ao Firebase que descarte o token (telas.md, 10.5).
  Future<void> deleteToken();

  /// O push que abriu o app fechado, uma vez só.
  Future<PushOpen?> launchMessage();

  /// Os pushes tocados com o app aberto ou em segundo plano.
  Stream<PushOpen> get opened;

  Future<PushPermission> permission();

  /// Mostra o pedido do sistema (API 33+) e devolve o estado depois dele.
  Future<PushPermission> requestPermission();

  /// Se cabe o pedido automático da primeira chegada às abas: API 33+, sem a
  /// permissão e sem pedido anterior nesta instalação (telas.md, 10.6).
  Future<bool> canAutoRequest();
}

/// A implementação do aparelho. Sem o Firebase iniciado (os testes de
/// integração, que não usam o FCM), não faz nada.
class FirebasePushMessaging implements PushMessaging {
  static const _channelId = 'voleiin';
  static const _native = MethodChannel('br.com.voleiin/notifications');

  final _local = FlutterLocalNotificationsPlugin();
  final _opened = StreamController<PushOpen>.broadcast();
  final _subscriptions = <StreamSubscription<Object?>>[];
  var _ready = false;
  var _channelName = '';
  var _channelDescription = '';

  bool get _enabled => Firebase.apps.isNotEmpty;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  Future<void> setUp({
    required String channelName,
    required String channelDescription,
  }) async {
    if (!_enabled || _ready) return;
    _ready = true;
    _channelName = channelName;
    _channelDescription = channelDescription;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final open = _fromPayload(response.payload);
        if (open != null) _opened.add(open);
      },
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          AndroidNotificationChannel(
            _channelId,
            channelName,
            description: channelDescription,
            importance: Importance.high,
          ),
        );
    // Com o app aberto, o Android não mostra o push: o app o mostra pelo
    // canal, e o toque volta por onDidReceiveNotificationResponse.
    _subscriptions.add(FirebaseMessaging.onMessage.listen(_showForeground));
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final open = PushOpen.fromMessageData(message.data);
        if (open != null) _opened.add(open);
      }),
    );
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: message.messageId.hashCode,
      title: notification.title,
      body: notification.body,
      payload: jsonEncode(message.data),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          // primary (identidade-visual.md), como no push com o app fechado.
          color: Color(0xFFFFE14F),
        ),
      ),
    );
  }

  PushOpen? _fromPayload(String? payload) {
    if (payload == null) return null;
    try {
      final decoded = jsonDecode(payload);
      return decoded is Map
          ? PushOpen.fromMessageData(decoded.cast<String, dynamic>())
          : null;
    } on FormatException {
      return null;
    }
  }

  // O token de registro, e não o FID do register() novo do
  // firebase_messaging 17: é o alvo que a send-push manda à API HTTP v1
  // (docs/contratos-api.md, seção 8; research R13).
  @override
  // ignore: deprecated_member_use
  Future<String?> token() async => _enabled ? _fcm.getToken() : null;

  @override
  Stream<String> get tokenRefreshes =>
      // ignore: deprecated_member_use
      _enabled ? _fcm.onTokenRefresh : const Stream.empty();

  @override
  Future<void> deleteToken() async {
    // ignore: deprecated_member_use
    if (_enabled) await _fcm.deleteToken();
  }

  @override
  Future<PushOpen?> launchMessage() async {
    if (!_enabled) return null;
    final message = await _fcm.getInitialMessage();
    if (message != null) return PushOpen.fromMessageData(message.data);
    // A notificação local, mostrada com o app aberto, que o abriu de novo.
    final details = await _local.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return _fromPayload(details!.notificationResponse?.payload);
    }
    return null;
  }

  @override
  Stream<PushOpen> get opened => _opened.stream;

  Future<_NativeState> _state() async {
    final map = await _native.invokeMapMethod<String, Object?>('state');
    return _NativeState(map ?? const {});
  }

  @override
  Future<PushPermission> permission() async {
    if (!_enabled) return PushPermission.granted;
    final state = await _state();
    if (state.enabled) return PushPermission.granted;
    return state.sdk >= 33 ? PushPermission.denied : PushPermission.blocked;
  }

  @override
  Future<PushPermission> requestPermission() async {
    if (!_enabled) return PushPermission.granted;
    if ((await _state()).sdk >= 33) await _fcm.requestPermission();
    final after = await _state();
    if (after.enabled) return PushPermission.granted;
    // Depois de uma recusa, o Android pede a explicação; depois da segunda,
    // não mostra mais o pedido, e a explicação some (research R13).
    return after.sdk >= 33 && after.rationale
        ? PushPermission.denied
        : PushPermission.blocked;
  }

  @override
  Future<bool> canAutoRequest() async {
    if (!_enabled) return false;
    final state = await _state();
    return state.sdk >= 33 && !state.granted && !state.rationale;
  }
}

/// O que o `MainActivity` responde em `state` (research R13).
class _NativeState {
  _NativeState(Map<String, Object?> map)
    : sdk = map['sdk'] as int? ?? 0,
      enabled = map['enabled'] as bool? ?? true,
      granted = map['granted'] as bool? ?? true,
      rationale = map['rationale'] as bool? ?? false;

  final int sdk;

  /// `NotificationManager.areNotificationsEnabled`: a permissão e a chave do
  /// app nas configurações.
  final bool enabled;

  /// `POST_NOTIFICATIONS` concedida (sempre verdadeiro abaixo da API 33).
  final bool granted;

  /// `shouldShowRequestPermissionRationale`: houve uma recusa, e o pedido
  /// ainda aparece.
  final bool rationale;
}

final pushMessagingProvider = Provider<PushMessaging>(
  (ref) => FirebasePushMessaging(),
);
