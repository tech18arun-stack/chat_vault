#!/usr/bin/env python3
"""
ChatVault Appwrite Setup Script

This script creates all required collections and storage buckets
for the ChatVault application in your Appwrite project.

Requirements:
    pip install appwrite

Usage:
    python setup_appwrite.py
"""

import os
import sys
import time
from typing import Dict, List, Any, Optional
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.services.storage import Storage
from appwrite.exception import AppwriteException

# ============================================================================
# CONFIGURATION - Update these values with your Appwrite credentials
# ============================================================================

# Security: It is recommended to use environment variables for sensitive keys
APPWRITE_ENDPOINT = os.getenv('APPWRITE_ENDPOINT', 'https://api.edizo.in/v1')
APPWRITE_PROJECT_ID = os.getenv('APPWRITE_PROJECT_ID', '69adba93001355436a98')
APPWRITE_API_KEY = os.getenv('APPWRITE_API_KEY', 'standard_61436b0c1926c3e580be961b78251667fa05321ba3bcae6ac94a79e1bef616d830470df575f60f575df9a736e690e5c16529e27480e9b16a5b56a1b454db68102a87f41da5ada5703b113c80cb1ef4a4c3251e1dd54927fcfbe1b95dd8ad0cea25c94f5ebe84812307ff2d8ac8f927b602a9d4af6372bb03fab90ab77a25a393')
DATABASE_ID = os.getenv('APPWRITE_DATABASE_ID', '69adbd180031dc68f832')

# ============================================================================
# COLLECTION DEFINITIONS
# ============================================================================

