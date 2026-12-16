import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client.dart';

class SellerIncomingOrder {
  final String id;
  final String serviceName;
  final String clientName;
  final int price;
  final String status;
  final DateTime orderDate;
  final DateTime? deadline;
  final String description;

  const SellerIncomingOrder({
    required this.id,
    required this.serviceName,
    required this.clientName,
    required this.price,
    required this.status,
    required this.orderDate,
    this.deadline,
    required this.description,
  });

  factory SellerIncomingOrder.fromMap(Map<String, dynamic> map) {
    return SellerIncomingOrder(
      id: map['order_id'].toString(),
      serviceName:
          map['service']?['nama_layanan'] ?? 'Layanan tidak ditemukan',
      clientName: map['client_name'] ?? 'Klien',
      price: (map['harga_kesepakatan'] as num).round(),
      status: map['status_pesanan'] ?? 'pending',
      orderDate: DateTime.parse(map['tanggal_pesanan']),
      deadline: map['tenggat_waktu'] == null
          ? null
          : DateTime.parse(map['tenggat_waktu']),
      description: map['deskripsi_kebutuhan'] ?? '',
    );
  }
}

class SellerOrderRepository {
  SellerOrderRepository._();

  static final SellerOrderRepository instance =
      SellerOrderRepository._();

  static const String _bucket = 'order-deliverables';

  Future<List<SellerIncomingOrder>> fetchIncomingOrders() async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final response = await supabase
        .from('orders')
        .select('''
          order_id,
          client_id,
          harga_kesepakatan,
          status_pesanan,
          tanggal_pesanan,
          tenggat_waktu,
          deskripsi_kebutuhan,
          service:services!fk_orders_service (
            nama_layanan
          )
        ''')
        .eq('provider_id', user.id)
        .order('tanggal_pesanan', ascending: false);

    final orders = List<Map<String, dynamic>>.from(response);
    final clientNames = await _fetchClientNames(orders);

    return orders.map((order) {
      return SellerIncomingOrder.fromMap({
        ...order,
        'client_name': clientNames[order['client_id'].toString()],
      });
    }).toList();
  }

  Future<SellerIncomingOrder> fetchOrderDetail(String orderId) async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final response = await supabase
        .from('orders')
        .select('''
          order_id,
          client_id,
          harga_kesepakatan,
          status_pesanan,
          tanggal_pesanan,
          tenggat_waktu,
          deskripsi_kebutuhan,
          service:services!fk_orders_service (
            nama_layanan
          )
        ''')
        .eq('order_id', orderId)
        .eq('provider_id', user.id)
        .single();

    final order = Map<String, dynamic>.from(response);
    final clientNames = await _fetchClientNames([order]);

    return SellerIncomingOrder.fromMap({
      ...order,
      'client_name': clientNames[order['client_id'].toString()],
    });
  }

  Future<Map<String, String>> _fetchClientNames(
    List<Map<String, dynamic>> orders,
  ) async {
    final clientIds = orders
        .map((order) => order['client_id'].toString())
        .toSet()
        .toList();

    if (clientIds.isEmpty) return {};

    final response = await SupabaseClientManager.client.rpc(
      'get_order_client_names',
      params: {
        'p_client_ids': clientIds,
      },
    );

    final result = <String, String>{};

    for (final row in response) {
      final userId = row['user_id'].toString();
      result[userId] = row['nama']?.toString() ?? 'Klien';
    }

    return result;
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String newStatus,
  }) async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    const allowedStatuses = ['accepted', 'rejected'];

    if (!allowedStatuses.contains(newStatus)) {
      throw Exception('Status pesanan tidak valid.');
    }

    await supabase.rpc(
      'seller_decide_order',
      params: {
        'p_order_id': orderId,
        'p_decision': newStatus,
      },
    );
  }

  Future<void> startOrder({
    required String orderId,
  }) async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    await supabase.rpc(
      'seller_start_order',
      params: {
        'p_order_id': orderId,
      },
    );
  }

  /// Mengunggah hasil pekerjaan dan mengirimkannya ke Client.
  Future<void> submitDeliverable({
    required String orderId,
    required Uint8List fileBytes,
    required String fileName,
    required String note,
  }) async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    if (fileBytes.isEmpty) {
      throw Exception('File tidak boleh kosong.');
    }

    if (fileBytes.length > 10 * 1024 * 1024) {
      throw Exception('Ukuran file maksimal 10 MB.');
    }

    final extension = fileName.split('.').last.toLowerCase();

    const allowedTypes = {
      'pdf': 'application/pdf',
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'webp': 'image/webp',
    };

    final contentType = allowedTypes[extension];

    if (contentType == null) {
      throw Exception('Format file harus PDF, PNG, JPG, atau WEBP.');
    }

    // Pastikan pesanan milik Seller dan berada pada tahap yang benar.
    final order = await supabase
        .from('orders')
        .select('status_pesanan, provider_id')
        .eq('order_id', orderId)
        .eq('provider_id', user.id)
        .single();

    final status = order['status_pesanan']?.toString();

    if (!['in_progress', 'revision_requested'].contains(status)) {
      throw Exception(
        'Pesanan belum dapat dikirim. Status saat ini: $status',
      );
    }

    // Tentukan nomor versi hasil pekerjaan.
    final previousVersions = await supabase
        .from('order_deliverables')
        .select('version')
        .eq('order_id', orderId)
        .order('version', ascending: false)
        .limit(1);

    final version = previousVersions.isEmpty
        ? 1
        : (previousVersions.first['version'] as num).toInt() + 1;

    final safeFileName = fileName
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

    final filePath =
        '$orderId/version-$version/${DateTime.now().millisecondsSinceEpoch}_$safeFileName';

    // Upload ke Storage privat.
    await supabase.storage.from(_bucket).uploadBinary(
          filePath,
          fileBytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    try {
      // Simpan metadata hasil pekerjaan.
      await supabase.from('order_deliverables').insert({
        'order_id': orderId,
        'version': version,
        'file_path': filePath,
        'catatan_seller': note.trim(),
        'status_review': 'pending_review',
      });

      // Kirim pesanan ke tahap pemeriksaan Client.
      await supabase
          .from('orders')
          .update({
            'status_pesanan': 'pending_review',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('order_id', orderId)
          .eq('provider_id', user.id);
    } catch (error) {
      // Bersihkan file jika penyimpanan metadata gagal.
      await supabase.storage.from(_bucket).remove([filePath]);
      rethrow;
    }
  }
}