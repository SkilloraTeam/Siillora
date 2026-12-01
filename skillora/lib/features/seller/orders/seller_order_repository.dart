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

  /// Mengambil nama klien melalui RPC yang dibatasi berdasarkan pesanan Seller.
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

  /// Mengubah keputusan pesanan Seller melalui RPC.
  ///
  /// Keputusan yang diperbolehkan:
  /// - accepted
  /// - rejected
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

  /// Memulai pekerjaan melalui RPC.
  ///
  /// Seller hanya dapat memulai pekerjaan jika:
  /// - Seller merupakan pemilik pesanan.
  /// - Status pesanan adalah accepted.
  /// - Status pembayaran adalah paid.
  ///
  /// Validasi utama dilakukan oleh PostgreSQL.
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
}
