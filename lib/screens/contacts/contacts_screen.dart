import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../constants/app_constants.dart';
import '../../services/contact_service.dart' as cs;
import '../chat/conversation_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  bool _isSearching = false;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _hasLoadedOnce = false;

  @override
  void initState() {
    super.initState();
    // Auto-sync contacts when screen is created
    _loadContactsIfNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only refresh once when navigating back
    if (!_hasLoadedOnce) {
      _loadContactsIfNeeded();
    }
  }

  void _loadContactsIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_hasLoadedOnce) return;
      
      final chatProvider = context.read<ChatProvider>();
      // Only sync if contacts are empty
      if (chatProvider.contacts.isEmpty && !chatProvider.isContactsLoading) {
        _hasLoadedOnce = true;
        chatProvider.loadContacts();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search contacts...',
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Contact',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  Consumer<ChatProvider>(
                    builder: (context, chat, _) => Text(
                      '${chat.contacts.length} contacts',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close_rounded : Icons.search_rounded,
            ),
            onPressed: () => setState(() {
              _isSearching = !_isSearching;
              if (!_isSearching) _searchQuery = '';
              _searchController.clear();
            }),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: Consumer<ChatProvider>(
        builder: (context, chatProvider, child) {
          if (chatProvider.isContactsLoading && chatProvider.contacts.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (chatProvider.contacts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.contacts_rounded,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No contacts found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => chatProvider.loadContacts(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Sync Contacts'),
                  ),
                ],
              ),
            );
          }

          final registered = chatProvider.registeredContacts
              .where(
                (c) =>
                    c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    c.phoneNumber.contains(_searchQuery),
              )
              .toList();
          final unregistered = chatProvider.unregisteredContacts
              .where(
                (c) =>
                    c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    c.phoneNumber.contains(_searchQuery),
              )
              .toList();

          return RefreshIndicator(
            onRefresh: () async => await chatProvider.loadContacts(),
            child: ListView(
              children: [
                if (!_isSearching) ...[
                  const SizedBox(height: 8),
                  _buildActionItem(
                    Icons.person_add_rounded,
                    'New Contact',
                    theme,
                    () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('New Contact feature coming soon!'),
                        ),
                      );
                    },
                  ),

                  const Padding(
                    padding: EdgeInsets.only(left: 16, top: 20, bottom: 8),
                    child: Text(
                      'CONTACTS ON CHATVAULT',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: Colors.grey,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
                ...registered.map(
                  (contact) => _buildContactTile(contact, true, theme),
                ),
                if (unregistered.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.only(left: 16, top: 20, bottom: 8),
                    child: Text(
                      'INVITE TO CHATVAULT',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: Colors.grey,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  ...unregistered.map(
                    (contact) => _buildContactTile(contact, false, theme),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionItem(
    IconData icon,
    String title,
    ThemeData theme,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: theme.primaryColor.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: theme.primaryColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: onTap,
    );
  }

  Widget _buildContactTile(
    cs.Contact contact,
    bool isRegistered,
    ThemeData theme,
  ) {
    final profileImage = contact.userProfile?.profileImage;
    final displayName = contact.name.isNotEmpty ? contact.name : contact.phoneNumber;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: isRegistered
                ? theme.primaryColor.withValues(alpha: 0.1)
                : Colors.grey[200],
            child: profileImage != null
                ? ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: profileImage,
                      httpHeaders: AppConstants.appwriteHeaders,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Text(
                        displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: isRegistered ? theme.primaryColor : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      errorWidget: (context, url, error) => Text(
                        displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: isRegistered ? theme.primaryColor : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  )
                : Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: isRegistered ? theme.primaryColor : Colors.grey[600],
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
          ),
          if (isRegistered)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 14,
                ),
              ),
            ),
        ],
      ),
      title: Text(
        displayName,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      subtitle: Text(
        contact.phoneNumber,
        style: TextStyle(color: Colors.grey[600], fontSize: 13),
      ),
      onTap: () {
        if (isRegistered) {
          _startChat(contact.phoneNumber);
        }
      },
    );
  }

  void _startChat(String phoneNumber) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    if (authProvider.userProfile == null) return;

    final chat = await chatProvider.getOrCreateChat(
      userPhone: authProvider.userProfile!.phoneNumber,
      otherPhone: phoneNumber,
    );

    if (chat != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ConversationScreen(
            chat: chat,
          ),
        ),
      );
    }
  }
}
