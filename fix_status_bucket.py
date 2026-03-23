# Fix Status Media Bucket Configuration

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

def main():
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')

    print("\n" + "="*60)
    print("  Fixing Status Media Bucket Configuration")
    print("="*60)

    # Initialize client
    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    storage = Storage(client)

    try:
        print(f"\nUpdating bucket: {STATUS_MEDIA_BUCKET_ID}...")
        
        bucket = storage.update_bucket(
            bucket_id=STATUS_MEDIA_BUCKET_ID,
            name='Status Media',
            permissions=[
                'create("users")',
                'read("any")',
                'update("users")',
                'delete("users")'
            ],
            maximum_file_size=30000000,  # 30MB (Appwrite limit)
            allowed_file_extensions=['jpg', 'jpeg', 'png', 'webp', 'mp4', 'gif', 'mov'],
            enabled=True,
        )
        
        print(f"✓ Bucket updated successfully!")
        print(f"  Name: {bucket['name']}")
        print(f"  Max file size: {bucket.get('maximum_file_size', 'N/A')} bytes")
        print(f"  Allowed extensions: {', '.join(bucket.get('allowed_file_extensions', []))}")
        print(f"  Enabled: {bucket.get('enabled', True)}")
        
    except AppwriteException as e:
        print(f"✗ Error updating bucket: {e.message} (Code: {e.code})")
        print("\n  Please manually update the bucket in Appwrite Console:")
        print("  1. Go to Storage → status_media")
        print("  2. Set Max file size: 52428800 (50MB)")
        print("  3. Set Allowed extensions: jpg, jpeg, png, webp, mp4, gif, mov")
        print("  4. Ensure bucket is enabled")

    print("\n" + "="*60)
    print("  COMPLETE")
    print("="*60)
    print("\n")

if __name__ == '__main__':
    main()
