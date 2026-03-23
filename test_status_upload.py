# Test Status Upload
# This script tests if status upload works correctly

import os
import sys
from appwrite.client import Client
from appwrite.services.databases import Databases
from appwrite.services.storage import Storage
from appwrite.exception import AppwriteException
from appwrite.input_file import InputFile
import uuid
from datetime import datetime, timedelta

# Configuration
APPWRITE_ENDPOINT = 'https://api.edizo.in/v1'
APPWRITE_PROJECT_ID = '69adba93001355436a98'
APPWRITE_API_KEY = 'standard_d6a8d72f6954c7612678a36e541f2bdbcfae7d298aef34500e5000aca64463cf238711e3268f94c7734a6a5b16bb910ccef9549dc57636a6357801e620b0e98bcb9b0550409bdef123a1f3a3b27c43d6f9c3b1582348df217e0ece3ed33cd2895f44c8a1e8e7fe6bae6f6fb86d51872c90baa60956f9c93709f12acefac9e69b'
DATABASE_ID = '69adbd180031dc68f832'
STATUS_COLLECTION_ID = 'statuses'
STATUS_MEDIA_BUCKET_ID = 'status_media'

def main():
    if sys.platform == 'win32':
        os.system('chcp 65001 > nul')

    print("\n" + "="*60)
    print("  Testing Status Upload")
    print("="*60)

    # Initialize client
    client = Client()
    client.set_endpoint(APPWRITE_ENDPOINT)
    client.set_project(APPWRITE_PROJECT_ID)
    client.set_key(APPWRITE_API_KEY)

    databases = Databases(client)
    storage = Storage(client)

    # Test 1: Check bucket permissions
    print("\n[Test 1] Checking bucket permissions...")
    try:
        bucket = storage.get_bucket(bucket_id=STATUS_MEDIA_BUCKET_ID)
        print(f"  Bucket: {bucket['name']}")
        print(f"  Permissions: {bucket.get('permissions', [])}")
        print(f"  Enabled: {bucket.get('enabled', True)}")
    except AppwriteException as e:
        print(f"  ERROR: {e.message}")
        return

    # Test 2: Check collection permissions
    print("\n[Test 2] Checking collection permissions...")
    try:
        collection = databases.get_collection(collection_id=STATUS_COLLECTION_ID, database_id=DATABASE_ID)
        print(f"  Collection: {collection['name']}")
        print(f"  Permissions: {collection.get('permissions', [])}")
    except AppwriteException as e:
        print(f"  ERROR: {e.message}")
        return

    # Test 3: Try to upload a test file
    print("\n[Test 3] Uploading test file to storage...")
    test_file_id = f"test_{uuid.uuid4()}"
    
    # Create a small test image (1x1 pixel PNG)
    test_image_data = bytes([
        0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
        0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
        0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
        0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82
    ])
    
    test_file_path = os.path.join(os.path.dirname(__file__), f'test_{test_file_id}.png')
    with open(test_file_path, 'wb') as f:
        f.write(test_image_data)
    
    try:
        file = InputFile.from_path(test_file_path)
        result = storage.create_file(
            bucket_id=STATUS_MEDIA_BUCKET_ID,
            file_id=test_file_id,
            file=file,
        )
        print(f"  ✓ File uploaded successfully!")
        print(f"    File ID: {result['$id']}")
        
        # Generate file URL
        file_url = f"{APPWRITE_ENDPOINT}/storage/buckets/{STATUS_MEDIA_BUCKET_ID}/files/{test_file_id}/view?project={APPWRITE_PROJECT_ID}"
        print(f"    File URL: {file_url}")
        
    except AppwriteException as e:
        print(f"  ✗ File upload FAILED: {e.message} (Code: {e.code})")
        print(f"    Response: {e.response}")
        os.remove(test_file_path)
        return
    except Exception as e:
        print(f"  ✗ File upload FAILED: {e}")
        os.remove(test_file_path)
        return

    # Test 4: Create status document
    print("\n[Test 4] Creating status document in database...")
    status_id = str(uuid.uuid4())
    now = datetime.now()
    expires_at = now + timedelta(hours=24)
    
    status_data = {
        'status_id': status_id,
        'user_phone': '+1234567890',
        'media_url': file_url,
        'media_type': 'image',
        'caption': 'Test status',
        'expires_at': expires_at.isoformat(),
        'is_archived': False,
        'created_at': now.isoformat(),
    }
    
    try:
        doc = databases.create_document(
            database_id=DATABASE_ID,
            collection_id=STATUS_COLLECTION_ID,
            document_id=status_id,
            data=status_data,
        )
        print(f"  ✓ Status document created successfully!")
        print(f"    Document ID: {doc['$id']}")
        print(f"    User Phone: {doc['user_phone']}")
        print(f"    Media URL: {doc['media_url']}")
        
    except AppwriteException as e:
        print(f"  ✗ Document creation FAILED: {e.message} (Code: {e.code})")
        print(f"    Response: {e.response}")
        
        # Cleanup: delete the uploaded file
        try:
            storage.delete_file(bucket_id=STATUS_MEDIA_BUCKET_ID, file_id=test_file_id)
        except:
            pass
        os.remove(test_file_path)
        return

    # Test 5: Query the status
    print("\n[Test 5] Querying statuses...")
    try:
        result = databases.list_documents(
            database_id=DATABASE_ID,
            collection_id=STATUS_COLLECTION_ID,
            queries=[f"equal('user_phone', '+1234567890')"],
        )
        print(f"  ✓ Found {result['total']} status documents for test user")
        
    except AppwriteException as e:
        print(f"  ✗ Query FAILED: {e.message} (Code: {e.code})")

    # Cleanup
    print("\n[Cleanup] Removing test data...")
    try:
        databases.delete_document(
            database_id=DATABASE_ID,
            collection_id=STATUS_COLLECTION_ID,
            document_id=status_id,
        )
        storage.delete_file(bucket_id=STATUS_MEDIA_BUCKET_ID, file_id=test_file_id)
        os.remove(test_file_path)
        print("  ✓ Test data cleaned up")
    except Exception as e:
        print(f"  Note: Cleanup incomplete: {e}")

    print("\n" + "="*60)
    print("  TEST COMPLETE")
    print("="*60)
    print("\nIf all tests passed, the status upload system is working.")
    print("If any test failed, check the error messages above.")
    print("\n")

if __name__ == '__main__':
    main()
