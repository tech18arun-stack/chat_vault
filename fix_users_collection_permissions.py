#!/usr/bin/env python3
"""
Fix Users Collection Permissions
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
    print("  Fixing Users Collection Permissions")
    print("="*70)

    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    databases = Databases(client)

    try:
        print(f"\nUpdating users collection permissions...")
        
        # Note: The SDK may not actually apply permissions
        # This is a known Appwrite limitation
        collection = databases.update_collection(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID,
            name='Users',
            permissions=[
                'create("users")',
                'read("users")',
                'update("users")',
                'delete("users")'
            ]
        )
        
        print(f"\n✓ Collection updated!")
        print(f"  Permissions: {collection.get('permissions', [])}")
        
        # Verify
        print("\nVerifying permissions...")
        collection = databases.get_collection(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID,
        )
        
        perms = collection.get('permissions', [])
        if len(perms) == 0:
            print("\n⚠️  WARNING: Permissions still empty!")
            print("\n⚠️  The API key doesn't have permission to modify collection permissions.")
            print("\n  MANUAL FIX REQUIRED:")
            print("  1. Go to Appwrite Console: https://api.edizo.in/v1")
            print("  2. Database → users collection → Permissions")
            print("  3. Add these 4 permissions manually:")
            print("     - create(\"users\")")
            print("     - read(\"users\")")
            print("     - update(\"users\")")
            print("     - delete(\"users\")")
            return 1
        else:
            print(f"\n✅ Permissions verified: {len(perms)} set")
            return 0
            
    except AppwriteException as e:
        print(f"\n✗ Error: {e.message} (Code: {e.code})")
        print("\n  MANUAL FIX REQUIRED:")
        print("  1. Go to Appwrite Console: https://api.edizo.in/v1")
        print("  2. Database → users collection → Permissions")
        print("  3. Add these 4 permissions:")
        print("     - create(\"users\")")
        print("     - read(\"users\")")
        print("     - update(\"users\")")
        print("     - delete(\"users\")")
        return 1
    except Exception as e:
        print(f"\n✗ Unexpected error: {e}")
        return 1

if __name__ == '__main__':
    sys.exit(main())
