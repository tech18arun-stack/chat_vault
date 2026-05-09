#!/usr/bin/env python3
"""
ChatVault Appwrite Setup Script v2.1 (Professional Grade)
------------------------------------
This script initializes the Appwrite backend for the upgraded ChatVault project.
Includes support for:
- Professional User Profiles (Username, Privacy)
- Advanced Messaging (Reactions, Edit/Delete, MimeTypes)
- Enhanced Status/Stories (View tracking)
- UI State persistence (Pinned/Archived chats)
"""

import os
import sys
import time
from typing import Dict, List, Any
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.services.storage import Storage
from appwrite.exception import AppwriteException

# ============================================================================
# CONFIGURATION
# ============================================================================
APPWRITE_ENDPOINT = 'https://api.websitescorp.com/v1'
APPWRITE_PROJECT_ID = '69fd9533001a28024546'
APPWRITE_API_KEY = 'standard_227960d5a2c272c8cf8f2a49f8aead6814d2dc4b1e8fa9996f832de990d3d3275ca4b6a59dcef03923ddc49574fff5a65ab55fb2c50d1a450ec917d443c49741e2c99044bb120aa89b644427ebbab6e8a0b2c944ca144679d82c572c6265f78455f02ddbfee90320a11185a9c068ad23cd78cd978a69990d0b3738b26af23670'
DATABASE_ID = '69fd95aa000e8d49ce20'

