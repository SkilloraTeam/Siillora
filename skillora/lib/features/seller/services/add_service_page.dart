import 'package:flutter/material.dart';

import 'seller_service_repository.dart';

class AddServicePage extends StatefulWidget {
  const AddServicePage({super.key});

  @override
  State<AddServicePage> createState() => _AddServicePageState();
}

class _AddServicePageState extends State<AddServicePage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _estimatedTimeController = TextEditingController();

  final _repository = SellerServiceRepository.instance;

  List<SellerCategory> _categories = [];
  String? _selectedCategoryId;
  String _status = 'aktif';

  bool _loadingCategories = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _estimatedTimeController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _repository.fetchCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _loadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loadingCategories = false;
      });

      _showMessage('Gagal mengambil kategori: $e', isError: true);
    }
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _showMessage('Silakan pilih kategori layanan.', isError: true);
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      await _repository.createService(
        categoryId: _selectedCategoryId!,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(
          _priceController.text.trim().replaceAll(',', '.'),
        ),
        estimatedTime: _estimatedTimeController.text.trim().isEmpty
            ? null
            : _estimatedTimeController.text.trim(),
        status: _status,
      );

      if (!mounted) return;

      _showMessage('Layanan berhasil ditambahkan.');

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Gagal menyimpan layanan: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF2563EB),
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Color(0xFF172554),
        ),
        title: const Text(
          'Tambah Layanan',
          style: TextStyle(
            color: Color(0xFF172554),
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildHeader(),

            const SizedBox(height: 24),

            _buildSectionTitle('Informasi Layanan'),

            const SizedBox(height: 14),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration(
                label: 'Nama Layanan',
                hint: 'Contoh: Jasa Desain Logo',
                icon: Icons.work_outline,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama layanan wajib diisi.';
                }

                if (value.trim().length < 3) {
                  return 'Nama layanan minimal 3 karakter.';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            _buildCategoryDropdown(),

            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: _inputDecoration(
                label: 'Deskripsi Layanan',
                hint: 'Jelaskan layanan yang kamu tawarkan...',
                icon: Icons.description_outlined,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Deskripsi layanan wajib diisi.';
                }

                if (value.trim().length < 10) {
                  return 'Deskripsi minimal 10 karakter.';
                }

                return null;
              },
            ),

            const SizedBox(height: 24),

            _buildSectionTitle('Harga dan Pengerjaan'),

            const SizedBox(height: 14),

            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _inputDecoration(
                label: 'Harga Layanan',
                hint: 'Contoh: 50000',
                icon: Icons.payments_outlined,
              ).copyWith(
                prefixText: 'Rp ',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Harga wajib diisi.';
                }

                final price = double.tryParse(
                  value.trim().replaceAll(',', '.'),
                );

                if (price == null || price <= 0) {
                  return 'Masukkan harga yang valid.';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _estimatedTimeController,
              decoration: _inputDecoration(
                label: 'Estimasi Pengerjaan',
                hint: 'Contoh: 2-3 hari',
                icon: Icons.schedule_outlined,
              ),
            ),

            const SizedBox(height: 24),

            _buildSectionTitle('Status Layanan'),

            const SizedBox(height: 14),

            _buildStatusSelector(),

            const SizedBox(height: 30),

            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _saving || _loadingCategories
                    ? null
                    : _saveService,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF172554),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.save_outlined),
                          SizedBox(width: 9),
                          Text(
                            'Simpan Layanan',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF172554),
            Color(0xFF2563EB),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.add_business_outlined,
            color: Colors.white,
            size: 35,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tawarkan Keahlianmu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Isi informasi layanan agar pengguna lain dapat menemukan jasamu.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF172554),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    if (_loadingCategories) {
      return const LinearProgressIndicator();
    }

    if (_categories.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Text(
          'Kategori belum tersedia. Silakan coba muat ulang halaman.',
          style: TextStyle(color: Colors.red),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _selectedCategoryId,
      isExpanded: true,
      decoration: _inputDecoration(
        label: 'Kategori Layanan',
        hint: 'Pilih kategori',
        icon: Icons.category_outlined,
      ),
      items: _categories.map((category) {
        return DropdownMenuItem<String>(
          value: category.id,
          child: Text(
            category.name,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedCategoryId = value;
        });
      },
      validator: (value) {
        if (value == null) {
          return 'Silakan pilih kategori.';
        }

        return null;
      },
    );
  }

  Widget _buildStatusSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: RadioGroup<String>(
        groupValue: _status,
        onChanged: (value) {
          if (value == null) return;

          setState(() {
            _status = value;
          });
        },
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              child: RadioListTile<String>(
                value: 'aktif',
                activeColor: const Color(0xFF16A34A),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Aktif',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Layanan dapat dilihat oleh pengguna lain.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            const Divider(height: 1),
            Material(
              color: Colors.transparent,
              child: RadioListTile<String>(
                value: 'nonaktif',
                activeColor: const Color(0xFFEA580C),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Nonaktif',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Layanan disimpan tetapi tidak ditampilkan di marketplace.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}