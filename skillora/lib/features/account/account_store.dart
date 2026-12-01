import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_client.dart';

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    this.nim,
    this.programStudi,
    this.fotoProfil,
    this.deskripsiDiri,
    this.peran = 'user',
  });

  final String id;
  final String name;
  final String email;
  final String? nim;
  final String? programStudi;
  final String? fotoProfil;
  final String? deskripsiDiri;
  final String peran;

  String get initial =>
      name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

  String get firstName => name.trim().split(' ').first;

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['user_id'] as String,
      name: map['nama'] as String? ?? '',
      email: map['email'] as String? ?? '',
      nim: map['nim'] as String?,
      programStudi: map['program_studi'] as String?,
      fotoProfil: map['foto_profil'] as String?,
      deskripsiDiri: map['deskripsi_diri'] as String?,
      peran: map['peran'] as String? ?? 'user',
    );
  }

  Account copyWith({
    String? name,
    String? email,
    String? nim,
    String? programStudi,
    String? fotoProfil,
    String? deskripsiDiri,
    String? peran,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      nim: nim ?? this.nim,
      programStudi: programStudi ?? this.programStudi,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      deskripsiDiri: deskripsiDiri ?? this.deskripsiDiri,
      peran: peran ?? this.peran,
    );
  }
}

class AccountStore extends ChangeNotifier {
  AccountStore._();

  static final AccountStore instance = AccountStore._();

  // Supabase baru diakses ketika diperlukan.
  // Ini mencegah error pada widget test yang tidak membutuhkan database.
  SupabaseClient get _client => SupabaseClientManager.client;

  Account? _active;
  bool _loading = false;
  String? _error;

  Account? get active => _active;
  bool get loading => _loading;
  String? get error => _error;

  bool get hasAccount => _active != null;

  /// Mengambil profil pengguna yang sedang login.
  Future<void> loadCurrentAccount() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      _active = null;
      _error = 'Tidak ada pengguna yang sedang login.';
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _client
          .from('users')
          .select()
          .eq('user_id', user.id)
          .single();

      _active = Account.fromMap(response);
    } catch (e) {
      _error = 'Gagal mengambil profil: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Memperbarui profil pengguna di database.
  Future<void> updateActive({
    String? name,
    String? nim,
    String? programStudi,
    String? deskripsiDiri,
  }) async {
    final account = _active;

    if (account == null) {
      throw Exception('Profil pengguna belum dimuat.');
    }

    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    if (name != null) {
      updates['nama'] = name.trim();
    }

    if (nim != null) {
      updates['nim'] = nim.trim().isEmpty ? null : nim.trim();
    }

    if (programStudi != null) {
      updates['program_studi'] =
          programStudi.trim().isEmpty ? null : programStudi.trim();
    }

    if (deskripsiDiri != null) {
      updates['deskripsi_diri'] =
          deskripsiDiri.trim().isEmpty ? null : deskripsiDiri.trim();
    }

    await _client
        .from('users')
        .update(updates)
        .eq('user_id', account.id);

    await loadCurrentAccount();
  }

  /// Membersihkan profil lokal setelah logout.
  void clear() {
    _active = null;
    _error = null;
    _loading = false;
    notifyListeners();
  }
}