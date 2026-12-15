import 'package:flutter/material.dart';

import '../../core/motion/motion.dart';
import '../../core/supabase/supabase_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/auth_header.dart';
import '../../core/widgets/pressable.dart';
import '../favorites/favorites_store.dart';
import '../order/order_form_page.dart';
import '../chat/chat_detail_page.dart';
import '../chat/chat_repository.dart';
import 'service_model.dart';

class ServiceDetailPage extends StatelessWidget {
  const ServiceDetailPage({super.key, required this.service});

  final Service service;

  Future<void> _openChat(BuildContext context) async {
    try {
      final providerId = service.sellerUserId;

      if (providerId == null || providerId.isEmpty) {
        throw Exception(
          'Identitas Provider tidak tersedia untuk layanan ini.',
        );
      }

      final repository = ChatRepository.instance;

      final conversationId =
          await repository.getOrCreateServiceConversation(
        serviceId: service.id,
        providerId: providerId,
      );

      final conversations = await repository.fetchConversations();

      ChatConversation? conversation;

      for (final item in conversations) {
        if (item.id == conversationId) {
          conversation = item;
          break;
        }
      }

      if (conversation == null) {
        throw Exception(
          'Percakapan berhasil dibuat, tetapi tidak ditemukan dalam daftar chat.',
        );
      }

      if (!context.mounted) return;

      await Navigator.of(
        context,
        rootNavigator: true,
      ).push(
        appRoute(
          ChatDetailPage(
            chatConversation: conversation,
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka chat: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: AuthHeader(
                title: 'Detail jasa',
                subtitle: 'Informasi layanan dan penyedia',
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Hero(service: service),
                    const SizedBox(height: 18),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            service.seller,
                            style: AppText.title.copyWith(fontSize: 19),
                          ),
                        ),
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: Color(0xFFE5A02B),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          service.rating.toStringAsFixed(1),
                          style: AppText.label.copyWith(
                            color: const Color(0xFFC98512),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 2),
                    Text(service.sellerInfo, style: AppText.subtitle),

                    const SizedBox(height: 22),

                    Text(
                      'Portofolio',
                      style: AppText.sectionTitle,
                    ),
                    const SizedBox(height: 10),

                    _SellerPortfolioSection(
                      sellerUserId: service.sellerUserId,
                    ),

                    const SizedBox(height: 22),

                    Text(
                      'Detail jasa',
                      style: AppText.sectionTitle,
                    ),
                    const SizedBox(height: 8),

                    Text(
                      service.description,
                      style: AppText.body.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 18),

                    Pressable(
                      onTap: () => _openChat(context),
                      scale: 0.98,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mist,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Chat dengan ${service.seller}',
                                style: AppText.label.copyWith(
                                  fontSize: 12.5,
                                  color: AppColors.navyDeep,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: AppColors.navyDeep,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Harga mulai',
                              style: AppText.subtitle,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatRupiah(service.price),
                              style: AppText.title.copyWith(fontSize: 22),
                            ),
                          ],
                        ),
                      ),
                      _FavoriteButton(serviceId: service.id),
                    ],
                  ),

                  const SizedBox(height: 12),

