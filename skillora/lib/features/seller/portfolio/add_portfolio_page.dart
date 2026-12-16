import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'seller_portfolio_repository.dart';

class AddPortfolioPage extends StatefulWidget {
  final SellerPortfolio? portfolio;

  const AddPortfolioPage({
    super.key,
    this.portfolio,
  });

  @override
  State<AddPortfolioPage> createState() => _AddPortfolioPageState();
}

class _AddPortfolioPageState extends State<AddPortfolioPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  PlatformFile? _selectedFile;
  Uint8List? _selectedFileBytes;

  bool _isSaving = false;

  static const int _maxFileSize = 10 * 1024 * 1024;

  static const List<String> _allowedExtensions = [
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
  ];

  bool get _isEditing => widget.portfolio != null;

  @override
  void initState() {
    super.initState();

    final portfolio = widget.portfolio;

    if (portfolio != null) {
      _titleController.text = portfolio.title;
      _descriptionController.text =
          portfolio.description ?? '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );

      if (files.isEmpty) return;

      final file = files.first;
      final fileSize = await file.length();

      if (fileSize == null) {
        _showMessage('Ukuran file tidak dapat dibaca.');
        return;
      }

      if (fileSize > _maxFileSize) {
        _showMessage('Ukuran file maksimal 10 MB.');
        return;
      }

      final bytes = await file.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedFile = file;
        _selectedFileBytes = bytes;
      });
    } catch (error) {
      _showMessage('Gagal memilih file: $error');
    }
  }

  String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _savePortfolio() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final file = _selectedFile;
      final fileBytes = _selectedFileBytes;

      if (_isEditing) {
        await SellerPortfolioRepository.instance.updatePortfolio(
          portfolioId: widget.portfolio!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          newFileBytes: fileBytes,
          newFileName: file?.name,
          mimeType: file == null
              ? null
              : _getMimeType(file.extension ?? ''),
        );
      } else {
        await SellerPortfolioRepository.instance.createPortfolio(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          fileBytes: fileBytes,
          fileName: file?.name,
          mimeType: file == null
              ? null
              : _getMimeType(file.extension ?? ''),
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Portofolio berhasil diperbarui.'
                : 'Portofolio berhasil ditambahkan.',
          ),
          backgroundColor: const Color(0xFF15803D),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan portofolio: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF142B4A);
    const blue = Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Portofolio' : 'Tambah Portofolio',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing
                    ? 'Perbarui informasi proyekmu'
                    : 'Tampilkan hasil karya terbaikmu',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isEditing
                    ? 'Ubah judul, deskripsi, atau lampiran portofolio.'
                    : 'Tambahkan proyek yang pernah kamu kerjakan agar calon klien dapat melihat kemampuanmu.',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 28),

              _buildLabel('Judul Proyek'),
              const SizedBox(height: 8),

              TextFormField(
                controller: _titleController,
                maxLength: 100,
                decoration: _inputDecoration(
                  hint: 'Contoh: Website Portfolio Pribadi',
                  icon: Icons.work_outline,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul proyek wajib diisi.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              _buildLabel('Deskripsi Proyek'),
              const SizedBox(height: 8),

              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                maxLength: 1000,
                decoration: _inputDecoration(
                  hint: 'Jelaskan proyek, teknologi, dan hasil pekerjaan...',
                  icon: Icons.description_outlined,
                ),
              ),

              const SizedBox(height: 16),

              _buildLabel('File Portofolio'),
              const SizedBox(height: 8),

              InkWell(
                onTap: _isSaving ? null : _pickFile,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _selectedFile == null
                          ? const Color(0xFFD5DCE8)
                          : blue,
                      width: 1.3,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _selectedFile == null
                            ? Icons.cloud_upload_outlined
                            : Icons.insert_drive_file_outlined,
                        size: 42,
                        color: blue,
                      ),
                      const SizedBox(height: 12),

                      Text(
                        _selectedFile?.name ??
                            (widget.portfolio?.filePath != null
                                ? 'File lama masih tersimpan'
                                : 'Pilih File Portofolio'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: navy,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        _selectedFileBytes != null
                            ? '${(_selectedFileBytes!.length / 1024 / 1024).toStringAsFixed(2)} MB'
                            : 'PDF, PNG, JPG, JPEG, atau WEBP',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),

                      const SizedBox(height: 12),

                      OutlinedButton(
                        onPressed: _isSaving ? null : _pickFile,
                        child: Text(
                          _selectedFile == null
                              ? 'Pilih File'
                              : 'Ganti File',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                'File bersifat opsional. Maksimal 10 MB. '
                'Jika tidak memilih file baru, lampiran lama tetap dipertahankan.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _savePortfolio,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          _isEditing
                              ? 'Simpan Perubahan'
                              : 'Simpan Portofolio',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Color(0xFF142B4A),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.blueGrey),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD5DCE8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD5DCE8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF2563EB),
        ),
      ),
    );
  }
}