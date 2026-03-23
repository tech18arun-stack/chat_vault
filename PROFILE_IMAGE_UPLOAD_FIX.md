# Profile Image Upload - Troubleshooting Guide

## ✅ Recent Fixes Applied

### Enhanced Error Handling
- Added detailed debug logging throughout the upload process
- Improved error message propagation to show actual errors instead of "Unknown error"
- Better exception handling to capture specific Appwrite errors

### Changes Made

#### 1. `lib/services/auth_service.dart`
- Added comprehensive logging at each step of the upload process
- Now throws descriptive exceptions instead of silently returning null
- Logs file ID, name, and size after successful upload

#### 2. `lib/providers/auth_provider.dart`
- Improved error message capture and propagation
- Added logging for user ID and image path
- Better exception handling with clean error messages

---

## 🔍 How to Debug Upload Issues

### Step 1: Run the App with Debug Logs

Run your Flutter app and watch the console output. When you upload a profile image, you should see logs like:

```
[AuthProvider] Starting profile image upload...
[AuthProvider] User ID: 69xxxxxx
[AuthProvider] Image path: /path/to/image.jpg
[UploadProfileImage] Starting upload for user: 69xxxxxx
[UploadProfileImage] Image path: /path/to/image.jpg
[UploadProfileImage] Bucket ID: profile_images
[UploadProfileImage] File created, uploading to Appwrite...
```

### Step 2: Check for Errors

**If upload succeeds:**
```
[UploadProfileImage] Upload successful! File ID: 69xxxxxx
[UploadProfileImage] File name: profile_69xxxxxx.jpg
[UploadProfileImage] File size: 12345
[UploadProfileImage] Generated URL: https://...
```

**If permission denied:**
```
[UploadProfileImage] Appwrite Error: Permission denied (Code: 401)
[UploadProfileImage] Error type: security
[UploadProfileImage] Response: {...}
```

**If bucket doesn't exist:**
```
[UploadProfileImage] Appwrite Error: Bucket not found (Code: 404)
```

---

## 🔧 Appwrite Bucket Permissions Setup

### Profile Images Bucket Configuration

1. **Log in to Appwrite Console**
   - Go to: https://api.edizo.in
   - Select your project: `69adbd180031dc68f832`

2. **Navigate to Storage**
   - Click on **Storage** in the left sidebar
   - Find the `profile_images` bucket

3. **Set Bucket Permissions**
   
   Click on the `profile_images` bucket, then go to **Settings** → **Permissions**:

   | Role | Permissions |
   |------|-------------|
   | Users | `create`, `read`, `update`, `delete` |
   
   **OR** use these permission settings:
   - **Create**: `users`
   - **Read**: `any`
   - **Update**: `users`
   - **Delete**: `users`

4. **Verify Bucket Settings**
   - **Max File Size**: 5 MB (recommended for profile images)
   - **Allowed File Extensions**: `jpg`, `jpeg`, `png`, `webp`, `gif`
   - **Enabled**: ✅ Yes
   - **File Compression**: Enabled
   - **Encryption**: Enabled

---

## ⚠️ Common Issues & Solutions

### Issue 1: "Permission denied (Code: 401)"

**Cause**: Bucket permissions not set correctly

**Solution**:
1. Go to Appwrite Console → Storage → `profile_images` bucket
2. Click **Permissions** tab
3. Add permission: `users` with `create` access
4. Save changes
5. Wait 1-2 minutes for permissions to propagate

### Issue 2: "Bucket not found (Code: 404)"

**Cause**: Bucket ID is incorrect or bucket doesn't exist

**Solution**:
1. Verify bucket ID in `lib/constants/app_constants.dart`:
   ```dart
   static const String profileImagesBucketId = 'profile_images';
   ```
2. Check Appwrite Console → Storage to confirm bucket exists
3. If bucket doesn't exist, create it:
   - Click **Create Bucket**
   - Bucket ID: `profile_images`
   - Name: `Profile Images`

### Issue 3: "File too large"

**Cause**: Image exceeds bucket's max file size limit

**Solution**:
1. Increase bucket max file size in Appwrite Console
2. Or reduce image quality/size in the app:
   ```dart
   final image = await picker.pickImage(
     source: ImageSource.gallery,
     imageQuality: 70, // Reduce from 80 to 70
     maxWidth: 400,    // Reduce from 512 to 400
   );
   ```

### Issue 4: "Unknown error occurred"

**Cause**: Generic error - check debug logs for actual error

**Solution**:
1. Run app in debug mode
2. Watch console for detailed error messages
3. Look for logs starting with `[UploadProfileImage]`
4. Check the actual error message in the logs

---

## 📋 Testing Checklist

After applying fixes and setting up permissions:

- [ ] Run Flutter app
- [ ] Navigate to Profile screen
- [ ] Tap camera icon
- [ ] Select an image from gallery
- [ ] Wait for upload to complete
- [ ] Verify success message shows
- [ ] Verify profile image updates in header
- [ ] Check Appwrite Console → Storage → `profile_images` bucket
- [ ] Confirm file appears in bucket

---

## 🎯 Expected Debug Output (Success)

```
[Profile] Profile image selected: /path/to/image.jpg
[Profile] User phone: +1234567890
[Profile] User ID: 69xxxxxx
[Profile] Calling updateProfileImage...
[AuthProvider] Starting profile image upload...
[AuthProvider] User ID: 69xxxxxx
[AuthProvider] Image path: /path/to/image.jpg
[UploadProfileImage] Starting upload for user: 69xxxxxx
[UploadProfileImage] Image path: /path/to/image.jpg
[UploadProfileImage] Bucket ID: profile_images
[UploadProfileImage] File created, uploading to Appwrite...
[UploadProfileImage] Upload successful! File ID: 69yyyyyy
[UploadProfileImage] File name: profile_69xxxxxx.jpg
[UploadProfileImage] File size: 24567
[UploadProfileImage] Generated URL: https://api.edizo.in/v1/storage/buckets/profile_images/files/69yyyyyy/view?project=69adbd180031dc68f832
[AuthProvider] Upload result: https://...
[AuthProvider] Updating profile with new image URL...
[UpdateProfile] Profile updated successfully
[Profile] Update result: true
[Profile] Error message: null
✅ Profile photo updated successfully
```

---

## 🎯 Expected Debug Output (Permission Denied)

```
[Profile] Profile image selected: /path/to/image.jpg
[AuthProvider] Starting profile image upload...
[UploadProfileImage] Starting upload for user: 69xxxxxx
[UploadProfileImage] Bucket ID: profile_images
[UploadProfileImage] File created, uploading to Appwrite...
[UploadProfileImage] Appwrite Error: Permission denied (Code: 401)
[UploadProfileImage] Error type: security
[AuthProvider] Update profile image error: Upload failed: Permission denied (Code: 401)
❌ Failed: Upload failed: Permission denied (Code: 401)
```

---

## 📞 Next Steps

1. **Check debug logs** to see the actual error message
2. **Verify bucket permissions** in Appwrite Console
3. **Test upload** after applying fixes
4. **Share the debug output** if issue persists

---

**Last Updated**: 2026-03-22
**Status**: Enhanced error handling applied
**Known Issues**: Requires bucket permissions verification
