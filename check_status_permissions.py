#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
ChatVault Status Bucket Permission Checker
Run this to check if your Appwrite storage bucket has correct permissions
"""

import os
import sys
from appwrite.client import Client
from appwrite.services.storage import Storage
from appwrite.exception import AppwriteException

# Configuration
APPWRITE_ENDPOINT = 'https://api.edizo.in/v1'
APPWRITE_PROJECT_ID = '69adba93001355436a98'
APPWRITE_API_KEY = 'standard_61436b0c1926c3e580be961b78251667fa05321ba3bcae6ac94a79e1bef616d830470df575f60f575df9a736e690e5c16529e27480e9b16a5b56a1b454db68102a87f41da5ada5703b113c80cb1ef4a4c3251e1dd54927fcfbe1b95dd8ad0cea25c94f5ebe84812307ff2d8ac8f927b602a9d4af6372bb03fab90ab77a25a393'
STATUS_MEDIA_BUCKET_ID = 'status_media'

# Expected permissions
EXPECTED_PERMISSIONS = [
    'create("users")',
    'read("any")',
    'update("users")',
    'delete("users")'
]

def main():
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')

    print("\n" + "="*70)
    print("  ChatVault Status Bucket Permission Checker")
    print("="*70)
    print(f"\nEndpoint: {APPWRITE_ENDPOINT}")
    print(f"Project ID: {APPWRITE_PROJECT_ID}")
    print(f"Bucket ID: {STATUS_MEDIA_BUCKET_ID}")

    # Initialize client
    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    storage = Storage(client)

    print("\n" + "="*70)
    print("  CHECKING BUCKET CONFIGURATION")
    print("="*70)

    try:
        print(f"\nFetching bucket: {STATUS_MEDIA_BUCKET_ID}...")
        bucket = storage.get_bucket(bucket_id=STATUS_MEDIA_BUCKET_ID)
        
        print(f"\n✓ Bucket exists: {bucket['name']}")
        print(f"  ID: {bucket['$id']}")
        print(f"  Enabled: {bucket.get('enabled', True)}")
        print(f"  Max file size: {bucket.get('maximum_file_size', 'Not set')} bytes")
        print(f"  Allowed extensions: {', '.join(bucket.get('allowed_file_extensions', [])) or 'Not set'}")
        
        # Check permissions
        print("\n" + "="*70)
        print("  CHECKING BUCKET PERMISSIONS")
        print("="*70)
        
        permissions = bucket.get('permissions', [])
        print(f"\nCurrent permissions ({len(permissions)}):")
        for perm in permissions:
            print(f"  - {perm}")
        
        # Validate permissions
        print("\n" + "="*70)
        print("  PERMISSION VALIDATION")
        print("="*70)
        
        missing = []
        for expected in EXPECTED_PERMISSIONS:
            if expected in permissions:
                print(f"  ✓ {expected}")
            else:
                print(f"  ✗ {expected} - MISSING")
                missing.append(expected)
        
        if missing:
            print(f"\n⚠️  WARNING: {len(missing)} permission(s) missing!")
            print("\n  ACTION REQUIRED:")
            print("  1. Go to Appwrite Console: https://cloud.appwrite.io")
            print("  2. Navigate to Storage → status_media → Permissions")
            print("  3. Add the missing permissions:")
            for perm in missing:
                print(f"     - {perm}")
            print("\n  Or run: python fix_status_bucket.py")
            return 1
        else:
            print("\n✅ All required permissions are set correctly!")
            
        # Validate file size limit
        print("\n" + "="*70)
        print("  FILE SIZE LIMIT CHECK")
        print("="*70)
        
        max_size = bucket.get('maximum_file_size')
        if max_size is None:
            print("  ⚠️  WARNING: Max file size not set!")
            print("  Recommended: 30000000 (30MB)")
        elif max_size < 30000000:
            print(f"  ⚠️  WARNING: Max file size ({max_size}) is less than recommended (30MB)")
        else:
            print(f"  ✓ Max file size: {max_size} bytes ({max_size // 1000000}MB)")
            
        # Validate allowed extensions
        print("\n" + "="*70)
        print("  FILE EXTENSIONS CHECK")
        print("="*70)
        
        extensions = bucket.get('allowed_file_extensions', [])
        required_extensions = ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov']
        
        if not extensions:
            print("  ⚠️  WARNING: No file extensions configured!")
            print(f"  Recommended: {', '.join(required_extensions)}")
        else:
            print(f"  Current extensions: {', '.join(extensions)}")
            missing_ext = [ext for ext in required_extensions if ext not in extensions]
            if missing_ext:
                print(f"  ⚠️  Missing recommended extensions: {', '.join(missing_ext)}")
            else:
                print("  ✓ All recommended extensions are configured")
        
        print("\n" + "="*70)
        print("  DIAGNOSTIC COMPLETE")
        print("="*70)
        print("\n✅ Status bucket is properly configured!")
        print("\nIf status uploads still fail:")
        print("1. Check that the user is authenticated")
        print("2. Verify the file exists and is accessible")
        print("3. Check Flutter console logs for detailed errors")
        print("4. Run: flutter run for verbose output")
        print()
        
        return 0
        
    except AppwriteException as e:
        print(f"\n✗ Error: {e.message} (Code: {e.code})")
        print("\n  TROUBLESHOOTING:")
        print("  1. Verify the bucket ID is correct")
        print("  2. Check that the API key has Storage permissions")
        print("  3. Ensure the Appwrite server is accessible")
        print("  4. Try: curl https://api.edizo.in/v1/health")
        print()
        return 1
    except Exception as e:
        print(f"\n✗ Unexpected error: {e}")
        return 1

if __name__ == '__main__':
    sys.exit(main())
