class StatusModel {
  final String? statusId;
  final String userPhone;
  final String mediaUrl;
  final String mediaType; // 'image', 'video', 'text'
  final String? caption;
  final DateTime expiresAt;
  final bool? isArchived;
  final DateTime? createdAt;

  StatusModel({
    this.statusId,
    required this.userPhone,
    required this.mediaUrl,
    required this.mediaType,
    this.caption,
    required this.expiresAt,
    this.isArchived = false,
    this.createdAt,
  });

  factory StatusModel.fromMap(Map<String, dynamic> map) {
    // Safe bool parsing — Appwrite may return null or wrong type
    bool parseBool(dynamic v) {
      if (v == null) return false;
      if (v is bool) return v;
      if (v is int) return v != 0;
      if (v is String) return v.toLowerCase() == 'true';
      return false;
    }

    // Safe DateTime parsing
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      try {
        return DateTime.parse(v.toString());
      } catch (_) {
        return null;
      }
    }

    final expiresAt = parseDate(map['expires_at']) ?? DateTime.now().add(const Duration(hours: 24));

    return StatusModel(
      statusId: map['status_id']?.toString() ?? map['\$id']?.toString(),
      userPhone: map['user_phone']?.toString() ?? '',
      mediaUrl: map['media_url']?.toString() ?? '',
      mediaType: map['media_type']?.toString() ?? 'image',
      caption: map['caption']?.toString(),
      expiresAt: expiresAt,
      isArchived: parseBool(map['is_archived']),
      createdAt: parseDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    final result = <String, dynamic>{
      'user_phone': userPhone,
      'media_url': mediaUrl,
      'media_type': mediaType,
      'expires_at': expiresAt.toIso8601String(),
      'is_archived': isArchived ?? false,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
    if (statusId != null) result['status_id'] = statusId;
    if (caption != null) result['caption'] = caption;
    return result;
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Get time remaining until expiry
  Duration get timeRemaining => expiresAt.difference(DateTime.now());

  /// Check if status is expiring soon (within 1 hour)
  bool get isExpiringSoon => timeRemaining.inHours <= 1 && !isExpired;

  /// Get display text for status type
  String get statusTypeDisplay {
    switch (mediaType.toLowerCase()) {
      case 'image':
        return 'Photo';
      case 'video':
        return 'Video';
      case 'text':
        return 'Text';
      default:
        return mediaType;
    }
  }

  /// Validate the status model
  String? validate() {
    if (userPhone.isEmpty) {
      return 'User phone is required';
    }
    if (mediaType == 'text' && (caption == null || caption!.trim().isEmpty)) {
      return 'Text status cannot be empty';
    }
    if (mediaType != 'text' && mediaUrl.isEmpty) {
      return 'Media URL is required for $mediaType status';
    }
    return null;
  }
}
