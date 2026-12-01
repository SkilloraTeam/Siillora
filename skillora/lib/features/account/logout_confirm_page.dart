import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/motion/motion.dart';
import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/auth_header.dart';
import '../auth/data/datasources/auth_remote_data_source.dart';
import '../auth/login_page.dart';
import 'account_store.dart';

/// Layar konfirmasi keluar dari akun.
class LogoutConfirmPage extends StatefulWidget {
  const LogoutConfirmPage({super.key});

  @override
  State<LogoutConfirmPage> createState() => _LogoutConfirmPageState();
}

class _LogoutConfirmPageState extends State<LogoutConfirmPage> {
  final AuthRemoteDataSource _authDataSource = AuthRemoteDataSource();

  bool _loading = false;

  /// Mengakhiri sesi Supabase dan membersihkan data akun lokal.
  Future<void> _logout() async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      await _authDataSource.signOut();

      if (!mounted) return;

      // Bersihkan data profil yang tersimpan di aplikasi.
      AccountStore.instance.clear();

      // Hapus seluruh halaman sebelumnya dari navigation stack.
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        appRoute<void>(const LoginPage()),
        (_) => false,
      );
    } on AuthException catch (error) {
      if (!mounted) return;

      _showError(error.message);
    } catch (error) {
      if (!mounted) return;

      _showError(
        'Gagal keluar dari akun. Silakan periksa koneksi dan coba kembali.',
      );

      debugPrint('Logout error: $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
                title: 'Konfirmasi keluar',
                subtitle: 'Kamu yakin logout?',
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Reveal(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: const BoxDecoration(
                          color: AppColors.mist,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          size: 34,
                          color: AppColors.navyDeep,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Reveal(
                      index: 1,
                      child: Column(
                        children: [
                          Text(
                            'Keluar dari akun Ruang Karya?',
                            textAlign: TextAlign.center,
                            style: AppText.sectionTitle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Kamu perlu masuk kembali untuk mengakses akun.',
                            textAlign: TextAlign.center,
                            style: AppText.subtitle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'YA, KELUAR',
                    loading: _loading,
                    onPressed: _loading ? null : _logout,
                  ),
                  const SizedBox(height: 10),
                  SecondaryButton(
                    label: 'BATAL',
                    tonal: true,
                    onPressed: _loading
                        ? null
                        : () => Navigator.pop(context),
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