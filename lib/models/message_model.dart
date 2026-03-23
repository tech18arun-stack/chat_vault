import 'dart:convert';

// Helper used across all models for safe type coercion from Appwrite responses
bool _parseBool(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is int) return v != 0;
  if (v is String) return v.toLowerCase() == 'true';
  return false;
}

DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

class MessageModel {
  final String? messageId;
  final String chatId;
  final String senderPhone;
  final String receiverPhone;
  final String messageType; // text, image, video, document, audio
  final String? messageText;
  final String? mediaUrl;
  final String? mediaFileId; // Appwrite file ID for download
  final DateTime? timestamp;
  final bool? isRead;
  final Map<String, String>? reactions; // {userPhone: emoji}

  MessageModel({
    this.messageId,
    required this.chatId,
    required this.senderPhone,
    required this.receiverPhone,
    required this.messageType,
    this.messageText,
    this.mediaUrl,
    this.mediaFileId,
    this.timestamp,
    this.isRead = false,
    this.reactions,
  });

  factory MessageModel.fromMap(Map<String, dynamic> data) {
    Map<String, String>? reactionsMap;
    if (data['reactions'] != null) {
      if (data['reactions'] is String && (data['reactions'] as String).isNotEmpty) {
        try {
          reactionsMap = Map<String, String>.from(
            jsonDecode(data['reactions'] as String),
          );
        } catch (_) {}
      } else if (data['reactions'] is Map) {
        reactionsMap = Map<String, String>.from(data['reactions'] as Map);
      }
    }

    return MessageModel(
      messageId: data['message_id']?.toString(),
      chatId: data['chat_id']?.toString() ?? '',
      senderPhone: data['sender_phone']?.toString() ?? '',
      receiverPhone: data['receiver_phone']?.toString() ?? '',
      messageType: data['message_type']?.toString() ?? 'text',
      messageText: data['message_text']?.toString(),
      mediaUrl: data['media_url']?.toString(),
      mediaFileId: data['media_file_id']?.toString(),
      timestamp: _parseDate(data['timestamp']),
      isRead: _parseBool(data['is_read']),  // safe — no more Null is not bool crash
      reactions: reactionsMap,
    );
  }

  /// Only include required non-null fields when creating a document
  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'message_id': messageId,
      'chat_id': chatId,
      'sender_phone': senderPhone,
      'receiver_phone': receiverPhone,
      'message_type': messageType,
      'is_read': isRead ?? false,
      'timestamp': timestamp?.toIso8601String() ?? DateTime.now().toIso8601String(),
    };
    if (messageText != null) map['message_text'] = messageText;
    if (mediaUrl != null) map['media_url'] = mediaUrl;
    if (reactions != null) map['reactions'] = jsonEncode(reactions);
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  MessageModel copyWith({
    String? messageId,
    String? chatId,
    String? senderPhone,
    String? receiverPhone,
    String? messageType,
    String? messageText,
    String? mediaUrl,
    String? mediaFileId,
    DateTime? timestamp,
    bool? isRead,
    Map<String, String>? reactions,
  }) {
    return MessageModel(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      senderPhone: senderPhone ?? this.senderPhone,
      receiverPhone: receiverPhone ?? this.receiverPhone,
      messageType: messageType ?? this.messageType,
      messageText: messageText ?? this.messageText,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaFileId: mediaFileId ?? this.mediaFileId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      reactions: reactions ?? this.reactions,
    );
  }

  bool get isText => messageType == 'text';
  bool get isImage => messageType == 'image';
  bool get isVideo => messageType == 'video';
  bool get isDocument => messageType == 'document';
  bool get isAudio => messageType == 'audio';
}
