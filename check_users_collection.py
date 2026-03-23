#!/usr/bin/env python3
"""
Check Users Collection Permissions for Profile Update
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
    print("  Users Collection Permission Checker")
    print("="*70)
    print(f"\nEndpoint: {APPWRITE_ENDPOINT}")
    print(f"Project ID: {APPWRITE_PROJECT_ID}")
    print(f"Database ID: {DATABASE_ID}")

    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    databases = Databases(client)

    print("\n" + "="*70)
    print("  CHECKING USERS COLLECTION")
    print("="*70)

    try:
        collection = databases.get_collection(
            database_id=DATABASE_ID,
            collection_id=USERS_COLLECTION_ID,
        )
        
        print(f"\n✓ Collection exists: {collection['name']}")
        print(f"  ID: {collection['$id']}")
        
        # Check permissions
        permissions = collection.get('permissions', [])
        print(f"\nCollection Permissions ({len(permissions)}):")
        for perm in permissions:
            print(f"  - {perm}")
        
        # Check required permissions
        print("\n" + "="*70)
        print("  REQUIRED PERMISSIONS FOR PROFILE UPDATE")
        print("="*70)
        
        required = ['create("users")', 'read("users")', 'update("users")', 'delete("users")']
        missing = []
        
        for perm in required:
            if perm in permissions:
                print(f"  ✓ {perm}")
            else:
                print(f"  ✗ {perm} - MISSING")
                missing.append(perm)
        
        if missing:
            print(f"\n⚠️  WARNING: {len(missing)} permission(s) missing!")
            print("\n  ACTION REQUIRED:")
            print("  1. Go to Appwrite Console")
            print("  2. Database → users collection → Permissions")
            print("  3. Add missing permissions:")
            for perm in missing:
                print(f"     - {perm}")
            return 1
        else:
            print("\n✅ All required permissions are set!")
            
        # Check attributes
        print("\n" + "="*70)
        print("  COLLECTION ATTRIBUTES")
        print("="*70)
        
        attributes = collection.get('attributes', [])
        print(f"\nAttributes ({len(attributes)}):")
        for attr in attributes:
            print(f"  - {attr['key']} ({attr['type']})")
        
        # Check if profile_image attribute exists
        profile_image_attr = next((a for a in attributes if a['key'] == 'profile_image'), None)
        if profile_image_attr:
            print(f"\n✓ profile_image attribute exists")
        else:
            print(f"\n✗ profile_image attribute NOT FOUND!")
            print("  Need to add 'profile_image' attribute (type: string, size: 1024)")
            
    except AppwriteException as e:
        print(f"\n✗ Error: {e.message} (Code: {e.code})")
        print("\n  TROUBLESHOOTING:")
        print("  1. Verify collection ID is correct")
        print("  2. Check API key has Database permissions")
        print("  3. Ensure Appwrite server is accessible")
        return 1
    except Exception as e:
        print(f"\n✗ Unexpected error: {e}")
        return 1
    
    print("\n" + "="*70)
    print("  CHECK COMPLETE")
    print("="*70)
    print()
    
    return 0

if __name__ == '__main__':
    sys.exit(main())