# ============================================================================
# COLLECTION DEFINITIONS
# ============================================================================
COLLECTIONS = {
    'users': {
        'name': 'Users',
        'permissions': ['read("any")', 'create("any")', 'update("any")'],
        'attributes': [
            {'key': 'user_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'phone_number', 'type': 'string', 'size': 20, 'required': True},
            {'key': 'username', 'type': 'string', 'size': 50, 'required': False},
            {'key': 'name', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'profile_image', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'about', 'type': 'string', 'size': 255, 'required': False, 'default': 'Hey there! I am using ChatVault.'},
            {'key': 'public_key', 'type': 'string', 'size': 2000, 'required': False},
            {'key': 'is_online', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'last_seen', 'type': 'datetime', 'required': False},
            {'key': 'show_last_seen', 'type': 'boolean', 'required': False, 'default': True},
            {'key': 'show_status', 'type': 'boolean', 'required': False, 'default': True},
            {'key': 'is_verified', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_phone', 'type': 'unique', 'attributes': ['phone_number']},
            {'key': 'idx_username', 'type': 'unique', 'attributes': ['username']},
            {'key': 'idx_user_id', 'type': 'unique', 'attributes': ['user_id']}
        ]
    },
    'chats': {
        'name': 'Chats',
        'permissions': ['read("any")', 'create("any")', 'update("any")'],
        'attributes': [
            {'key': 'chat_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'participants', 'type': 'string', 'size': 255, 'required': True, 'array': True},
            {'key': 'last_message', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'last_message_type', 'type': 'string', 'size': 50, 'required': False},
            {'key': 'last_message_time', 'type': 'datetime', 'required': False},
            {'key': 'typing_users', 'type': 'string', 'size': 255, 'required': False, 'array': True},
            {'key': 'is_group', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'group_name', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'group_image', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'admin_phones', 'type': 'string', 'size': 255, 'required': False, 'array': True},
            {'key': 'is_archived', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'is_pinned', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'is_muted', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'updated_at', 'type': 'datetime', 'required': False},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_chat_id', 'type': 'unique', 'attributes': ['chat_id']},
            {'key': 'idx_participants', 'type': 'key', 'attributes': ['participants']},
            {'key': 'idx_updated', 'type': 'key', 'attributes': ['updated_at'], 'orders': ['DESC']}
        ]
    },
    'messages': {
        'name': 'Messages',
        'permissions': ['read("any")', 'create("any")', 'update("any")'],
        'attributes': [
            {'key': 'message_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'chat_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'sender_phone', 'type': 'string', 'size': 20, 'required': True},
            {'key': 'receiver_phone', 'type': 'string', 'size': 20, 'required': False}, # Optional for Groups
            {'key': 'message_type', 'type': 'string', 'size': 50, 'required': True},
            {'key': 'message_text', 'type': 'string', 'size': 5000, 'required': False},
            {'key': 'media_url', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'media_file_id', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'reactions', 'type': 'string', 'size': 2000, 'required': False},
            {'key': 'status', 'type': 'string', 'size': 20, 'required': False, 'default': 'sent'},
            {'key': 'reply_to', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'is_edited', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'is_deleted', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'is_encrypted', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'encryption_iv', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'mime_type', 'type': 'string', 'size': 100, 'required': False},
            {'key': 'file_size', 'type': 'integer', 'required': False},
            {'key': 'duration', 'type': 'integer', 'required': False},
            {'key': 'timestamp', 'type': 'datetime', 'required': False},
            {'key': 'is_read', 'type': 'boolean', 'required': False, 'default': False}
        ],
        'indexes': [
            {'key': 'idx_chat_id', 'type': 'key', 'attributes': ['chat_id']},
            {'key': 'idx_timestamp', 'type': 'key', 'attributes': ['timestamp'], 'orders': ['DESC']}
        ]
    },
    'media_files': {
        'name': 'Media Files',
        'permissions': ['read("any")', 'create("any")', 'update("any")'],
        'attributes': [
            {'key': 'media_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'user_phone', 'type': 'string', 'size': 20, 'required': True},
            {'key': 'file_type', 'type': 'string', 'size': 50, 'required': True},
            {'key': 'file_url', 'type': 'string', 'size': 1024, 'required': True},
            {'key': 'file_name', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'mime_type', 'type': 'string', 'size': 100, 'required': False},
            {'key': 'file_size', 'type': 'integer', 'required': False},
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
        'permissions': ['read("any")', 'create("any")', 'update("any")'],
        'attributes': [
            {'key': 'status_id', 'type': 'string', 'size': 255, 'required': True},
            {'key': 'user_phone', 'type': 'string', 'size': 20, 'required': True},
            {'key': 'media_url', 'type': 'string', 'size': 1024, 'required': False},
            {'key': 'media_type', 'type': 'string', 'size': 50, 'required': True},
            {'key': 'caption', 'type': 'string', 'size': 255, 'required': False},
            {'key': 'view_count', 'type': 'integer', 'required': False, 'default': 0},
            {'key': 'viewed_users', 'type': 'string', 'size': 255, 'required': False, 'array': True},
            {'key': 'is_archived', 'type': 'boolean', 'required': False, 'default': False},
            {'key': 'expires_at', 'type': 'datetime', 'required': True},
            {'key': 'created_at', 'type': 'datetime', 'required': False}
        ],
        'indexes': [
            {'key': 'idx_user_phone', 'type': 'key', 'attributes': ['user_phone']},
            {'key': 'idx_expiry', 'type': 'key', 'attributes': ['expires_at']}
        ]
    }
}

STORAGE_BUCKETS = {
    'profile_images': {'name': 'Profile Images', 'ext': ['jpg', 'png', 'webp'], 'size': 5},
    'chat_media': {'name': 'Chat Media', 'ext': ['jpg', 'png', 'mp4', 'mov', 'pdf', 'mp3', 'wav', 'aac'], 'size': 50},
    'status_media': {'name': 'Status Media', 'ext': ['jpg', 'png', 'mp4'], 'size': 50}
}

def setup():
    client = Client().set_endpoint(APPWRITE_ENDPOINT).set_project(APPWRITE_PROJECT_ID).set_key(APPWRITE_API_KEY)
    db = Databases(client)
    st = Storage(client)

    print("Starting Professional Appwrite Setup...")

    try:
        db.get(DATABASE_ID)
        print(f"Database {DATABASE_ID} found.")
    except:
        print(f"Database {DATABASE_ID} not found. Please create it manually.")
        return

    for coll_id, config in COLLECTIONS.items():
        try:
            print(f"Syncing collection: {config['name']}...")
            db.create_collection(DATABASE_ID, coll_id, config['name'], config['permissions'])
            print(f"  Created.")
            time.sleep(1)
        except:
            print(f"  Updating permissions...")
            try:
                db.update_collection(DATABASE_ID, coll_id, config['name'], config['permissions'])
            except: pass

        for attr in config['attributes']:
            try:
                if attr['type'] == 'string':
                    db.create_string_attribute(DATABASE_ID, coll_id, attr['key'], attr['size'], attr['required'], attr.get('default'), attr.get('array', False))
                elif attr['type'] == 'boolean':
                    db.create_boolean_attribute(DATABASE_ID, coll_id, attr['key'], attr['required'], attr.get('default'))
                elif attr['type'] == 'datetime':
                    db.create_datetime_attribute(DATABASE_ID, coll_id, attr['key'], attr['required'])
                elif attr['type'] == 'integer':
                    db.create_integer_attribute(DATABASE_ID, coll_id, attr['key'], attr['required'], attr.get('default'))
                print(f"    Added: {attr['key']}")
                time.sleep(0.3)
            except: pass
        
        time.sleep(2)
        for idx in config['indexes']:
            try:
                db.create_index(DATABASE_ID, coll_id, idx['key'], idx['type'], idx['attributes'], idx.get('orders', ['ASC']))
            except: pass

    for buck_id, config in STORAGE_BUCKETS.items():
        try:
            print(f"Syncing bucket: {config['name']}...")
            st.create_bucket(buck_id, config['name'], ['read("any")', 'create("users")'], 
                             maximum_file_size=config['size'] * 1024 * 1024, 
                             allowed_file_extensions=config['ext'])
        except: pass

    print("\nProfessional Appwrite Setup Complete!")

if __name__ == '__main__':
    setup()
