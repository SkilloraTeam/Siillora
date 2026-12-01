import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_client.dart';

class ChatConversation {
  final String id;
  final String orderId;
  final String clientId;
  final String providerId;
  final String partnerName;
  final String serviceName;
  final String? lastMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastMessageAt;

  const ChatConversation({
    required this.id,
    required this.orderId,
    required this.clientId,
    required this.providerId,
    required this.partnerName,
    required this.serviceName,
    this.lastMessage,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessageAt,
  });

  factory ChatConversation.fromMap(Map<String, dynamic> map) {
    return ChatConversation(
      id: map['conversation_id'].toString(),
      orderId: map['order_id'].toString(),
      clientId: map['client_id'].toString(),
      providerId: map['provider_id'].toString(),
      partnerName: map['partner_name']?.toString() ?? 'Pengguna',
      serviceName: map['service_name']?.toString() ?? 'Layanan',
      lastMessage: map['last_message']?.toString(),
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
      lastMessageAt: map['last_message_at'] == null
          ? null
          : DateTime.parse(map['last_message_at']),
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.isRead,
  });

  bool isMine(String currentUserId) => senderId == currentUserId;

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['message_id'].toString(),
      conversationId: map['conversation_id'].toString(),
      senderId: map['sender_id'].toString(),
      text: map['message'].toString(),
      createdAt: DateTime.parse(map['created_at']),
      isRead: map['is_read'] as bool? ?? false,
    );
  }
}

class ChatRepository {
  ChatRepository._();

  static final instance = ChatRepository._();

  SupabaseClient get _client => SupabaseClientManager.client;

  String get currentUserId {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    return user.id;
  }

  /// Membuat atau mengambil percakapan berdasarkan pesanan.
  Future<String> getOrCreateConversation(String orderId) async {
    final userId = currentUserId;

    final order = await _client
        .from('orders')
        .select('order_id, client_id, provider_id')
        .eq('order_id', orderId)
        .single();

    final clientId = order['client_id'].toString();
    final providerId = order['provider_id'].toString();

    if (userId != clientId && userId != providerId) {
      throw Exception('Anda tidak memiliki akses ke pesanan ini.');
    }

    final existing = await _client
        .from('conversations')
        .select('conversation_id')
        .eq('order_id', orderId)
        .maybeSingle();

    if (existing != null) {
      return existing['conversation_id'].toString();
    }

    try {
      final created = await _client
          .from('conversations')
          .insert({
            'order_id': orderId,
            'client_id': clientId,
            'provider_id': providerId,
          })
          .select('conversation_id')
          .single();

      return created['conversation_id'].toString();
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        final retry = await _client
            .from('conversations')
            .select('conversation_id')
            .eq('order_id', orderId)
            .single();

        return retry['conversation_id'].toString();
      }

      rethrow;
    }
  }

  /// Mengambil daftar percakapan pengguna melalui RPC.
  Future<List<ChatConversation>> fetchConversations() async {
    final response = await _client.rpc(
      'get_my_chat_conversations',
    );

    return (response as List)
        .map(
          (item) => ChatConversation.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  /// Mengambil riwayat pesan.
  Future<List<ChatMessage>> fetchMessages(
    String conversationId,
  ) async {
    final response = await _client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    return (response as List)
        .map(
          (item) => ChatMessage.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  /// Mengirim pesan baru.
  Future<void> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    final message = text.trim();

    if (message.isEmpty) return;

    if (message.length > 5000) {
      throw Exception('Pesan maksimal 5000 karakter.');
    }

    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': currentUserId,
      'message': message,
    });
  }

  /// Mendengarkan pesan baru secara realtime.
  RealtimeChannel subscribeToMessages({
    required String conversationId,
    required void Function(ChatMessage message) onMessage,
  }) {
    return _client
        .channel('chat-$conversationId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            onMessage(ChatMessage.fromMap(payload.newRecord));
          },
        )
        .subscribe();
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}