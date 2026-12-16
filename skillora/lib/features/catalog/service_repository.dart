import 'package:flutter/material.dart';

import '../../core/supabase/supabase_client.dart';
import 'service_model.dart';

abstract final class ServiceRepository {
  // ============================================================
  // DATA DUMMY SEMENTARA
  // Dipertahankan untuk kompatibilitas fitur lama.
  // ============================================================

  static const all = <Service>[
    Service(
      id: 's1',
      title: 'Desain UI/UX Aplikasi',
      tagline: 'Wireframe hingga prototipe',
      description: 'Pembuatan desain aplikasi mobile mulai dari riset, wireframe, hingga high-fidelity prototype di Figma.',
      seller: 'Nadia Putri',
      sellerInfo: 'Mahasiswa • Desain Komunikasi Visual',
      rating: 4.9,
      price: 150000,
      category: ServiceCategory.desain,
      order: 12,
      tag: 'Desain UI/UX',
      pitch: 'Modern, intuitif, dan responsif',
      portfolioLabel: 'MOBILE APP CONCEPT',
      portfolio: [
        PortfolioItem(
          'Skincare Mobile App',
          'Desain aplikasi skincare untuk membantu pengguna menemukan produk perawatan kulit sesuai kebutuhan.',
        ),
        PortfolioItem(
          'Food Ordering Mobile App',
          'Desain aplikasi pemesanan makanan dengan tampilan modern yang memudahkan pengguna memilih dan memesan menu.',
        ),
        PortfolioItem(
          'Food Recipe Mobile App',
          'Desain aplikasi resep makanan yang menampilkan berbagai pilihan hidangan dengan tampilan elegan dan informatif.',
        ),
      ],
    ),
    Service(
      id: 's2',
      title: 'Desain Mobile App',
      tagline: 'UI modern dan responsif',
      description: 'Desain antarmuka aplikasi Android dan iOS yang rapi, konsisten, dan siap diserahkan ke developer.',
      seller: 'Dimas Akbar',
      sellerInfo: 'Mahasiswa • Teknik Informatika',
      rating: 4.8,
      price: 180000,
      category: ServiceCategory.desain,
      order: 11,
    ),
    Service(
      id: 's3',
      title: 'Prototype Figma',
      tagline: 'Interaktif dan siap uji',
      description: 'Prototipe interaktif di Figma lengkap dengan alur layar dan transisi, siap dipakai untuk uji coba pengguna.',
      seller: 'Aya Safitri',
      sellerInfo: 'Mahasiswa • Sistem Informasi',
      rating: 4.7,
      price: 120000,
      category: ServiceCategory.desain,
      order: 10,
    ),
    Service(
      id: 's4',
      title: 'Desain Dashboard',
      tagline: 'Dashboard web dan admin',
      description: 'Desain dashboard dan panel admin dengan tata letak data yang mudah dibaca, lengkap dengan komponen grafik dan tabel.',
      seller: 'Rizky Maulana',
      sellerInfo: 'Mahasiswa • Teknik Informatika',
      rating: 4.8,
      price: 200000,
      category: ServiceCategory.desain,
      order: 9,
    ),
    Service(
      id: 's5',
      title: 'Website Portofolio',
      tagline: 'Satu halaman, cepat, dan rapi',
      description: 'Website portofolio pribadi yang responsif, ringan, dan mudah diperbarui, lengkap dengan halaman proyek dan kontak.',
      seller: 'Rizky Maulana',
      sellerInfo: 'Mahasiswa • Teknik Informatika',
      rating: 4.9,
      price: 250000,
      category: ServiceCategory.web,
      order: 8,
    ),
    Service(
      id: 's6',
      title: 'Landing Page Usaha',
      tagline: 'Untuk UMKM dan acara kampus',
      description: 'Landing page untuk promosi usaha atau acara, dengan formulir pendaftaran dan tampilan yang nyaman di ponsel.',
      seller: 'Fajar Ramadhan',
      sellerInfo: 'Mahasiswa • Ilmu Komputer',
      rating: 4.6,
      price: 175000,
      category: ServiceCategory.web,
      order: 7,
    ),
    Service(
      id: 's7',
      title: 'Desain Poster Acara',
      tagline: 'Poster cetak dan digital',
      description: 'Poster untuk seminar, lomba, dan kegiatan organisasi. Tersedia dalam ukuran cetak dan versi media sosial.',
      seller: 'Aya Safitri',
      sellerInfo: 'Mahasiswa • Sistem Informasi',
      rating: 4.6,
      price: 75000,
      category: ServiceCategory.desain,
      order: 6,
      iconOverride: Icons.image_outlined,
    ),
    Service(
      id: 's8',
      title: 'Penulisan Artikel Blog',
      tagline: '800–1.000 kata, bebas plagiasi',
      description: 'Artikel blog dengan riset singkat, struktur jelas, dan gaya bahasa yang disesuaikan dengan target pembacamu.',
      seller: 'Salsa Amelia',
      sellerInfo: 'Mahasiswa • Ilmu Komunikasi',
      rating: 4.7,
      price: 60000,
      category: ServiceCategory.penulisan,
      order: 5,
    ),
    Service(
      id: 's9',
      title: 'Proofreading Skripsi',
      tagline: 'Cek ejaan, tata bahasa, dan format',
      description: 'Pemeriksaan ejaan, tata bahasa, dan kesesuaian format penulisan skripsi atau laporan akhir.',
      seller: 'Rani Kusuma',
      sellerInfo: 'Mahasiswa • Sastra Indonesia',
      rating: 4.9,
      price: 90000,
      category: ServiceCategory.penulisan,
      order: 4,
    ),
    Service(
      id: 's10',
      title: 'Editing Video Reels',
      tagline: 'Potong, warna, dan teks',
      description: 'Penyuntingan video pendek untuk Reels dan TikTok: pemotongan, koreksi warna, teks, dan musik latar.',
      seller: 'Bima Prakoso',
      sellerInfo: 'Mahasiswa • Film dan Televisi',
      rating: 4.6,
      price: 110000,
      category: ServiceCategory.media,
      order: 3,
    ),
    Service(
      id: 's11',
      title: 'Dokumentasi Kegiatan',
      tagline: 'Foto acara dan liputan singkat',
      description: 'Dokumentasi foto kegiatan kampus dan organisasi, termasuk penyuntingan dasar dan penyerahan file dalam satu tautan.',
      seller: 'Tari Lestari',
      sellerInfo: 'Mahasiswa • Fotografi',
      rating: 4.5,
      price: 200000,
      category: ServiceCategory.media,
      order: 2,
    ),
    Service(
      id: 's12',
      title: 'Olah Data Penelitian',
      tagline: 'Rapikan dan analisis dengan SPSS',
      description: 'Pembersihan data dan analisis statistik dengan SPSS, lengkap dengan ringkasan hasil yang mudah dipahami.',
      seller: 'Galih Pratama',
      sellerInfo: 'Mahasiswa • Statistika',
      rating: 4.8,
      price: 130000,
      category: ServiceCategory.akademik,
      order: 1,
    ),
  ];

