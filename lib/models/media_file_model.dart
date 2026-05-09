import 'package:appwrite/models.dart';
import '../core/constants/enums.dart';
import '../core/utils/model_helpers.dart';

class MediaFileModel {
  final String mediaId;
  final String userPhone;
  final MessageType fileType; // Using MessageType enum for consistency
  final String fileUrl;
  final String? fileName;
  final String? chatId;
  final DateTime? uploadedAt;
  final String? mimeType;
  final int? fileSize; // in bytes
  final String? thumbnailUrl;
  final bool isEncrypted;
  final String? localPath; // Local only, not in DB
  final int? durationSeconds; // For video/audio

  MediaFileModel({
    required this.mediaId,
    required this.userPhone,
    required this.fileType,
    required this.fileUrl,
    this.fileName,
    this.chatId,
    this.uploadedAt,
    this.mimeType,
    this.fileSize,
    this.thumbnailUrl,
    this.isEncrypted = false,
    this.localPath,
    this.durationSeconds,
  });

  factory MediaFileModel.fromMap(Map<String, dynamic> data) {
    // Parse file type enum
    MessageType type = MessageType.document;
    final typeStr = data['file_type']?.toString().toLowerCase();
    if (typeStr != null) {
      type = MessageType.values.firstWhere(
        (e) => e.name == typeStr,
        orElse: () => MessageType.document,
      );
    }

    return MediaFileModel(
      mediaId: data['media_id']?.toString() ?? data['\$id']?.toString() ?? '',
      userPhone: data['user_phone']?.toString() ?? '',
      fileType: type,
      fileUrl: data['file_url']?.toString() ?? '',
      fileName: data['file_name']?.toString(),
      chatId: data['chat_id']?.toString(),
      uploadedAt: parseDate(data['uploaded_at']),
      mimeType: data['mime_type']?.toString(),
      fileSize: data['file_size'] is int ? data['file_size'] : null,
      thumbnailUrl: data['thumbnail_url']?.toString(),
      isEncrypted: parseBool(data['is_encrypted']),
      durationSeconds: data['duration_seconds'] is int ? data['duration_seconds'] : null,
    );
  }

  factory MediaFileModel.fromDocument(Document doc) {
    return MediaFileModel.fromMap(doc.data);
  }

  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'media_id': mediaId,
      'user_phone': userPhone,
      'file_type': fileType.name,
      'file_url': fileUrl,
      'uploaded_at': uploadedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'is_encrypted': isEncrypted,
    };
    if (fileName != null) map['file_name'] = fileName;
    if (chatId != null) map['chat_id'] = chatId;
    if (mimeType != null) map['mime_type'] = mimeType;
    if (fileSize != null) map['file_size'] = fileSize;
    if (thumbnailUrl != null) map['thumbnail_url'] = thumbnailUrl;
    if (durationSeconds != null) map['duration_seconds'] = durationSeconds;
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  MediaFileModel copyWith({
    String? mediaId,
    String? userPhone,
    MessageType? fileType,
    String? fileUrl,
    String? fileName,
    String? chatId,
    DateTime? uploadedAt,
    String? mimeType,
    int? fileSize,
    String? thumbnailUrl,
    bool? isEncrypted,
    String? localPath,
    int? durationSeconds,
  }) {
    return MediaFileModel(
      mediaId: mediaId ?? this.mediaId,
      userPhone: userPhone ?? this.userPhone,
      fileType: fileType ?? this.fileType,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      chatId: chatId ?? this.chatId,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      mimeType: mimeType ?? this.mimeType,
      fileSize: fileSize ?? this.fileSize,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      localPath: localPath ?? this.localPath,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }

  // UI Helpers
  bool get isImage => fileType == MessageType.image;
  bool get isVideo => fileType == MessageType.video;
  bool get isDocument => fileType == MessageType.document;
  bool get isAudio => fileType == MessageType.audio;

  String get extension {
    return fileName?.split('.').last ?? '';
  }

  String get displayName {
    return fileName ?? 'Unknown File';
  }

  String get formattedSize {
    if (fileSize == null) return '';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
