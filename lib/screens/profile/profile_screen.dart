import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../chat/conversation_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final userProfile = authProvider.userProfile;

        // Only show loading on initial load, not during image upload
        if (authProvider.isLoading && userProfile == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (userProfile == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.person_off_rounded,
                    size: 64,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  const Text('Profile information not available'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => authProvider.initAuth(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF0F2F5),
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                stretch: true,
                backgroundColor: theme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  stretchModes: const [
                    StretchMode.zoomBackground,
                    StretchMode.blurBackground,
                  ],
                  title: Text(
                    userProfile.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black45, blurRadius: 10)],
                    ),
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      userProfile.profileImage != null
                          ? CachedNetworkImage(
                              imageUrl: userProfile.profileImage!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: theme.primaryColor.withOpacity(0.5),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: theme.primaryColor,
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 80,
                                ),
                              ),
                            )
                          : Container(
                              color: theme.primaryColor.withOpacity(0.8),
                              child: Center(
                                child: Text(
                                  userProfile.name.isNotEmpty
                                      ? userProfile.name
                                            .substring(0, 1)
                                            .toUpperCase()
                                      : "?",
                                  style: const TextStyle(
                                    fontSize: 80,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.center,
                            colors: [Colors.black54, Colors.transparent],
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 40,
                        right: 20,
                        child: FloatingActionButton.small(
                          onPressed: () => _changeProfileImage(authProvider),
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.camera_alt_rounded,
                            color: theme.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_rounded, color: Colors.white),
                    onPressed: () =>
                        _showEditProfileDialog(context, authProvider),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildSectionHeader('Account'),
                    _buildInfoTile(
                      icon: Icons.phone_rounded,
                      title: 'Phone',
                      subtitle: userProfile.phoneNumber,
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: userProfile.phoneNumber),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Phone number copied')),
                        );
                      },
                    ),
                    const Divider(height: 1, indent: 70),
                    _buildInfoTile(
                      icon: Icons.info_outline_rounded,
                      title: 'About',
                      subtitle:
                          userProfile.about ??
                          'Hey there! I am using ChatVault.',
                      onTap: () =>
                          _showEditProfileDialog(context, authProvider),
                    ),
                    _buildSectionHeader('Personal'),
                    _buildActionTile(
                      icon: Icons.bookmark_rounded,
                      iconColor: Colors.blue,
                      title: 'Saved Messages',
                      onTap: () async {
                        final chatProvider = context.read<ChatProvider>();
                        final chat = await chatProvider.getOrCreateChat(
                          userPhone: userProfile.phoneNumber,
                          otherPhone: userProfile.phoneNumber,
                        );
                        if (chat != null && mounted) {
                          // ignore: use_build_context_synchronously
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ConversationScreen(
                                chatId: chat.chatId,
                                otherPhone: userProfile.phoneNumber,
                                otherName: 'Saved Messages',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    _buildActionTile(
                      icon: Icons.folder_rounded,
                      iconColor: Colors.amber[700]!,
                      title: 'Shared Files',
                      onTap: () => _showNotImplemented(context),
                    ),
                    _buildSectionHeader('Settings'),
                    _buildActionTile(
                      icon: Icons.lock_rounded,
                      iconColor: Colors.green,
                      title: 'Privacy and Security',
                      onTap: () => _showNotImplemented(context),
                    ),
                    const Divider(height: 1, indent: 70),
                    _buildActionTile(
                      icon: Icons.notifications_rounded,
                      iconColor: Colors.redAccent,
                      title: 'Notifications',
                      onTap: () => _showNotImplemented(context),
                    ),
                    const Divider(height: 1, indent: 70),
                    _buildActionTile(
                      icon: Icons.language_rounded,
                      iconColor: Colors.teal,
                      title: 'Language',
                      subtitle: 'English',
                      onTap: () => _showNotImplemented(context),
                    ),
                    const SizedBox(height: 24),
                    _buildActionTile(
                      icon: Icons.logout_rounded,
                      iconColor: Colors.grey[700]!,
                      title: 'Logout',
                      onTap: () => _showLogoutDialog(context, authProvider),
                    ),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 16, top: 24, bottom: 8),
      color: Colors.white,
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF10B981),
          fontWeight: FontWeight.bold,
          fontSize: 11,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: Colors.grey[600]),
        title: Text(
          subtitle,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          title,
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      color: Colors.white,
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        trailing: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              )
            : const Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey,
                size: 20,
              ),
        onTap: onTap,
      ),
    );
  }

  Future<void> _changeProfileImage(AuthProvider authProvider) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
      );

      if (image == null) {
        debugPrint('[Profile] User cancelled image selection');
        return;
      }

      debugPrint('[Profile] Profile image selected: ${image.path}');
      debugPrint('[Profile] User phone: ${authProvider.userProfile?.phoneNumber}');
      debugPrint('[Profile] User ID: ${authProvider.currentUser?.$id}');

      // Show loading indicator
      if (!mounted) return;
      
      // Use a unique key for the dialog so we can dismiss it properly
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => const Center(child: CircularProgressIndicator()),
      );

      // Wait a bit to ensure dialog is shown
      await Future.delayed(const Duration(milliseconds: 100));

      debugPrint('[Profile] Calling updateProfileImage...');
      bool? success;
      try {
        success = await authProvider.updateProfileImage(image.path);
      } catch (e) {
        debugPrint('[Profile] Exception during updateProfileImage: $e');
        success = false;
      }
      debugPrint('[Profile] Update result: $success');
      debugPrint('[Profile] Error message: ${authProvider.errorMessage}');

      // Dismiss dialog safely
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(); // Close loading dialog
        // Wait for dialog to close
        await Future.delayed(const Duration(milliseconds: 100));
      }

      if (mounted) {
        // Get the actual error message if failed
        String errorMsg = authProvider.errorMessage ?? 'Unknown error occurred';
        
        debugPrint('[Profile] Showing result: success=$success, error=$errorMsg');
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success 
                  ? '✅ Profile photo updated successfully' 
                  : '❌ Failed: $errorMsg',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('[Profile] Exception: $e');
      
      // Dismiss dialog on error
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
        await Future.delayed(const Duration(milliseconds: 100));
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _showEditProfileDialog(BuildContext context, AuthProvider authProvider) {
    final nameController = TextEditingController(
      text: authProvider.userProfile?.name,
    );
    final aboutController = TextEditingController(
      text: authProvider.userProfile?.about,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'Enter your name',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: aboutController,
              decoration: const InputDecoration(
                labelText: 'About',
                hintText: 'Enter something about yourself',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              final newAbout = aboutController.text.trim();
              if (newName.isNotEmpty) {
                Navigator.pop(context); // Close dialog first
                final success = await authProvider.updateProfile(
                  name: newName,
                  about: newAbout,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? 'Profile updated' : 'Update failed',
                      ),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showNotImplemented(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Feature coming soon!')));
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await authProvider.logout();
              if (context.mounted) {
                // Navigate to entry or login screen
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/',
                  (route) => false,
                );
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
