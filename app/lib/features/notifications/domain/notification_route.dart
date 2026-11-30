/// A rota de cada notificação, ou nenhuma (docs/ui/telas.md, 10.3). Vale
/// para o sino e para o push. Um tipo que o app não conhece, ou um `data` sem
/// o id que a rota pede, não tem rota: o toque só marca como lida.
String? notificationRoute(String type, Map<String, dynamic> data) {
  String? id(String key) {
    final value = data[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  String? path(String prefix, String key, [String suffix = '']) {
    final value = id(key);
    return value == null ? null : '$prefix/$value$suffix';
  }

  return switch (type) {
    'group_join_requested' => path('/groups', 'group_id', '/requests'),
    'group_join_decided' when data['approved'] == true => path(
      '/groups',
      'group_id',
    ),
    'group_join_decided' || 'removed_from_group' => null,
    'game_confirmed' ||
    'game_updated' ||
    'game_cancelled' ||
    'waitlist_slot_opened' ||
    'removed_from_game' ||
    'reminder_cancellation_deadline' ||
    'reminder_game_start' ||
    'reminder_complete_game' ||
    'receiver_changed' => path('/games', 'game_id'),
    'game_completed' => path('/games', 'game_id', '/split'),
    'charge_created' ||
    'charge_paid' ||
    'charge_back_to_pending' => path('/charges', 'charge_id'),
    'penalty_waived' =>
      path('/charges', 'charge_id') ?? path('/games', 'game_id'),
    'charge_reminder' => '/charges',
    'receipt_needs_review' ||
    'payment_received' => path('/receipts', 'receipt_id'),
    _ => null,
  };
}
