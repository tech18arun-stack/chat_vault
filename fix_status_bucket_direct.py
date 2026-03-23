#!/usr/bin/env python3
"""
Fix Status Bucket Permissions using direct API calls
This bypasses potential SDK issues
"""

import json
import urllib.request
import urllib.error

# Configuration
APPWRITE_ENDPOINT = 'https://api.edizo.in/v1'
APPWRITE_PROJECT_ID = '69adba93001355436a98'
APPWRITE_API_KEY = 'standard_61436b0c1926c3e580be961b78251667fa05321ba3bcae6ac94a79e1bef616d830470df575f60f575df9a736e690e5c16529e27480e9b16a5b56a1b454db68102a87f41da5ada5703b113c80cb1ef4a4c3251e1dd54927fcfbe1b95dd8ad0cea25c94f5ebe84812307ff2d8ac8f927b602a9d4af6372bb03fab90ab77a25a393'
STATUS_MEDIA_BUCKET_ID = 'status_media'

def update_bucket():
    """Update bucket using direct API call"""
    url = f"{APPWRITE_ENDPOINT}/storage/buckets/{STATUS_MEDIA_BUCKET_ID}"
    
    data = {
        "name": "Status Media",
        "permissions": [
            'create("users")',
            'read("any")',
            'update("users")',
            'delete("users")'
        ],
        "maximumFileSize": 30000000,
        "allowedFileExtensions": ["jpg", "jpeg", "png", "webp", "mp4", "gif", "mov"],
        "enabled": True
    }
    
    headers = {
        'Content-Type': 'application/json',
        'X-Appwrite-Key': APPWRITE_API_KEY,
        'X-Appwrite-Project': APPWRITE_PROJECT_ID
    }
    
    try:
        req = urllib.request.Request(url, data=json.dumps(data).encode('utf-8'), headers=headers, method='PUT')
        with urllib.request.urlopen(req) as response:
            result = json.loads(response.read().decode('utf-8'))
            return True, result
    except urllib.error.HTTPError as e:
        return False, f"HTTP Error {e.code}: {e.read().decode('utf-8')}"
    except urllib.error.URLError as e:
        return False, f"URL Error: {e.reason}"
    except Exception as e:
        return False, f"Error: {str(e)}"

def get_bucket():
    """Get bucket info using direct API call"""
    url = f"{APPWRITE_ENDPOINT}/storage/buckets/{STATUS_MEDIA_BUCKET_ID}"
    
    headers = {
        'Content-Type': 'application/json',
        'X-Appwrite-Key': APPWRITE_API_KEY,
        'X-Appwrite-Project': APPWRITE_PROJECT_ID
    }
    
    try:
        req = urllib.request.Request(url, headers=headers, method='GET')
        with urllib.request.urlopen(req) as response:
            result = json.loads(response.read().decode('utf-8'))
            return True, result
    except urllib.error.HTTPError as e:
        return False, f"HTTP Error {e.code}: {e.read().decode('utf-8')}"
    except Exception as e:
        return False, f"Error: {str(e)}"

def main():
    import sys
    if sys.platform == 'win32':
        import os
        os.system('chcp 65001 > nul')
    
    print("\n" + "="*70)
    print("  Fixing Status Bucket Permissions (Direct API)")
    print("="*70)
    
    # Get current state
    print("\n[1] Fetching current bucket configuration...")
    success, result = get_bucket()
    if success:
        print(f"  ✓ Bucket: {result.get('name', 'Unknown')}")
        print(f"  ✓ Enabled: {result.get('enabled', True)}")
        print(f"  ✓ Permissions: {len(result.get('permissions', []))}")
        print(f"  ✓ Max file size: {result.get('maximumFileSize', 'Not set')}")
        print(f"  ✓ Extensions: {', '.join(result.get('allowedFileExtensions', [])) or 'Not set'}")
    else:
        print(f"  ✗ Failed to fetch bucket: {result}")
    
    # Update bucket
    print("\n[2] Updating bucket permissions...")
    success, result = update_bucket()
    if success:
        print(f"  ✓ Bucket updated successfully!")
        print(f"  ✓ Permissions: {result.get('permissions', [])}")
        print(f"  ✓ Max file size: {result.get('maximumFileSize', 'Not set')}")
        print(f"  ✓ Extensions: {', '.join(result.get('allowedFileExtensions', [])) or 'Not set'}")
    else:
        print(f"  ✗ Failed to update bucket: {result}")
        print("\n  ⚠️  MANUAL ACTION REQUIRED:")
        print("  1. Login to Appwrite Console")
        print("  2. Go to Storage → status_media")
        print("  3. Manually add permissions:")
        print("     - create(\"users\")")
        print("     - read(\"any\")")
        print("     - update(\"users\")")
        print("     - delete(\"users\")")
        print("  4. Set Max file size: 30000000 (30MB)")
        print("  5. Set Allowed extensions: jpg, jpeg, png, webp, mp4, gif, mov")
    
    # Verify
    print("\n[3] Verifying changes...")
    success, result = get_bucket()
    if success:
        permissions = result.get('permissions', [])
        required = ['create("users")', 'read("any")', 'update("users")', 'delete("users")']
        missing = [p for p in required if p not in permissions]
        
        if missing:
            print(f"  ⚠️  Permissions still missing: {missing}")
            print("\n  ⚠️  The API key may not have sufficient permissions.")
            print("  Please configure manually in Appwrite Console.")
        else:
            print(f"  ✓ All permissions configured correctly!")
            
        print(f"\n  Final Configuration:")
        print(f"    - Permissions: {len(permissions)} set")
        print(f"    - Max file size: {result.get('maximumFileSize', 'Not set')}")
        print(f"    - Extensions: {', '.join(result.get('allowedFileExtensions', [])) or 'Not set'}")
    else:
        print(f"  ✗ Failed to verify: {result}")
    
    print("\n" + "="*70)
    print()

if __name__ == '__main__':
    main()
