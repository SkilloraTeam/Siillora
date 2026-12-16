import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_client.dart';

class AppNotification {
  final String id;
  final String? orderId;
  final String type;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    this.orderId,
    required this.type,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['notif_id'].toString(),
      orderId: map['order_id']?.toString(),
      type: map['jenis'] ?? '',
      message: map['pesan'] ?? '',
      isRead: map['is_read'] ?? false,
      createdAt: DateTime.parse(
        map['tanggal_kirim'] ?? map['created_at'],
      ),
    );
  }
}

class NotificationRepository {
  NotificationRepository._();

  static final NotificationRepository instance =
      NotificationRepository._();

  SupabaseClient get _client => SupabaseClientManager.client;

  String? get _userId => _client.auth.currentUser?.id;

  Future<List<AppNotification>> fetchNotifications() async {
    final userId = _userId;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    final response = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('tanggal_kirim', ascending: false);

    return (response as List)
        .map(
          (item) => AppNotification.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<int> fetchUnreadCount() async {
    final userId = _userId;

    if (userId == null) {
      return 0;
    }

    final response = await _client
        .from('notifications')
        .select('notif_id')
        .eq('user_id', userId)
        .eq('is_read', false);

    return response.length;
  }

  Future<void> markAsRead(String notificationId) async {
    final userId = _userId;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('notif_id', notificationId)
        .eq('user_id', userId);
  }

  Future<void> markAllAsRead() async {
    final userId = _userId;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  RealtimeChannel subscribeToNotifications({
    required void Function(Map<String, dynamic> payload) onInsert,
  }) {
    final userId = _userId;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    return _client
        .channel('notifications-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            onInsert(payload.newRecord);
          },
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
