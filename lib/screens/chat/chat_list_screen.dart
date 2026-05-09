import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/status_provider.dart';
import '../../services/status_service.dart';
import '../../models/chat_model.dart';
import '../../services/contact_service.dart';
import '../../constants/app_constants.dart';
import '../../theme/app_theme.dart';
import '../contacts/contacts_screen.dart';
import '../files/file_manager_screen.dart';
import '../profile/profile_screen.dart';
import 'conversation_screen.dart';
import 'status_viewer_screen.dart';
import '../ai/ai_assistant_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  final _searchController = TextEditingController();

  final List<Widget> _screens = const [
    _ChatsTab(),
    _StatusTab(),
    FileManagerScreen(),
    AIAssistantScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = context.read<AuthProvider>();
      final chatProvider = context.read<ChatProvider>();
      final statusProvider = context.read<StatusProvider>();

      if (authProvider.userProfile != null) {
        final phone = authProvider.userProfile!.phoneNumber;
        
        // Load chats first
        await chatProvider.loadChats(phone);
        
        // Sync contacts in background
        chatProvider.loadContacts();
        
        // Initialize realtime listeners
        chatProvider.initGlobalRealtime(phone);
        
        // Load statuses
        statusProvider.loadActiveStatuses();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh contacts when navigating back to this screen
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoggedIn) {
      final chatProvider = context.read<ChatProvider>();
      // Only reload if contacts are empty
      if (chatProvider.contacts.isEmpty) {
        chatProvider.loadContacts();
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) => setState(() => _selectedIndex = index),
          elevation: 0,
          height: 64,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Chats',
            ),
            NavigationDestination(
              icon: Icon(Icons.circle_outlined),
              selectedIcon: Icon(Icons.circle),
              label: 'Status',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder_rounded),
              label: 'Files',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'AI',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// === Chats Tab ===
class _ChatsTab extends StatefulWidget {
  const _ChatsTab();

  @override
  State<_ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<_ChatsTab> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSearch = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
        elevation: 0,
        title: _showSearch
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                style: GoogleFonts.inter(fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Search chats...',
                  border: InputBorder.none,
                  hintStyle: GoogleFonts.inter(
                    color: Colors.grey[500],
                    fontSize: 15,
                  ),
                ),
              )
            : Text(
                'ChatVault',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF111B21),
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search_rounded,
                color: isDark ? Colors.white : const Color(0xFF111B21)),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded,
                color: isDark ? Colors.white : const Color(0xFF111B21)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (value) {
              if (value == 'settings') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              } 
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 20),
                    SizedBox(width: 12),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer2<ChatProvider, StatusProvider>(
        builder: (context, chatProvider, statusProvider, _) {
          final filteredChats = _searchQuery.isEmpty
              ? chatProvider.chats
              : chatProvider.chats.where((chat) {
                  final otherPhone = chat.getOtherParticipant(
                    authProvider.userProfile?.phoneNumber ?? '',
                  );
                  return (otherPhone ?? '').toLowerCase().contains(_searchQuery);
                }).toList();

          return CustomScrollView(
            slivers: [
              // Status bar
              if (statusProvider.activeStatuses.isNotEmpty || !_showSearch)
                SliverToBoxAdapter(
                  child: _StatusBarWidget(
                    statuses: statusProvider.activeStatuses,
                    currentUserPhone: authProvider.userProfile?.phoneNumber ?? '',
                  ),
                ),

              // Loading indicator
              if (chatProvider.isChatsLoading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              // Error
              else if (chatProvider.errorMessage != null && chatProvider.chats.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          chatProvider.errorMessage!,
                          style: GoogleFonts.inter(color: Colors.grey[600]),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton.icon(
                          onPressed: () {
                            final phone = authProvider.userProfile?.phoneNumber ?? '';
                            if (phone.isNotEmpty) {
                              chatProvider.loadChats(phone);
                            }
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              // Empty state
              else if (filteredChats.isEmpty)
                SliverFillRemaining(
                  child: _EmptyChatsWidget(searchQuery: _searchQuery),
                )
              // Chat list
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _ChatTile(
                      chat: filteredChats[index],
                      currentUserPhone: authProvider.userProfile?.phoneNumber ?? '',
                    ),
                    childCount: filteredChats.length,
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ContactsScreen()),
          );
        },
        child: const Icon(Icons.chat_rounded),
      ),
    );
  }
}

// Status upload & display bar
class _StatusBarWidget extends StatelessWidget {
  final List statuses;
  final String currentUserPhone;

  const _StatusBarWidget({required this.statuses, required this.currentUserPhone});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final grouped = <String, List>{};

    for (final s in statuses) {
      grouped.putIfAbsent(s.userPhone, () => []).add(s);
    }

    return Container(
      height: 96,
      color: isDark ? AppTheme.darkSurface : Colors.white,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          // My status / upload button
          _StatusItem(
            isMe: true,
            phone: currentUserPhone,
            statuses: grouped[currentUserPhone] ?? [],
          ),
          // Others' statuses
          ...grouped.entries
              .where((e) => e.key != currentUserPhone)
              .map((e) => _StatusItem(
                    isMe: false,
                    phone: e.key,
                    statuses: e.value,
                  )),
        ],
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  final bool isMe;
  final String phone;
  final List statuses;

  const _StatusItem({
    required this.isMe,
    required this.phone,
    required this.statuses,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasStatus = statuses.isNotEmpty;
    final chatProvider = context.watch<ChatProvider>();

    // Get contact info with profile image
    final contact = chatProvider.registeredContacts.firstWhere(
      (c) => c.phoneNumber == phone,
      orElse: () => Contact(name: phone, phoneNumber: phone, isRegistered: false),
    );

    final profileImage = contact.userProfile?.profileImage;
    final displayName = isMe ? 'My Status' : (contact.name.isNotEmpty ? contact.name : phone);

    return GestureDetector(
      onTap: () {
        if (isMe) {
          _showTextStatusDialog(context, phone);
        } else if (hasStatus) {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => StatusViewerScreen(
                statuses: List.from(statuses),
                userName: contact.name.isNotEmpty ? contact.name : (phone.isNotEmpty ? phone : 'Unknown'),
              ),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 300),
            ),
          );
        }
      },
      child: Container(
        width: 68,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: hasStatus
                        ? const LinearGradient(
                            colors: [Color(0xFF00A884), Color(0xFF25D366)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: hasStatus ? null : Colors.grey[300],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isDark ? AppTheme.darkSurface : Colors.white,
                    ),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                      child: profileImage != null
                          ? ClipOval(
                              child: CachedNetworkImage(
                                imageUrl: profileImage,
                                httpHeaders: AppConstants.appwriteHeaders,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Text(
                                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                                errorWidget: (context, url, error) => Text(
                                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                                  style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                              style: const TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                    ),
                  ),
                ),
                if (isMe)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? AppTheme.darkSurface : Colors.white,
                          width: 2,
                        ),
                      ),
                      child: const Icon(Icons.add, size: 14, color: Colors.white),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              displayName,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.grey[300] : Colors.grey[800],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

}

void _showTextStatusDialog(BuildContext context, String userPhone) {
  final controller = TextEditingController();
  bool isUploading = false;
  
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Post Text Status', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
          content: isUploading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Posting status...',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                )
              : TextField(
                  controller: controller,
                  maxLines: 4,
                  maxLength: 700,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: "What's on your mind?",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
          actions: [
            if (!isUploading) ...[
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final text = controller.text.trim();
                  if (text.isEmpty) return;

                  setDialogState(() => isUploading = true);

                  final statusProvider = context.read<StatusProvider>();
                  final result = await statusProvider.uploadTextStatus(
                    userPhone: userPhone,
                    text: text,
                  );

                  if (context.mounted) {
                    Navigator.pop(ctx); // Close dialog

                    if (result.success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('✅ Status posted!'),
                          backgroundColor: AppTheme.primaryColor,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                    } else {
                      String userMessage = _getUploadErrorMessage(result.code);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('❌ $userMessage'),
                          backgroundColor: Colors.red[700],
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          margin: const EdgeInsets.all(16),
                        ),
                      );
                    }
                  }
                },
                child: const Text('Post'),
              ),
            ],
          ],
        );
      },
    ),
  );
}

