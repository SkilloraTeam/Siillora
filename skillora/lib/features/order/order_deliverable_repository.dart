import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_client.dart';

class OrderDeliverable {
  final String id;
  final String orderId;
  final int version;
  final String filePath;
  final String fileName;
  final String sellerNote;
  final String reviewStatus;
  final String? revisionNote;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String downloadUrl;

  const OrderDeliverable({
    required this.id,
    required this.orderId,
    required this.version,
    required this.filePath,
    required this.fileName,
    required this.sellerNote,
    required this.reviewStatus,
    this.revisionNote,
    required this.createdAt,
    this.reviewedAt,
    required this.downloadUrl,
  });

  factory OrderDeliverable.fromMap(
    Map<String, dynamic> map, {
    required String downloadUrl,
  }) {
    final filePath = map['file_path'].toString();
    final storedName = filePath.split('/').last;

    final fileName = storedName.replaceFirst(
      RegExp(r'^\d+_'),
      '',
    );

    return OrderDeliverable(
      id: map['deliverable_id'].toString(),
      orderId: map['order_id'].toString(),
      version: (map['version'] as num).toInt(),
      filePath: filePath,
      fileName: fileName,
      sellerNote: map['catatan_seller']?.toString() ?? '',
      reviewStatus: map['status_review']?.toString() ?? 'pending_review',
      revisionNote: map['catatan_revisi']?.toString(),
      createdAt: DateTime.parse(
        map['created_at'].toString(),
      ).toLocal(),
      reviewedAt: map['reviewed_at'] == null
          ? null
          : DateTime.parse(
              map['reviewed_at'].toString(),
            ).toLocal(),
      downloadUrl: downloadUrl,
    );
  }
}

class OrderDeliverableRepository {
  OrderDeliverableRepository._();

  static final instance = OrderDeliverableRepository._();

  static const String _bucket = 'order-deliverables';

  SupabaseClient get _client => SupabaseClientManager.client;

  /// Mengambil seluruh hasil pekerjaan milik pesanan Client.
  Future<List<OrderDeliverable>> fetchDeliverables(
    String orderId,
  ) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final order = await _client
        .from('orders')
        .select('order_id')
        .eq('order_id', orderId)
        .eq('client_id', user.id)
        .maybeSingle();

    if (order == null) {
      throw Exception(
        'Pesanan tidak ditemukan atau Anda tidak memiliki akses.',
      );
    }

    final response = await _client
        .from('order_deliverables')
        .select('''
          deliverable_id,
          order_id,
          version,
          file_path,
          catatan_seller,
          status_review,
          catatan_revisi,
          created_at,
          reviewed_at
        ''')
        .eq('order_id', orderId)
        .order('version', ascending: false);

    final rows = List<Map<String, dynamic>>.from(response);
    final deliverables = <OrderDeliverable>[];

    for (final row in rows) {
      final filePath = row['file_path']?.toString();

      if (filePath == null || filePath.isEmpty) {
        continue;
      }

      final signedUrl = await _client.storage
          .from(_bucket)
          .createSignedUrl(
            filePath,
            3600,
          );

      deliverables.add(
        OrderDeliverable.fromMap(
          row,
          downloadUrl: signedUrl,
        ),
      );
    }

    return deliverables;
  }

  /// Client menyetujui hasil atau meminta revisi.
  Future<void> reviewDeliverable({
    required String deliverableId,
    required String decision,
    String? revisionNote,
  }) async {
    if (!['approved', 'revision_requested'].contains(decision)) {
      throw Exception('Keputusan review tidak valid.');
    }

    if (decision == 'revision_requested' &&
        (revisionNote == null || revisionNote.trim().length < 3)) {
      throw Exception('Catatan revisi minimal 3 karakter.');
    }

    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    await _client.rpc(
      'client_review_deliverable',
      params: {
        'p_deliverable_id': deliverableId,
        'p_decision': decision,
        'p_revision_note': revisionNote,
      },
    );
  }
}