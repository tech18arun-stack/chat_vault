DateTime? _parseDate(dynamic v) {
  if (v == null) return null;
  try {
    return DateTime.parse(v.toString());
  } catch (_) {
    return null;
  }
}

class ChatModel {
  final String chatId;
  final List<String> participants;
  final String? lastMessage;
  final DateTime? lastMessageTime;
  final List<String>? typingUsers;
  final DateTime createdAt;

  ChatModel({
    required this.chatId,
    required this.participants,
    this.lastMessage,
    this.lastMessageTime,
    this.typingUsers,
    required this.createdAt,
  });

  factory ChatModel.fromMap(Map<String, dynamic> data) {
    List<String> parseStringList(dynamic v) {
      if (v == null) return [];
      if (v is List) return v.map((e) => e.toString()).toList();
      return [];
    }

    return ChatModel(
      chatId: data['chat_id']?.toString() ?? data['\$id']?.toString() ?? '',
      participants: parseStringList(data['participants']),
      lastMessage: data['last_message']?.toString(),
      lastMessageTime: _parseDate(data['last_message_time']),
      typingUsers: data['typing_users'] != null
          ? parseStringList(data['typing_users'])
          : null,
      createdAt: _parseDate(data['created_at']) ?? DateTime.now(),
    );
  }

  /// Full map for creating a new chat document
  Map<String, dynamic> toCreateMap() {
    return {
      'chat_id': chatId,
      'participants': participants,
      'created_at': createdAt.toIso8601String(),
      'typing_users': <String>[],
    };
  }

  Map<String, dynamic> toMap() => toCreateMap();

  ChatModel copyWith({
    String? chatId,
    List<String>? participants,
    String? lastMessage,
    DateTime? lastMessageTime,
    List<String>? typingUsers,
    DateTime? createdAt,
  }) {
    return ChatModel(
      chatId: chatId ?? this.chatId,
      participants: participants ?? this.participants,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      typingUsers: typingUsers ?? this.typingUsers,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String getOtherParticipant(String currentPhone) {
    if (participants.isEmpty) return '';
    return participants.firstWhere(
      (p) => p != currentPhone,
      orElse: () => participants.first,
    );
  }
}
