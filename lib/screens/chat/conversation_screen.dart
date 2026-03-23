import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/message_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chat_bubble.dart';

class ConversationScreen extends StatefulWidget {
  final String chatId;
  final String otherPhone;
  final String otherName;

  const ConversationScreen({
    super.key,
    required this.chatId,
    required this.otherPhone,
    required this.otherName,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  bool _showAttachments = false;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _messageController.addListener(_onTextChanged);
  }

  void _loadMessages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chatProvider = context.read<ChatProvider>();
      chatProvider.loadMessages(widget.chatId);
      chatProvider.subscribeToMessages(widget.chatId);
    });
  }

  void _onTextChanged() {
    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();
    final phone = authProvider.userProfile?.phoneNumber ?? '';
    final isNowTyping = _messageController.text.isNotEmpty;

    if (isNowTyping != _isTyping) {
      _isTyping = isNowTyping;
      chatProvider.setTypingStatus(
        chatId: widget.chatId,
        userPhone: phone,
        isTyping: _isTyping,
      );
    }
  }

  @override
  void dispose() {
    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();
    final phone = authProvider.userProfile?.phoneNumber ?? '';
    // Stop typing when leaving
    chatProvider.setTypingStatus(
      chatId: widget.chatId,
      userPhone: phone,
      isTyping: false,
    );
    chatProvider.clearCurrentChat();
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _sendTextMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() => _isTyping = false);

    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();
    final myPhone = authProvider.userProfile?.phoneNumber ?? '';

    await chatProvider.sendTextMessage(
      chatId: widget.chatId,
      senderPhone: myPhone,
      receiverPhone: widget.otherPhone,
      message: text,
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _showAttachments = false);
    final picker = ImagePicker();
    final xFile = await picker.pickImage(source: source, imageQuality: 75);
    if (xFile == null || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();

    final success = await chatProvider.sendImageMessage(
      chatId: widget.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.otherPhone,
      imagePath: xFile.path,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(chatProvider.errorMessage ?? 'Failed to send image'),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickVideo() async {
    setState(() => _showAttachments = false);
    final picker = ImagePicker();
    final xFile = await picker.pickVideo(source: ImageSource.gallery);
    if (xFile == null || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();

    final success = await chatProvider.sendVideoMessage(
      chatId: widget.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.otherPhone,
      videoPath: xFile.path,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(chatProvider.errorMessage ?? 'Failed to send video'),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickDocument() async {
    setState(() => _showAttachments = false);
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty || !mounted) return;

    final file = result.files.first;
    if (file.path == null) return;

    final authProvider = context.read<AuthProvider>();
    final chatProvider = context.read<ChatProvider>();

    final success = await chatProvider.sendDocumentMessage(
      chatId: widget.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.otherPhone,
      documentPath: file.path!,
      fileName: file.name,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(chatProvider.errorMessage ?? 'Failed to send document'),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showMessageOptions(MessageModel message) {
    final myPhone = context.read<AuthProvider>().userProfile?.phoneNumber ?? '';
    final isMe = message.senderPhone == myPhone;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkCard
              : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // Reactions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['❤️', '👍', '😂', '😮', '😢', '🙏'].map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      context.read<ChatProvider>().updateMessageReaction(
                            messageId: message.messageId ?? '',
                            userPhone: myPhone,
                            emoji: emoji,
                          );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(),
            if (message.isText)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy text'),
                onTap: () {
                  Navigator.pop(context);
                  // Text selection handles copy now
                },
              )
            else if (message.mediaUrl != null && message.mediaUrl!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.share_rounded),
                title: const Text('Share media'),
                onTap: () {
                  Navigator.pop(context);
                  Share.share(
                    'Check out this file on ChatVault: ${message.mediaUrl}',
                  );
                },
              ),
            if (isMe)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                title: const Text('Delete message', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  context.read<ChatProvider>(); // delete message not implemented
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authProvider = context.watch<AuthProvider>();
    final myPhone = authProvider.userProfile?.phoneNumber ?? '';

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B141A) : const Color(0xFFEFE7DE),
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
        leadingWidth: 32,
        title: GestureDetector(
          onTap: () {
            // Could show contact profile
          },
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryColor.withOpacity(0.2),
                child: Text(
                  widget.otherName.isNotEmpty ? widget.otherName[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.otherName,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Consumer<ChatProvider>(
                      builder: (context, chatProvider, _) {
                        final typingList = chatProvider.typingUsersMap[widget.chatId] ?? [];
                        final isOtherTyping = typingList.contains(widget.otherPhone);
                        return Text(
                          isOtherTyping ? 'typing...' : widget.otherPhone,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isOtherTyping
                                ? AppTheme.primaryColor
                                : isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.video_call_rounded),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Video call coming soon!')),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.call_rounded),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Voice call coming soon!')),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: Consumer<ChatProvider>(
              builder: (context, chatProvider, _) {
                if (chatProvider.isMessagesLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (chatProvider.messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 64, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: GoogleFonts.inter(
                            color: Colors.grey[500],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Say hi to ${widget.otherName}! 👋',
                          style: GoogleFonts.inter(
                            color: Colors.grey[400],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                  itemCount: chatProvider.messages.length,
                  itemBuilder: (context, index) {
                    final message = chatProvider.messages[index];
                    final isMe = message.senderPhone == myPhone;
                    return ChatBubble(
                      message: message,
                      isMe: isMe,
                      senderName: isMe ? 'Me' : widget.otherName,
                      onLongPress: () => _showMessageOptions(message),
                    );
                  },
                );
              },
            ),
          ),

          // Sending media indicator
          Consumer<ChatProvider>(
            builder: (context, chatProvider, _) {
              if (!chatProvider.isSendingMedia) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: isDark ? AppTheme.darkSurface : Colors.white,
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Sending file...',
                      style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              );
            },
          ),

          // Attachment sheet
          if (_showAttachments) _buildAttachmentSheet(isDark),

          // Input area
          _buildInputArea(isDark, myPhone),
        ],
      ),
    );
  }

  Widget _buildAttachmentSheet(bool isDark) {
    final options = [
      {'icon': Icons.photo_library_rounded, 'label': 'Gallery', 'color': Colors.pink, 'action': () => _pickImage(ImageSource.gallery)},
      {'icon': Icons.camera_alt_rounded, 'label': 'Camera', 'color': Colors.red, 'action': () => _pickImage(ImageSource.camera)},
      {'icon': Icons.videocam_rounded, 'label': 'Video', 'color': Colors.purple, 'action': _pickVideo},
      {'icon': Icons.description_rounded, 'label': 'Document', 'color': Colors.blue, 'action': _pickDocument},
    ];

    return Container(
      color: isDark ? AppTheme.darkSurface : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: options.map((opt) {
          final color = opt['color'] as MaterialColor;
          return GestureDetector(
            onTap: opt['action'] as VoidCallback,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color[50],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(opt['icon'] as IconData, color: color[700], size: 24),
                ),
                const SizedBox(height: 6),
                Text(
                  opt['label'] as String,
                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInputArea(bool isDark, String myPhone) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Attachment toggle
            IconButton(
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  _showAttachments ? Icons.close_rounded : Icons.attach_file_rounded,
                  key: ValueKey(_showAttachments),
                  color: Colors.grey[600],
                  size: 22,
                ),
              ),
              onPressed: () {
                setState(() {
                  _showAttachments = !_showAttachments;
                  if (_showAttachments) _focusNode.unfocus();
                });
              },
            ),

            // Text input
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  onTap: () => setState(() => _showAttachments = false),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.inter(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: GoogleFonts.inter(color: Colors.grey[500], fontSize: 15),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send / emoji
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _messageController,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                return GestureDetector(
                  onTap: hasText ? _sendTextMessage : null,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: hasText ? AppTheme.primaryColor : Colors.grey[300],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasText ? Icons.send_rounded : Icons.mic_rounded,
                      color: hasText ? Colors.white : Colors.grey[600],
                      size: 20,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
