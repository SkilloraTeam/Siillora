import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'seller_service_repository.dart';
import '../portfolio/seller_portfolio_repository.dart';

// ============================================================
// PORTFOLIO DRAFT MODEL
// ============================================================

class _PortfolioDraft {
  _PortfolioDraft()
      : titleController = TextEditingController(),
        descriptionController = TextEditingController();

  final TextEditingController titleController;
  final TextEditingController descriptionController;

  Uint8List? fileBytes;
  String? fileName;
  String? mimeType;

  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
  }
}

// ============================================================
// ADD SERVICE PAGE
// ============================================================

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
  final _portfolioRepository = SellerPortfolioRepository.instance;

  final List<_PortfolioDraft> _portfolioDrafts = [];

  List<SellerCategory> _categories = [];

  String? _selectedCategoryId;
  String _status = 'aktif';

  bool _loadingCategories = true;
  bool _saving = false;

  static const int _maxFileSize = 10 * 1024 * 1024;

  // ============================================================
  // INITIALIZATION
  // ============================================================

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

    for (final portfolio in _portfolioDrafts) {
      portfolio.dispose();
    }

    super.dispose();
  }

  // ============================================================
  // LOAD CATEGORIES
  // ============================================================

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

      _showMessage(
        'Gagal mengambil kategori: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // PORTFOLIO MANAGEMENT
  // ============================================================

  void _addPortfolioDraft() {
    setState(() {
      _portfolioDrafts.add(_PortfolioDraft());
    });
  }

  void _removePortfolioDraft(int index) {
    setState(() {
      _portfolioDrafts[index].dispose();
      _portfolioDrafts.removeAt(index);
    });
  }

  // ============================================================
  // PICK PORTFOLIO FILE
  // Compatible with file_picker 13.4.1
  // ============================================================

  Future<void> _pickPortfolioFile(_PortfolioDraft draft) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'png',
          'jpg',
          'jpeg',
          'webp',
        ],
      );

      if (file == null) return;

      final fileSize = file.lengthSync() ?? await file.length();

      if (fileSize == null) {
        _showMessage(
          'Ukuran file tidak dapat dibaca.',
          isError: true,
        );
        return;
      }

      if (fileSize > _maxFileSize) {
        _showMessage(
          'Ukuran file maksimal 10 MB.',
          isError: true,
        );
        return;
      }

      final extension = file.extension?.toLowerCase();

      final mimeType = switch (extension) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        'webp' => 'image/webp',
        _ => null,
      };

      if (mimeType == null) {
        _showMessage(
          'Format file tidak didukung.',
          isError: true,
        );
        return;
      }

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        draft.fileBytes = bytes;
        draft.fileName = file.name;
        draft.mimeType = mimeType;
      });
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Gagal memilih file: $e',
        isError: true,
      );
    }
  }

  // ============================================================
  // PORTFOLIO SECTION
  // ============================================================

  Widget _buildPortfolioSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Portfolio Proyek'),

        const SizedBox(height: 6),

        const Text(
          'Tambahkan contoh hasil pekerjaan untuk meningkatkan '
          'kepercayaan calon pelanggan. Bagian ini opsional.',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 12,
            height: 1.5,
          ),
        ),

        const SizedBox(height: 16),

        ...List.generate(
          _portfolioDrafts.length,
          (index) => _buildPortfolioCard(
            _portfolioDrafts[index],
            index,
          ),
        ),

        OutlinedButton.icon(
          onPressed: _saving ? null : _addPortfolioDraft,
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('Tambah Proyek Portfolio'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF2563EB),
            minimumSize: const Size(double.infinity, 48),
            side: const BorderSide(
              color: Color(0xFF2563EB),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PORTFOLIO CARD
  // ============================================================

  Widget _buildPortfolioCard(
    _PortfolioDraft draft,
    int index,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Proyek ${index + 1}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172554),
                  ),
                ),
              ),

              IconButton(
                onPressed: _saving
                    ? null
                    : () => _removePortfolioDraft(index),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                tooltip: 'Hapus proyek',
              ),
            ],
          ),

          const SizedBox(height: 10),

          TextFormField(
            controller: draft.titleController,
            enabled: !_saving,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            decoration: _inputDecoration(
              label: 'Judul Proyek',
              hint: 'Contoh: Website E-Commerce',
              icon: Icons.work_outline,
            ),
          ),

          const SizedBox(height: 14),

          TextFormField(
            controller: draft.descriptionController,
            enabled: !_saving,
            minLines: 3,
            maxLines: 5,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              label: 'Deskripsi Proyek',
              hint: 'Jelaskan proyek dan hasil pekerjaan...',
              icon: Icons.description_outlined,
            ),
          ),

          const SizedBox(height: 14),

          _buildFilePicker(draft),
        ],
      ),
    );
  }

  // ============================================================
  // FILE PICKER UI
  // ============================================================

  Widget _buildFilePicker(_PortfolioDraft draft) {
    final fileName = draft.fileName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'File Portfolio',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),

        const SizedBox(height: 10),

        if (draft.fileBytes != null &&
            draft.mimeType?.startsWith('image/') == true)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              draft.fileBytes!,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
            ),
          ),

        if (draft.fileBytes != null &&
            draft.mimeType == 'application/pdf')
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.picture_as_pdf,
                  size: 40,
                  color: Colors.red,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    fileName ?? 'Dokumen PDF',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 10),

        OutlinedButton.icon(
          onPressed: _saving
              ? null
              : () => _pickPortfolioFile(draft),
          icon: const Icon(Icons.upload_file),
          label: Text(
            fileName == null ? 'Pilih File' : 'Ganti File',
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        if (fileName != null) ...[
          const SizedBox(height: 6),

          Text(
            'File: $fileName',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 11,
            ),
          ),
        ],

        const SizedBox(height: 5),

        const Text(
          'Format: PDF, PNG, JPG, JPEG, WebP. Maksimal 10 MB.',
          style: TextStyle(
            fontSize: 11,
            color: Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SAVE SERVICE AND PORTFOLIOS
  // ============================================================

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      _showMessage(
        'Silakan pilih kategori layanan.',
        isError: true,
      );
      return;
    }

    // Validate portfolios.
    for (var i = 0; i < _portfolioDrafts.length; i++) {
      final draft = _portfolioDrafts[i];

      if (draft.titleController.text.trim().isEmpty) {
        _showMessage(
          'Judul Proyek ${i + 1} wajib diisi.',
          isError: true,
        );
        return;
      }

      if (draft.descriptionController.text.trim().isEmpty) {
        _showMessage(
          'Deskripsi Proyek ${i + 1} wajib diisi.',
          isError: true,
        );
        return;
      }

      if (draft.fileBytes == null) {
        _showMessage(
          'Silakan pilih file untuk Proyek ${i + 1}.',
          isError: true,
        );
        return;
      }
    }

    setState(() {
      _saving = true;
    });

    bool serviceSaved = false;

    try {
      // 1. Save service.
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

      serviceSaved = true;

      // 2. Save portfolios.
      for (final draft in _portfolioDrafts) {
        await _portfolioRepository.createPortfolio(
          title: draft.titleController.text.trim(),
          description: draft.descriptionController.text.trim(),
          fileBytes: draft.fileBytes,
          fileName: draft.fileName,
          mimeType: draft.mimeType,
        );
      }

      if (!mounted) return;

      _showMessage(
        'Layanan dan ${_portfolioDrafts.length} portfolio berhasil disimpan.',
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      if (serviceSaved) {
        _showMessage(
          'Layanan berhasil dibuat, tetapi penyimpanan portfolio gagal: $e. '
          'Silakan tambahkan portfolio melalui menu Portofolio Saya.',
          isError: true,
        );

        Navigator.pop(context, true);
      } else {
        _showMessage(
          'Gagal menyimpan layanan: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ============================================================
  // GENERAL HELPERS
  // ============================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Colors.red
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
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
        borderSide: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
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

  // ============================================================
  // HEADER
  // ============================================================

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
                  'Isi informasi layanan dan tambahkan hasil '
                  'karyamu agar calon pelanggan lebih percaya.',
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

  // ============================================================
  // CATEGORY DROPDOWN
  // ============================================================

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
          border: Border.all(
            color: const Color(0xFFE2E8F0),
          ),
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
      onChanged: _saving
          ? null
          : (value) {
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

  // ============================================================
  // STATUS SELECTOR
  // ============================================================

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
          if (_saving || value == null) return;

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
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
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
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Layanan disimpan tetapi tidak ditampilkan '
                  'di marketplace.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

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

            // Nama layanan
            TextFormField(
              controller: _nameController,
              enabled: !_saving,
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

            // Kategori
            _buildCategoryDropdown(),

            const SizedBox(height: 16),

            // Deskripsi layanan
            TextFormField(
              controller: _descriptionController,
              enabled: !_saving,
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

            // Harga
            TextFormField(
              controller: _priceController,
              enabled: !_saving,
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

            // Estimasi pengerjaan
            TextFormField(
              controller: _estimatedTimeController,
              enabled: !_saving,
              decoration: _inputDecoration(
                label: 'Estimasi Pengerjaan',
                hint: 'Contoh: 2-3 hari',
                icon: Icons.schedule_outlined,
              ),
            ),

            const SizedBox(height: 24),

            // PORTFOLIO SECTION
            _buildPortfolioSection(),

            const SizedBox(height: 24),

            _buildSectionTitle('Status Layanan'),

            const SizedBox(height: 14),

            _buildStatusSelector(),

            const SizedBox(height: 30),

            // SAVE BUTTON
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
}