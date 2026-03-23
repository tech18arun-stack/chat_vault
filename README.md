# ChatVault

A secure, lightweight messaging application built with **Flutter** and **Appwrite**.

![Flutter](https://img.shields.io/badge/Flutter-3.11+-blue?logo=flutter)
![Appwrite](https://img.shields.io/badge/Appwrite-11.0.0-F02E65?logo=appwrite)
![Platform](https://img.shields.io/badge/Platform-Android-green)

---

## Features

- 🔐 **Phone Number Authentication** - Secure login with phone number and password
- 📱 **Contact Sync** - Automatically find friends who use ChatVault
- 💬 **Real-time Messaging** - Instant message delivery with Appwrite Realtime
- 📎 **Media Sharing** - Send images, videos, and documents
- 🎨 **Material Design 3** - Beautiful, modern UI
- 🔒 **Secure** - Appwrite security rules protect your data
- 📤 **Invite Friends** - Share invite links via SMS, WhatsApp, or other apps

---

## Screenshots

| Login | Chat List | Conversation | Contacts |
|-------|-----------|--------------|----------|
| 📱 | 📱 | 📱 | 📱 |

---

## Tech Stack

### Mobile Application
- **Framework:** Flutter 3.11+
- **Language:** Dart
- **State Management:** Provider
- **Platform:** Android (expandable to iOS)

### Backend
- **Backend Service:** Appwrite
- **Authentication:** Appwrite Auth
- **Database:** Appwrite Database (NoSQL)
- **Storage:** Appwrite Storage
- **Realtime:** Appwrite Realtime

---

## Project Structure

```
lib/
├── constants/
│   └── app_constants.dart       # Appwrite configuration
├── models/
│   ├── user_model.dart          # User data model
│   ├── chat_model.dart          # Chat data model
│   ├── message_model.dart       # Message data model
│   └── media_file_model.dart    # Media file data model
├── providers/
│   ├── auth_provider.dart       # Authentication state management
│   └── chat_provider.dart       # Chat state management
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart    # Login screen
│   │   └── register_screen.dart # Registration screen
│   ├── chat/
│   │   ├── chat_list_screen.dart    # Chat list
│   │   └── conversation_screen.dart # Chat conversation
│   ├── contacts/
│   │   └── contacts_screen.dart # Contacts with invite
│   ├── profile/
│   │   └── profile_screen.dart  # User profile
│   └── splash/
│       └── splash_screen.dart   # Splash screen
├── services/
│   ├── appwrite_service.dart    # Appwrite initialization
│   ├── auth_service.dart        # Authentication logic
│   ├── chat_service.dart        # Messaging logic
│   └── contact_service.dart     # Contact sync logic
├── widgets/                     # Reusable widgets
└── main.dart                    # App entry point
```

---

## Getting Started

### Prerequisites

- Flutter SDK 3.11 or higher
- Android Studio / VS Code
- Appwrite account (cloud.appwrite.io or self-hosted)

### Installation

1. **Clone the repository**
   ```bash
   cd chat_vault
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Set up Appwrite**
   - Follow the [Appwrite Setup Guide](APPWRITE_SETUP.md)
   - Create database, collections, and storage buckets
   - Update `lib/constants/app_constants.dart` with your credentials

4. **Run the app**
   ```bash
   flutter run
   ```

---

## Configuration

### Appwrite Constants

Edit `lib/constants/app_constants.dart`:

```dart
class AppConstants {
  static const String appwriteEndpoint = 'https://cloud.appwrite.io/v1';
  static const String appwriteProjectId = 'YOUR_PROJECT_ID';
  
  static const String databaseId = 'YOUR_DATABASE_ID';
  
  static const String usersCollectionId = 'users';
  static const String chatsCollectionId = 'chats';
  static const String messagesCollectionId = 'messages';
  static const String mediaCollectionId = 'media_files';
  
  static const String profileImagesBucketId = 'profile_images';
  static const String chatMediaBucketId = 'chat_media';
  static const String documentsBucketId = 'documents';
}
```

---

## Database Schema

### Users Collection
| Field | Type | Description |
|-------|------|-------------|
| user_id | string | Appwrite user ID |
| phone_number | string | User's phone number |
| name | string | User's display name |
| profile_image | string | Profile picture URL |
| about | string | Status message |
| created_at | datetime | Account creation date |

### Chats Collection
| Field | Type | Description |
|-------|------|-------------|
| chat_id | string | Unique chat identifier |
| participants | array | Phone numbers of participants |
| last_message | string | Last message preview |
| last_message_time | datetime | Timestamp of last message |
| created_at | datetime | Chat creation date |

### Messages Collection
| Field | Type | Description |
|-------|------|-------------|
| message_id | string | Unique message ID |
| chat_id | string | Reference to chat |
| sender_phone | string | Sender's phone number |
| receiver_phone | string | Receiver's phone number |
| message_type | string | text, image, video, document |
| message_text | string | Message content |
| media_url | string | URL to media file |
| timestamp | datetime | Message send time |
| is_read | boolean | Read status |

---

## Features in Detail

### Authentication
- Phone number + password registration
- Secure session management
- Profile creation on signup

### Contact Sync
- Request contacts permission
- Read device contacts
- Match with registered users
- Invite non-registered contacts

### Messaging
- Real-time message delivery
- Text messages
- Image sharing
- Video sharing
- Document sharing
- Message read receipts

### Profile
- Update display name
- Update status (about)
- Change profile picture
- Change password

---

## Future Enhancements

- [ ] Voice messages
- [ ] Video/Audio calls
- [ ] Status stories
- [ ] Message reactions
- [ ] Group chats
- [ ] Pinned messages
- [ ] Chat backup
- [ ] Dark mode
- [ ] iOS support

---

## Security

ChatVault relies on Appwrite's built-in security:

- User authentication via Appwrite Auth
- Collection-level permissions
- Storage bucket access controls
- Messages only accessible to chat participants
- Media files restricted to authorized users

---

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

---

## License

This project is licensed under the MIT License.

---

## Support

For issues and questions:
- Check the [Appwrite Setup Guide](APPWRITE_SETUP.md)
- Open an issue on GitHub
- Contact: support@chatvault.app

---

## Acknowledgments

- [Flutter](https://flutter.dev)
- [Appwrite](https://appwrite.io)
- Material Design 3

---

**Built with ❤️ using Flutter and Appwrite**
