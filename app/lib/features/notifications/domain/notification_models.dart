/// Enum `notification_category` do banco (docs/modelo-dados.md, seção 3), na
/// ordem das preferências (docs/ui/telas.md, 10.4).
enum NotificationCategory {
  groups('groups'),
  games('games'),
  gameReminders('game_reminders'),
  completion('completion'),
  chargeReminder('charge_reminder'),
  payments('payments');

  const NotificationCategory(this.value);

  /// Valor do banco.
  final String value;

  static NotificationCategory parse(String value) =>
      values.firstWhere((category) => category.value == value);
}

/// A categoria de cada tipo, como `private.notification_category` no
/// servidor (docs/contratos-api.md, seção 11). Só escolhe o ícone da linha.
/// O tipo fica em texto, e não num enum: um tipo novo, de uma versão mais nova
/// do servidor, aparece no sino sem ícone próprio e sem rota (telas.md, 10.3).
NotificationCategory? notificationCategoryOf(String type) => switch (type) {
  'group_join_requested' ||
  'group_join_decided' ||
  'removed_from_group' => NotificationCategory.groups,
  'game_confirmed' ||
  'game_updated' ||
  'game_cancelled' ||
  'waitlist_slot_opened' ||
  'removed_from_game' => NotificationCategory.games,
  'reminder_cancellation_deadline' ||
  'reminder_game_start' ||
  'reminder_complete_game' => NotificationCategory.gameReminders,
  'game_completed' ||
  'charge_created' ||
  'penalty_waived' ||
  'receiver_changed' => NotificationCategory.completion,
  'charge_reminder' => NotificationCategory.chargeReminder,
  'receipt_needs_review' ||
  'payment_received' ||
  'charge_paid' ||
  'charge_back_to_pending' => NotificationCategory.payments,
  _ => null,
};

/// Uma linha de `notifications` (docs/modelo-dados.md, seção 4.5). O título e
/// o corpo vêm prontos do servidor (docs/copy.md, 11.1).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.data = const {},
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        data: (json['data'] as Map?)?.cast<String, dynamic>() ?? const {},
        readAt: json['read_at'] == null
            ? null
            : DateTime.parse(json['read_at'] as String).toUtc(),
        createdAt: DateTime.parse(json['created_at'] as String).toUtc(),
      );

  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  NotificationCategory? get category => notificationCategoryOf(type);

  AppNotification copyWithReadAt(DateTime readAt) => AppNotification(
    id: id,
    type: type,
    title: title,
    body: body,
    data: data,
    readAt: readAt,
    createdAt: createdAt,
  );
}
