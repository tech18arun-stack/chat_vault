# ChatVault - Appwrite Setup Guide

This guide will help you set up Appwrite backend for your ChatVault application.

## Prerequisites

1. An Appwrite account (cloud.appwrite.io or self-hosted)
2. Create a new project in Appwrite Console

## Step 1: Create Database

1. Go to your Appwrite project
2. Navigate to **Databases** → **Create Database**
3. Name it: `chatvault_db`
4. Copy the **Database ID** and save it for later

## Step 2: Create Collections

### Users Collection

1. In your database, click **Create Collection**
2. Collection ID: `users`
3. Name: `Users`
4. Permissions:
   - Create: Any user
   - Read: Any user
   - Update: Users with specific roles
   - Delete: Users with specific roles

**Add Attributes:**
| Attribute Name | Type | Size/Format | Required | Default |
|---------------|------|-------------|----------|---------|
| user_id | string | 255 | Yes | - |
| phone_number | string | 255 | Yes | - |
| name | string | 255 | Yes | - |
| profile_image | string | 1024 | No | - |
| about | string | 255 | No | Hello from ChatVault |
| created_at | datetime | - | No | - |

**Add Indexes:**
- Index on `phone_number` (Key: phone_number, Type: Key)
- Index on `user_id` (Key: user_id, Type: Unique)

---

### Chats Collection

1. Create Collection
2. Collection ID: `chats`
3. Name: `Chats`
4. Permissions:
   - Create: Any user
   - Read: Users with specific roles
   - Update: Users with specific roles
   - Delete: Users with specific roles

**Add Attributes:**
| Attribute Name | Type | Size/Format | Required | Default |
|---------------|------|-------------|----------|---------|
| chat_id | string | 255 | Yes | - |
| participants | string array | - | Yes | - |
| last_message | string | 1024 | No | - |
| last_message_time | datetime | - | No | - |
| created_at | datetime | - | No | - |

**Add Indexes:**
- Index on `chat_id` (Key: chat_id, Type: Unique)
- Index on `participants` (Key: participants, Type: Key)

---

### Messages Collection

1. Create Collection
2. Collection ID: `messages`
3. Name: `Messages`
4. Permissions:
   - Create: Any user
   - Read: Users with specific roles
   - Update: Users with specific roles
   - Delete: Users with specific roles

**Add Attributes:**
| Attribute Name | Type | Size/Format | Required | Default |
|---------------|------|-------------|----------|---------|
| message_id | string | 255 | Yes | - |
| chat_id | string | 255 | Yes | - |
| sender_phone | string | 255 | Yes | - |
| receiver_phone | string | 255 | Yes | - |
| message_type | string | 50 | Yes | text |
| message_text | string | 5000 | No | - |
| media_url | string | 1024 | No | - |
| timestamp | datetime | - | No | - |
| is_read | boolean | - | No | false |

**Add Indexes:**
- Index on `message_id` (Key: message_id, Type: Unique)
- Index on `chat_id` (Key: chat_id, Type: Key)
- Index on `timestamp` (Key: timestamp, Type: Key)

---

### Media Files Collection

1. Create Collection
2. Collection ID: `media_files`
3. Name: `Media Files`
4. Permissions:
   - Create: Any user
   - Read: Users with specific roles
   - Update: Users with specific roles
   - Delete: Users with specific roles

**Add Attributes:**
| Attribute Name | Type | Size/Format | Required | Default |
|---------------|------|-------------|----------|---------|
| media_id | string | 255 | No | - |
| user_phone | string | 255 | Yes | - |
| file_type | string | 50 | Yes | - |
| file_url | string | 1024 | Yes | - |
| chat_id | string | 255 | No | - |
| uploaded_at | datetime | - | No | - |

---

### Statuses Collection

1. Create Collection
2. Collection ID: `statuses`
3. Name: `Statuses`
4. Permissions:
   - Create: Any user
   - Read: Any user
   - Update: Users with specific roles
   - Delete: Users with specific roles

