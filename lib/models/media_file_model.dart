class MediaFileModel {
  final String? mediaId;
  final String userPhone;
  final String fileType; // image, video, document
  final String fileUrl;
  final String? fileName;
  final String? chatId;
  final DateTime? uploadedAt;

  MediaFileModel({
    this.mediaId,
    required this.userPhone,
    required this.fileType,
    required this.fileUrl,
    this.fileName,
    this.chatId,
    this.uploadedAt,
  });

  factory MediaFileModel.fromMap(Map<String, dynamic> data) {
    return MediaFileModel(
      mediaId: data['media_id'] as String?,
      userPhone: data['user_phone'] as String? ?? '',
      fileType: data['file_type'] as String? ?? '',
      fileUrl: data['file_url'] as String? ?? '',
      fileName: data['file_name'] as String?,
      chatId: data['chat_id'] as String?,
      uploadedAt: data['uploaded_at'] != null
          ? DateTime.tryParse(data['uploaded_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'media_id': mediaId,
      'user_phone': userPhone,
      'file_type': fileType,
      'file_url': fileUrl,
      'uploaded_at': uploadedAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
    if (fileName != null) map['file_name'] = fileName;
    if (chatId != null) map['chat_id'] = chatId;
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  MediaFileModel copyWith({
    String? mediaId,
    String? userPhone,
    String? fileType,
    String? fileUrl,
    String? fileName,
    String? chatId,
    DateTime? uploadedAt,
  }) {
    return MediaFileModel(
      mediaId: mediaId ?? this.mediaId,
      userPhone: userPhone ?? this.userPhone,
      fileType: fileType ?? this.fileType,
      fileUrl: fileUrl ?? this.fileUrl,
      fileName: fileName ?? this.fileName,
      chatId: chatId ?? this.chatId,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }
}
