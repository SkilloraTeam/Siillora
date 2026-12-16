import 'package:flutter/foundation.dart';

import '../catalog/service_model.dart';
import '../catalog/service_repository.dart';
import 'order_model.dart';

enum OrderStatus {
  menunggu('Menunggu', 'Menunggu konfirmasi Seller', 0),
  diterima('Diterima', 'Menunggu pekerjaan dimulai', 1),
  dikerjakan('Dikerjakan', 'Sedang dikerjakan', 2),
  menungguReview('Menunggu Review', 'Menunggu pemeriksaan Client', 3),
  revisi('Revisi', 'Revisi berlangsung', 3),
  menungguPembayaran('Menunggu Pembayaran', 'Hasil disetujui Client', 4),
  selesai('Selesai', 'Pesanan selesai', 5);

  const OrderStatus(this.label, this.detailLabel, this.stage);

  final String label;
  final String detailLabel;
  final int stage;
}

/// Pesanan yang sudah dikirim.
class PlacedOrder {
  const PlacedOrder({
    required this.id,
    required this.service,
    required this.status,
    required this.message,
    required this.deadline,
    this.price,
    this.attachments = const [],
    this.result,
    this.providerNote,
    this.revisionNote,
    this.rating,
    this.review,
    this.paymentStatus = 'unpaid',
    this.paymentReference,
    this.qrisUrl,
    this.qrisString,
    this.paymentExpiry,
  });

  final String id;
  final Service service;
  final OrderStatus status;
  final String message;
  final DateTime deadline;

  final int? price;
  final List<Attachment> attachments;
  final Attachment? result;
  final String? providerNote;
  final String? revisionNote;
  final int? rating;
  final String? review;

  // Informasi pembayaran dari Supabase
  final String paymentStatus;
  final String? paymentReference;
  final String? qrisUrl;
  final String? qrisString;
  final DateTime? paymentExpiry;

  bool get reviewed => rating != null;

  String get displayId => '#$id';

  bool get isPaid => paymentStatus == 'paid';

  bool get isPaymentPending => paymentStatus == 'pending';

  bool get canPay =>
      status == OrderStatus.menungguPembayaran &&
      paymentStatus != 'paid';

  PlacedOrder copyWith({
    OrderStatus? status,
    String? revisionNote,
    int? rating,
    String? review,
    String? paymentStatus,
    String? paymentReference,
    String? qrisUrl,
    String? qrisString,
    DateTime? paymentExpiry,
  }) =>
      PlacedOrder(
        id: id,
        service: service,
        status: status ?? this.status,
        message: message,
        deadline: deadline,
        price: price,
        attachments: attachments,
        result: result,
        providerNote: providerNote,
        revisionNote: revisionNote ?? this.revisionNote,
        rating: rating ?? this.rating,
        review: review ?? this.review,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        paymentReference: paymentReference ?? this.paymentReference,
        qrisUrl: qrisUrl ?? this.qrisUrl,
        qrisString: qrisString ?? this.qrisString,
        paymentExpiry: paymentExpiry ?? this.paymentExpiry,
      );
}

/// Membuat data awal pesanan.
List<PlacedOrder> _initialOrders() {
  return [
    PlacedOrder(
      id: 'ORD-015',
      service: ServiceRepository.byId('s1'),
      status: OrderStatus.dikerjakan,
      message: 'Desain aplikasi pemesanan makanan dengan 5 halaman utama.',
      deadline: DateTime(2026, 11, 28),
      price: 250000,
      result: const Attachment('Hasil_Desain.pdf', 3984588),
      providerNote: 'Berikut hasil akhir sesuai brief dan revisi yang telah '
          'disepakati. Terima kasih sudah bekerja sama!',
    ),
    PlacedOrder(
      id: 'ORD-016',
      service: ServiceRepository.byId('s5'),
      status: OrderStatus.menunggu,
      message: 'Website portofolio satu halaman untuk mahasiswa DKV.',
      deadline: DateTime(2026, 12, 5),
      price: 200000,
    ),
    PlacedOrder(
      id: 'ORD-012',
      service: ServiceRepository.byId('s7'),
      status: OrderStatus.selesai,
      message: 'Poster acara kampus ukuran A3, tema teknologi.',
      deadline: DateTime(2026, 11, 10),
      price: 75000,
      result: const Attachment('Poster_Final.pdf', 2097152),
    ),
    PlacedOrder(
      id: 'ORD-013',
      service: ServiceRepository.byId('s10'),
      status: OrderStatus.revisi,
      message: 'Editing video reels 30 detik untuk akun organisasi.',
      deadline: DateTime(2026, 11, 20),
      price: 120000,
      result: const Attachment('Reels_V1.pdf', 1572864),
    ),
  ];
}

/// Penyimpanan pesanan di memori.
class OrderStore extends ChangeNotifier {
  OrderStore._();

  static final instance = OrderStore._();

  int _next = 18;

  final List<PlacedOrder> _orders = _initialOrders();

  List<PlacedOrder> get orders => List.unmodifiable(_orders);

  PlacedOrder? byId(String id) {
    for (final order in _orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  PlacedOrder add(OrderDraft draft) {
    final order = PlacedOrder(
      id: 'ORD-${(_next++).toString().padLeft(3, '0')}',
      service: draft.service,
      status: OrderStatus.menunggu,
      message: draft.message,
      deadline: draft.deadline,
      attachments: draft.attachments,
    );

    _orders.insert(0, order);
    notifyListeners();

    return order;
  }

  void setStatus(String id, OrderStatus status) {
    final index = _orders.indexWhere((order) => order.id == id);

    if (index < 0) return;

    _orders[index] = _orders[index].copyWith(status: status);
    notifyListeners();
  }

  void requestRevision(String id, String note) {
    final index = _orders.indexWhere((order) => order.id == id);

    if (index < 0) return;

    _orders[index] = _orders[index].copyWith(
      status: OrderStatus.revisi,
      revisionNote: note,
    );

    notifyListeners();
  }

  void submitReview(String id, int rating, String review) {
    final index = _orders.indexWhere((order) => order.id == id);

    if (index < 0) return;

    _orders[index] = _orders[index].copyWith(
      rating: rating,
      review: review,
    );

    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting() {
    _orders
      ..clear()
      ..addAll(_initialOrders());

    _next = 18;

    notifyListeners();
  }
}