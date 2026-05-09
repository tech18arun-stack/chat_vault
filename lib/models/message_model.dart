import 'dart:convert';
import 'package:appwrite/models.dart';
import '../core/constants/enums.dart';
import '../core/utils/model_helpers.dart';

class MessageModel {
  final String? messageId;
  final String chatId;
  final String senderPhone;
  final String receiverPhone; // Added
  final MessageType messageType; // text, image, video, document, audio
  final String? messageText;
  final String? mediaUrl;
  final String? mediaFileId;
  final DateTime? timestamp;
  final MessageStatus status; // Added: sent, delivered, read, failed
  final Map<String, List<String>> reactions; // Changed: {emoji: [userPhone1, userPhone2]}
  final bool isEncrypted;
  final String? encryptionIv;

  // Modern Messaging Features
  final String? replyToMessageId; // Added
  final bool isDeleted; // Added
  final bool isEdited; // Added
  final DateTime? editedAt; // Added
  final int? audioDuration; // Added (seconds)

  MessageModel({
    this.messageId,
    required this.chatId,
    required this.senderPhone,
    required this.receiverPhone, // Added
    required this.messageType,
    this.messageText,
    this.mediaUrl,
    this.mediaFileId,
    this.timestamp,
    this.status = MessageStatus.sent,
    this.reactions = const {},
    this.isEncrypted = false,
    this.encryptionIv,
    this.replyToMessageId,
    this.isDeleted = false,
    this.isEdited = false,
    this.editedAt,
    this.audioDuration,
  });

  factory MessageModel.fromMap(Map<String, dynamic> data) {
    // Parse reactions: {emoji: [phones]}
    Map<String, List<String>> reactionsMap = {};
    if (data['reactions'] != null) {
      try {
        final dynamic rawReactions = data['reactions'] is String 
            ? jsonDecode(data['reactions'] as String) 
            : data['reactions'];
        
        if (rawReactions is Map) {
          rawReactions.forEach((key, value) {
            if (value is List) {
              reactionsMap[key.toString()] = value.map((e) => e.toString()).toList();
            } else if (value is String) {
              // Backward compatibility for old Map<String, String> format
              reactionsMap[key.toString()] = [value];
            }
          });
        }
      } catch (e) {
      }
    }

    // Parse message type enum
    MessageType type = MessageType.text;
    final typeStr = data['message_type']?.toString().toLowerCase();
    if (typeStr != null) {
      type = MessageType.values.firstWhere(
        (e) => e.name == typeStr,
        orElse: () => MessageType.text,
      );
    }

    // Parse status enum
    MessageStatus status = MessageStatus.sent;
    final statusStr = data['status']?.toString().toLowerCase();
    if (statusStr != null) {
      status = MessageStatus.values.firstWhere(
        (e) => e.name == statusStr,
        orElse: () => MessageStatus.sent,
      );
    } else if (parseBool(data['is_read'])) {
      status = MessageStatus.read;
    }

    return MessageModel(
      messageId: data['message_id']?.toString() ?? data['\$id']?.toString(),
      chatId: data['chat_id']?.toString() ?? '',
      senderPhone: data['sender_phone']?.toString() ?? '',
      receiverPhone: data['receiver_phone']?.toString() ?? '', // Added
      messageType: type,
      messageText: data['message_text']?.toString(),
      mediaUrl: data['media_url']?.toString(),
      mediaFileId: data['media_file_id']?.toString(),
      timestamp: parseDate(data['timestamp']),
      status: status,
      reactions: reactionsMap,
      isEncrypted: parseBool(data['is_encrypted']),
      encryptionIv: data['encryption_iv']?.toString(),
      replyToMessageId: data['reply_to_message_id']?.toString(),
      isDeleted: parseBool(data['is_deleted']),
      isEdited: parseBool(data['is_edited']),
      editedAt: parseDate(data['edited_at']),
      audioDuration: data['audio_duration'] is int ? data['audio_duration'] : null,
    );
  }

  factory MessageModel.fromDocument(Document doc) {
    return MessageModel.fromMap(doc.data);
  }

  Map<String, dynamic> toCreateMap() {
    final map = <String, dynamic>{
      'message_id': messageId,
      'chat_id': chatId,
      'sender_phone': senderPhone,
      'receiver_phone': receiverPhone, // Added
      'message_type': messageType.name,
      'status': status.name,
      'is_read': status == MessageStatus.read,
      'timestamp': timestamp?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'is_encrypted': isEncrypted,
      'is_deleted': isDeleted,
      'is_edited': isEdited,
    };
    if (messageText != null) map['message_text'] = messageText;
    if (mediaUrl != null) map['media_url'] = mediaUrl;
    if (mediaFileId != null) map['media_file_id'] = mediaFileId;
    if (reactions.isNotEmpty) map['reactions'] = jsonEncode(reactions);
    if (encryptionIv != null) map['encryption_iv'] = encryptionIv;
    if (replyToMessageId != null) map['reply_to_message_id'] = replyToMessageId;
    if (editedAt != null) map['edited_at'] = editedAt!.toIso8601String();
    if (audioDuration != null) map['audio_duration'] = audioDuration;
    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  MessageModel copyWith({
    String? messageId,
    String? chatId,
    String? senderPhone,
    String? receiverPhone, // Added
    MessageType? messageType,
    String? messageText,
    String? mediaUrl,
    String? mediaFileId,
    DateTime? timestamp,
    MessageStatus? status,
    Map<String, List<String>>? reactions,
    bool? isEncrypted,
    String? encryptionIv,
    String? replyToMessageId,
    bool? isDeleted,
    bool? isEdited,
    DateTime? editedAt,
    int? audioDuration,
  }) {
    return MessageModel(
      messageId: messageId ?? this.messageId,
      chatId: chatId ?? this.chatId,
      senderPhone: senderPhone ?? this.senderPhone,
      receiverPhone: receiverPhone ?? this.receiverPhone, // Added
      messageType: messageType ?? this.messageType,
      messageText: messageText ?? this.messageText,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      mediaFileId: mediaFileId ?? this.mediaFileId,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      reactions: reactions ?? this.reactions,
      isEncrypted: isEncrypted ?? this.isEncrypted,
      encryptionIv: encryptionIv ?? this.encryptionIv,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      isDeleted: isDeleted ?? this.isDeleted,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      audioDuration: audioDuration ?? this.audioDuration,
    );
  }

  // UI Helpers
  bool get isText => messageType == MessageType.text;
  bool get isImage => messageType == MessageType.image;
  bool get isVideo => messageType == MessageType.video;
  bool get isDocument => messageType == MessageType.document;
  bool get isAudio => messageType == MessageType.audio;
  
  bool get isSent => status == MessageStatus.sent;
  bool get isDelivered => status == MessageStatus.delivered;
  bool get isRead => status == MessageStatus.read;
  bool get isFailed => status == MessageStatus.failed;
}
