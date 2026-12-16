import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_client.dart';

class OrderProgressUpdate {
  final String id;
  final String orderId;
  final int progressPercent;
  final String activityNote;
  final String createdBy;
  final DateTime createdAt;

  const OrderProgressUpdate({
    required this.id,
    required this.orderId,
    required this.progressPercent,
    required this.activityNote,
    required this.createdBy,
    required this.createdAt,
  });

  factory OrderProgressUpdate.fromMap(
    Map<String, dynamic> map,
  ) {
    return OrderProgressUpdate(
      id: map['progress_id'].toString(),
      orderId: map['order_id'].toString(),
      progressPercent: (map['progress_percent'] as num).toInt(),
      activityNote: map['activity_note']?.toString() ?? '',
      createdBy: map['created_by'].toString(),
      createdAt: DateTime.parse(
        map['created_at'].toString(),
      ).toLocal(),
    );
  }
}

class OrderProgressRepository {
  OrderProgressRepository._();

  static final instance = OrderProgressRepository._();

  SupabaseClient get _client => SupabaseClientManager.client;

  /// Mengambil riwayat progres pesanan.
  Future<List<OrderProgressUpdate>> fetchProgress(
    String orderId,
  ) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final response = await _client
        .from('order_progress_updates')
        .select()
        .eq('order_id', orderId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response)
        .map(OrderProgressUpdate.fromMap)
        .toList();
  }

  /// Memantau perubahan progres melalui Supabase Realtime.
  Stream<List<OrderProgressUpdate>> watchProgress(
    String orderId,
  ) {
    return _client
        .from('order_progress_updates')
        .stream(primaryKey: ['progress_id'])
        .eq('order_id', orderId)
        .map((rows) {
          final updates = rows
              .map(OrderProgressUpdate.fromMap)
              .toList();

          updates.sort(
            (a, b) => b.createdAt.compareTo(a.createdAt),
          );

          return updates;
        });
  }

  /// Menambahkan pembaruan progres oleh Seller.
  Future<void> updateProgress({
    required String orderId,
    required int progressPercent,
    required String activityNote,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    if (progressPercent < 0 || progressPercent > 100) {
      throw Exception('Progres harus antara 0 sampai 100%.');
    }

    final note = activityNote.trim();

    if (note.length < 3 || note.length > 500) {
      throw Exception(
        'Catatan aktivitas harus terdiri dari 3-500 karakter.',
      );
    }

    // Validasi kepemilikan dan status pesanan.
    final order = await _client
        .from('orders')
        .select('status_pesanan')
        .eq('order_id', orderId)
        .eq('provider_id', user.id)
        .maybeSingle();

    if (order == null) {
      throw Exception(
        'Pesanan tidak ditemukan atau bukan milik Anda.',
      );
    }

    final status = order['status_pesanan']?.toString();

    if (!['in_progress', 'revision_requested'].contains(status)) {
      throw Exception(
        'Progres hanya dapat diperbarui ketika pekerjaan sedang berlangsung.',
      );
    }

    // Ambil progres terakhir agar progres tidak mundur.
    final latest = await _client
        .from('order_progress_updates')
        .select('progress_percent')
        .eq('order_id', orderId)
        .order('created_at', ascending: false)
        .limit(1);

    final previousProgress = latest.isEmpty
        ? 0
        : (latest.first['progress_percent'] as num).toInt();

    if (progressPercent <= previousProgress) {
      throw Exception(
        'Progres baru harus lebih besar dari progres sebelumnya '
        '($previousProgress%).',
      );
    }

    // Simpan pembaruan progres.
    await _client.from('order_progress_updates').insert({
      'order_id': orderId,
      'progress_percent': progressPercent,
      'activity_note': note,
      'created_by': user.id,
    });
  }
}