# ChatVault Appwrite Setup Script

This Python script automatically creates all required collections and storage buckets for your ChatVault application in Appwrite.

## Prerequisites

- Python 3.8 or higher
- pip (Python package manager)
- Appwrite project (already created)

## Installation

1. **Install Python dependencies:**

   ```bash
   pip install -r requirements.txt
   ```

2. **Verify configuration:**

   The script uses the following configuration (already set from your Flutter app):
   
   - **Endpoint:** `https://api.edizo.in/v1`
   - **Project ID:** `69adba93001355436a98`
   - **Database ID:** `69adbd180031dc68f832`
   - **API Key:** (included in script)

## What the Script Creates

### Collections (4)

| Collection ID | Name | Description |
|--------------|------|-------------|
| `users` | Users | User profiles and authentication data |
| `chats` | Chats | Chat conversation metadata |
| `messages` | Messages | All chat messages |
| `media_files` | Media Files | References to uploaded media |

### Storage Buckets (3)

| Bucket ID | Name | Max Size | Allowed Extensions |
|-----------|------|----------|-------------------|
| `profile_images` | Profile Images | 5 MB | jpg, jpeg, png, webp |
| `chat_media` | Chat Media | 50 MB | jpg, jpeg, png, webp, mp4, mov, avi, gif |
| `documents` | Documents | 100 MB | pdf, doc, docx, txt, xls, xlsx, ppt, pptx |

## Usage

Run the setup script:

```bash
python setup_appwrite.py
```

The script will:

1. ✅ Create all 4 collections with attributes and indexes
2. ✅ Create all 3 storage buckets with permissions
3. ✅ Automatically update `lib/constants/app_constants.dart` with the created IDs

## Expected Output

```
============================================================
  ChatVault Appwrite Setup
============================================================

Endpoint: https://api.edizo.in/v1
Project ID: 69adba93001355436a98
Database ID: 69adbd180031dc68f832

============================================================
  CREATING COLLECTIONS
============================================================

============================================================
Creating Collection: Users (users)
============================================================
  → Creating collection...
  ✓ Collection created successfully
  → Creating attributes...
    ✓ Attribute 'user_id' created
    ✓ Attribute 'phone_number' created
    ...
  → Creating indexes...
    ✓ Index 'idx_phone_number' created
    ✓ Index 'idx_user_id' created

... (repeats for all collections)

============================================================
  SETUP COMPLETE!
============================================================

📋 Collection IDs:
   - users: users
   - chats: chats
   - messages: messages
   - media_files: media_files

📦 Storage Bucket IDs:
   - profile_images: profile_images
   - chat_media: chat_media
   - documents: documents

✅ Next Steps:
   1. Verify the updated app_constants.dart file
   2. Run: flutter pub get
   3. Run: flutter run
```

## Manual Configuration (Alternative)

If you prefer to create collections manually in the Appwrite Console:

1. Go to your Appwrite project
2. Navigate to **Database** → Select your database
3. Create each collection with the specified attributes and indexes
4. Go to **Storage** and create each bucket
5. Update `lib/constants/app_constants.dart` with the IDs

## Troubleshooting

### Error: "Collection already exists"
The script will skip collections that already exist. This is normal.

### Error: "Permission denied"
Ensure your API key has sufficient permissions to create collections and buckets.

### Error: "Database not found"
Verify the `DATABASE_ID` in the script matches your Appwrite database.

## Security Notes

⚠️ **Important:** The API key in this script has admin privileges. 

- Do not commit this script to public repositories
- Store the API key securely
- Consider using environment variables for production:

  ```python
  import os
  APPWRITE_API_KEY = os.environ.get('APPWRITE_API_KEY')
  ```

## Support

For issues or questions:
- Check the [Appwrite Documentation](https://appwrite.io/docs)
- Review the [ChatVault README](../chat_vault/README.md)
