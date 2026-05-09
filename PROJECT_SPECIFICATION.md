# ChatVault 2.0 — Final Year Project Specification

**Title**: ChatVault 2.0: AI-Powered End-to-End Encrypted Messaging Application

ChatVault 2.0 is a secure, high-performance messaging platform designed as an innovative final-year project. It integrates advanced cryptography with state-of-the-art AI to provide a secure and intelligent communication experience.

## 🚀 Project Overview
The objective of this project is to demonstrate a technically advanced yet accessible messaging solution that prioritizes user privacy through E2EE and enhances user productivity via AI-driven features like smart replies and conversation summarization.

---

## 🏗️ Architecture & Folder Structure
Following academic and industry best practices, the project uses a clean architecture:
- `lib/core/`: Application-wide constants, themes, enums, and global utilities.
- `lib/models/`: Robust data models with safe parsing logic and non-nullable structures.
- `lib/services/`: Core logic for Appwrite (v1.8.0+), AI (Gemini), and Encryption.
- `lib/providers/`: Centralized state management with efficient change notification.
- `lib/screens/`: UI pages organized by feature.
- `lib/widgets/`: Reusable premium UI components.

---

## 🔒 Security & Innovation (Key Evaluation Points)

### 1. End-to-End Encryption (E2EE)
- **Algorithm**: AES-256 for message payload encryption.
- **Key Exchange**: RSA (2048-bit) for secure key sharing between participants.
- **Implementation**: Hybrid model where RSA encrypts the AES session key, ensuring only the intended recipient can read the message.

### 2. AI Intelligence (Gemini AI)
- **Smart Replies**: Context-aware response suggestions generated in real-time.
- **Conversation Summarization**: Generates concise summaries of long chat histories for quick catch-up.
- **AI Assistant**: Dedicated module for intelligent conversation analysis.

### 3. Professional Architecture
- **Type-Safe Enums**: Centralized definitions for `MessageType`, `StatusType`, and `MessageStatus` to eliminate string-based bugs.
- **Safe Parsing**: Shared `model_helpers.dart` utility for robust data coercion from Appwrite's dynamic JSON responses.
- **Scalable Schema**: Models designed for multi-user reactions, message editing, and advanced privacy settings.

---

## ✨ Core Features

### 1. Messaging & Collaboration
- **Encrypted 1-on-1 Chat**: Secure private messaging.
- **Group Chats**: Scalable communication for teams/groups.
- **Rich Media**: Encrypted sharing of Images, Videos, Documents, and Voice.
- **Modern Interactions**: Message replies, multi-user reactions, and message status tracking (Sent, Delivered, Read).

### 2. Status & Stories
- **Temporal Sharing**: Post text, image, or video status that expires in 24 hours.
- **Engagement Tracking**: Real-time view counts and viewer lists.
- **Status Archive**: User-accessible archive for personal expired stories.

### 3. File & Media Management
- **Categorized Hub**: Dedicated space for all shared media, grouped by type.
- **Metadata Support**: Professional file handling with mime-types, file sizes, and thumbnails.

---

## 🎨 UI/UX Design (Minimal Premium Dark Theme)
- **Aesthetic**: Deep contrast dark theme for reduced eye strain and professional look.
- **Primary Color**: Emerald Green (#00A884)
- **Accent Color**: Deep Purple (#7C4DFF)
- **Background**: Obsidian Black (#0B141A)
- **Surface**: Charcoal Gray (#182229)
- **Typography**: Inter & Outfit (Google Fonts) for modern, clean text.

---

## 🗄️ Database Schema (Overhauled for 2.0)

### Users Collection
| Field | Type | Description |
|---|---|---|
| `phone_number`| String | Unique ID (Primary) |
| `username` | String | Unique username handle |
| `is_verified` | Boolean| Professional verification badge |
| `show_last_seen`| Boolean| Privacy control |

### Messages Collection
| Field | Type | Description |
|---|---|---|
| `chat_id` | String | Conversation link |
| `status` | String | sent, delivered, read, failed |
| `reactions` | JSON | Multi-user reactions Map |
| `reply_to_id` | String | ID of parent message for replies |
| `is_edited` | Boolean| Message edit tracking |

---

## 🎯 Final Year Project Scope
ChatVault 2.0 focuses on **stability, professional UI, and verified innovation**. By avoiding overly complex startup features like voice calling or multi-device sync, the project ensures a high-quality, bug-free demonstration for faculty evaluation.
