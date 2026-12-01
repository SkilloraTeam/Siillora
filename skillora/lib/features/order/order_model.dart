import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../catalog/service_model.dart';

class Attachment {
  const Attachment(
    this.name,
    this.sizeBytes, {
    this.bytes,
  });

  final String name;
  final int sizeBytes;
  final Uint8List? bytes;

  String get ext =>
      name.contains('.') ? name.split('.').last.toUpperCase() : 'FILE';

  @override
  bool operator ==(Object other) =>
      other is Attachment &&
      other.name == name &&
      other.sizeBytes == sizeBytes;

  @override
  int get hashCode => Object.hash(name, sizeBytes);
}

class OrderDraft {
  const OrderDraft({
    required this.service,
    required this.message,
    required this.deadline,
    this.attachments = const [],
  });

  final Service service;
  final String message;
  final DateTime deadline;
  final List<Attachment> attachments;

  OrderDraft copyWith({
    String? message,
    DateTime? deadline,
    List<Attachment>? attachments,
  }) =>
      OrderDraft(
        service: service,
        message: message ?? this.message,
        deadline: deadline ?? this.deadline,
        attachments: attachments ?? this.attachments,
      );
}

typedef AttachmentPicker = Future<Attachment?> Function(
  List<Attachment> existing,
);

const maxAttachments = 5;

Future<Attachment?> pickLocalAttachment(
  List<Attachment> existing,
) async {
  // Buka File Explorer dan pilih satu file.
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
  );

  // Pengguna membatalkan pemilihan.
  if (file == null) {
    return null;
  }

  // Periksa duplikasi nama file.
  final duplicate = existing.any(
    (item) => item.name.toLowerCase() == file.name.toLowerCase(),
  );

  if (duplicate) {
    throw Exception('File tersebut sudah ditambahkan.');
  }

  // Baca isi file asli.
  final Uint8List bytes = await file.readAsBytes();

  // Maksimal ukuran file 10 MB.
  if (bytes.length > 10 * 1024 * 1024) {
    throw Exception('Ukuran file maksimal 10 MB.');
  }

  return Attachment(
    file.name,
    bytes.length,
    bytes: bytes,
  );
}