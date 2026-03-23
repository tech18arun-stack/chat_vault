# ChatVault Status System Diagnostic Script
# Run this to check if your Appwrite setup is correct

import os
import sys
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.services.storage import Storage
from appwrite.exception import AppwriteException

# Configuration
APPWRITE_ENDPOINT = 'https://api.edizo.in/v1'
APPWRITE_PROJECT_ID = '69adba93001355436a98'
APPWRITE_API_KEY = 'standard_61436b0c1926c3e580be961b78251667fa05321ba3bcae6ac94a79e1bef616d830470df575f60f575df9a736e690e5c16529e27480e9b16a5b56a1b454db68102a87f41da5ada5703b113c80cb1ef4a4c3251e1dd54927fcfbe1b95dd8ad0cea25c94f5ebe84812307ff2d8ac8f927b602a9d4af6372bb03fab90ab77a25a393'
DATABASE_ID = '69adbd180031dc68f832'

# Expected IDs
STATUS_COLLECTION_ID = 'statuses'
STATUS_MEDIA_BUCKET_ID = 'status_media'

def main():
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')

    print("\n" + "="*60)
    print("  ChatVault Status System Diagnostic")
    print("="*60)
    print(f"\nEndpoint: {APPWRITE_ENDPOINT}")
    print(f"Project ID: {APPWRITE_PROJECT_ID}")
    print(f"Database ID: {DATABASE_ID}")

    # Initialize client
    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    databases = Databases(client)
    storage = Storage(client)

    print("\n" + "="*60)
    print("  CHECKING COLLECTIONS")
    print("="*60)

    # Check if statuses collection exists
    try:
        print(f"\nChecking collection: {STATUS_COLLECTION_ID}...")
        collection = databases.get_collection(
            database_id=DATABASE_ID,
            collection_id=STATUS_COLLECTION_ID,
        )
        print(f"✓ Collection exists: {collection['name']}")
        print(f"  ID: {collection['$id']}")
        
        # Check attributes
        print("\n  Attributes:")
        for attr in collection.get('attributes', []):
            print(f"    - {attr['key']} ({attr['type']})")
        
        # Check indexes
        print("\n  Indexes:")
        for idx in collection.get('indexes', []):
            print(f"    - {idx['key']} ({idx['type']})")
            
    except AppwriteException as e:
        print(f"✗ Collection not found or error: {e.message} (Code: {e.code})")
        print("\n  ACTION REQUIRED: Create the 'statuses' collection in Appwrite Console")
        print("  Follow APPWRITE_SETUP.md for collection schema")

    print("\n" + "="*60)
    print("  CHECKING STORAGE BUCKETS")
    print("="*60)

    # Check if status_media bucket exists
    try:
        print(f"\nChecking bucket: {STATUS_MEDIA_BUCKET_ID}...")
        bucket = storage.get_bucket(bucket_id=STATUS_MEDIA_BUCKET_ID)
        print(f"✓ Bucket exists: {bucket['name']}")
        print(f"  ID: {bucket['$id']}")
        print(f"  Max file size: {bucket.get('maximum_file_size', 'N/A')} bytes")
        print(f"  Allowed extensions: {', '.join(bucket.get('allowed_file_extensions', []))}")
        
    except AppwriteException as e:
        print(f"✗ Bucket not found or error: {e.message} (Code: {e.code})")
        print("\n  ACTION REQUIRED: Create the 'status_media' bucket in Appwrite Console")
        print("  Follow APPWRITE_SETUP.md for bucket configuration")

    print("\n" + "="*60)
    print("  CHECKING EXISTING STATUSES")
    print("="*60)

    try:
        print("\nQuerying statuses collection...")
        result = databases.list_documents(
            database_id=DATABASE_ID,
            collection_id=STATUS_COLLECTION_ID,
        )
        print(f"✓ Found {result['total']} status documents")
        
        if result['total'] > 0:
            print("\n  Recent statuses:")
            for doc in result['documents'][:5]:
                print(f"    - ID: {doc['$id']}, User: {doc.get('user_phone', 'N/A')}, Type: {doc.get('media_type', 'N/A')}")
        
    except AppwriteException as e:
        print(f"✗ Error querying statuses: {e.message} (Code: {e.code})")

    print("\n" + "="*60)
    print("  DIAGNOSTIC COMPLETE")
    print("="*60)
    print("\nIf any checks failed:")
    print("1. Open Appwrite Console: https://cloud.appwrite.io")
    print("2. Navigate to your project")
    print("3. Create missing collections/buckets as described in APPWRITE_SETUP.md")
    print("4. Run this diagnostic again to verify")
    print("\n")

if __name__ == '__main__':
    main()
