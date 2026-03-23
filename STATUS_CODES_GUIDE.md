# Status Codes - Complete Update Guide

## Overview
The status system has been updated with comprehensive error handling, status codes, and user-friendly error messages.

---

## Status Upload Codes

| Code | Name | HTTP Equivalent | Description |
|------|------|----------------|-------------|
| `200` | `success` | 200 OK | Status uploaded successfully |
| `400` | `invalidFileType` | 400 Bad Request | Unsupported file type or invalid media type |
| `401` | `permissionDenied` | 401 Unauthorized | Bucket permissions not configured |
| `404` | `fileNotFound` | 404 Not Found | Selected file cannot be opened |
| `404` | `bucketNotFound` | 404 Not Found | Storage bucket doesn't exist |
| `413` | `fileTooLarge` | 413 Payload Too Large | File exceeds 30MB limit |
| `500` | `databaseError` | 500 Internal Server Error | Failed to save status document |
| `503` | `networkError` | 503 Service Unavailable | Network/storage connection failed |
| `500` | `unknownError` | 500 Internal Server Error | Unhandled error occurred |

---

## New Classes

### `StatusUploadCode` (Enum)
Defines all possible status upload result codes with user-friendly messages.

```dart
enum StatusUploadCode {
  success(200, 'Status uploaded successfully'),
  fileNotFound(404, 'File not found'),
  invalidFileType(400, 'Invalid file type'),
  fileTooLarge(413, 'File exceeds size limit'),
  permissionDenied(401, 'Permission denied - check bucket permissions'),
  bucketNotFound(404, 'Storage bucket not found'),
  databaseError(500, 'Database error'),
  networkError(503, 'Network error'),
  unknownError(500, 'Unknown error occurred');
}
```

### `StatusResult` (Class)
Wraps upload results with success status, error code, message, and optional status model.

```dart
class StatusResult {
  final bool success;
  final StatusUploadCode code;
  final String? message;
  final StatusModel? status;
}
```

---

## Updated Files

### 1. `lib/services/status_service.dart`
**Changes:**
- Added `StatusUploadCode` enum
- Added `StatusResult` class
- Added `_validateFile()` method for pre-upload validation
- Updated `uploadStatus()` to return `StatusResult` instead of `StatusModel?`
- Updated `uploadTextStatus()` to return `StatusResult` instead of `StatusModel?`
- Improved error handling with specific error codes
- Added automatic cleanup on database failure

**Example Usage:**
```dart
final result = await statusService.uploadStatus(
  userPhone: userPhone,
  filePath: filePath,
  mediaType: 'image',
);

if (result.success) {
  // Success - result.status contains the uploaded status
} else {
  // Failure - check result.code and result.message
  switch (result.code) {
    case StatusUploadCode.permissionDenied:
      // Handle permission error
      break;
    case StatusUploadCode.fileTooLarge:
      // Handle file size error
      break;
    // ... handle other cases
  }
}
```

### 2. `lib/providers/status_provider.dart`
**Changes:**
- Added `lastUploadCode` getter
- Updated `uploadStatus()` to return `StatusResult`
- Updated `uploadTextStatus()` to return `StatusResult`
- Improved error message handling
- Added `clearError()` to reset error state

**Example Usage:**
```dart
final result = await statusProvider.uploadStatus(
  userPhone: userPhone,
  filePath: filePath,
  mediaType: 'image',
);

if (result.success) {
  // Show success message
} else {
  // Show error based on result.code
  String message = _getErrorMessage(result.code);
}
```

### 3. `lib/models/status_model.dart`
**Changes:**
- Added `timeRemaining` getter - Duration until expiry
- Added `isExpiringSoon` getter - True if expiring within 1 hour
- Added `statusTypeDisplay` getter - User-friendly type name
- Added `validate()` method - Validates model data

**Example Usage:**
```dart
if (status.isExpired) {
  // Status has expired
}

if (status.isExpiringSoon) {
  // Show "expiring soon" indicator
}

print(status.statusTypeDisplay); // "Photo", "Video", or "Text"

String? error = status.validate();
if (error != null) {
  print('Validation error: $error');
}
```

### 4. `lib/screens/chat/chat_list_screen.dart`
**Changes:**
- Added import for `StatusUploadCode`
- Updated upload handlers to use `StatusResult`
- Added `_getUploadErrorMessage()` helper method
- Improved error messages shown to users

