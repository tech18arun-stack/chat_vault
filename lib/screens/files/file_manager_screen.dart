import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/media_file_model.dart';
import '../../models/chat_model.dart';
import '../../theme/app_theme.dart';
import '../../services/chat_service.dart';
import '../../constants/app_constants.dart';
import '../../core/constants/enums.dart';
import 'status_archive_screen.dart';
import '../chat/conversation_screen.dart';
import '../chat/media_viewer_screen.dart';

class FileManagerScreen extends StatefulWidget {
  const FileManagerScreen({super.key});

  @override
  State<FileManagerScreen> createState() => _FileManagerScreenState();
}

class _FileManagerScreenState extends State<FileManagerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showByConversation = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadMedia();
  }

  void _loadMedia() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.userProfile != null) {
        final phone = authProvider.userProfile!.phoneNumber;
        context.read<ChatProvider>().loadMediaFiles(phone);
        context.read<ChatProvider>().loadChats(phone).then((_) {
          if (mounted) {
            context.read<ChatProvider>().loadAllMessages(phone);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(
          'File Manager',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              size: 24,
            ),
            onPressed: _loadMedia,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: Icon(
              _showByConversation ? Icons.view_list : Icons.folder,
              size: 24,
            ),
            onPressed: () {
              setState(() {
                _showByConversation = !_showByConversation;
              });
            },
            tooltip: _showByConversation ? 'View by Type' : 'View by Conversation',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: theme.primaryColor,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_library_rounded, size: 20),
                  SizedBox(width: 6),
                  Text('Media'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.link_rounded, size: 20),
                  SizedBox(width: 6),
                  Text('Links'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Consumer<ChatProvider>(
        builder: (context, chatProvider, child) {
          if (chatProvider.isMediaLoading && chatProvider.mediaFiles.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: () async {
              _loadMedia();
              await Future.delayed(const Duration(seconds: 1));
            },
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMediaTab(chatProvider, isDark),
                _buildLinksTab(chatProvider, isDark),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StatusArchiveScreen()),
          );
        },
        backgroundColor: theme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.history_rounded),
        label: const Text(
          'Status Archive',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildMediaTab(ChatProvider chatProvider, bool isDark) {
    if (!_showByConversation) {
      return _buildMediaByType(chatProvider, isDark);
    }
    return _buildMediaByConversation(chatProvider, isDark);
  }

  // View media grouped by type (Images, Videos, Docs)
  Widget _buildMediaByType(ChatProvider chatProvider, bool isDark) {
    final mediaFiles = chatProvider.mediaFiles;
    final images = mediaFiles.where((f) => f.isImage).toList();
    final videos = mediaFiles.where((f) => f.isVideo).toList();
    final docs = mediaFiles.where((f) => f.isDocument).toList();

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            child: TabBar(
              labelColor: AppTheme.primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppTheme.primaryColor,
              tabs: [
                Tab(text: 'Images (${images.length})'),
                Tab(text: 'Videos (${videos.length})'),
                Tab(text: 'Docs (${docs.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildImagesGrid(images, isDark),
                _buildVideosList(videos, isDark),
                _buildDocsList(docs, isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // View media grouped by conversation
  Widget _buildMediaByConversation(ChatProvider chatProvider, bool isDark) {
    final chats = chatProvider.chats;
    final authProvider = context.watch<AuthProvider>();
    final userPhone = authProvider.userProfile?.phoneNumber ?? '';

    if (chats.isEmpty) {
      return _buildPlaceholder('Media', Icons.folder_open_outlined, isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      itemCount: chats.length,
      itemBuilder: (context, index) {
        final chat = chats[index];
        final otherPhone = chat.participants.isNotEmpty
            ? chat.participants.firstWhere(
                (p) => p != userPhone,
                orElse: () => userPhone,
              )
            : 'Unknown';

        return FutureBuilder<List<MediaFileModel>>(
          future: _loadChatMedia(chat.chatId),
          builder: (context, snapshot) {
            final chatMedia = snapshot.data ?? [];
            
            return _buildConversationMediaCard(
              chatMedia,
              otherPhone,
              chat,
              isDark,
              isLoading: snapshot.connectionState == ConnectionState.waiting,
            );
          },
        );
      },
    );
  }

  Future<List<MediaFileModel>> _loadChatMedia(String chatId) async {
    final chatService = ChatService();
    return await chatService.getMediaFilesForChat(chatId);
  }

  Widget _buildConversationMediaCard(
    List<MediaFileModel> chatMedia,
    String otherPhone,
    ChatModel chat,
    bool isDark, {
    bool isLoading = false,
  }) {
    if (isLoading) {
      return Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 12),
                Text(
                  'Loading media...',
                  style: GoogleFonts.inter(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final images = chatMedia.where((m) => m.isImage).toList();
    final videos = chatMedia.where((m) => m.isVideo).toList();
    final docs = chatMedia.where((m) => m.isDocument).toList();

    // If no media, show a simple card
    if (chatMedia.isEmpty) {
      return Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
            child: Text(
              otherPhone.isNotEmpty ? otherPhone[0].toUpperCase() : '?',
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          title: Text(
            otherPhone,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            'No media files',
            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.chat_rounded, size: 22),
            color: AppTheme.primaryColor,
            onPressed: () => _openChat(chat, otherPhone),
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chat header
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
              child: Text(
                otherPhone.isNotEmpty ? otherPhone[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            title: Text(
              otherPhone,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            subtitle: Text(
              '${chatMedia.length} files • ${images.length} images • ${videos.length} videos • ${docs.length} docs',
              style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600]),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.chat_rounded, size: 22),
              color: AppTheme.primaryColor,
              onPressed: () => _openChat(chat, otherPhone),
            ),
          ),

          // Media preview grid
          if (images.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Recent Images',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: images.length.clamp(0, 10),
                itemBuilder: (context, index) {
                  final image = images[index];
                  return GestureDetector(
                    onTap: () => _openMedia(context, 'image', image.fileUrl),
                    child: Container(
                      width: 100,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: image.fileUrl,
                          httpHeaders: AppConstants.appwriteHeaders,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.error, size: 32),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          if (videos.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Recent Videos',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
            ),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: videos.length.clamp(0, 10),
                itemBuilder: (context, index) {
                  final video = videos[index];
                  return GestureDetector(
                    onTap: () => _openMedia(context, 'video', video.fileUrl),
                    child: Container(
                      width: 100,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!, width: 1),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(color: Colors.black87),
                          const Center(
                            child: Icon(Icons.play_circle, color: Colors.white, size: 40),
                          ),
                          Positioned(
                            bottom: 4,
                            left: 4,
                            child: Text(
                              'Video ${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          if (docs.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Documents',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
            ),
            ...docs.take(5).map((doc) => _buildDocTile(doc, isDark)),
          ],

          // View all button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showAllMedia(chatMedia),
                icon: const Icon(Icons.folder_open, size: 18),
                label: Text('View All ${chatMedia.length} Files'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocTile(MediaFileModel doc, bool isDark) {
    final fileName = doc.fileName ?? 'Document';
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'FILE';

    Color extColor = _getDocColor(ext);

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: extColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          _getDocIcon(ext),
          color: extColor,
          size: 24,
        ),
      ),
      title: Text(
        fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
      subtitle: Text(
        ext,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: extColor,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.open_in_new, size: 20),
        color: Colors.grey[600],
        onPressed: () => _openMedia(context, 'document', doc.fileUrl, title: fileName),
      ),
    );
  }

  Widget _buildImagesGrid(List<MediaFileModel> images, bool isDark) {
    if (images.isEmpty) {
      return _buildPlaceholder('Images', Icons.image_outlined, isDark);
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final image = images[index];
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => _openMedia(context, 'image', image.fileUrl),
            onLongPress: () {
              Share.share('Check out this photo: ${image.fileUrl}');
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: image.fileUrl,
                  httpHeaders: AppConstants.appwriteHeaders,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(color: Colors.grey[200]),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => Share.share('Check out this photo: ${image.fileUrl}'),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.share_rounded, size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideosList(List<MediaFileModel> videos, bool isDark) {
    if (videos.isEmpty) {
      return _buildPlaceholder('Videos', Icons.video_library_outlined, isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.play_circle_fill, color: Colors.blue, size: 28),
            ),
            title: Text(
              video.fileName ?? 'Video ${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(_formatDate(video.uploadedAt ?? DateTime.now())),
            onTap: () => _openMedia(context, 'video', video.fileUrl),
            trailing: IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.grey),
              onPressed: () => Share.share('Check out this video: ${video.fileUrl}'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDocsList(List<MediaFileModel> docs, bool isDark) {
    if (docs.isEmpty) {
      return _buildPlaceholder('Documents', Icons.description_outlined, isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final fileName = doc.fileName ?? 'Document ${index + 1}';
        final ext = fileName.contains('.')
            ? fileName.split('.').last.toUpperCase()
            : 'FILE';

        Color extColor = _getDocColor(ext);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: extColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getDocIcon(ext),
                color: extColor,
                size: 24,
              ),
            ),
            title: Text(
              fileName,
              style: const TextStyle(fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '$ext • ${_formatDate(doc.uploadedAt ?? DateTime.now())}',
              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[600]),
            ),
            onTap: () => _openMedia(context, 'document', doc.fileUrl, title: fileName),
            trailing: IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.grey),
              onPressed: () => Share.share('Here is a document: ${doc.fileUrl}'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLinksTab(ChatProvider chatProvider, bool isDark) {
    // Get all text messages with links from all chats
    final links = chatProvider.allMessages
        .where((m) => m.isText && (m.messageText?.contains('http') ?? false))
        .toList();

    if (links.isEmpty) {
      return _buildPlaceholder('Links', Icons.link_rounded, isDark);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      physics: const BouncingScrollPhysics(),
      itemCount: links.length,
      itemBuilder: (context, index) {
        final message = links[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.indigo.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.link, color: Colors.indigo, size: 24),
            ),
            title: Text(
              message.messageText ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              _formatDate(message.timestamp ?? DateTime.now()),
              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[600]),
            ),
            onTap: () => _openSearchUrl(message.messageText ?? ''),
            trailing: IconButton(
              icon: const Icon(Icons.share_rounded, color: Colors.grey),
              onPressed: () => Share.share(message.messageText ?? ''),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openMedia(BuildContext context, String type, String url, {String? title}) async {
    if (url.isEmpty) return;
    
    if (type == 'image' || type == 'video') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MediaViewerScreen(
            url: url,
            type: type,
            title: title,
          ),
        ),
      );
    } else {
      _openUrl(url);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openSearchUrl(String text) async {
    final urlRegex = RegExp(r'(https?:\/\/[^\s]+)');
    final match = urlRegex.firstMatch(text);
    if (match != null) {
      final url = match.group(0)!;
      _openUrl(url);
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Color _getDocColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Colors.red[700]!;
      case 'doc':
      case 'docx':
        return Colors.blue[700]!;
      case 'xls':
      case 'xlsx':
        return Colors.green[700]!;
      case 'ppt':
      case 'pptx':
        return Colors.orange[700]!;
      case 'zip':
      case 'rar':
        return Colors.purple[700]!;
      default:
        return Colors.grey[700]!;
    }
  }

  IconData _getDocIcon(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'doc':
      case 'docx':
        return Icons.description_rounded;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart_rounded;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow_rounded;
      case 'zip':
      case 'rar':
        return Icons.archive_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  void _showAllMedia(List<MediaFileModel> chatMedia) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkCard
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'All Files',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${chatMedia.length} files',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: chatMedia.length,
                itemBuilder: (context, index) {
                  final media = chatMedia[index];
                  return _buildMediaGridItem(media);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaGridItem(MediaFileModel media) {
    if (media.isImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: media.fileUrl,
          httpHeaders: AppConstants.appwriteHeaders,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(color: Colors.grey[200]),
          errorWidget: (context, url, error) => const Icon(Icons.error),
        ),
      );
    } else if (media.isVideo) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black87),
          const Center(
            child: Icon(Icons.play_circle, color: Colors.white, size: 40),
          ),
        ],
      );
    } else {
      final ext = (media.fileName ?? 'FILE').contains('.')
          ? (media.fileName ?? 'FILE').split('.').last.toUpperCase()
          : 'FILE';
      Color extColor = _getDocColor(ext);

      return Container(
        decoration: BoxDecoration(
          color: extColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(_getDocIcon(ext), color: extColor, size: 32),
              const SizedBox(height: 4),
              Text(
                ext,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: extColor,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _openChat(ChatModel chat, String otherPhone) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationScreen(
          chat: chat,
        ),
      ),
    );
  }

  Widget _buildPlaceholder(String type, IconData icon, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(icon, size: 48, color: Colors.grey[300]),
          ),
          const SizedBox(height: 24),
          Text(
            'No $type found',
            style: GoogleFonts.inter(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Shared media will appear here',
            style: GoogleFonts.inter(
              color: Colors.grey[500],
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
