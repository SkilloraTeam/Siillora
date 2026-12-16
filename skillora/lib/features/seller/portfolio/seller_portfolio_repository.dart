import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client.dart';

class SellerPortfolio {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String? filePath;
  final DateTime createdAt;

  const SellerPortfolio({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.filePath,
    required this.createdAt,
  });

  factory SellerPortfolio.fromMap(
    Map<String, dynamic> map,
  ) {
    return SellerPortfolio(
      id: map['portfolio_id'].toString(),
      userId: map['user_id'].toString(),
      title: map['judul_proyek']?.toString() ?? '',
      description: map['deskripsi']?.toString(),
      filePath: map['file_portofolio']?.toString(),
      createdAt: DateTime.parse(
        map['tanggal_dibuat'].toString(),
      ),
    );
  }
}

class SellerPortfolioRepository {
  SellerPortfolioRepository._();

  static final instance = SellerPortfolioRepository._();

  static const String bucketName = 'portfolio-files';

  SupabaseClient get _supabase =>
      SupabaseClientManager.client;

  String get _userId {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    return user.id;
  }

  // ============================================================
  // MENGAMBIL DAFTAR PORTOFOLIO SELLER
  // ============================================================

  Future<List<SellerPortfolio>> fetchMyPortfolios() async {
    final response = await _supabase
        .from('portfolios')
        .select()
        .eq('user_id', _userId)
        .order('created_at', ascending: false);

    return (response as List)
        .map(
          (item) => SellerPortfolio.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  // ============================================================
  // MENAMBAHKAN PORTOFOLIO
  // ============================================================

  Future<void> createPortfolio({
    required String title,
    String? description,
    Uint8List? fileBytes,
    String? fileName,
    String? mimeType,
  }) async {
    final userId = _userId;

    String? uploadedPath;

    try {
      // Upload file jika Seller memilih file.
      if (fileBytes != null && fileName != null) {
        uploadedPath = await _uploadFile(
          userId: userId,
          fileBytes: fileBytes,
          fileName: fileName,
          mimeType: mimeType,
        );
      }

      // Simpan metadata ke tabel portfolios.
      await _supabase.from('portfolios').insert({
        'user_id': userId,
        'judul_proyek': title.trim(),
        'deskripsi': description?.trim(),
        'file_portofolio': uploadedPath,
        'tanggal_dibuat': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (error) {
      // Jika penyimpanan metadata gagal,
      // hapus file yang sudah terlanjur diunggah.
      if (uploadedPath != null) {
        try {
          await _supabase.storage
              .from(bucketName)
              .remove([uploadedPath]);
        } catch (_) {
          // Pertahankan error utama.
        }
      }

      rethrow;
    }
  }

  // ============================================================
  // MENGUNGGAH FILE KE STORAGE
  // ============================================================

  Future<String> _uploadFile({
    required String userId,
    required Uint8List fileBytes,
    required String fileName,
    String? mimeType,
  }) async {
    final safeFileName = _sanitizeFileName(fileName);

    final timestamp = DateTime.now().microsecondsSinceEpoch;

    final path = '$userId/${timestamp}_$safeFileName';

    await _supabase.storage
        .from(bucketName)
        .uploadBinary(
          path,
          fileBytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: false,
          ),
        );

    return path;
  }

  // ============================================================
  // MEMBUAT SIGNED URL UNTUK FILE PRIVATE
  // ============================================================

  Future<String?> getSignedFileUrl(
    String? filePath, {
    int expiresIn = 3600,
  }) async {
    if (filePath == null || filePath.isEmpty) {
      return null;
    }

    return _supabase.storage
        .from(bucketName)
        .createSignedUrl(
          filePath,
          expiresIn,
        );
  }

  // ============================================================
  // MENGEDIT PORTOFOLIO
  // ============================================================

  Future<void> updatePortfolio({
    required String portfolioId,
    required String title,
    String? description,
    Uint8List? newFileBytes,
    String? newFileName,
    String? mimeType,
  }) async {
    String? uploadedPath;

    try {
      final current = await _supabase
          .from('portfolios')
          .select('file_portofolio')
          .eq('portfolio_id', portfolioId)
          .eq('user_id', _userId)
          .single();

      final oldPath =
          current['file_portofolio']?.toString();

      // Upload file baru jika dipilih.
      if (newFileBytes != null && newFileName != null) {
        uploadedPath = await _uploadFile(
          userId: _userId,
          fileBytes: newFileBytes,
          fileName: newFileName,
          mimeType: mimeType,
        );
      }

      final updateData = <String, dynamic>{
        'judul_proyek': title.trim(),
        'deskripsi': description?.trim(),
      };

      if (uploadedPath != null) {
        updateData['file_portofolio'] = uploadedPath;
      }

      await _supabase
          .from('portfolios')
          .update(updateData)
          .eq('portfolio_id', portfolioId)
          .eq('user_id', _userId);

      // Hapus file lama setelah database berhasil diperbarui.
      if (uploadedPath != null &&
          oldPath != null &&
          oldPath.isNotEmpty) {
        await _supabase.storage
            .from(bucketName)
            .remove([oldPath]);
      }
    } catch (error) {
      // Bersihkan file baru jika proses update gagal.
      if (uploadedPath != null) {
        try {
          await _supabase.storage
              .from(bucketName)
              .remove([uploadedPath]);
        } catch (_) {
          // Pertahankan error utama.
        }
      }

      rethrow;
    }
  }

  // ============================================================
  // MENGHAPUS PORTOFOLIO
  // ============================================================

  Future<void> deletePortfolio(
    String portfolioId,
  ) async {
    final current = await _supabase
        .from('portfolios')
        .select('file_portofolio')
        .eq('portfolio_id', portfolioId)
        .eq('user_id', _userId)
        .single();

    final filePath =
        current['file_portofolio']?.toString();

    // Hapus metadata terlebih dahulu.
    await _supabase
        .from('portfolios')
        .delete()
        .eq('portfolio_id', portfolioId)
        .eq('user_id', _userId);

    // Hapus file dari Storage jika tersedia.
    if (filePath != null && filePath.isNotEmpty) {
      await _supabase.storage
          .from(bucketName)
          .remove([filePath]);
    }
  }

  // ============================================================
  // MEMBERSIHKAN NAMA FILE
  // ============================================================

  String _sanitizeFileName(String fileName) {
    final cleaned = fileName
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');

    return cleaned.isEmpty ? 'portfolio_file' : cleaned;
  }
}