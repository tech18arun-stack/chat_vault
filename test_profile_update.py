#!/usr/bin/env python3
"""
Test Profile Update Directly
"""

import sys
import os
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.exception import AppwriteException

# Configuration
APPWRITE_ENDPOINT = 'https://api.edizo.in/v1'
APPWRITE_PROJECT_ID = '69adba93001355436a98'
APPWRITE_API_KEY = 'standard_61436b0c1926c3e580be961b78251667fa05321ba3bcae6ac94a79e1bef616d830470df575f60f575df9a736e690e5c16529e27480e9b16a5b56a1b454db68102a87f41da5ada5703b113c80cb1ef4a4c3251e1dd54927fcfbe1b95dd8ad0cea25c94f5ebe84812307ff2d8ac8f927b602a9d4af6372bb03fab90ab77a25a393'
DATABASE_ID = '69adbd180031dc68f832'
USERS_COLLECTION_ID = 'users'

def main():
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')

    print("\n" + "="*70)
    print("  Testing Profile Update")
    print("="*70)

    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    databases = Databases(client)

    try:
        # List users to find a user ID
        print("\n[1] Listing users...")
        result = databases.list_documents(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID
        )
        
        if result['total'] == 0:
            print("  ✗ No users found!")
            return 1
        
        user_doc = result['documents'][0]
        user_id = user_doc['$id']
        user_phone = user_doc.get('phone_number', 'unknown')
        
        print(f"  ✓ Found user: {user_phone} (ID: {user_id})")
        
        # Try to update profile image
        print("\n[2] Testing profile image update...")
        test_image_url = "https://api.edizo.in/v1/storage/buckets/profile_images/files/test123/view?project=69adba93001355436a98"
        
        update_data = {
            'profile_image': test_image_url,
            'name': user_doc.get('name', 'Test User'),
            'about': user_doc.get('about', 'Test about'),
            'is_online': False
        }
        
        print(f"  Update data: {update_data}")
        
        updated_doc = databases.update_document(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID,
            document_id=user_id,
            data=update_data
        )
        
        print(f"  ✓ Update successful!")
        print(f"  New profile_image: {updated_doc.get('profile_image', 'NOT SET')}")
        
        # Verify the update
        print("\n[3] Verifying update...")
        verified_doc = databases.get_document(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID,
            document_id=user_id
        )
        
        profile_img = verified_doc.get('profile_image')
        if profile_img:
            print(f"  ✓ Profile image verified: {profile_img}")
        else:
            print(f"  ✗ Profile image NOT SET in document!")
            print(f"  Available fields: {list(verified_doc.keys())}")
        
        return 0
        
    except AppwriteException as e:
        print(f"\n✗ Appwrite Error: {e.message} (Code: {e.code})")
        print(f"  Response: {e.response}")
        
        if e.code == 401:
            print("\n  ⚠️  PERMISSION DENIED!")
            print("  The API key doesn't have permission to update user documents.")
            print("\n  FIX:")
            print("  1. Go to Appwrite Console")
            print("  2. Database → users collection → Permissions")
            print("  3. Ensure 'update(\"users\")' permission is added")
        elif e.code == 404:
            print("\n  ⚠️  COLLECTION OR DOCUMENT NOT FOUND!")
            print("  Check that the users collection exists")
        return 1
    except Exception as e:
        print(f"\n✗ Error: {e}")
        return 1

if __name__ == '__main__':
    sys.exit(main())
