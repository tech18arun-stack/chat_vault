import 'package:appwrite/models.dart';
import '../core/utils/model_helpers.dart';

class ChatModel {
  final String chatId;
  final List<String> participants;
  final String? lastMessage;
  final String? lastMessageType; // e.g., 'image', 'video', 'text'
  final DateTime? lastMessageTime;
  final List<String> typingUsers;
  final DateTime createdAt;
  final DateTime? updatedAt;

  // Group features
  final bool isGroup;
  final String? groupName;
  final String? groupImage;
  final List<String> adminPhones;

  // UI State features
  final bool isArchived;
  final bool isPinned;
  final bool isMuted;

  ChatModel({
    required this.chatId,
    required this.participants,
    this.lastMessage,
    this.lastMessageType,
    this.lastMessageTime,
    this.typingUsers = const [],
    required this.createdAt,
    this.updatedAt,
    this.isGroup = false,
    this.groupName,
    this.groupImage,
    this.adminPhones = const [],
    this.isArchived = false,
    this.isPinned = false,
    this.isMuted = false,
  });

  factory ChatModel.fromMap(Map<String, dynamic> data) {
    return ChatModel(
      chatId: data['chat_id']?.toString() ?? data['\$id']?.toString() ?? '',
      participants: parseStringList(data['participants']),
      lastMessage: data['last_message']?.toString(),
      lastMessageType: data['last_message_type']?.toString(),
      lastMessageTime: parseDate(data['last_message_time']),
      typingUsers: parseStringList(data['typing_users']),
      createdAt: parseDate(data['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: parseDate(data['updated_at']),
      isGroup: parseBool(data['is_group']),
      groupName: data['group_name']?.toString(),
      groupImage: data['group_image']?.toString(),
      adminPhones: parseStringList(data['admin_phones']),
      isArchived: parseBool(data['is_archived']),
      isPinned: parseBool(data['is_pinned']),
      isMuted: parseBool(data['is_muted']),
    );
  }

  factory ChatModel.fromDocument(Document doc) {
    return ChatModel.fromMap(doc.data);
  }

  Map<String, dynamic> toCreateMap() {
    final Map<String, dynamic> map = {
      'chat_id': chatId,
      'participants': participants,
      'created_at': createdAt.toIso8601String(),
      'typing_users': typingUsers,
      'is_group': isGroup,
      'admin_phones': adminPhones,
      'is_archived': isArchived,
      'is_pinned': isPinned,
      'is_muted': isMuted,
    };

    if (groupName != null) map['group_name'] = groupName;
    if (groupImage != null) map['group_image'] = groupImage;
    if (lastMessage != null) map['last_message'] = lastMessage;
    if (lastMessageType != null) map['last_message_type'] = lastMessageType;
    if (lastMessageTime != null) map['last_message_time'] = lastMessageTime!.toIso8601String();
    if (updatedAt != null) map['updated_at'] = updatedAt!.toIso8601String();

    return map;
  }

  Map<String, dynamic> toMap() => toCreateMap();

  ChatModel copyWith({
    String? chatId,
    List<String>? participants,
    String? lastMessage,
    String? lastMessageType,
    DateTime? lastMessageTime,
    List<String>? typingUsers,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isGroup,
    String? groupName,
    String? groupImage,
    List<String>? adminPhones,
    bool? isArchived,
    bool? isPinned,
    bool? isMuted,
  }) {
    return ChatModel(
      chatId: chatId ?? this.chatId,
      participants: participants ?? this.participants,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageType: lastMessageType ?? this.lastMessageType,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      typingUsers: typingUsers ?? this.typingUsers,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isGroup: isGroup ?? this.isGroup,
      groupName: groupName ?? this.groupName,
      groupImage: groupImage ?? this.groupImage,
      adminPhones: adminPhones ?? this.adminPhones,
      isArchived: isArchived ?? this.isArchived,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
    );
  }

  String? getOtherParticipant(String currentPhone) {
    if (isGroup) return null;
    try {
      return participants.firstWhere((p) => p != currentPhone);
    } catch (_) {
      return null;
    }
  }

  String getDisplayName(String currentPhone) {
    if (isGroup) {
      return groupName ?? 'Group Chat';
    }
    return getOtherParticipant(currentPhone) ?? 'Unknown';
  }
}
