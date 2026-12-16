import '../../../core/supabase/supabase_client.dart';

class SellerService {
  const SellerService({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    required this.estimatedTime,
    required this.status,
    required this.createdAt,
    this.categoryName,
  });

  final String id;
  final String userId;
  final String categoryId;
  final String name;
  final String description;
  final int price;
  final String estimatedTime;
  final String status;
  final DateTime? createdAt;
  final String? categoryName;

  bool get isActive => status == 'aktif';

  factory SellerService.fromMap(Map<String, dynamic> map) {
    return SellerService(
      id: map['service_id'].toString(),
      userId: map['user_id'].toString(),
      categoryId: map['category_id'].toString(),
      name: map['nama_layanan']?.toString() ?? '',
      description: map['deskripsi_layanan']?.toString() ?? '',
      price: (map['harga'] as num?)?.toInt() ?? 0,
      estimatedTime: map['estimasi_pengerjaan']?.toString() ?? '',
      status: map['status_layanan']?.toString() ?? 'nonaktif',
      createdAt: map['created_at'] == null
          ? null
          : DateTime.tryParse(map['created_at'].toString()),
      categoryName: map['nama_kategori']?.toString(),
    );
  }
}

class SellerCategory {
  const SellerCategory({
    required this.id,
    required this.name,
    this.description,
  });

  final String id;
  final String name;
  final String? description;

  factory SellerCategory.fromMap(Map<String, dynamic> map) {
    return SellerCategory(
      id: map['category_id'].toString(),
      name: map['nama_kategori']?.toString() ?? '',
      description: map['deskripsi']?.toString(),
    );
  }
}

class SellerServiceRepository {
  SellerServiceRepository._();

  static final SellerServiceRepository instance =
      SellerServiceRepository._();

  final _supabase = SupabaseClientManager.client;

  String get _currentUserId {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    return user.id;
  }

  Future<List<SellerService>> fetchMyServices() async {
    final response = await _supabase
        .from('services')
        .select('''
          service_id,
          user_id,
          category_id,
          nama_layanan,
          deskripsi_layanan,
          harga,
          estimasi_pengerjaan,
          status_layanan,
          created_at,
          categories (
            nama_kategori
          )
        ''')
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false);

    return (response as List).map((item) {
      final data = Map<String, dynamic>.from(item);
      final category = data['categories'];

      if (category is Map) {
        data['nama_kategori'] = category['nama_kategori'];
      }

      return SellerService.fromMap(data);
    }).toList();
  }

  Future<List<SellerCategory>> fetchCategories() async {
    final response = await _supabase
        .from('categories')
        .select('category_id, nama_kategori, deskripsi')
        .order('nama_kategori', ascending: true);

    return (response as List)
        .map(
          (item) => SellerCategory.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  /// Menambahkan layanan baru ke database.
  Future<void> createService({
    required String categoryId,
    required String name,
    required String description,
    required double price,
    String? estimatedTime,
    String status = 'aktif',
  }) async {
    if (status != 'aktif' && status != 'nonaktif') {
      throw ArgumentError('Status layanan tidak valid.');
    }

    await _supabase.from('services').insert({
      'user_id': _currentUserId,
      'category_id': categoryId,
      'nama_layanan': name,
      'deskripsi_layanan': description,
      'harga': price,
      'estimasi_pengerjaan': estimatedTime,
      'status_layanan': status,
    });
  }

  Future<void> deleteService(String serviceId) async {
    await _supabase
        .from('services')
        .delete()
        .eq('service_id', serviceId)
        .eq('user_id', _currentUserId);
  }

  Future<void> updateServiceStatus({
    required String serviceId,
    required String status,
  }) async {
    if (status != 'aktif' && status != 'nonaktif') {
      throw ArgumentError('Status layanan tidak valid.');
    }

    await _supabase
        .from('services')
        .update({'status_layanan': status})
        .eq('service_id', serviceId)
        .eq('user_id', _currentUserId);
  }
}