# STATUS UPLOAD NOT WORKING - FIX GUIDE

## Problem
Status uploads are failing because the `status_media` storage bucket has **no permissions** set.

## Solution - Manual Fix Required

### Step 1: Open Appwrite Console
1. Go to: https://cloud.appwrite.io (or your self-hosted console)
2. Login with your credentials
3. Select your ChatVault project (Project ID: `69adba93001355436a98`)

### Step 2: Fix Storage Bucket Permissions

1. **Navigate to Storage**
   - Click on "Storage" in the left sidebar
   - Click on the `status_media` bucket

2. **Update Permissions**
   - Click on "Permissions" tab
   - Add the following permissions:

   | Role | Permission |
   |------|------------|
   | `users` | Create |
   | `any` | Read |
   | `users` | Update |
   | `users` | Delete |

   In the Appwrite UI:
   - Click "Add Permission"
   - Select "Users" → "Create" → Save
   - Click "Add Permission"  
   - Select "Any" → "Read" → Save
   - Click "Add Permission"
   - Select "Users" → "Update" → Save
   - Click "Add Permission"
   - Select "Users" → "Delete" → Save

3. **Verify Settings**
   - Max file size: `30000000` (30MB)
   - Allowed extensions: `jpg, jpeg, png, webp, mp4, gif, mov`
   - Enabled: ✓ (checked)

### Step 3: Verify Collection Permissions

1. **Navigate to Database**
   - Click on "Databases" in the left sidebar
   - Click on your database (`69adbd180031dc68f832`)
   - Click on the `statuses` collection

2. **Update Permissions** (if empty)
   - Click on "Permissions" tab
   - Add the following:

   | Role | Permission |
   |------|------------|
   | `users` | Create |
   | `users` | Read |
   | `users` | Update |
   | `users` | Delete |

### Step 4: Test the Fix

1. **Run the diagnostic script:**
   ```bash
   python check_status_setup.py
   ```

2. **Verify permissions are set:**
   ```
   CHECKING STORAGE BUCKETS
   Checking bucket: status_media...
   ✓ Bucket exists: Status Media
   Permissions: ['create("users")', 'read("any")', ...]
   ```

3. **Test upload in the app:**
   - Run the Flutter app
   - Go to Status tab
   - Tap "My Status" (+)
   - Select "Photo Status"
   - Pick an image
   - Should show "✅ Status posted!"

## Why This Happens

The Appwrite Python SDK's `update_bucket` function may not apply permissions correctly in some versions. The permissions must be set via the Console UI to ensure they're properly applied.

## Additional Troubleshooting

### If status still doesn't upload:

1. **Check console logs** when running the app:
   ```
   flutter run
   ```

2. **Look for these debug messages:**
   ```
   ========== STATUS UPLOAD START ==========
   Uploading file to storage bucket...
   File uploaded successfully. File ID: xxx
   Generated Media URL: https://...
   ✓ Status document created successfully!
   ========== STATUS UPLOAD COMPLETE ==========
   ```

3. **Common errors:**
   - `Permission denied` → Bucket permissions not set correctly
   - `Bucket not found` → Check bucket ID in app_constants.dart
   - `Collection not found` → Check collection ID in app_constants.dart
   - `File too large` → Image exceeds 30MB limit

### Still not working?

1. **Verify Appwrite server is running:**
   ```bash
   curl https://api.edizo.in/v1/health
   ```

2. **Check API key has sufficient permissions:**
   - Go to Console → API Keys
   - Verify the key has Storage and Database access

3. **Try creating a test status manually:**
   - Console → Database → statuses → Add Document
   - Fill in required fields manually
   - Verify it appears in the app
