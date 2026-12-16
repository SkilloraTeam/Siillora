import 'package:flutter/material.dart';

import '../../core/motion/reveal.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/flow_scaffold.dart';
import '../../core/widgets/pressable.dart';
import 'account_store.dart';

/// Layar 34: ubah data profil.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _nim;
  late final TextEditingController _programStudi;
  late final TextEditingController _deskripsi;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final account = AccountStore.instance.active;

    _name = TextEditingController(text: account?.name ?? '');
    _nim = TextEditingController(text: account?.nim ?? '');
    _programStudi =
        TextEditingController(text: account?.programStudi ?? '');
    _deskripsi =
        TextEditingController(text: account?.deskripsiDiri ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _nim.dispose();
    _programStudi.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;

    if (!AccountStore.instance.hasAccount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data profil belum tersedia.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await AccountStore.instance.updateActive(
        name: _name.text.trim(),
        nim: _nim.text.trim(),
        programStudi: _programStudi.text.trim(),
        deskripsiDiri: _deskripsi.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Perubahan profil berhasil disimpan.'),
          ),
        );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan profil: $error'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _photo() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur ubah foto profil belum tersedia.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final account = AccountStore.instance.active;

    return FlowScaffold(
      title: 'Edit profil',
      subtitle: 'Perbarui informasi akun',
      bottom: PrimaryButton(
        label: 'SIMPAN PERUBAHAN',
        loading: _saving,
        onPressed: _saving ? null : _save,
      ),
      children: [
        Reveal(
          child: Center(
            child: Column(
              children: [
                Container(
                  width: 104,
                  height: 104,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.mist,
                    shape: BoxShape.circle,
                  ),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _name,
                    builder: (context, value, _) {
                      final text = value.text.trim();

                      return Text(
                        text.isEmpty
                            ? '?'
                            : text.substring(0, 1).toUpperCase(),
                        style: AppText.title.copyWith(
                          fontSize: 40,
                          color: AppColors.navyDeep,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Pressable(
                  onTap: _photo,
                  scale: 0.95,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Center(
                      child: Text(
                        'Ubah foto profil',
                        style: AppText.link,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Informasi email dari akun Supabase.
        if (account != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Email akun',
                  style: AppText.body.copyWith(
                    color: AppColors.navyDeep,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mist,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    account.email,
                    style: AppText.body,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Email dikelola melalui pengaturan autentikasi akun.',
                  style: AppText.body.copyWith(
                    color: AppColors.navyDeep.withValues(alpha: 0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

        Form(
          key: _form,
          child: Column(
            children: [
              Reveal(
                index: 1,
                child: AppTextField(
                  label: 'Nama lengkap',
                  hint: 'Nama kamu',
                  controller: _name,
                  validator: _validateName,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                ),
              ),
              const SizedBox(height: 14),

              Reveal(
                index: 2,
                child: AppTextField(
                  label: 'NIM',
                  hint: 'Masukkan NIM kamu',
                  controller: _nim,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(height: 14),

              Reveal(
                index: 3,
                child: AppTextField(
                  label: 'Program Studi',
                  hint: 'Contoh: Teknik Informatika',
                  controller: _programStudi,
                  textInputAction: TextInputAction.next,
                ),
              ),
              const SizedBox(height: 14),

              Reveal(
                index: 4,
                child: AppTextField(
                  label: 'Deskripsi diri',
                  hint: 'Ceritakan sedikit tentang diri kamu',
                  controller: _deskripsi,
                  minLines: 3,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}