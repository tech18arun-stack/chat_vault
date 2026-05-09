# ChatVault 2.0 🔐

A premium, secure messaging application built with **Flutter** and **Appwrite**. 

ChatVault 2.0 is a complete overhaul focused on high-end security and real-time collaboration features.

## 🌟 Key Features

- 🛡️ **E2E Encryption**: (In Progress) Client-side message encryption ensuring only you and your recipient can read your messages.
- 👥 **Group Chats**: Create and manage groups with ease, including admin roles and member management.
- ⚡ **Real-time Engine**: Instant delivery powered by Appwrite Realtime (WebSockets).
- 📸 **Status System**: share your moments with text, image, or video stories that disappear after 24 hours.
- 📂 **Advanced File Manager**: Centralized media management categorized by type and conversation.
- 📱 **Contact Sync**: Seamlessly find and invite friends from your device's contact list.

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (Latest Stable)
- Appwrite Instance (Cloud or Self-hosted)
- Python 3.x (for backend setup)

### Backend Setup
1. Update `setup_appwrite.py` with your Appwrite project credentials.
2. Install dependencies: `pip install appwrite`
3. Run the setup script: `python setup_appwrite.py`

### Mobile App Setup
1. Update `lib/constants/app_constants.dart` with your new Collection and Bucket IDs.
2. Run `flutter pub get`.
3. Launch on your device: `flutter run`.

## 🛠️ Tech Stack
- **Frontend**: Flutter
- **State Management**: Provider
- **Backend**: Appwrite (Auth, Database, Storage, Realtime)
- **Design**: Material 3 + Google Fonts (Inter)

## 🎯 Future Roadmap
- [ ] AI-Powered Smart Replies
- [ ] Message Search & Highlighting
- [ ] Voice & Video Calling
- [ ] Desktop Support (Windows/macOS)

---
Built with ❤️ for a secure future.
