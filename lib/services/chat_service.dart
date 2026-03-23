import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/media_file_model.dart';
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
      debugPrint('Get chat Appwrite Error: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('Get chat error: $e');
      return null;
    }
  }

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
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.chatsCollectionId,
        documentId: chatId,
        data: newChat.toCreateMap(),
      );

      return newChat;
    } on AppwriteException catch (e) {
      debugPrint('Get or create chat Appwrite Error: ${e.message} (Code: ${e.code})');
      return null;
    } catch (e) {
      debugPrint('Get or create chat error: $e');
      return null;
    }
  }

  // Send a text message
  Future<Map<String, dynamic>> sendTextMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String message,
  }) async {
    try {
      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final messageData = MessageModel(
        messageId: messageId,
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        messageType: 'text',
        messageText: message,
        timestamp: timestamp,
        isRead: false,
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
      debugPrint('Send text Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Failed to send message'};
    } catch (e) {
      debugPrint('Send text error: $e');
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
          debugPrint('Ignored internal SDK bool parsing bug on createFile');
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
        messageType: 'image',
        messageText: 'Photo',
        mediaUrl: imageUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        isRead: false,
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
          debugPrint('Ignored internal SDK bool parsing bug on createDocument');
        } else {
          rethrow;
        }
      }

      _updateLastMessage(chatId: chatId, message: '📷 Photo', timestamp: timestamp);
      _recordMediaFile(userPhone: senderPhone, fileType: 'image', fileUrl: imageUrl, chatId: chatId, fileName: 'Photo');

      return {'success': true, 'message': messageData, 'mediaUrl': imageUrl};
    } on AppwriteException catch (e) {
      debugPrint('Send image Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Failed to send image'};
    } catch (e) {
      debugPrint('Send image error: $e');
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
          debugPrint('Ignored internal SDK bool parsing bug on createFile for Video');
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
        messageType: 'video',
        messageText: 'Video',
        mediaUrl: videoUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        isRead: false,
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
      debugPrint('Send video Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Failed to send video'};
    } catch (e) {
      debugPrint('Send video error: $e');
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
          debugPrint('Ignored internal SDK bool parsing bug on createFile for Document');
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
        messageType: 'document',
        messageText: fileName,
        mediaUrl: documentUrl,
        mediaFileId: fileId,
        timestamp: timestamp,
        isRead: false,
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
      debugPrint('Send document Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Failed to send document'};
    } catch (e) {
      debugPrint('Send document error: $e');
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
        debugPrint('Update last message error: $e');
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
    final mediaFile = MediaFileModel(
      mediaId: mediaId,
      userPhone: userPhone,
      fileType: fileType,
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
        debugPrint('Record media file error: $e');
      }
    });
  }

  // Get messages for a chat
  Future<List<MessageModel>> getMessages(String chatId) async {
    try {
      debugPrint('Fetching messages for chatId: $chatId');
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        queries: [
          Query.equal('chat_id', chatId),
          Query.orderDesc('timestamp'),
          Query.limit(100),
        ],
      );

      final messages = result.documents
          .map((doc) => MessageModel.fromMap(doc.data))
          .toList();

      debugPrint('Loaded ${messages.length} messages');
      return messages;
    } on AppwriteException catch (e) {
      debugPrint('Get messages Appwrite Error: ${e.message} (Code: ${e.code})');
      return [];
    } catch (e) {
      debugPrint('Get messages error: $e');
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
      debugPrint('Get user chats Appwrite Error: ${e.message} (Code: ${e.code})');
      return [];
    } catch (e) {
      debugPrint('Get user chats error: $e');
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
      debugPrint('Get media files Appwrite Error: ${e.message} (Code: ${e.code})');
      return [];
    } catch (e) {
      debugPrint('Get media files error: $e');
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
          debugPrint('Error fetching media for chat $chatId: $e');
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
      debugPrint('Get media messages Appwrite Error: ${e.message} (Code: ${e.code})');
      return [];
    } catch (e) {
      debugPrint('Get media messages error: $e');
      return [];
    }
  }

  // Convert message to MediaFileModel for unified display
  MediaFileModel _messageToMediaFile(MessageModel message) {
    String fileType = 'document';
    if (message.isImage) fileType = 'image';
    else if (message.isVideo) fileType = 'video';
    else if (message.isDocument) fileType = 'document';

    return MediaFileModel(
      mediaId: message.messageId,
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
      debugPrint('Get all media files error: $e');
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
      debugPrint('Get media files for chat Appwrite Error: ${e.message} (Code: ${e.code})');
      return [];
    } catch (e) {
      debugPrint('Get media files for chat error: $e');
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
        data: {'is_read': true},
      );
    } catch (e) {
      debugPrint('Mark as read error: $e');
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
      debugPrint('Delete message error: $e');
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

      Map<String, dynamic> reactions = {};
      final rawReactions = messageDoc.data['reactions'];
      if (rawReactions is String && rawReactions.isNotEmpty) {
        try {
          reactions = Map<String, dynamic>.from(jsonDecode(rawReactions));
        } catch (_) {}
      } else if (rawReactions is Map) {
        reactions = Map<String, dynamic>.from(rawReactions);
      }

      if (emoji == null) {
        reactions.remove(userPhone);
      } else {
        reactions[userPhone] = emoji;
      }

      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.messagesCollectionId,
        documentId: messageId,
        data: {'reactions': jsonEncode(reactions)},
      );
    } catch (e) {
      debugPrint('Update reaction error: $e');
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
      debugPrint('Update presence error: $e');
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
        debugPrint('Set typing status error: ${e.message}');
      }
    } catch (e) {
      debugPrint('Set typing status error: $e');
    }
  }
}
