import 'package:flutter/material.dart';

import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/flow_scaffold.dart';
import 'account_store.dart';
import 'logout_confirm_page.dart';

/// Menampilkan akun Supabase yang sedang aktif.
/// Pergantian akun dilakukan melalui proses logout dan login kembali.
class SwitchAccountPage extends StatelessWidget {
  const SwitchAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccountStore.instance,
      builder: (context, _) {
        final store = AccountStore.instance;
        final account = store.active;

        return FlowScaffold(
          title: 'Akun aktif',
          subtitle: 'Informasi akun yang sedang digunakan',
          bottom: SecondaryButton(
            label: 'GANTI AKUN',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LogoutConfirmPage(),
                ),
              );
            },
          ),
          children: [
            if (store.loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (account == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    store.error ?? 'Profil pengguna belum tersedia.',
                    textAlign: TextAlign.center,
                    style: AppText.subtitle,
                  ),
                ),
              )
            else
              Reveal(
                child: _AccountTile(account: account),
              ),
            const SizedBox(height: 16),
            Text(
              'Untuk menggunakan akun lain, keluar dari akun saat ini '
              'kemudian masuk menggunakan akun yang berbeda.',
              style: AppText.subtitle,
            ),
          ],
        );
      },
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mist,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.fieldBorder.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
            ),
            child: Text(
              account.initial,
              style: AppText.label.copyWith(
                fontSize: 16,
                color: AppColors.navyDeep,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name,
                  style: AppText.label.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  account.email,
                  style: AppText.subtitle.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle_rounded,
            size: 20,
            color: AppColors.navyDeep,
          ),
        ],
      ),
    );
  }
}