  // Kompatibilitas sementara untuk fitur lama.
  static Service byId(String id) =>
      all.firstWhere((service) => service.id == id);

  static List<Service> get recommended =>
      [byId('s1'), byId('s5'), byId('s7')];

  // ============================================================
  // SUPABASE MARKETPLACE
  // ============================================================

  static const _marketplaceColumns = '''
    service_id,
    user_id,
    category_id,
    nama_layanan,
    deskripsi_layanan,
    harga,
    estimasi_pengerjaan,
    status_layanan,
    created_at,
    nama_kategori,
    deskripsi_kategori,
    nama_penyedia,
    program_studi,
    foto_profil,
    deskripsi_diri,
    rating,
    jumlah_ulasan
  ''';

  static ServiceCategory _mapCategory(String? name) {
    switch (name?.trim().toLowerCase()) {
      case 'design':
        return ServiceCategory.desain;
      case 'programming':
        return ServiceCategory.web;
      case 'writing':
        return ServiceCategory.penulisan;
      case 'data analysis':
        return ServiceCategory.akademik;
      default:
        return ServiceCategory.lainnya;
    }
  }

  static String _makeTagline(String description) {
    final cleaned = description.trim();

    if (cleaned.isEmpty) {
      return 'Layanan mahasiswa Skillora';
    }

    final firstSentence =
        cleaned.split(RegExp(r'[.!?\n]')).first.trim();

    if (firstSentence.length <= 75) {
      return firstSentence;
    }

    return '${firstSentence.substring(0, 72)}...';
  }

