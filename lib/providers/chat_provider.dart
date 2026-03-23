import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/media_file_model.dart';
import '../models/user_model.dart';
import '../services/chat_service.dart';
import '../services/contact_service.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  final ContactService _contactService = ContactService();

  List<ChatModel> _chats = [];
  List<MessageModel> _messages = [];
  List<MessageModel> _allMessages = []; // All messages for File Manager
  List<Contact> _contacts = [];
  List<Contact> _registeredContacts = [];
  List<MediaFileModel> _mediaFiles = [];
  ChatModel? _currentChat;

  bool _isChatsLoading = false;
  bool _isContactsLoading = false;
  bool _isMediaLoading = false;
  bool _isMessagesLoading = false;
  bool _isSendingMedia = false;

  String? _errorMessage;

  StreamSubscription<dynamic>? _chatRealtimeSubscription;
  StreamSubscription<dynamic>? _messageRealtimeSubscription;

  // Track typing status locally
  final Map<String, List<String>> _typingUsersMap = {};

  Map<String, List<String>> get typingUsersMap => _typingUsersMap;
  List<ChatModel> get chats => _chats;
  List<MessageModel> get messages => _messages;
  List<MessageModel> get allMessages => _allMessages; // For File Manager links tab
  List<Contact> get contacts => _contacts;
  List<Contact> get registeredContacts => _registeredContacts;
  List<Contact> get unregisteredContacts => _contacts
      .where((c) => !_registeredContacts.any((rc) => rc.phoneNumber == c.phoneNumber))
      .toList();
  ChatModel? get currentChat => _currentChat;
  List<MediaFileModel> get mediaFiles => _mediaFiles;

  bool get isChatsLoading => _isChatsLoading;
  bool get isContactsLoading => _isContactsLoading;
  bool get isMediaLoading => _isMediaLoading;
  bool get isMessagesLoading => _isMessagesLoading;
  bool get isSendingMedia => _isSendingMedia;
  bool get isLoading =>
      _isChatsLoading || _isContactsLoading || _isMediaLoading || _isMessagesLoading;
  String? get errorMessage => _errorMessage;

  // Load user chats
  Future<void> loadChats(String userPhone) async {
    _isChatsLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _chats = await _chatService
          .getUserChats(userPhone)
          .timeout(const Duration(seconds: 20));
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to load chats. Check your connection.';
      debugPrint('Load chats error: $e');
    } finally {
      _isChatsLoading = false;
      notifyListeners();
    }
  }

  // Load contacts
  Future<void> loadContacts() async {
    _isContactsLoading = true;
    notifyListeners();

    try {
      final allContacts = await _contactService.getDeviceContacts();
      _contacts = allContacts;
      notifyListeners(); // Show device contacts immediately

      final registered = await _contactService.getRegisteredContacts(allContacts);
      _registeredContacts = registered;
    } catch (e) {
      debugPrint('Load contacts error: $e');
    } finally {
      _isContactsLoading = false;
      notifyListeners();
    }
  }

  // Get or create chat
  Future<ChatModel?> getOrCreateChat({
    required String userPhone,
    required String otherPhone,
  }) async {
    try {
      _currentChat = await _chatService.getOrCreateChat(
        userPhone: userPhone,
        otherPhone: otherPhone,
      );
      notifyListeners();
      return _currentChat;
    } catch (e) {
      debugPrint('Get or create chat error: $e');
      return null;
    }
  }

  // Load messages for a chat
  Future<void> loadMessages(String chatId) async {
    _isMessagesLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _messages = await _chatService
          .getMessages(chatId)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      _errorMessage = 'Failed to load messages.';
      debugPrint('Load messages error: $e');
    } finally {
      _isMessagesLoading = false;
      notifyListeners();
    }
  }

  // Load media files
  Future<void> loadMediaFiles(String userPhone) async {
    _isMediaLoading = true;
    notifyListeners();

    try {
      // Use getAllMediaFiles to get both sent and received media
      _mediaFiles = await _chatService.getAllMediaFiles(userPhone);
    } catch (e) {
      debugPrint('Load media error: $e');
    } finally {
      _isMediaLoading = false;
      notifyListeners();
    }
  }

  // Load all messages from all chats (for File Manager links tab)
  Future<void> loadAllMessages(String userPhone) async {
    try {
      final allMessages = <MessageModel>[];
      
      for (final chat in _chats) {
        try {
          final messages = await _chatService.getMessages(chat.chatId);
          allMessages.addAll(messages);
        } catch (e) {
          debugPrint('Error loading messages for chat ${chat.chatId}: $e');
        }
      }
      
      // Sort by timestamp descending
      allMessages.sort((a, b) {
        final aTime = a.timestamp ?? DateTime(2000);
        final bTime = b.timestamp ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });
      
      _allMessages = allMessages;
      notifyListeners();
    } catch (e) {
      debugPrint('Load all messages error: $e');
    }
  }

  // Send text message
  Future<bool> sendTextMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String message,
  }) async {
    try {
      final result = await _chatService.sendTextMessage(
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        message: message,
      );

      if (result['success'] == true) {
        final newMessage = result['message'] as MessageModel;
        // Check for duplicate before inserting
        if (!_messages.any((m) => m.messageId == newMessage.messageId)) {
          _messages.insert(0, newMessage);
        }
        await _updateChatInList(chatId);
        notifyListeners();
        return true;
      }
      _errorMessage = result['error']?.toString();
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Send image message
  Future<bool> sendImageMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String imagePath,
  }) async {
    _isSendingMedia = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _chatService.sendImageMessage(
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        imagePath: imagePath,
      );

      if (result['success'] == true) {
        final newMessage = result['message'] as MessageModel;
        if (!_messages.any((m) => m.messageId == newMessage.messageId)) {
          _messages.insert(0, newMessage);
        }
        await _updateChatInList(chatId);
        return true;
      }
      _errorMessage = result['error']?.toString() ?? 'Failed to send image';
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSendingMedia = false;
      notifyListeners();
    }
  }

  // Send video message
  Future<bool> sendVideoMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String videoPath,
  }) async {
    _isSendingMedia = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _chatService.sendVideoMessage(
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        videoPath: videoPath,
      );

      if (result['success'] == true) {
        final newMessage = result['message'] as MessageModel;
        if (!_messages.any((m) => m.messageId == newMessage.messageId)) {
          _messages.insert(0, newMessage);
        }
        await _updateChatInList(chatId);
        return true;
      }
      _errorMessage = result['error']?.toString() ?? 'Failed to send video';
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSendingMedia = false;
      notifyListeners();
    }
  }

  // Send document message
  Future<bool> sendDocumentMessage({
    required String chatId,
    required String senderPhone,
    required String receiverPhone,
    required String documentPath,
    required String fileName,
  }) async {
    _isSendingMedia = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _chatService.sendDocumentMessage(
        chatId: chatId,
        senderPhone: senderPhone,
        receiverPhone: receiverPhone,
        documentPath: documentPath,
        fileName: fileName,
      );

      if (result['success'] == true) {
        final newMessage = result['message'] as MessageModel;
        if (!_messages.any((m) => m.messageId == newMessage.messageId)) {
          _messages.insert(0, newMessage);
        }
        await _updateChatInList(chatId);
        return true;
      }
      _errorMessage = result['error']?.toString() ?? 'Failed to send document';
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isSendingMedia = false;
      notifyListeners();
    }
  }

  Future<void> _updateChatInList(String chatId) async {
    try {
      final chat = await _chatService.getChat(chatId);
      final index = _chats.indexWhere((c) => c.chatId == chatId);
      if (index >= 0) _chats.removeAt(index);
      if (chat != null) _chats.insert(0, chat);
      notifyListeners();
    } catch (e) {
      debugPrint('Update chat list error: $e');
    }
  }

  // Update message reaction
  Future<void> updateMessageReaction({
    required String messageId,
    required String userPhone,
    String? emoji,
  }) async {
    await _chatService.updateMessageReaction(
      messageId: messageId,
      userPhone: userPhone,
      emoji: emoji,
    );
  }

  // Set typing status
  Future<void> setTypingStatus({
    required String chatId,
    required String userPhone,
    required bool isTyping,
  }) async {
    await _chatService.setTypingStatus(
      chatId: chatId,
      userPhone: userPhone,
      isTyping: isTyping,
    );
  }

  // Update presence
  Future<void> updateUserPresence(String userPhone, bool isOnline) async {
    await _chatService.updateUserPresence(userPhone, isOnline);
  }

  // Subscribe to updates for the user's chat list (global realtime)
  void initGlobalRealtime(String userPhone) {
    _chatRealtimeSubscription?.cancel();

    final subscription = _chatService.subscribeToUserChats();

    _chatRealtimeSubscription = subscription.stream.listen((event) {
      try {
        final chatData = event.payload;
        final updatedChat = ChatModel.fromMap(chatData);

        // Security: only process if current user is a participant
        if (updatedChat.participants.contains(userPhone)) {
          final index = _chats.indexWhere((c) => c.chatId == updatedChat.chatId);
          if (index >= 0) {
            _chats.removeAt(index);
          }
          _chats.insert(0, updatedChat);
          _typingUsersMap[updatedChat.chatId] = updatedChat.typingUsers ?? [];
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Global Realtime parse error: $e');
      }
    }, onError: (error) => debugPrint('Global Realtime Error: $error'));
  }

  // Subscribe to realtime messages for a specific chat
  void subscribeToMessages(String chatId) {
    _messageRealtimeSubscription?.cancel();

    final subscription = _chatService.subscribeToMessages();

    _messageRealtimeSubscription = subscription.stream.listen(
      (event) {
        try {
          final messageData = event.payload;
          final message = MessageModel.fromMap(messageData);

          if (message.chatId == chatId) {
            final isCreate = event.events.any((e) => e.endsWith('.create'));
            final isUpdate = event.events.any((e) => e.endsWith('.update'));

            if (isCreate) {
              final exists = _messages.any((m) => m.messageId == message.messageId);
              if (!exists) {
                _messages.insert(0, message);
                notifyListeners();
              }
            } else if (isUpdate) {
              final index = _messages.indexWhere((m) => m.messageId == message.messageId);
              if (index >= 0) {
                _messages[index] = message;
                notifyListeners();
              }
            }
          }
        } catch (e) {
          debugPrint('Message realtime parse error: $e');
        }
      },
      onError: (error) => debugPrint('Realtime error: $error'),
    );
  }

  // Clear current chat
  void clearCurrentChat() {
    _currentChat = null;
    _messages = [];
    _errorMessage = null;
    _messageRealtimeSubscription?.cancel();
    notifyListeners();
  }

  // Get user profile by phone
  Future<UserModel?> getUserProfile(String phoneNumber) async {
    final result = await _contactService.checkIfRegistered(phoneNumber);
    return result['profile'] as UserModel?;
  }

  @override
  void dispose() {
    _chatRealtimeSubscription?.cancel();
    _messageRealtimeSubscription?.cancel();
    super.dispose();
  }
}
