import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide ErrorCode;

import '../../../core/errors/error_mapper.dart';
import '../../../core/supabase.dart';
import '../domain/notification_models.dart';

/// Tamanho da página do sino (docs/ui/telas.md, 10.2).
const notificationsPageSize = 30;

/// Notificações, preferências e tokens do aparelho (fatia 7, etapa A;
/// specs/012-notificacoes-etapa-a).
///
/// Lê `notifications` e `notification_preferences` direto, limitado pelo RLS
/// às próprias linhas, e grava só o que a `rls-matriz.md` (fatia 7) libera:
/// `read_at`, a preferência e a remoção do próprio token. O registro do token
/// é de `register_device_token` (docs/contratos-api.md, seção 11).
class NotificationsRepository {
  NotificationsRepository(this._db);

  final SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  static const _columns = 'id, type, title, body, data, read_at, created_at';

  /// Da mais nova para a mais antiga. Com [after], as seguintes a ela, pela
  /// chave (`created_at`, `id`): uma notificação nova no topo não repete nem
  /// pula linhas na página seguinte.
  Future<List<AppNotification>> fetchPage({
    AppNotification? after,
    int limit = notificationsPageSize,
  }) => guard(() async {
    var query = _db.from('notifications').select(_columns);
    if (after != null) {
      final at = after.createdAt.toUtc().toIso8601String();
      query = query.or(
        'created_at.lt."$at",and(created_at.eq."$at",id.lt.${after.id})',
      );
    }
    final rows = await query
        .order('created_at', ascending: false)
        .order('id', ascending: false)
        .limit(limit);
    return rows.map(AppNotification.fromJson).toList();
  });

  /// Só a contagem das não lidas, para o ponto do sino (telas.md, 10.1).
  Future<int> countUnread() => guard(() async {
    final response = await _db
        .from('notifications')
        .select('id')
        .isFilter('read_at', null)
        .limit(1)
        .count(CountOption.exact);
    return response.count;
  });

  /// O servidor põe a hora: a *trigger* `notifications_read_at` troca o valor
  /// enviado por `now()` e não volta a nulo (docs/modelo-dados.md, 4.5).
  Future<void> markRead(String id) => guard(() async {
    await _db
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', id)
        .isFilter('read_at', null);
  });

  /// Todas as não lidas, num `update` só (telas.md, 10.2).
  Future<void> markAllRead() => guard(() async {
    await _db
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('user_id', _uid)
        .isFilter('read_at', null);
  });

  static var _channels = 0;

  /// Avisa a cada notificação nova ou lida da pessoa (Realtime,
  /// docs/arquitetura-app.md, seção 6), e também quando a assinatura fica
  /// pronta: o que chegou entre a primeira leitura e a assinatura não se
  /// perde. Devolve quem cancela a assinatura.
  void Function() watch(String userId, void Function() onChange) {
    final channel = _db
        .channel('notifications:$userId:${_channels++}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) onChange();
        });
    return () => _db.removeChannel(channel);
  }

  /// As linhas gravadas. Categoria sem linha está ligada (RF98).
  Future<Map<NotificationCategory, bool>> fetchPreferences() => guard(() async {
    final rows = await _db
        .from('notification_preferences')
        .select('category, enabled');
    return {
      for (final row in rows)
        NotificationCategory.parse(row['category'] as String):
            row['enabled'] as bool,
    };
  });

  /// O `upsert` de `(user_id, category, enabled)` em dois passos: a linha
  /// nasce se não existe e depois só `enabled` muda. O `upsert` do PostgREST
  /// regrava `user_id` e `category` no conflito, e o `update` liberado é só o
  /// de `enabled` (docs/rls-matriz.md, fatia 7; research R12).
  Future<void> setPreference(NotificationCategory category, bool enabled) =>
      guard(() async {
        await _db.from('notification_preferences').upsert({
          'user_id': _uid,
          'category': category.value,
          'enabled': enabled,
        }, ignoreDuplicates: true);
        await _db
            .from('notification_preferences')
            .update({'enabled': enabled})
            .eq('user_id', _uid)
            .eq('category', category.value);
      });

  /// Liga o token deste aparelho a quem está logado (telas.md, 10.6).
  Future<void> registerDeviceToken(String token) => guard(() async {
    await _db.rpc(
      'register_device_token',
      params: {'p_token': token, 'p_platform': 'android'},
    );
  });

  /// Antes de Sair (telas.md, 10.5).
  Future<void> removeDeviceToken(String token) => guard(() async {
    await _db.from('device_tokens').delete().eq('token', token);
  });
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(supabaseProvider)),
);
