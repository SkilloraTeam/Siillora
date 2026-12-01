import 'package:flutter/material.dart';

import '../../chat/chat_repository.dart';
import '../../chat/chat_detail_page.dart';
import 'seller_order_repository.dart';

class SellerOrderDetailPage extends StatefulWidget {
  final String orderId;

  const SellerOrderDetailPage({
    super.key,
    required this.orderId,
  });

  @override
  State<SellerOrderDetailPage> createState() =>
      _SellerOrderDetailPageState();
}

class _SellerOrderDetailPageState
    extends State<SellerOrderDetailPage> {
  late Future<SellerIncomingOrder> _orderFuture;

  bool _processing = false;
  bool _openingChat = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  void _loadOrder() {
    _orderFuture = SellerOrderRepository.instance
        .fetchOrderDetail(widget.orderId);
  }

  String _formatRupiah(int value) {
    final text = value.toString();
    final result = StringBuffer();

    for (var i = 0; i < text.length; i++) {
      result.write(text[i]);

      final remaining = text.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write('.');
      }
    }

    return 'Rp$result';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  /// Membuka atau membuat percakapan berdasarkan pesanan.
  Future<void> _openChat(SellerIncomingOrder order) async {
    if (_openingChat) return;

    setState(() {
      _openingChat = true;
    });

    try {
      final conversationId = await ChatRepository.instance
          .getOrCreateConversation(order.id);

      final conversations =
          await ChatRepository.instance.fetchConversations();

      ChatConversation? conversation;

      for (final item in conversations) {
        if (item.id == conversationId) {
          conversation = item;
          break;
        }
      }

      if (conversation == null) {
        throw Exception('Data percakapan tidak ditemukan.');
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailPage(
            chatConversation: conversation!,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka chat: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _openingChat = false;
        });
      }
    }
  }

  /// Menerima atau menolak pesanan.
  Future<void> _updateStatus(
    SellerIncomingOrder order,
    String status,
  ) async {
    final isAccepting = status == 'accepted';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isAccepting ? 'Terima Pesanan?' : 'Tolak Pesanan?',
        ),
        content: Text(
          isAccepting
              ? 'Apakah Anda yakin ingin menerima pesanan ini?'
              : 'Apakah Anda yakin ingin menolak pesanan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isAccepting ? const Color(0xFF2563EB) : Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(isAccepting ? 'Terima' : 'Tolak'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      await SellerOrderRepository.instance.updateOrderStatus(
        orderId: order.id,
        newStatus: status,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAccepting
                ? 'Pesanan berhasil diterima.'
                : 'Pesanan berhasil ditolak.',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui pesanan: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  /// Memulai pekerjaan melalui RPC.
  Future<void> _startOrder(SellerIncomingOrder order) async {
    if (_processing) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mulai Pekerjaan?'),
        content: const Text(
          'Apakah Anda yakin ingin memulai pekerjaan ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
            ),
            child: const Text('Mulai'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      await SellerOrderRepository.instance.startOrder(
        orderId: order.id,
      );

      if (!mounted) return;

      setState(_loadOrder);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pekerjaan berhasil dimulai.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pekerjaan belum dapat dimulai: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  Widget _infoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF172554),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(SellerIncomingOrder order) {
    final isPending = order.status.toLowerCase() == 'pending';
    final isAccepted = order.status.toLowerCase() == 'accepted';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Informasi Pesanan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 20),
              _infoItem('Nama Layanan', order.serviceName),
              _infoItem('Nama Klien', order.clientName),
              _infoItem(
                'Harga Kesepakatan',
                _formatRupiah(order.price),
              ),
              _infoItem(
                'Tanggal Pesanan',
                _formatDate(order.orderDate),
              ),
              _infoItem(
                'Tenggat Waktu',
                order.deadline == null
                    ? 'Belum ditentukan'
                    : _formatDate(order.deadline!),
              ),
              _infoItem('Status', order.status),
              const Divider(height: 24),
              const Text(
                'Deskripsi Kebutuhan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                order.description.isEmpty
                    ? 'Klien belum memberikan deskripsi.'
                    : order.description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),

        // Tombol menerima dan menolak pesanan.
        if (isPending) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _processing
                  ? null
                  : () => _updateStatus(order, 'accepted'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _processing
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      'Terima Pesanan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: OutlinedButton(
              onPressed: _processing
                  ? null
                  : () => _updateStatus(order, 'rejected'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Tolak Pesanan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],

        // Tombol mulai pekerjaan untuk pesanan yang diterima.
        if (isAccepted) ...[
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed:
                  _processing ? null : () => _startOrder(order),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Mulai Pekerjaan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],

        // Tombol chat hanya muncul setelah pesanan diterima.
        if (isAccepted) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _openingChat
                  ? null
                  : () => _openChat(order),
              icon: _openingChat
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.chat_rounded),
              label: Text(
                _openingChat ? 'Membuka Chat...' : 'Chat Klien',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(
          color: Color(0xFF172554),
        ),
        elevation: 0,
      ),
      body: FutureBuilder<SellerIncomingOrder>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 45,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat detail pesanan.',
                    ),
                    TextButton(
                      onPressed: () {
                        setState(_loadOrder);
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final order = snapshot.data;

          if (order == null) {
            return const Center(
              child: Text('Pesanan tidak ditemukan.'),
            );
          }

          return _buildDetail(order);
        },
      ),
    );
  }
}