                  PrimaryButton(
                    label: 'PESAN JASA',
                    onPressed: () => Navigator.of(
                      context,
                      rootNavigator: true,
                    ).push(
                      appRoute(OrderFormPage(service: service)),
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
}

/// banner di bagian atas halaman.
String _categoryBannerPath(String tagLabel) {
  final key = tagLabel.toLowerCase().trim();
  if (key.contains('design') || key.contains('desain') || key.contains('disain')) {
    return 'lib/images/gambar_kategori/banner_kategori_disain.jpeg';
  }
  if (key.contains('program') || key.contains('coding') || key.contains('dev')) {
    return 'lib/images/gambar_kategori/banner_kategori_pemrograman.jpeg';
  }
  if (key.contains('tulis') || key.contains('writ') || key.contains('panulis')) {
    return 'lib/images/gambar_kategori/banner_kategori_panulisan.jpeg';
  }
  if (key.contains('data')) {
    return 'lib/images/gambar_kategori/banner_kategori_data.jpeg';
  }
  return 'lib/images/gambar_kategori/banner_kategori_disain.jpeg';
}

/// Kartu banner kategori di bagian atas halaman Detail jasa.
class _Hero extends StatelessWidget {
  const _Hero({required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                _categoryBannerPath(service.tagLabel),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.navyDeep, Color(0xFF1F3C6A)],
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
                      Colors.black.withValues(alpha: 0.15),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mist,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      service.tagLabel,
                      style: AppText.label.copyWith(
                        fontSize: 9.5,
                        letterSpacing: 0.4,
                        color: AppColors.navyDeep,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    service.title,
                    style: AppText.headline.copyWith(
                      fontSize: 21,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    service.heroLine,
                    style: AppText.onDarkBody.copyWith(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Menampilkan portofolio milik Seller dari Supabase.
class _SellerPortfolioSection extends StatefulWidget {
  const _SellerPortfolioSection({
    required this.sellerUserId,
  });

  final String? sellerUserId;

  @override
  State<_SellerPortfolioSection> createState() =>
      _SellerPortfolioSectionState();
}

class _SellerPortfolioSectionState
    extends State<_SellerPortfolioSection> {
  late Future<List<Map<String, dynamic>>> _portfolioFuture;

  @override
  void initState() {
    super.initState();
    _portfolioFuture = _fetchPortfolios();
  }

  Future<List<Map<String, dynamic>>> _fetchPortfolios() async {
    final sellerId = widget.sellerUserId;

    if (sellerId == null || sellerId.isEmpty) {
      return [];
    }

    final response = await SupabaseClientManager.client
        .from('portfolios')
        .select(
          'portfolio_id, user_id, judul_proyek, deskripsi, '
          'file_portofolio, tanggal_dibuat',
        )
        .eq('user_id', sellerId)
        .order('created_at', ascending: false);

    final portfolios = List<Map<String, dynamic>>.from(response);

    for (final portfolio in portfolios) {
      final filePath = portfolio['file_portofolio']?.toString();

      if (filePath != null && filePath.isNotEmpty) {
        try {
          final signedUrl = await SupabaseClientManager.client.storage
              .from('portfolio-files')
              .createSignedUrl(filePath, 3600);

          portfolio['signed_url'] = signedUrl;
        } catch (_) {
          portfolio['signed_url'] = null;
        }
      }
    }

    return portfolios;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _portfolioFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return _portfolioMessage(
            'Portofolio belum dapat dimuat.',
            Icons.error_outline_rounded,
          );
        }

        final portfolios = snapshot.data ?? [];

        if (portfolios.isEmpty) {
          return _portfolioMessage(
            'Seller belum menambahkan portofolio.',
            Icons.folder_open_outlined,
          );
        }

        return Column(
          children: portfolios.map((portfolio) {
            return _PortfolioCard(
              portfolio: portfolio,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _portfolioMessage(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.fieldBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 28,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.subtitle,
          ),
        ],
      ),
    );
  }
}

/// Kartu untuk setiap item portofolio.
class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard({
    required this.portfolio,
  });

  final Map<String, dynamic> portfolio;

  @override
  Widget build(BuildContext context) {
    final title = (portfolio['judul_proyek'] ?? 'Tanpa judul').toString();

    final description =
        (portfolio['deskripsi'] ?? '').toString();

    final filePath =
        portfolio['file_portofolio']?.toString();

    final signedUrl =
        portfolio['signed_url']?.toString();

    final isImage = filePath != null &&
        RegExp(r'\.(png|jpg|jpeg|webp)$', caseSensitive: false)
            .hasMatch(filePath);

    final hasFile = filePath != null && filePath.isNotEmpty;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.fieldBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.label.copyWith(
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
          ),

          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              description,
              style: AppText.body.copyWith(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],

          if (hasFile) ...[
            const SizedBox(height: 12),

            if (isImage && signedUrl != null)
              GestureDetector(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return Dialog(
                        backgroundColor: Colors.transparent,
                        insetPadding: const EdgeInsets.all(16),
                        child: InteractiveViewer(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              signedUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) {
                                return const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    size: 48,
                                    color: Colors.white,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    signedUrl,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) {
                      return _filePlaceholder(
                        Icons.broken_image_outlined,
                        'Gambar tidak dapat ditampilkan',
                      );
                    },
                  ),
                ),
              )
            else
              _filePlaceholder(
                filePath.toLowerCase().endsWith('.pdf')
                    ? Icons.picture_as_pdf_outlined
                    : Icons.insert_drive_file_outlined,
                filePath.split('/').last,
              ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Tidak ada file lampiran.',
              style: AppText.subtitle,
            ),
          ],
        ],
      ),
    );
  }

  Widget _filePlaceholder(IconData icon, String label) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: AppColors.sky,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.subtitle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol favorit di samping harga.
class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.serviceId});

  final String serviceId;

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final on = store.contains(serviceId);

        return Semantics(
          button: true,
          toggled: on,
          label: on ? 'Hapus dari favorit' : 'Simpan ke favorit',
          child: Pressable(
            onTap: () => store.toggle(serviceId),
            scale: 0.9,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (c, a) {
                    return ScaleTransition(
                      scale: a,
                      child: c,
                    );
                  },
                  child: Icon(
                    on
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey(on),
                    size: 26,
                    color: on
                        ? AppColors.navyDeep
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}