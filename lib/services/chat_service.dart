import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/media_file_model.dart';
import '../core/constants/enums.dart';
import 'appwrite_service.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final _appwriteService = AppwriteService();
  final _uuid = const Uuid();

  Databases get _databases => _appwriteService.databases;
  Storage get _storage => _appwriteService.storage;
  Realtime get _realtime => _appwriteService.realtime;

  // Generate chat ID from two phone numbers (deterministic)
  String generateChatId(String phone1, String phone2) {
    final phones = [phone1, phone2]..sort();
    return '${phones[0]}_${phones[1]}'
        .replaceAll('+', '')
        .replaceAll(' ', '')
        .replaceAll('-', '');
  }

  Future<ChatModel?> getChat(String chatId) async {
    try {
      final result = await _databases.getDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        documentId: chatId,
      );

      return ChatModel.fromMap(result.data);
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;

      return null;
    } catch (e) {

      return null;
    }
  }

  // Get or create chat between two users

  // Get or create chat between two users
  Future<ChatModel?> getOrCreateChat({
    required String userPhone,
    required String otherPhone,
  }) async {
    try {
      final chatId = generateChatId(userPhone, otherPhone);

      // Try to get existing chat by document ID (faster)
      try {
        final doc = await _databases.getDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.chatsCollectionId,
          documentId: chatId,
        );
        return ChatModel.fromMap(doc.data);
      } catch (_) {}

      // Create new chat
      final newChat = ChatModel(
        chatId: chatId,
        participants: [userPhone, otherPhone],
        createdAt: DateTime.now(),
        isGroup: false,
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        documentId: chatId,
        data: newChat.toCreateMap(),
      );

      return newChat;
    } on AppwriteException catch (e) {

      return null;
    } catch (e) {

      return null;
    }
  }

  // Send a text message
  Future<Map<String, dynamic>> sendTextMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String message,
    bool isEncrypted = false,
  }) async {
    try {
      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final messageData = MessageModel(
        messageId: messageId,
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        messageType: MessageType.text,
        messageText: message,
        timestamp: timestamp,
        status: MessageStatus.sent,
        isEncrypted: isEncrypted,
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: messageData.toCreateMap(),
      );

      _updateLastMessage(
        chatId: chatId,
        message: message,
        timestamp: timestamp,
      );

      return {'success': true, 'message': messageData};
    } on AppwriteException catch (e) {

      return {'success': false, 'error': e.message ?? 'Failed to send message'};
    } catch (e) {

      return {'success': false, 'error': e.toString()};
    }
  }

  // Send an image message
  Future<Map<String, dynamic>> sendImageMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String imagePath,
  }) async {
    try {
      final fileId = _uuid.v4();

      final file = InputFile.fromPath(
        path: imagePath,
        filename: 'img_$fileId.jpg',
      );

      try {
        await _storage.createFile(
          bucketId: AppConstants.chatMediaBucketId,
          fileId: fileId,
          file: file,
        );
      } on AppwriteException {
        rethrow;
      } catch (e) {
        if (e.toString().contains("type 'Null' is not a subtype of type 'bool'")) {

        } else {
          rethrow;
        }
      }

      final imageUrl = AppConstants.getFileViewUrl(
        AppConstants.chatMediaBucketId,
        fileId,
      );

      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final messageData = MessageModel(
        messageId: messageId,
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        messageType: MessageType.image,
        messageText: 'Photo',
        mediaUrl: imageUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        status: MessageStatus.sent,
      );

      try {
        await _databases.createDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.messagesCollectionId,
          documentId: messageId,
          data: messageData.toCreateMap(),
        );
      } on AppwriteException {
        rethrow;
      } catch (e) {
        if (e.toString().contains("type 'Null' is not a subtype of type 'bool'")) {

        } else {
          rethrow;
        }
      }

      _updateLastMessage(chatId: chatId, message: '📷 Photo', timestamp: timestamp);
      _recordMediaFile(userPhone: senderPhone, fileType: 'image', fileUrl: imageUrl, chatId: chatId, fileName: 'Photo');

      return {'success': true, 'message': messageData, 'mediaUrl': imageUrl};
    } on AppwriteException catch (e) {

      return {'success': false, 'error': e.message ?? 'Failed to send image'};
    } catch (e) {

      return {'success': false, 'error': e.toString()};
    }
  }

  // Send a video message
  Future<Map<String, dynamic>> sendVideoMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String videoPath,
  }) async {
    try {
      final fileId = _uuid.v4();
      final ext = videoPath.contains('.') ? videoPath.split('.').last : 'mp4';

      final file = InputFile.fromPath(
        path: videoPath,
        filename: 'vid_$fileId.$ext',
      );

      try {
        await _storage.createFile(
          bucketId: AppConstants.chatMediaBucketId,
          fileId: fileId,
          file: file,
        );
      } on AppwriteException {
        rethrow;
      } catch (e) {
        if (e.toString().contains("type 'Null' is not a subtype of type 'bool'")) {

        } else {
          rethrow;
        }
      }

      final videoUrl = AppConstants.getFileViewUrl(
        AppConstants.chatMediaBucketId,
        fileId,
      );

      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final messageData = MessageModel(
        messageId: messageId,
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        messageType: MessageType.video,
        messageText: 'Video',
        mediaUrl: videoUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        status: MessageStatus.sent,
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: messageData.toCreateMap(),
      );

      _updateLastMessage(chatId: chatId, message: '🎥 Video', timestamp: timestamp);
      _recordMediaFile(userPhone: senderPhone, fileType: 'video', fileUrl: videoUrl, chatId: chatId, fileName: 'Video');

      return {'success': true, 'message': messageData, 'mediaUrl': videoUrl};
    } on AppwriteException catch (e) {

      return {'success': false, 'error': e.message ?? 'Failed to send video'};
    } catch (e) {

      return {'success': false, 'error': e.toString()};
    }
  }

  // Send a document message
  Future<Map<String, dynamic>> sendDocumentMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String documentPath,
    required String fileName,
  }) async {
    try {
      final fileId = _uuid.v4();

      final file = InputFile.fromPath(path: documentPath, filename: fileName);

      try {
        await _storage.createFile(
          bucketId: AppConstants.documentsBucketId,
          fileId: fileId,
          file: file,
        );
      } on AppwriteException {
        rethrow;
      } catch (e) {
        if (e.toString().contains("type 'Null' is not a subtype of type 'bool'")) {

        } else {
          rethrow;
        }
      }

      final documentUrl = AppConstants.getFileViewUrl(
        AppConstants.documentsBucketId,
        fileId,
      );

      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final messageData = MessageModel(
        messageId: messageId,
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        messageType: MessageType.document,
        messageText: fileName,
        mediaUrl: documentUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        status: MessageStatus.sent,
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: messageData.toCreateMap(),
      );

      _updateLastMessage(chatId: chatId, message: '📄 $fileName', timestamp: timestamp);
      _recordMediaFile(userPhone: senderPhone, fileType: 'document', fileUrl: documentUrl, chatId: chatId, fileName: fileName);

      return {'success': true, 'message': messageData, 'mediaUrl': documentUrl};
    } on AppwriteException catch (e) {

      return {'success': false, 'error': e.message ?? 'Failed to send document'};
    } catch (e) {

      return {'success': false, 'error': e.toString()};
    }
  }

  // Update last message in chat (fire and forget)
  void _updateLastMessage({
    required String chatId,
    required String message,
    required DateTime timestamp,
  }) {
    // Async fire-and-forget — don't await, don't let errors propagate
    Future.microtask(() async {
      try {
        await _databases.updateDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.chatsCollectionId,
          documentId: chatId,
          data: {
            'last_message': message,
            'last_message_time': timestamp.toIso8601String(),
          },
        );
      } catch (e) {

      }
    });
  }

  // Record a media file in the database for the File Manager
  void _recordMediaFile({
    required String userPhone,
    required String fileType,
    required String fileUrl,
    String? chatId,
    String? fileName,
  }) {
    final mediaId = _uuid.v4();
    MessageType type = MessageType.document;
    if (fileType == 'image') type = MessageType.image;
    if (fileType == 'video') type = MessageType.video;
    if (fileType == 'audio') type = MessageType.audio;

    final mediaFile = MediaFileModel(
      mediaId: mediaId,
      userPhone: userPhone,
      fileType: type,
      fileUrl: fileUrl,
      fileName: fileName,
      chatId: chatId,
      uploadedAt: DateTime.now(),
    );

    Future.microtask(() async {
      try {
        await _databases.createDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.mediaCollectionId,
          documentId: mediaId,
          data: mediaFile.toCreateMap(),
        );
      } catch (e) {

      }
    });
  }

  // Get messages for a chat
  Future<List<MessageModel>> getMessages(String chatId, {int offset = 0, int limit = 20}) async {
    try {

      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        queries: [
          Query.equal('chat_id', chatId),
          Query.orderDesc('timestamp'),
          Query.limit(limit),
          Query.offset(offset),
        ],
      );

      final messages = result.documents
          .map((doc) => MessageModel.fromMap(doc.data))
          .toList();

      return messages;
    } on AppwriteException catch (e) {

      return [];
    } catch (e) {

      return [];
    }
  }

  // Get all chats for a user
  Future<List<ChatModel>> getUserChats(String userPhone) async {
    try {
      // Use Query.contains for array field membership check
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        queries: [
          Query.contains('participants', userPhone),
          Query.orderDesc('last_message_time'),
          Query.limit(50),
        ],
      );

      return result.documents
          .map((doc) => ChatModel.fromMap(doc.data))
          .toList();
    } on AppwriteException catch (e) {

      return [];
    } catch (e) {

      return [];
    }
  }

  // Get media files for a user (from media_files collection)
  Future<List<MediaFileModel>> getMediaFiles(String userPhone) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.mediaCollectionId,
        queries: [
          Query.equal('user_phone', userPhone),
          Query.orderDesc('uploaded_at'),
          Query.limit(100),
        ],
      );

      return result.documents
          .map((doc) => MediaFileModel.fromMap(doc.data))
          .toList();
    } on AppwriteException catch (e) {

      return [];
    } catch (e) {

      return [];
    }
  }

  // Get all media from messages for a user (sent and received)
  Future<List<MessageModel>> getMediaMessages(String userPhone) async {
    try {
      // First get all chats for this user
      final chats = await getUserChats(userPhone);
      final chatIds = chats.map((c) => c.chatId).toList();

      if (chatIds.isEmpty) return [];

      // Query messages with media from all chats
      final allMediaMessages = <MessageModel>[];

      // Query in batches if needed (Appwrite limit is 100 per query)
      for (final chatId in chatIds) {
        try {
          final result = await _databases.listDocuments(
            databaseId: AppConstants.databaseId,
            collectionId: AppConstants.messagesCollectionId,
            queries: [
              Query.equal('chat_id', chatId),
              Query.notEqual('message_type', 'text'),
              Query.orderDesc('timestamp'),
              Query.limit(100),
            ],
          );

          final messages = result.documents
              .map((doc) => MessageModel.fromMap(doc.data))
              .where((m) => m.mediaUrl != null && m.mediaUrl!.isNotEmpty)
              .toList();

          allMediaMessages.addAll(messages);
        } catch (e) {

        }
      }

      // Sort by timestamp
      allMediaMessages.sort((a, b) {
        final aTime = a.timestamp ?? DateTime(2000);
        final bTime = b.timestamp ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });

      return allMediaMessages;
    } on AppwriteException catch (e) {

      return [];
    } catch (e) {

      return [];
    }
  }

  // Convert message to MediaFileModel for unified display
  MediaFileModel _messageToMediaFile(MessageModel message) {
    MessageType fileType = MessageType.document;
    if (message.isImage) {
      fileType = MessageType.image;
    } else if (message.isVideo) fileType = MessageType.video;
    else if (message.isDocument) fileType = MessageType.document;
    else if (message.isAudio) fileType = MessageType.audio;

    return MediaFileModel(
      mediaId: message.messageId ?? '',
      userPhone: message.senderPhone,
      fileType: fileType,
      fileUrl: message.mediaUrl ?? '',
      fileName: message.messageText ?? 'Media',
      chatId: message.chatId,
      uploadedAt: message.timestamp,
    );
  }

  // Get comprehensive media files (from both media_files collection and messages)
  Future<List<MediaFileModel>> getAllMediaFiles(String userPhone) async {
    try {
      // Get media from media_files collection
      final mediaFiles = await getMediaFiles(userPhone);

      // Get media from messages collection
      final mediaMessages = await getMediaMessages(userPhone);

      // Convert media messages to MediaFileModel
      final messageMediaFiles = mediaMessages
          .map((msg) => _messageToMediaFile(msg))
          .toList();

      // Combine and deduplicate by fileUrl
      final Map<String, MediaFileModel> uniqueMedia = {};

      for (final media in mediaFiles) {
        uniqueMedia[media.fileUrl] = media;
      }

      for (final media in messageMediaFiles) {
        if (!uniqueMedia.containsKey(media.fileUrl)) {
          uniqueMedia[media.fileUrl] = media;
        }
      }

      // Sort by uploadedAt
      final sortedMedia = uniqueMedia.values.toList();
      sortedMedia.sort((a, b) {
        final aTime = a.uploadedAt ?? DateTime(2000);
        final bTime = b.uploadedAt ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });

      return sortedMedia;
    } catch (e) {

      return [];
    }
  }

  // Get media files for a specific chat (from messages collection)
  Future<List<MediaFileModel>> getMediaFilesForChat(String chatId) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        queries: [
          Query.equal('chat_id', chatId),
          Query.notEqual('message_type', 'text'),
          Query.orderDesc('timestamp'),
          Query.limit(100),
        ],
      );

      return result.documents
          .map((doc) {
            final message = MessageModel.fromMap(doc.data);
            if (message.mediaUrl == null || message.mediaUrl!.isEmpty) return null;
            return _messageToMediaFile(message);
          })
          .where((m) => m != null)
          .cast<MediaFileModel>()
          .toList();
    } on AppwriteException catch (e) {

      return [];
    } catch (e) {

      return [];
    }
  }

  // Subscribe to all changes in the chats collection
  RealtimeSubscription subscribeToUserChats() {
    return _realtime.subscribe([
      'databases.${AppConstants.databaseId}.collections.${AppConstants.chatsCollectionId}.documents',
    ]);
  }

  // Subscribe to all changes in the messages collection
  RealtimeSubscription subscribeToMessages() {
    return _realtime.subscribe([
      'databases.${AppConstants.databaseId}.collections.${AppConstants.messagesCollectionId}.documents',
    ]);
  }

  // Mark message as read
  Future<void> markMessageAsRead(String messageId) async {
    try {
      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: {'status': MessageStatus.read.name, 'is_read': true},
      );
    } catch (e) {

    }
  }

  // Delete a message
  Future<bool> deleteMessage(String messageId) async {
    try {
      await _databases.deleteDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
      );
      return true;
    } catch (e) {

      return false;
    }
  }

  // Update message reaction
  Future<void> updateMessageReaction({
    required String messageId,
    required String userPhone,
    String? emoji,
  }) async {
    try {
      final messageDoc = await _databases.getDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
      );

      // New format: Map<String, List<String>> where key is emoji, value is list of users
      Map<String, List<String>> reactions = {};
      final rawReactions = messageDoc.data['reactions'];
      if (rawReactions != null) {
        try {
          final dynamic decoded = rawReactions is String 
              ? jsonDecode(rawReactions) 
              : rawReactions;
          if (decoded is Map) {
            decoded.forEach((key, value) {
              if (value is List) {
                reactions[key.toString()] = List<String>.from(value);
              } else if (value is String) {
                // Compatibility: convert old String format to List
                reactions[key.toString()] = [value];
              }
            });
          }
        } catch (_) {}
      }

      // Remove user from all reaction lists first
      reactions.forEach((key, list) => list.remove(userPhone));
      
      // Add user to the new emoji list if not null
      if (emoji != null) {
        if (!reactions.containsKey(emoji)) {
          reactions[emoji] = [];
        }
        if (!reactions[emoji]!.contains(userPhone)) {
          reactions[emoji]!.add(userPhone);
        }
      }

      // Remove empty reaction lists
      reactions.removeWhere((key, list) => list.isEmpty);

      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: {'reactions': jsonEncode(reactions)},
      );
    } catch (e) {

    }
  }

  // Update user presence
  Future<void> updateUserPresence(String userPhone, bool isOnline) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        queries: [Query.equal('phone_number', userPhone), Query.limit(1)],
      );

      if (result.documents.isNotEmpty) {
        final docId = result.documents.first.$id;
        await _databases.updateDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.usersCollectionId,
          documentId: docId,
          data: {
            'is_online': isOnline,
            'last_seen': DateTime.now().toIso8601String(),
          },
        );
      }
    } catch (e) {

    }
  }

  // Set typing status (safe — won't crash if chat doc missing)
  Future<void> setTypingStatus({
    required String chatId,
    required String userPhone,
    required bool isTyping,
  }) async {
    try {
      final chatDoc = await _databases.getDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        documentId: chatId,
      );

      List<String> typingUsers = List<String>.from(
        chatDoc.data['typing_users'] ?? [],
      );

      if (isTyping) {
        if (!typingUsers.contains(userPhone)) {
          typingUsers.add(userPhone);
        }
      } else {
        typingUsers.remove(userPhone);
      }

      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        documentId: chatId,
        data: {'typing_users': typingUsers},
      );
    } on AppwriteException catch (e) {
      // Silently ignore — don't crash the app for typing indicator failures
      if (e.code != 404) {

      }
    } catch (e) {

    }
  }
}
