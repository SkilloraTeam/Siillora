import 'package:flutter/material.dart';

import '../../../core/supabase/supabase_client.dart';
import '../services/seller_service_page.dart';
import '../services/add_service_page.dart';
import '../portfolio/seller_portfolio_page.dart';
import '../orders/seller_orders_page.dart';

class SellerDashboardPage extends StatefulWidget {
  const SellerDashboardPage({super.key});

  @override
  State<SellerDashboardPage> createState() => _SellerDashboardPageState();
}

class _SellerDashboardPageState extends State<SellerDashboardPage> {
  late Future<Map<String, int>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  Future<Map<String, int>> _loadStats() async {
    final supabase = SupabaseClientManager.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final response = await supabase
        .from('services')
        .select('service_id, status_layanan')
        .eq('user_id', user.id);

    final services = List<Map<String, dynamic>>.from(response);

    final total = services.length;
    final active = services
        .where((service) => service['status_layanan'] == 'aktif')
        .length;
    final inactive = services
        .where((service) => service['status_layanan'] == 'nonaktif')
        .length;

    return {
      'total': total,
      'active': active,
      'inactive': inactive,
    };
  }

  Future<void> _refreshStats() async {
    setState(() {
      _statsFuture = _loadStats();
    });

    await _statsFuture;
  }

  Future<void> _openServices() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SellerServicesPage(),
      ),
    );

    if (!mounted) return;

    await _refreshStats();
  }

  Future<void> _openAddService() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddServicePage(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _refreshStats();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Layanan berhasil ditambahkan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openPortfolio() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SellerPortfolioPage(),
      ),
    );
  }

Future<void> _openIncomingOrders() async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const SellerOrdersPage(),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Seller Dashboard',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFF172554),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(),

              const SizedBox(height: 24),

              const Text(
                'Ringkasan Layanan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),

              const SizedBox(height: 14),

              FutureBuilder<Map<String, int>>(
                future: _statsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return _buildErrorCard();
                  }

                  final stats = snapshot.data!;

                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              title: 'Total Layanan',
                              value: stats['total']!,
                              icon: Icons.inventory_2_outlined,
                              color: const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatCard(
                              title: 'Layanan Aktif',
                              value: stats['active']!,
                              icon: Icons.check_circle_outline,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildStatCard(
                        title: 'Layanan Nonaktif',
                        value: stats['inactive']!,
                        icon: Icons.pause_circle_outline,
                        color: const Color(0xFFEA580C),
                        fullWidth: true,
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 28),

              const Text(
                'Kelola Toko',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),

              const SizedBox(height: 14),

              _buildMenuCard(
                icon: Icons.storefront_outlined,
                title: 'Kelola Layanan',
                description: 'Lihat dan atur layanan yang kamu tawarkan.',
                onTap: _openServices,
              ),

              _buildMenuCard(
                icon: Icons.add_circle_outline,
                title: 'Tambah Layanan',
                description: 'Tambahkan layanan baru ke Skillora.',
                onTap: _openAddService,
              ),

              _buildMenuCard(
                icon: Icons.shopping_bag_outlined,
                title: 'Pesanan Masuk',
                description: 'Pantau pesanan dari pelanggan.',
                onTap: _openIncomingOrders,
              ),

              _buildMenuCard(
                icon: Icons.work_outline,
                title: 'Portofolio',
                description: 'Kelola hasil karya dan pengalamanmu.',
                onTap: _openPortfolio,
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

   Widget _buildWelcomeCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'lib/images/banner_seller_dashboard.jpeg',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF172554),
                        Color(0xFF2563EB),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.55),
                      Colors.black.withValues(alpha: 0.18),
                    ],
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.storefront,
                    color: Colors.white,
                    size: 32,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Selamat Datang di Seller Center!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Kelola layanan, pesanan, dan portofolio kamu dalam satu tempat.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }



  Widget _buildStatCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
    bool fullWidth = false,
  }) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172554),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFE5E7EB),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: const Color(0xFF2563EB),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF172554),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFECACA),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 32,
          ),
          const SizedBox(height: 10),
          const Text(
            'Gagal memuat data layanan.',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF172554),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _statsFuture = _loadStats();
              });
            },
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}