String _getUploadErrorMessage(StatusUploadCode code) {
  switch (code) {
    case StatusUploadCode.permissionDenied: return 'Permission denied. Check settings.';
    case StatusUploadCode.networkError: return 'Network error. Try again.';
    case StatusUploadCode.fileTooLarge: return 'File is too large.';
    case StatusUploadCode.invalidFileType: return 'Invalid file type.';
    default: return 'Failed to post status.';
  }
}

// Status Tab
class _StatusTab extends StatelessWidget {
  const _StatusTab();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authProvider = context.watch<AuthProvider>();
    final statusProvider = context.watch<StatusProvider>();

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
        title: Text('Status',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 20)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => statusProvider.loadActiveStatuses(),
          ),
        ],
      ),
      body: statusProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : statusProvider.activeStatuses.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.circle_outlined, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text('No statuses yet',
                          style: GoogleFonts.inter(color: Colors.grey[500], fontSize: 16)),
                      const SizedBox(height: 8),
                      Text('Tap + to share your first status',
                          style: GoogleFonts.inter(color: Colors.grey[400], fontSize: 13)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: statusProvider.activeStatuses.length,
                  itemBuilder: (context, index) {
                    final status = statusProvider.activeStatuses[index];
                    final chatProvider = context.watch<ChatProvider>();
                    
                    // Get contact info with profile image
                    final contact = chatProvider.registeredContacts.firstWhere(
                      (c) => c.phoneNumber == status.userPhone,
                      orElse: () => Contact(name: status.userPhone, phoneNumber: status.userPhone, isRegistered: false),
                    );
                    
                    final profileImage = contact.userProfile?.profileImage;
                    final displayName = contact.name.isNotEmpty ? contact.name : status.userPhone;

                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00A884), Color(0xFF25D366)],
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                          child: profileImage != null
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: profileImage,
                                    httpHeaders: AppConstants.appwriteHeaders,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Text(
                                      displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                                      style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700),
                                    ),
                                    errorWidget: (context, url, error) => Text(
                                      displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                                      style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                )
                              : Text(
                                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                                  style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w700),
                                ),
                        ),
                      ),
                      title: Text(displayName,
                          style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        status.caption ?? status.mediaType.name.toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 13),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            pageBuilder: (context, animation, secondaryAnimation) => StatusViewerScreen(
                              statuses: [status],
                              userName: status.userPhone,
                            ),
                            transitionsBuilder: (context, animation, secondaryAnimation, child) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            transitionDuration: const Duration(milliseconds: 300),
                          ),
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final userPhone = authProvider.userProfile?.phoneNumber ?? '';
          _showTextStatusDialog(context, userPhone);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Chat Tile
