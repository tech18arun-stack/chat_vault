import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/chat_model.dart';
import '../../models/message_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/chat_bubble.dart';

class ConversationScreen extends StatefulWidget {
  final ChatModel chat;

  const ConversationScreen({
    super.key,
    required this.chat,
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
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final authProvider = context.read<AuthProvider>();
      final chatProvider = context.read<ChatProvider>();
      final myPhone = authProvider.userProfile?.phoneNumber ?? '';
      if (chatProvider.hasMoreMessages && !chatProvider.isMessagesLoading) {
        chatProvider.loadMoreMessages(widget.chat.chatId, myPhone);
      }
    }
  }

  void _loadMessages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      final chatProvider = context.read<ChatProvider>();
      final myPhone = authProvider.userProfile?.phoneNumber ?? '';
      chatProvider.loadMessages(widget.chat.chatId, myPhone);
      chatProvider.subscribeToMessages(widget.chat.chatId, myPhone);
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
        chatId: widget.chat.chatId,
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
      chatId: widget.chat.chatId,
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
      chatId: widget.chat.chatId,
      senderPhone: myPhone,
      receiverPhone: widget.chat.getOtherParticipant(myPhone) ?? '',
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
      chatId: widget.chat.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.chat.getOtherParticipant(authProvider.userProfile?.phoneNumber ?? '') ?? '',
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
      chatId: widget.chat.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.chat.getOtherParticipant(authProvider.userProfile?.phoneNumber ?? '') ?? '',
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
      chatId: widget.chat.chatId,
      senderPhone: authProvider.userProfile?.phoneNumber ?? '',
      receiverPhone: widget.chat.getOtherParticipant(authProvider.userProfile?.phoneNumber ?? '') ?? '',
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
  
  void _showSummarizeDialog() async {
    final chatProvider = context.read<ChatProvider>();
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    
    final summary = await chatProvider.summarizeCurrentChat();
    
    if (mounted) Navigator.pop(context); // Close loading
    
    if (summary == null || summary.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not summarize conversation. Try again later.')),
        );
      }
      return;
    }
    
    if (mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.auto_awesome, color: Colors.blue),
              const SizedBox(width: 10),
              Text('Chat Summary', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
            ],
          ),
          content: Text(
            summary,
            style: GoogleFonts.inter(fontSize: 14, height: 1.5),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Share.share(summary);
              },
              child: const Text('Share'),
            ),
          ],
        ),
      );
    }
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
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: GestureDetector(
          onTap: () {},
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                backgroundImage: widget.chat.isGroup && widget.chat.groupImage != null 
                    ? NetworkImage(widget.chat.groupImage!) as ImageProvider 
                    : null,
                child: !widget.chat.isGroup || widget.chat.groupImage == null 
                    ? Icon(widget.chat.isGroup ? Icons.groups_rounded : Icons.person_rounded, 
                           size: 20, color: AppTheme.primaryColor)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.chat.isGroup ? (widget.chat.groupName ?? 'Group') : 'Chat',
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
                        final typingList = chatProvider.typingUsersMap[widget.chat.chatId] ?? [];
                        final otherPhone = widget.chat.getOtherParticipant(myPhone) ?? '';
                        final isOtherTyping = typingList.contains(otherPhone);
                        return Text(
                          isOtherTyping ? 'typing...' : (widget.chat.isGroup ? '${widget.chat.participants.length} members' : otherPhone),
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
            icon: const Icon(Icons.summarize_rounded),
            tooltip: 'Summarize chat',
            onPressed: () => _showSummarizeDialog(),
          ),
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
      body: Stack(
        children: [
          // Wallpaper
          Positioned.fill(
            child: Opacity(
              opacity: isDark ? 0.05 : 0.08,
              child: Image.file(
                File('C:\\Users\\tech1\\.gemini\\antigravity\\brain\\b2de3faf-d92a-46c0-a595-7cfa87072a7a\\chat_wallpaper_pattern_1778228329945.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Column(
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
                          'Say hi to ${widget.chat.isGroup ? widget.chat.groupName : 'your contact'}! 👋',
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
                  itemCount: chatProvider.messages.length + 1,
                  itemBuilder: (context, index) {
                    if (index == chatProvider.messages.length) {
                      return _buildEncryptionBanner(isDark);
                    }
                    final message = chatProvider.messages[index];
                    final isMe = message.senderPhone == myPhone;
                    return ChatBubble(
                      message: message,
                      isMe: isMe,
                      senderName: isMe ? 'Me' : (widget.chat.isGroup ? 'Participant' : 'Other'),
                      onLongPress: () => _showMessageOptions(message),
                    );
                  },
                );
              },
            ),
          ),

          // Smart Replies
          Consumer<ChatProvider>(
            builder: (context, chatProvider, _) {
              if (chatProvider.smartReplies.isEmpty) return const SizedBox.shrink();
              return _buildSmartReplies(chatProvider.smartReplies, isDark);
            },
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
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      decoration: BoxDecoration(
        color: Colors.transparent,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Attachment toggle
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    _showAttachments ? Icons.close_rounded : Icons.add_rounded,
                    key: ValueKey(_showAttachments),
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _showAttachments = !_showAttachments;
                    if (_showAttachments) _focusNode.unfocus();
                  });
                },
              ),
            ),
            const SizedBox(width: 8),

            // Text input
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _messageController,
                  focusNode: _focusNode,
                  onTap: () => setState(() => _showAttachments = false),
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.inter(fontSize: 15, color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: GoogleFonts.inter(color: Colors.grey[500], fontSize: 15),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.auto_awesome_rounded, color: AppTheme.accentColor, size: 20),
                      onPressed: () {
                        // Manually trigger AI summary or smart replies
                        _showSummarizeDialog();
                      },
                      tooltip: 'AI Assistant',
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _messageController,
              builder: (context, value, _) {
                final hasText = value.text.trim().isNotEmpty;
                return GestureDetector(
                  onTap: hasText ? _sendTextMessage : null,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: hasText ? AppTheme.primaryColor : (isDark ? AppTheme.darkCard : Colors.grey[300]),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      color: hasText ? Colors.white : Colors.grey[600],
                      size: 22,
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

  Widget _buildSmartReplies(List<String> replies, bool isDark) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: replies.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(
                replies[index],
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: AppTheme.primaryColor,
              elevation: 2,
              pressElevation: 4,
              shadowColor: AppTheme.primaryColor.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              onPressed: () {
                _messageController.text = replies[index];
                _sendTextMessage();
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEncryptionBanner(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.yellow[900]!.withValues(alpha: 0.2) : Colors.yellow[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.yellow[700]!.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 16, color: Colors.yellow[800]),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Messages are end-to-end encrypted. No one outside of this chat can read them.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: isDark ? Colors.yellow[200] : Colors.yellow[900],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