  static Service _fromMap(Map<String, dynamic> row) {
  final title =
      (row['nama_layanan'] ?? 'Jasa tanpa nama').toString();

  final description =
      (row['deskripsi_layanan'] ?? 'Belum ada deskripsi.').toString();

  final seller =
      (row['nama_penyedia'] ?? 'Penyedia Skillora').toString();

  final programStudi =
      (row['program_studi'] ?? '').toString().trim();

  final category =
      _mapCategory(row['nama_kategori']?.toString());

  final ratingValue = row['rating'];
  final priceValue = row['harga'];

  final createdAt = DateTime.tryParse(
    (row['created_at'] ?? '').toString(),
  );

  return Service(
    id: row['service_id'].toString(),
    sellerUserId: row['user_id']?.toString(),
    title: title,
    tagline: _makeTagline(description),
    description: description,
    seller: seller,
    sellerInfo: programStudi.isEmpty
        ? 'Mahasiswa Skillora'
        : 'Mahasiswa • $programStudi',
    rating: ratingValue is num
        ? ratingValue.toDouble()
        : 0.0,
    price: priceValue is num
        ? priceValue.round()
        : 0,
    category: category,
    order: createdAt?.millisecondsSinceEpoch ?? 0,
    tag: row['nama_kategori']?.toString(),
    pitch: row['estimasi_pengerjaan'] == null
        ? null
        : 'Estimasi pengerjaan: ${row['estimasi_pengerjaan']}',
  );
}

  // ============================================================
  // SEARCH LAMA UNTUK KOMPATIBILITAS UNIT TEST
  // Marketplace tetap menggunakan searchFromSupabase().
  // ============================================================

  static List<Service> search(
    String query,
    FilterOptions filters,
  ) {
    final tokens = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();

    int score(Service service) {
      final searchableText = [
        service.title,
        service.tagline,
        service.description,
        service.seller,
        service.category.label,
        service.category.shortLabel,
      ].join(' ').toLowerCase();

      return tokens.where(searchableText.contains).length;
    }

    final results = all.where((service) {
      if (filters.category != null &&
          service.category != filters.category) {
        return false;
      }

      if (service.price < filters.minPrice) {
        return false;
      }

      if (filters.maxPrice < FilterOptions.maxPriceLimit &&
          service.price > filters.maxPrice) {
        return false;
      }

      if (tokens.isNotEmpty && score(service) == 0) {
        return false;
      }

      return true;
    }).toList();

    switch (filters.sort) {
      case SortOption.relevan:
        results.sort((a, b) {
          final comparison = score(b).compareTo(score(a));

          if (comparison != 0) {
            return comparison;
          }

          return b.rating.compareTo(a.rating);
        });

      case SortOption.rating:
        results.sort(
          (a, b) => b.rating.compareTo(a.rating),
        );

      case SortOption.termurah:
        results.sort(
          (a, b) => a.price.compareTo(b.price),
        );

      case SortOption.terbaru:
        results.sort(
          (a, b) => b.order.compareTo(a.order),
        );
    }

    return results;
  }

  // ============================================================
  // FETCH DATA SUPABASE
  // ============================================================

  static Future<List<Service>> fetchAll() async {
    final response = await SupabaseClientManager.client
        .from('service_marketplace')
        .select(_marketplaceColumns)
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (row) => _fromMap(
            Map<String, dynamic>.from(row),
          ),
        )
        .toList();
  }

  // ============================================================
  // REKOMENDASI JASA
  // ============================================================

  static Future<List<Service>> fetchRecommended({
    int limit = 3,
  }) async {
    final services = await fetchAll();

    services.sort((a, b) {
      final ratingComparison =
          b.rating.compareTo(a.rating);

      if (ratingComparison != 0) {
        return ratingComparison;
      }

      return b.order.compareTo(a.order);
    });

    return services.take(limit).toList();
  }

  // ============================================================
  // SEARCH SUPABASE
  // ============================================================

  static Future<List<Service>> searchFromSupabase(
    String query,
    FilterOptions filters,
  ) async {
    final services = await fetchAll();

    final tokens = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();

    int score(Service service) {
      final searchableText = [
        service.title,
        service.tagline,
        service.description,
        service.seller,
        service.category.label,
        service.category.shortLabel,
      ].join(' ').toLowerCase();

      return tokens
          .where(searchableText.contains)
          .length;
    }

    final results = services.where((service) {
      if (filters.category != null &&
          service.category != filters.category) {
        return false;
      }

      if (service.price < filters.minPrice) {
        return false;
      }

      if (filters.maxPrice < FilterOptions.maxPriceLimit &&
          service.price > filters.maxPrice) {
        return false;
      }

      if (tokens.isNotEmpty && score(service) == 0) {
        return false;
      }

      return true;
    }).toList();

    switch (filters.sort) {
      case SortOption.relevan:
        results.sort((a, b) {
          final comparison =
              score(b).compareTo(score(a));

          if (comparison != 0) {
            return comparison;
          }

          return b.rating.compareTo(a.rating);
        });

      case SortOption.rating:
        results.sort(
          (a, b) => b.rating.compareTo(a.rating),
        );

      case SortOption.termurah:
        results.sort(
          (a, b) => a.price.compareTo(b.price),
        );

      case SortOption.terbaru:
        results.sort(
          (a, b) => b.order.compareTo(a.order),
        );
    }

    return results;
  }
}