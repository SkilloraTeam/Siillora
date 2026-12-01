import '../../core/supabase/supabase_client.dart';
import '../catalog/service_repository.dart';
import 'placed_order.dart';

class OrderRepository {
  OrderRepository._();

  static final instance = OrderRepository._();

  /// Membuat transaksi QRIS melalui Supabase Edge Function.
  Future<Map<String, dynamic>> createPayment(String orderId) async {
    final client = SupabaseClientManager.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    try {
      final response = await client.functions.invoke(
        'create-payment',
        body: {
          'order_id': orderId,
        },
      );

      final data = response.data;

      if (response.status < 200 || response.status >= 300) {
        final message = data is Map
            ? data['message']?.toString()
            : null;

        throw Exception(
          message ?? 'Gagal membuat transaksi pembayaran.',
        );
      }

      if (data is! Map) {
        throw Exception('Respons pembayaran tidak valid.');
      }

      final result = Map<String, dynamic>.from(data);

      if (result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'Transaksi QRIS gagal dibuat.',
        );
      }

      return result;
    } catch (e) {
      if (e is Exception) {
        rethrow;
      }

      throw Exception(
        'Gagal menghubungi layanan pembayaran: $e',
      );
    }
  }

  /// Membuat pesanan baru di Supabase.
  Future<String> createOrder({
    required String serviceId,
    required String providerId,
    required String description,
    required DateTime deadline,
    required int agreedPrice,
  }) async {
    final client = SupabaseClientManager.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    if (user.id == providerId) {
      throw Exception('Kamu tidak dapat memesan layanan sendiri.');
    }

    if (description.trim().length < 15) {
      throw Exception('Deskripsi kebutuhan terlalu singkat.');
    }

    if (agreedPrice < 0) {
      throw Exception('Harga pesanan tidak valid.');
    }

    final response = await client
        .from('orders')
        .insert({
          'service_id': serviceId,
          'client_id': user.id,
          'provider_id': providerId,
          'deskripsi_kebutuhan': description.trim(),
          'harga_kesepakatan': agreedPrice,
          'tenggat_waktu': deadline.toIso8601String().split('T').first,
          'status_pesanan': 'pending',
        })
        .select('order_id')
        .single();

    return response['order_id'].toString();
  }

  /// Mengambil seluruh pesanan milik Client yang sedang login.
  Future<List<PlacedOrder>> fetchMyOrders() async {
    final client = SupabaseClientManager.client;
    final user = client.auth.currentUser;

    if (user == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final response = await client
        .from('orders')
        .select()
        .eq('client_id', user.id)
        .order('tanggal_pesanan', ascending: false);

    final rows = List<Map<String, dynamic>>.from(response);

    if (rows.isEmpty) {
      return [];
    }

    // Ambil layanan dari marketplace Supabase.
    final services = await ServiceRepository.fetchAll();

    final serviceMap = {
      for (final service in services) service.id: service,
    };

    final result = <PlacedOrder>[];

    for (final row in rows) {
      final serviceId = row['service_id'].toString();
      final service = serviceMap[serviceId];

      // Lewati jika layanan tidak ditemukan.
      if (service == null) continue;

      final status = _mapStatus(
        row['status_pesanan']?.toString(),
      );

      final deadline = DateTime.tryParse(
        row['tenggat_waktu']?.toString() ?? '',
      );

      final createdAt = DateTime.tryParse(
        row['tanggal_pesanan']?.toString() ?? '',
      );

      final price = row['harga_kesepakatan'];

      // Informasi pembayaran.
      final paymentExpiry = DateTime.tryParse(
        row['payment_expiry']?.toString() ?? '',
      );

      result.add(
        PlacedOrder(
          id: row['order_id'].toString(),
          service: service,
          status: status,
          message: row['deskripsi_kebutuhan']?.toString() ?? '',
          deadline: deadline ?? createdAt ?? DateTime.now(),
          price: price is num ? price.round() : null,

          // Data pembayaran dari Supabase.
          paymentStatus:
              row['status_pembayaran']?.toString() ?? 'unpaid',

          paymentReference:
              row['payment_reference']?.toString(),

          qrisUrl:
              row['qris_url']?.toString(),

          qrisString:
              row['qris_string']?.toString(),

          paymentExpiry: paymentExpiry,
        ),
      );
    }

    return result;
  }

  /// Mengambil detail satu pesanan milik Client.
  Future<PlacedOrder?> fetchOrderById(String orderId) async {
    final orders = await fetchMyOrders();

    for (final order in orders) {
      if (order.id == orderId) {
        return order;
      }
    }

    return null;
  }

  /// Mengonversi status database menjadi enum aplikasi.
  OrderStatus _mapStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return OrderStatus.menunggu;

      case 'accepted':
      case 'dikerjakan':
      case 'in_progress':
        return OrderStatus.dikerjakan;

      case 'revision':
      case 'revisi':
        return OrderStatus.revisi;

      case 'completed':
      case 'selesai':
        return OrderStatus.selesai;

      default:
        return OrderStatus.menunggu;
    }
  }
}