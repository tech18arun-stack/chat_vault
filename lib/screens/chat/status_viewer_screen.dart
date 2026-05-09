import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../constants/app_constants.dart';
import '../../core/constants/enums.dart';
import '../../models/status_model.dart';
import '../../theme/app_theme.dart';

class StatusViewerScreen extends StatefulWidget {
  final List<StatusModel> statuses;
  final String userName;

  const StatusViewerScreen({
    super.key,
    required this.statuses,
    required this.userName,
  });

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _animationController;
  int _currentIndex = 0;
  VideoPlayerController? _videoController;
  bool _isVideo = false;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _animationController = AnimationController(vsync: this);

    _loadStory(status: widget.statuses[_currentIndex]);

    _animationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goToNextStatus();
      }
    });
  }

  void _goToNextStatus() {
    _animationController.stop();
    _animationController.reset();
    
    setState(() {
      if (_currentIndex + 1 < widget.statuses.length) {
        _currentIndex++;
        _loadStory(status: widget.statuses[_currentIndex]);
      } else {
        Navigator.pop(context);
      }
    });
  }

  void _goToPreviousStatus() {
    if (_currentIndex - 1 >= 0) {
      setState(() {
        _currentIndex--;
        _loadStory(status: widget.statuses[_currentIndex]);
      });
    }
  }

  void _loadStory({required StatusModel status, bool animateToPage = true}) {
    _videoController?.dispose();
    _videoController = null;
    _isVideo = false;

    _animationController.stop();
    _animationController.reset();

    if (status.mediaType == StatusType.video && status.mediaUrl.isNotEmpty) {
      _isVideo = true;
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(status.mediaUrl),
        httpHeaders: AppConstants.appwriteHeaders,
      )..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _videoController?.play();
            _videoController?.setLooping(false);

            // Listen to video completion
            _videoController?.addListener(() {
              if (_videoController!.value.position >=
                  _videoController!.value.duration) {
                _goToNextStatus();
              }
            });
          }
        });
    } else {
      // Image or text status
      _animationController.duration = const Duration(seconds: 5);
      _animationController.forward();
    }

    // Only animate if PageController is attached
    if (animateToPage && mounted && _pageController.hasClients) {
      _pageController.animateToPage(
        _currentIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });

    if (_isVideo) {
      if (_isPaused) {
        _videoController?.pause();
        _animationController.stop();
      } else {
        _videoController?.play();
        _animationController.forward();
      }
    } else {
      if (_isPaused) {
        _animationController.stop();
      } else {
        _animationController.forward();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final StatusModel currentStatus = widget.statuses[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (details) => _onTapDown(details),
        onTap: () => _togglePause(),
        child: Stack(
          children: [
            // Content
            PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.statuses.length,
              itemBuilder: (context, index) {
                final status = widget.statuses[index];
                return _buildStatusContent(status);
              },
            ),

            // Progress bars and header
            Positioned(
              top: 40,
              left: 10,
              right: 10,
              child: Column(
                children: [
                  // Progress bars
                  Row(
                    children: widget.statuses.asMap().entries.map((e) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.0),
                          child: AnimatedBar(
                            animationController: _animationController,
                            position: e.key,
                            currentIndex: _currentIndex,
                            isPaused: _isPaused,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  // Header with user info
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                              child: Text(
                                widget.userName.isNotEmpty
                                    ? widget.userName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              widget.userName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              _getTimeAgo(currentStatus.createdAt),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () => Navigator.pop(context),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Caption overlay
            if (currentStatus.caption != null &&
                currentStatus.caption!.isNotEmpty &&
                !_isVideo)
              Positioned(
                bottom: 80,
                left: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    currentStatus.caption!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

            // Pause indicator
            if (_isPaused)
              Positioned.fill(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusContent(StatusModel status) {
    if (status.mediaType == StatusType.video && status.mediaUrl.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (_videoController != null && _videoController!.value.isInitialized)
            Center(
              child: AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: VideoPlayer(_videoController!),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      );
    } else if (status.mediaType == StatusType.text) {
      // Text-only status
      return Container(
        decoration: BoxDecoration(
          gradient: AppTheme.splashGradient,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              status.caption ?? '',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w500,
                color: Colors.white,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    } else {
      // Image status
      return CachedNetworkImage(
        imageUrl: status.mediaUrl,
        httpHeaders: AppConstants.appwriteHeaders,
        fit: BoxFit.contain,
        placeholder: (context, url) => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
        errorWidget: (context, url, error) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 48),
              const SizedBox(height: 16),
              Text(
                'Failed to load status',
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _onTapDown(TapDownDetails details) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double dx = details.globalPosition.dx;

    if (dx < screenWidth / 3) {
      _goToPreviousStatus();
    } else if (dx > 2 * screenWidth / 3) {
      _goToNextStatus();
    }
  }

  String _getTimeAgo(DateTime? date) {
    if (date == null) return '';
    
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) {
      return 'Just now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}

class AnimatedBar extends StatelessWidget {
  final AnimationController animationController;
  final int position;
  final int currentIndex;
  final bool isPaused;

  const AnimatedBar({
    super.key,
    required this.animationController,
    required this.position,
    required this.currentIndex,
    required this.isPaused,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final baseColor = position < currentIndex
            ? Colors.white
            : Colors.white.withValues(alpha: 0.3);

        return Stack(
          children: [
            _buildContainer(constraints.maxWidth, baseColor),
            if (position == currentIndex)
              AnimatedBuilder(
                animation: animationController,
                builder: (context, child) {
                  return _buildContainer(
                    constraints.maxWidth * animationController.value,
                    Colors.white,
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Container _buildContainer(double width, Color color) {
    return Container(
      height: 3.0,
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3.0),
      ),
    );
  }
}
