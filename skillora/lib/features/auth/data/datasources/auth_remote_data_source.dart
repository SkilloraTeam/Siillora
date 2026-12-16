import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_client.dart';

class AuthRemoteDataSource {
  SupabaseClient get _client => SupabaseClientManager.client;

  /// Mendaftarkan pengguna baru.
  Future<AuthResponse> signUp({
    required String nama,
    required String email,
    required String password,
  }) async {
    return await _client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'nama': nama.trim(),
      },
    );
  }

  /// Login menggunakan email dan password.
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  /// Mengakhiri sesi pengguna.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Mengambil pengguna yang sedang login.
  User? get currentUser => _client.auth.currentUser;

  /// Mengambil sesi autentikasi aktif.
  Session? get currentSession => _client.auth.currentSession;

  /// Memeriksa apakah pengguna memiliki sesi aktif.
  bool get isAuthenticated => currentSession != null;

  /// Memantau perubahan status autentikasi.
  Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;
}