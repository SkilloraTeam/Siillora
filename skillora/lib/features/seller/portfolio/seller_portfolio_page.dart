import 'package:flutter/material.dart';

import 'add_portfolio_page.dart';
import 'seller_portfolio_repository.dart';

class SellerPortfolioPage extends StatefulWidget {
  const SellerPortfolioPage({super.key});

  @override
  State<SellerPortfolioPage> createState() =>
      _SellerPortfolioPageState();
}

class _SellerPortfolioPageState
    extends State<SellerPortfolioPage> {
  final _repository = SellerPortfolioRepository.instance;

  late Future<List<SellerPortfolio>> _portfolioFuture;

  final Map<String, Future<String?>> _signedUrlCache = {};

  @override
  void initState() {
    super.initState();
    _portfolioFuture = _loadPortfolios();
  }

  Future<List<SellerPortfolio>> _loadPortfolios() {
    return _repository.fetchMyPortfolios();
  }

  Future<void> _refresh() async {
    setState(() {
      _signedUrlCache.clear();
      _portfolioFuture = _loadPortfolios();
    });

    await _portfolioFuture;
  }

  Future<void> _openAddPortfolio() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddPortfolioPage(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        _signedUrlCache.clear();
        _portfolioFuture = _loadPortfolios();
      });
    }
  }

  Future<void> _openEditPortfolio(
    SellerPortfolio portfolio,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddPortfolioPage(
          portfolio: portfolio,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        _signedUrlCache.clear();
        _portfolioFuture = _loadPortfolios();
      });
    }
  }

  Future<void> _deletePortfolio(
    SellerPortfolio portfolio,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Portofolio'),
        content: Text(
          'Apakah kamu yakin ingin menghapus '
          '"${portfolio.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _repository.deletePortfolio(portfolio.id);

      if (!mounted) return;

      setState(() {
        _signedUrlCache.remove(portfolio.filePath);
        _portfolioFuture = _loadPortfolios();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Portofolio berhasil dihapus.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus portofolio: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<String?> _getSignedUrl(String filePath) {
    return _signedUrlCache.putIfAbsent(
      filePath,
      () => _repository.getSignedFileUrl(filePath),
    );
  }

  bool _isImageFile(String filePath) {
    final extension = filePath.split('.').last.toLowerCase();

    return ['png', 'jpg', 'jpeg', 'webp'].contains(extension);
  }

  void _showFullImage(String imageUrl, String title) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: const EdgeInsets.all(12),
          child: Stack(
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  errorBuilder: (_, _, _) {
                    return const Center(
                      child: Text(
                        'Gagal menampilkan gambar.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();

    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year;

    return '$day/$month/$year';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Portofolio Saya',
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
        onRefresh: _refresh,
        child: FutureBuilder<List<SellerPortfolio>>(
          future: _portfolioFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              return _buildError();
            }

            final portfolios =
                snapshot.data ?? <SellerPortfolio>[];

            if (portfolios.isEmpty) {
              return _buildEmpty();
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeader(portfolios.length),
                const SizedBox(height: 20),
                for (final portfolio in portfolios)
                  _buildPortfolioCard(portfolio),
                const SizedBox(height: 80),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddPortfolio,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Portofolio'),
      ),
    );
  }

  Widget _buildHeader(int total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF172554),
            Color(0xFF2563EB),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.work_outline,
            color: Colors.white,
            size: 30,
          ),
          const SizedBox(height: 14),
          const Text(
            'Karya dan Pengalaman',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tampilkan hasil karya terbaikmu kepada calon pelanggan.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '$total portofolio tersimpan',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioCard(
    SellerPortfolio portfolio,
  ) {
    final hasFile = portfolio.filePath != null &&
        portfolio.filePath!.isNotEmpty;

    final isImage = hasFile &&
        _isImageFile(portfolio.filePath!);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.folder_outlined,
                  color: Color(0xFF2563EB),
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  portfolio.title,
                  style: const TextStyle(
                    color: Color(0xFF172554),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _openEditPortfolio(portfolio);
                  } else if (value == 'delete') {
                    _deletePortfolio(portfolio);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text('Hapus'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (portfolio.description != null &&
              portfolio.description!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              portfolio.description!,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],

          if (isImage) ...[
            const SizedBox(height: 16),
            _buildImagePreview(
              portfolio,
            ),
          ],

          if (hasFile && !isImage) ...[
            const SizedBox(height: 14),
            _buildFileAttachment(portfolio),
          ],

          const SizedBox(height: 14),

          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 6),
              Text(
                _formatDate(portfolio.createdAt),
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Icon(
                hasFile
                    ? Icons.attach_file
                    : Icons.insert_drive_file_outlined,
                size: 15,
                color: hasFile
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF94A3B8),
              ),
              const SizedBox(width: 5),
              Text(
                hasFile ? 'File terlampir' : 'Tanpa file',
                style: TextStyle(
                  fontSize: 12,
                  color: hasFile
                      ? const Color(0xFF16A34A)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview(SellerPortfolio portfolio) {
    return FutureBuilder<String?>(
      future: _getSignedUrl(portfolio.filePath!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError || snapshot.data == null) {
          return _buildImageError();
        }

        final imageUrl = snapshot.data!;

        return GestureDetector(
          onTap: () {
            _showFullImage(
              imageUrl,
              portfolio.title,
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 190,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) {
                    return _buildImageError();
                  },
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;

                    return Container(
                      height: 190,
                      color: const Color(0xFFF1F5F9),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  },
                ),
                Container(
                  margin: const EdgeInsets.all(10),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.zoom_in,
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Lihat gambar',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImageError() {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: Color(0xFF94A3B8),
            size: 35,
          ),
          SizedBox(height: 8),
          Text(
            'Gagal memuat gambar',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileAttachment(SellerPortfolio portfolio) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            color: Color(0xFF2563EB),
            size: 25,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              portfolio.filePath!.split('/').last,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 12,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: const [
        SizedBox(height: 100),
        Icon(
          Icons.folder_open_outlined,
          size: 70,
          color: Color(0xFF94A3B8),
        ),
        SizedBox(height: 18),
        Center(
          child: Text(
            'Belum Ada Portofolio',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172554),
            ),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Tambahkan hasil karya atau proyek yang pernah kamu kerjakan.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 100),
        const Icon(
          Icons.cloud_off_outlined,
          size: 60,
          color: Colors.redAccent,
        ),
        const SizedBox(height: 16),
        const Text(
          'Gagal Memuat Portofolio',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF172554),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Periksa koneksi dan akses Supabase kamu.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: ElevatedButton(
            onPressed: _refresh,
            child: const Text('Coba Lagi'),
          ),
        ),
      ],
    );
  }
}