class _ChatTile extends StatelessWidget {
  final ChatModel chat;
  final String currentUserPhone;

  const _ChatTile({required this.chat, required this.currentUserPhone});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chatProvider = context.watch<ChatProvider>();

    final otherPhone = chat.getOtherParticipant(currentUserPhone) ?? '';
    final contact = chatProvider.registeredContacts.firstWhere(
      (c) => c.phoneNumber == otherPhone,
      orElse: () => Contact(name: otherPhone, phoneNumber: otherPhone),
    );

    final displayName = chat.isGroup 
        ? (chat.groupName ?? 'Group') 
        : (contact.name.isNotEmpty ? contact.name : otherPhone);
    
    final profileImage = chat.isGroup ? chat.groupImage : contact.userProfile?.profileImage;
    
    final lastMsg = chat.lastMessage ?? 'No messages yet';
    final time = chat.lastMessageTime;
    String timeStr = '';
    if (time != null) {
      final now = DateTime.now();
      if (now.day == time.day && now.month == time.month && now.year == time.year) {
        timeStr = '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
      } else {
        timeStr = '${time.day}/${time.month}';
      }
    }

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ConversationScreen(chat: chat),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              backgroundImage: profileImage != null ? CachedNetworkImageProvider(profileImage) : null,
              child: profileImage == null
                  ? Icon(chat.isGroup ? Icons.groups_rounded : Icons.person_rounded, 
                         color: AppTheme.primaryColor)
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        displayName,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lastMsg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Empty state
class _EmptyChatsWidget extends StatelessWidget {
  final String searchQuery;
  const _EmptyChatsWidget({required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            searchQuery.isEmpty ? Icons.chat_bubble_outline_rounded : Icons.search_off_rounded,
            size: 72,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            searchQuery.isEmpty ? 'No chats yet' : 'No chats found',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            searchQuery.isEmpty
                ? 'Tap the chat button to start a conversation'
                : 'Try searching with a different number',
            style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[400]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