COLLECTIONS = {
    'users': {
        'name': 'Users',
        'permissions': [
            'create("users")',
            'read("users")',
            'update("users")',
            'delete("users")'
        ],
        'attributes': [
            {'key': 'user_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'phone_number', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'name', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'profile_image', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'about', 'type': 'string', 'size': 255, 'required': False, 'default': 'Hello from ChatVault'},
            {'key': 'is_online', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'last_seen', 'type': 'datetime', 'required': False},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_phone_number', 'type': 'key', 'attributes': ['phone_number']},
            {'key': 'idx_user_id', 'type': 'unique', 'attributes': ['user_id']}
        ]
    },
    'chats': {
        'name': 'Chats',
        'permissions': [
            'create("users")',
            'read("users")',
            'update("users")',
            'delete("users")'
        ],
        'attributes': [
            {'key': 'chat_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'participants', 'type': 'string', 'size': 255, 'required': True, 'array': True},
            {'key': 'typing_users', 'type': 'string', 'size': 255, 'required': False, 'array': True},
            {'key': 'last_message', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'last_message_time', 'type': 'datetime', 'required': False},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_chat_id', 'type': 'unique', 'attributes': ['chat_id']},
            {'key': 'idx_participants', 'type': 'key', 'attributes': ['participants']},
            {'key': 'idx_last_message_time', 'type': 'key', 'attributes': ['last_message_time'], 'orders': ['DESC']}
        ]
    },
    'messages': {
        'name': 'Messages',
        'permissions': [
            'create("users")',
            'read("users")',
            'update("users")',
            'delete("users")'
        ],
        'attributes': [
            {'key': 'message_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'chat_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'sender_phone', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'receiver_phone', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'message_type', 'type': 'string', 'size': 50, 'required': False, 'default': 'text'},
            {'key': 'message_text', 'type': 'string', 'size': 5000, 'required': False},
            {'key': 'media_url', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'timestamp', 'type': 'datetime', 'required': False},
            {'key': 'is_read', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'reactions', 'type': 'string', 'size': 5000, 'required': False}
        ],
        'indexes': [
            {'key': 'idx_message_id', 'type': 'unique', 'attributes': ['message_id']},
            {'key': 'idx_chat_id', 'type': 'key', 'attributes': ['chat_id']},
            {'key': 'idx_timestamp', 'type': 'key', 'attributes': ['timestamp'], 'orders': ['DESC']}
        ]
    },
    'media_files': {
        'name': 'Media Files',
        'permissions': [
            'create("users")',
            'read("users")',
            'update("users")',
            'delete("users")'
        ],
        'attributes': [
            {'key': 'media_id', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'user_phone', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'file_type', 'type': 'string', 'size': 50, 'required': True},
            {'key': 'file_url', 'type': 'string', 'size': 1024, 'required': True},
            {'key': 'chat_id', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'uploaded_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_user_phone', 'type': 'key', 'attributes': ['user_phone']},
            {'key': 'idx_chat_id', 'type': 'key', 'attributes': ['chat_id']}
        ]
    },
    'statuses': {
        'name': 'Statuses',
        'permissions': [
            'create("users")',
            'read("users")',
            'update("users")',
            'delete("users")'
        ],
        'attributes': [
            {'key': 'status_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'user_phone', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'media_url', 'type': 'string', 'size': 1024, 'required': True},
            {'key': 'media_type', 'type': 'string', 'size': 50, 'required': True},
            {'key': 'caption', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'expires_at', 'type': 'datetime', 'required': True},
            {'key': 'is_archived', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_user_phone', 'type': 'key', 'attributes': ['user_phone']},
            {'key': 'idx_expires_at', 'type': 'key', 'attributes': ['expires_at']},
            {'key': 'idx_created_at', 'type': 'key', 'attributes': ['created_at'], 'orders': ['DESC']}
        ]
    }
}

# ============================================================================
# STORAGE BUCKET DEFINITIONS
# ============================================================================

STORAGE_BUCKETS = {
    'profile_images': {
        'name': 'Profile Images',
        'permissions': [
            'create("users")',
            'read("any")',
            'update("users")',
            'delete("users")'
        ],
        'max_file_size': 5242880,
        'allowed_extensions': ['jpg', 'jpeg', 'png', 'webp']
    },
    'chat_media': {
        'name': 'Chat Media',
        'permissions': [
            'create("users")',
            'read("any")',
            'update("users")',
            'delete("users")'
        ],
        'max_file_size': 30000000,
        'allowed_extensions': ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov', 'avi', 'gif']
    },
    'documents': {
        'name': 'Documents',
        'permissions': [
            'create("users")',
            'read("any")',
            'update("users")',
            'delete("users")'
        ],
        'max_file_size': 30000000,
        'allowed_extensions': ['pdf', 'doc', 'docx', 'txt', 'xls', 'xlsx', 'ppt', 'pptx']
    },
    'status_media': {
        'name': 'Status Media',
        'permissions': [
            'create("users")',
            'read("any")',
            'update("users")',
            'delete("users")'
        ],
        'max_file_size': 52428800, # Increased to 50MB
        'allowed_extensions': ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'gif']
    }
}


def initialize_client():
    """Initialize and return the Appwrite client."""
    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)
    return client


def create_collection(databases: Databases, collection_id: str, collection_config: Dict[str, Any]) -> bool:
    """Create a collection with attributes and indexes."""
    print(f"\n{'='*60}")
    print(f"Creating Collection: {collection_config['name']} ({collection_id})")
    print(f"{'='*60}")
    
    try:
        # Create collection
        print(f"  [1] Creating collection...")
        collection = databases.create_collection(
            database_id=DATABASE_ID,
            collection_id=collection_id,
            name=collection_config['name'],
            permissions=collection_config['permissions']
        )
        print(f"  [OK] Collection created successfully")
        
    except AppwriteException as e:
        if 'already exists' in str(e).lower():
            print(f"  [SKIP] Collection already exists")
        else:
            print(f"  [ERROR] Error creating collection: {e.message}")
            return False
    
    # Create attributes
    print(f"  [1] Creating attributes...")
    for attr in collection_config['attributes']:
        for attempt in range(3):
            try:
                if attr['type'] == 'string':
                    databases.create_string_attribute(
                        database_id=DATABASE_ID,
                        collection_id=collection_id,
                        key=attr['key'],
                        size=attr['size'],
                        required=attr.get('required', False),
                        array=attr.get('array', False),
                        default=attr.get('default', None)
                    )
                elif attr['type'] == 'datetime':
                    databases.create_datetime_attribute(
                        database_id=DATABASE_ID,
                        collection_id=collection_id,
                        key=attr['key'],
                        required=attr.get('required', False),
                        array=attr.get('array', False),
                        default=attr.get('default', None)
                    )
                elif attr['type'] == 'boolean':
                    databases.create_boolean_attribute(
                        database_id=DATABASE_ID,
                        collection_id=collection_id,
                        key=attr['key'],
                        required=attr.get('required', False),
                        default=attr.get('default', None)
                    )
                elif attr['type'] == 'integer':
                    databases.create_integer_attribute(
                        database_id=DATABASE_ID,
                        collection_id=collection_id,
                        key=attr['key'],
                        required=attr.get('required', False),
                        min=attr.get('min', None),
                        max=attr.get('max', None),
                        default=attr.get('default', None)
                    )
                elif attr['type'] == 'float' or attr['type'] == 'double':
                    databases.create_float_attribute(
                        database_id=DATABASE_ID,
                        collection_id=collection_id,
                        key=attr['key'],
                        required=attr.get('required', False),
                        min=attr.get('min', None),
                        max=attr.get('max', None),
                        default=attr.get('default', None)
                    )
                print(f"      [OK] Attribute '{attr['key']}' created")
                break
            except AppwriteException as e:
                if 'already exists' in str(e).lower():
                    print(f"      [SKIP] Attribute '{attr['key']}' already exists")
                    break
                else:
                    print(f"      [RETRY] Attempt {attempt+1} failed: {e.message}")
                    time.sleep(2)
    
    # Critical: Wait for attributes to propagate
    print(f"  [WAIT] Waiting for attributes to propagate...")
    time.sleep(3)

    # Create indexes
    print(f"  [1] Creating indexes...")
    for idx in collection_config['indexes']:
        for attempt in range(3):
            try:
                databases.create_index(
                    database_id=DATABASE_ID,
                    collection_id=collection_id,
                    key=idx['key'],
                    type=idx['type'],
                    attributes=idx['attributes'],
                    orders=idx.get('orders', ['ASC'])
                )
                print(f"      [OK] Index '{idx['key']}' created")
                break
            except AppwriteException as e:
                if 'already exists' in str(e).lower():
                    print(f"      [SKIP] Index '{idx['key']}' already exists")
                    break
                else:
                    print(f"      [RETRY] Attempt {attempt+1} failed: {e.message}")
                    time.sleep(2)
    
    return True


def create_bucket(storage: Storage, bucket_id: str, bucket_config: Dict[str, Any]) -> bool:
    """Create a storage bucket."""
    print(f"\n{'='*60}")
    print(f"Creating Storage Bucket: {bucket_config['name']} ({bucket_id})")
    print(f"{'='*60}")
    
    try:
        bucket = storage.create_bucket(
            bucket_id=bucket_id,
            name=bucket_config['name'],
            permissions=bucket_config['permissions'],
            maximum_file_size=bucket_config['max_file_size'],
            allowed_file_extensions=bucket_config['allowed_extensions']
        )
        print(f"  [OK] Bucket created successfully")
        print(f"      - Max file size: {bucket_config['max_file_size'] / 1024 / 1024:.1f} MB")
        print(f"      - Allowed extensions: {', '.join(bucket_config['allowed_extensions'])}")
        return True
        
    except AppwriteException as e:
        if 'already exists' in str(e).lower():
            try:
                print(f"  [UPDATE] Bucket already exists, updating permissions...")
                storage.update_bucket(
                    bucket_id=bucket_id,
                    name=bucket_config['name'],
                    permissions=bucket_config['permissions'],
                    maximum_file_size=bucket_config['max_file_size'],
                    allowed_file_extensions=bucket_config['allowed_extensions']
                )
                print(f"      [OK] Bucket permissions successfully updated")
                return True
            except AppwriteException as update_e:
                print(f"      [ERROR] Could not update bucket: {update_e.message}")
                return False
        else:
            print(f"  [ERROR] Error creating bucket: {e.message}")
            return False


def update_flutter_constants(collection_ids, bucket_ids):
    """Update the Flutter app_constants.dart file with created IDs."""
    print(f"\n{'='*60}")
    print(f"Updating Flutter Constants File")
    print(f"{'='*60}")
    
    constants_file = os.path.join(
        os.path.dirname(__file__),
        'chat_vault',
        'lib',
        'constants',
        'app_constants.dart'
    )

    try:
        with open(constants_file, 'r', encoding='utf-8') as f:
            content = f.read()

        replacements = {
            'YOUR_USERS_COLLECTION_ID': collection_ids.get('users', ''),
            'YOUR_CHATS_COLLECTION_ID': collection_ids.get('chats', ''),
            'YOUR_MESSAGES_COLLECTION_ID': collection_ids.get('messages', ''),
            'YOUR_MEDIA_COLLECTION_ID': collection_ids.get('media_files', ''),
            'YOUR_STATUS_COLLECTION_ID': collection_ids.get('statuses', ''),
            'YOUR_PROFILE_IMAGES_BUCKET_ID': bucket_ids.get('profile_images', ''),
            'YOUR_CHAT_MEDIA_BUCKET_ID': bucket_ids.get('chat_media', ''),
            'YOUR_DOCUMENTS_BUCKET_ID': bucket_ids.get('documents', ''),
            'YOUR_STATUS_MEDIA_BUCKET_ID': bucket_ids.get('status_media', ''),
        }

        for old_value, new_value in replacements.items():
            content = content.replace(old_value, new_value)

        with open(constants_file, 'w', encoding='utf-8') as f:
            f.write(content)

        print(f"  [OK] Constants file updated: {constants_file}")
        
    except Exception as e:
        print(f"  [ERROR] Error updating constants file: {e}")


def main():
    """Main function to set up Appwrite collections and buckets."""
    # Set console to UTF-8
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')
    
    print("\n" + "="*60)
    print("  ChatVault Appwrite Setup")
    print("="*60)
    print(f"\nEndpoint: {APPWRITE_ENDPOINT}")
    print(f"Project ID: {APPWRITE_PROJECT_ID}")
    print(f"Database ID: {DATABASE_ID}")

    # Initialize client
    client = initialize_client()
    databases = Databases(client)
    storage = Storage(client)

    # Create collections
    collection_ids = {}
    print("\n\n" + "="*60)
    print("  CREATING COLLECTIONS")
    print("="*60)

    for collection_id, config in COLLECTIONS.items():
        result = create_collection(databases, collection_id, config)
        if result:
            collection_ids[collection_id] = collection_id

    # Create storage buckets
    bucket_ids = {}
    print("\n\n" + "="*60)
    print("  CREATING STORAGE BUCKETS")
    print("="*60)

    for bucket_id, config in STORAGE_BUCKETS.items():
        result = create_bucket(storage, bucket_id, config)
        if result:
            bucket_ids[bucket_id] = bucket_id

    # Update Flutter constants
    if collection_ids and bucket_ids:
        update_flutter_constants(collection_ids, bucket_ids)

    # Print summary
    print("\n\n" + "="*60)
    print("  SETUP COMPLETE!")
    print("="*60)

    print("\n[Collection IDs]:")
    for name, id in collection_ids.items():
        print(f"   - {name}: {id}")

    print("\n[Storage Bucket IDs]:")
    for name, id in bucket_ids.items():
        print(f"   - {name}: {id}")

    print("\n\n[Next Steps]:")
    print("   1. Verify the updated app_constants.dart file")
    print("   2. Run: flutter pub get")
    print("   3. Run: flutter run")
    print("\n")


if __name__ == '__main__':
    main()
