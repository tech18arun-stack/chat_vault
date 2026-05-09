import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../models/message_model.dart';
import '../screens/chat/media_viewer_screen.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final Function(String)? onReactionSelected;
  final VoidCallback? onLongPress;
  final String? senderName;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    this.onReactionSelected,
    this.onLongPress,
    this.senderName,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!isMe) ...[
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: const Color(0xFF00A884).withValues(alpha: 0.2),
                    child: Text(
                      (senderName != null && senderName!.isNotEmpty)
                          ? senderName![0].toUpperCase()
                          : message.senderPhone.isNotEmpty
                              ? message.senderPhone[0].toUpperCase()
                              : '?',
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF00A884),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                      minWidth: 60,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _buildBubble(context, isDark),
                        if (message.reactions.isNotEmpty)
                          Positioned(
                            bottom: -10,
                            right: isMe ? null : 4,
                            left: isMe ? 4 : null,
                            child: _buildReactionsBadge(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (message.reactions != null && message.reactions!.isNotEmpty)
              const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildBubble(BuildContext context, bool isDark) {
    // Colors for sent vs received
    Color bgColor;
    Color textColor;
    Gradient? gradient;

    if (isMe) {
      bgColor = AppTheme.primaryColor;
      textColor = Colors.white;
      gradient = LinearGradient(
        colors: [
          AppTheme.primaryColor,
          AppTheme.primaryColor.withValues(alpha: 0.85),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    } else {
      bgColor = isDark ? const Color(0xFF1F2C34) : Colors.white;
      textColor = isDark ? Colors.white : const Color(0xFF111B21);
    }

    // Special background for media messages
    final isMediaMsg = message.isImage || message.isVideo || message.isDocument;
    if (isMediaMsg && message.mediaUrl != null) {
      bgColor = isDark ? const Color(0xFF1F2C34) : Colors.white;
      gradient = null;
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        gradient: gradient,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(16),
          topRight: const Radius.circular(16),
          bottomLeft: Radius.circular(isMe ? 16 : 4),
          bottomRight: Radius.circular(isMe ? 4 : 16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: _buildContent(context, textColor),
    );
  }

  Widget _buildContent(BuildContext context, Color textColor) {
    if (message.isText) {
      return _buildTextContent(textColor);
    } else if (message.isImage) {
      return _buildImageContent(context, textColor);
    } else if (message.isVideo) {
      return _buildVideoContent(context, textColor);
    } else if (message.isDocument) {
      return _buildDocumentContent(context, textColor);
    } else if (message.isAudio) {
      return _buildAudioContent(context, textColor);
    }
    return _buildTextContent(textColor); // fallback
  }

  Widget _buildAudioContent(BuildContext context, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.mic_rounded, color: textColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Voice Message ${message.audioDuration != null ? '(${message.audioDuration}s)' : ''}',
                style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildTimestamp(textColor),
        ],
      ),
    );
  }

  Widget _buildTextContent(Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: SelectableText(
                  message.isDeleted ? 'This message was deleted' : (message.messageText ?? ''),
                  style: TextStyle(
                    color: message.isDeleted ? textColor.withValues(alpha: 0.5) : textColor,
                    fontSize: 15,
                    height: 1.4,
                    fontStyle: message.isDeleted ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ),
              if (message.isEdited && !message.isDeleted) ...[
                const SizedBox(width: 4),
                Text(
                  '(edited)',
                  style: TextStyle(
                    fontSize: 10,
                    color: textColor.withValues(alpha: 0.4),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          _buildTimestamp(textColor),
        ],
      ),
    );
  }

  Widget _buildImageContent(BuildContext context, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(4),
          ),
          child: GestureDetector(
            onTap: () => _openMedia(context, 'image', message.mediaUrl ?? ''),
            child: CachedNetworkImage(
              imageUrl: message.mediaUrl != null && message.mediaFileId != null
                  ? AppConstants.getFilePreviewUrl(AppConstants.chatMediaBucketId, message.mediaFileId!, width: 500, height: 500)
                  : (message.mediaUrl ?? ''),
              httpHeaders: AppConstants.appwriteHeaders,
              width: 240,
              height: 200,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: 240,
                height: 200,
                color: Colors.grey[200],
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: 240,
                height: 200,
                color: Colors.grey[200],
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                    const SizedBox(height: 8),
                    Text(
                      'Tap to open',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (message.messageText != null && message.messageText != 'Photo')
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
            child: Text(
              message.messageText!,
              style: TextStyle(color: textColor, fontSize: 14),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: _buildTimestamp(textColor),
        ),
      ],
    );
  }

  Widget _buildVideoContent(BuildContext context, Color textColor) {
    return GestureDetector(
      onTap: () => _openMedia(context, 'video', message.mediaUrl ?? ''),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 240,
            height: 160,
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.play_circle_fill_rounded,
                  color: Colors.white,
                  size: 56,
                ),
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '▶ Video',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: _buildTimestamp(textColor),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentContent(BuildContext context, Color textColor) {
    final fileName = message.messageText ?? 'Document';
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'FILE';

    Color extColor = _getDocColor(ext);

    return GestureDetector(
      onTap: () => _openMedia(context, 'document', message.mediaUrl ?? '', title: fileName),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: extColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _getDocIcon(ext),
                    color: extColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ext,
                        style: TextStyle(
                          color: extColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildTimestamp(textColor),
          ],
        ),
      ),
    );
  }

  Widget _buildTimestamp(Color textColor) {
    final timeStr = message.timestamp != null
        ? '${message.timestamp!.hour.toString().padLeft(2, '0')}:${message.timestamp!.minute.toString().padLeft(2, '0')}'
        : '';

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          timeStr,
          style: TextStyle(
            fontSize: 10,
            color: textColor.withValues(alpha: 0.55),
          ),
        ),
        if (isMe) ...[
          const SizedBox(width: 3),
          Icon(
            message.isRead
                ? Icons.done_all_rounded
                : message.isDelivered 
                    ? Icons.done_all_rounded 
                    : Icons.done_rounded,
            size: 13,
            color: message.isRead
                ? const Color(0xFF53BDEB)
                : textColor.withValues(alpha: 0.55),
          ),
        ],
      ],
    );
  }

  Widget _buildReactionsBadge() {
    final emojis = message.reactions.keys.take(3).join('');
    int totalCount = 0;
    message.reactions.forEach((key, list) => totalCount += list.length);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
        border: Border.all(color: Colors.grey[200]!, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emojis, style: const TextStyle(fontSize: 13)),
          if (totalCount > 1) ...[
            const SizedBox(width: 2),
            Text(
              '$totalCount',
              style: TextStyle(fontSize: 10, color: Colors.grey[600], fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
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
      // For documents, we still use external launcher for now, 
      // but we could also use MediaViewerScreen if we want a fallback UI
      _openUrl(url);
    }
  }

  Future<void> _openUrl(String url) async {
    if (url.isEmpty) return;
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {

    }
  }
}