**Add Attributes:**
| Attribute Name | Type | Size/Format | Required | Default |
|---------------|------|-------------|----------|---------|
| status_id | string | 255 | Yes | - |
| user_phone | string | 255 | Yes | - |
| media_url | string | 1024 | Yes | - |
| media_type | string | 50 | Yes | - |
| caption | string | 255 | No | - |
| expires_at | datetime | - | Yes | - |
| is_archived | boolean | - | No | false |
| created_at | datetime | - | No | - |

**Add Indexes:**
- Index on `user_phone` (Key: user_phone, Type: Key)
- Index on `expires_at` (Key: expires_at, Type: Key)

---

## Step 3: Create Storage Buckets

### Profile Images Bucket
...
---

### Status Media Bucket

1. Create Bucket
2. Bucket ID: `status_media`
3. Name: `Status Media`
4. Permissions:
   - Create: Any user
   - Read: Any user
   - Update: Users with specific roles
   - Delete: Users with specific roles
5. Settings:
   - Max file size: 10 MB
   - Allowed file extensions: jpg, jpeg, png, webp, mp4

---

### Chat Media Bucket

1. Create Bucket
2. Bucket ID: `chat_media`
3. Name: `Chat Media`
4. Permissions:
   - Create: Any user
   - Read: Users with specific roles
   - Update: Users with specific roles
   - Delete: Users with specific roles
5. Settings:
   - Max file size: 50 MB
   - Allowed file extensions: jpg, jpeg, png, webp, mp4, mov, avi

---

### Documents Bucket

1. Create Bucket
2. Bucket ID: `documents`
3. Name: `Documents`
4. Permissions:
   - Create: Any user
   - Read: Users with specific roles
   - Update: Users with specific roles
   - Delete: Users with specific roles
5. Settings:
   - Max file size: 100 MB
   - Allowed file extensions: pdf, doc, docx, txt, xls, xlsx, ppt, pptx

---

## Step 4: Configure Authentication

1. Go to **Auth** → **Settings**
2. Enable **Email/Password** authentication
3. Set password security requirements:
   - Minimum length: 6 characters
   - Enable special characters

---

## Step 5: Update App Constants

Open `lib/constants/app_constants.dart` and update with your Appwrite credentials:

```dart
class AppConstants {
  // Appwrite Configuration
  static const String appwriteEndpoint = 'https://cloud.appwrite.io/v1';
  static const String appwriteProjectId = 'YOUR_PROJECT_ID'; // Get from Appwrite Console
  
  // Database ID
  static const String databaseId = 'YOUR_DATABASE_ID'; // From Step 1
  
  // Collection IDs
  static const String usersCollectionId = 'users';
  static const String chatsCollectionId = 'chats';
  static const String messagesCollectionId = 'messages';
  static const String mediaCollectionId = 'media_files';
  
  // Storage Bucket IDs
  static const String profileImagesBucketId = 'profile_images';
  static const String chatMediaBucketId = 'chat_media';
  static const String documentsBucketId = 'documents';
  
  // ... rest of the file
}
```

---

## Step 6: Security Rules

### Users Collection Rules

```json
{
  "permissions": {
    "create": ["users"],
    "read": ["users"],
    "update": ["users"],
    "delete": ["users"]
  }
}
```

### Chats Collection Rules

```json
{
  "permissions": {
    "create": ["users"],
    "read": ["users"],
    "update": ["users"],
    "delete": ["users"]
  }
}
```

### Messages Collection Rules

```json
{
  "permissions": {
    "create": ["users"],
    "read": ["users"],
    "update": ["users"],
    "delete": ["users"]
  }
}
```

---

## Step 7: Test Your Setup

1. Run the Flutter app
2. Register a new account with phone number and password
3. Check Appwrite Console → Database → Users collection
4. Verify the user document was created

---

## Troubleshooting

### Common Issues

1. **Permission Denied Errors**
   - Check collection permissions in Appwrite Console
   - Ensure user is authenticated before making requests

2. **Document Not Created**
   - Verify all required attributes are being sent
   - Check attribute types and sizes match your schema

3. **File Upload Fails**
   - Check bucket permissions
   - Verify file size is within limits
   - Ensure file extension is allowed

---

## Next Steps

After setup is complete:
1. Test user registration and login
2. Test contact syncing
3. Test sending messages
4. Test media sharing

For more information, visit the [Appwrite Documentation](https://appwrite.io/docs).