**User-Friendly Error Messages:**
```dart
String _getUploadErrorMessage(StatusUploadCode code) {
  switch (code) {
    case StatusUploadCode.permissionDenied:
      return 'Permission denied. Please contact admin to enable status uploads.';
    case StatusUploadCode.bucketNotFound:
      return 'Status storage not configured. Please contact support.';
    case StatusUploadCode.fileTooLarge:
      return 'File is too large. Please select a file under 30MB.';
    case StatusUploadCode.invalidFileType:
      return 'Unsupported file type. Please select JPG, PNG, MP4, or MOV.';
    case StatusUploadCode.fileNotFound:
      return 'File not found. Please try again.';
    case StatusUploadCode.databaseError:
      return 'Failed to save status. Please try again.';
    case StatusUploadCode.networkError:
      return 'Network error. Please check your connection.';
    default:
      return 'Upload failed. Please try again.';
  }
}
```

---

## Diagnostic Tools

### `check_status_permissions.py`
Run this script to check bucket configuration:

```bash
python check_status_permissions.py
```

**Checks:**
- ✓ Bucket exists
- ✓ Bucket is enabled
- ✓ Permissions are set (create, read, update, delete)
- ✓ Max file size is configured
- ✓ Allowed file extensions are set

### `check_status_setup.py`
Legacy diagnostic script for collection and bucket setup.

---

## Bucket Permissions Required

The `status_media` bucket MUST have these permissions:

| Role | Permission |
|------|------------|
| `users` | Create |
| `any` | Read |
| `users` | Update |
| `users` | Delete |

**To set permissions manually:**
1. Go to Appwrite Console: https://cloud.appwrite.io
2. Navigate to Storage → `status_media` → Permissions
3. Add the four permissions above

**Or run:**
```bash
python fix_status_bucket.py
```

---

## File Type Validation

**Allowed Extensions:**
- Images: `jpg`, `jpeg`, `png`, `webp`, `gif`
- Videos: `mp4`, `mov`

**Max File Size:** 30MB (30,000,000 bytes)

---

## Error Handling Flow

```
User selects file
    ↓
Validate file type and size
    ↓
Upload to storage bucket
    ├─→ Permission error → Show "Permission denied" message
    ├─→ Bucket not found → Show "Storage not configured" message
    ├─→ File too large → Show "File exceeds limit" message
    └─→ Success → Continue
        ↓
    Create database document
    ├─→ Database error → Delete uploaded file, show error
    └─→ Success → Return StatusResult.success
```

---

## Testing

### Test Status Upload
1. Run the app: `flutter run`
2. Navigate to Status tab
3. Tap "My Status" (+)
4. Select "Photo Status"
5. Pick an image

**Expected Results:**
- ✓ Success: "✅ Status posted successfully!"
- ✗ Permission error: "Permission denied. Please contact admin..."
- ✗ Wrong file type: "Unsupported file type. Please select JPG, PNG, MP4, or MOV."
- ✗ File too large: "File is too large. Please select a file under 30MB."

### Test Text Status
1. Run the app: `flutter run`
2. Navigate to Status tab
3. Tap "My Status" (+)
4. Select "Text Status"
5. Enter text and post

---

## Troubleshooting

### "Permission denied" Error
**Cause:** Bucket permissions not set

**Fix:**
1. Run `python check_status_permissions.py`
2. Follow the instructions to add missing permissions
3. Or manually set permissions in Appwrite Console

### "Storage not configured" Error
**Cause:** `status_media` bucket doesn't exist

**Fix:**
1. Run `python check_status_setup.py`
2. Create the bucket in Appwrite Console
3. Set bucket ID in `lib/constants/app_constants.dart`

### "File too large" Error
**Cause:** File exceeds 30MB limit

**Fix:**
- Select a smaller file
- Or compress the image/video before uploading

### "Network error" Error
**Cause:** Appwrite server unreachable

**Fix:**
1. Check internet connection
2. Verify Appwrite server is running: `curl https://api.edizo.in/v1/health`
3. Check firewall/proxy settings

---

## Migration Notes

### Breaking Changes
- `uploadStatus()` now returns `StatusResult` instead of `bool`
- `uploadTextStatus()` now returns `StatusResult` instead of `bool`

### Update Existing Code
**Before:**
```dart
final success = await statusProvider.uploadStatus(...);
if (success) {
  // Handle success
}
```

**After:**
```dart
final result = await statusProvider.uploadStatus(...);
if (result.success) {
  // Handle success
} else {
  // Handle error based on result.code
}
```

---

## Summary

The status code system provides:
- ✅ **Detailed error codes** - Know exactly what went wrong
- ✅ **User-friendly messages** - Clear feedback for end users
- ✅ **Better validation** - Catch errors before upload
- ✅ **Automatic cleanup** - Remove orphaned files on failure
- ✅ **Diagnostic tools** - Easy troubleshooting
- ✅ **Type safety** - Enum-based error handling
