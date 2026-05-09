import 'package:appwrite/models.dart';
import '../core/constants/enums.dart';
import '../core/utils/model_helpers.dart';

class StatusModel {
  final String? statusId;
  final String userPhone;
  final String mediaUrl;
  final StatusType mediaType; // text, image, video
  final String? caption;
  final DateTime expiresAt;
  final bool isArchived;
  final DateTime? createdAt;

  // Premium Status Features
  final int viewCount; // Added
  final List<String> viewedUsers; // Added: List of phone numbers
  final String? backgroundColor; // Added: For text-only statuses

  StatusModel({
    this.statusId,
    required this.userPhone,
    required this.mediaUrl,
    required this.mediaType,
    this.caption,
    required this.expiresAt,
    this.isArchived = false,
    this.createdAt,
    this.viewCount = 0,
    this.viewedUsers = const [],
    this.backgroundColor,
  });

  factory StatusModel.fromMap(Map<String, dynamic> data) {
    // Parse status type enum
    StatusType type = StatusType.image;
    final typeStr = data['media_type']?.toString().toLowerCase();
    if (typeStr != null) {
      type = StatusType.values.firstWhere(
        (e) => e.name == typeStr,
        orElse: () => StatusType.image,
      );
    }

    final expiresAt = parseDate(data['expires_at']) ?? 
        DateTime.now().add(const Duration(hours: 24));

    return StatusModel(
      statusId: data['status_id']?.toString() ?? data['\$id']?.toString(),
      userPhone: data['user_phone']?.toString() ?? '',
      mediaUrl: data['media_url']?.toString() ?? '',
      mediaType: type,
      caption: data['caption']?.toString(),
      expiresAt: expiresAt,
      isArchived: parseBool(data['is_archived']),
      createdAt: parseDate(data['created_at']),
      viewCount: data['view_count'] is int ? data['view_count'] : 0,
      viewedUsers: parseStringList(data['viewed_users']),
      backgroundColor: data['background_color']?.toString(),
    );
  }

  factory StatusModel.fromDocument(Document doc) {
    return StatusModel.fromMap(doc.data);
  }

  Map<String, dynamic> toMap() {
    final result = <String, dynamic>{
      'user_phone': userPhone,
      'media_url': mediaUrl,
      'media_type': mediaType.name,
      'expires_at': expiresAt.toIso8601String(),
      'is_archived': isArchived,
      'created_at': createdAt?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'view_count': viewCount,
      'viewed_users': viewedUsers,
    };
    if (statusId != null) result['status_id'] = statusId;
    if (caption != null) result['caption'] = caption;
    if (backgroundColor != null) result['background_color'] = backgroundColor;
    return result;
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Get time remaining until expiry
  Duration get timeRemaining => expiresAt.difference(DateTime.now());

  /// Check if status is expiring soon (within 1 hour)
  bool get isExpiringSoon => timeRemaining.inHours <= 1 && !isExpired;

  /// Get display text for status type
  String get statusTypeDisplay {
    switch (mediaType) {
      case StatusType.image:
        return 'Photo';
      case StatusType.video:
        return 'Video';
      case StatusType.text:
        return 'Text';
    }
  }

  /// Validate the status model
  String? validate() {
    if (userPhone.isEmpty) {
      return 'User phone is required';
    }
    if (mediaType == StatusType.text && (caption == null || caption!.trim().isEmpty)) {
      return 'Text status cannot be empty';
    }
    if (mediaType != StatusType.text && mediaUrl.isEmpty) {
      return 'Media URL is required for ${mediaType.name} status';
    }
    return null;
  }

  StatusModel copyWith({
    String? statusId,
    String? userPhone,
    String? mediaUrl,
    StatusType? mediaType,
    String? caption,
    DateTime? expiresAt,
    bool? isArchived,
    DateTime? createdAt,
    int? viewCount,
    List<String>? viewedUsers,
    String? backgroundColor,
  }) {
    return StatusModel(
      statusId: statusId ?? this.statusId,
      userPhone: userPhone ?? this.userPhone,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaType: mediaType ?? this.mediaType,
      caption: caption ?? this.caption,
      expiresAt: expiresAt ?? this.expiresAt,
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      viewCount: viewCount ?? this.viewCount,
      viewedUsers: viewedUsers ?? this.viewedUsers,
      backgroundColor: backgroundColor ?? this.backgroundColor,
    );
  }
}
