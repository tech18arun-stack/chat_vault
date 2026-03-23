# ⚠️ ACTION REQUIRED: Status Bucket Permissions

## Current Status

Your Appwrite setup is **partially configured**:

| Setting | Status | Value |
|---------|--------|-------|
| Bucket exists | ✅ OK | `status_media` |
| Bucket enabled | ✅ OK | Yes |
| Max file size | ✅ OK | 30MB |
| Allowed extensions | ✅ OK | jpg, jpeg, png, webp, mp4, gif, mov |
| **Permissions** | ❌ **MISSING** | **0 permissions set** |

---

## 🔴 Problem

The API key you provided (`standard_...`) does **not have admin scope** to modify bucket permissions. This is a security feature of Appwrite.

The Python SDK and direct API calls can update file size and extensions, but **permissions require admin console access**.

---

## ✅ Solution: Manual Console Setup

### Step 1: Access Appwrite Console

You have a **self-hosted Appwrite instance** at:
- **Console URL**: `https://api.edizo.in/v1` (or the web console URL)
- **Project ID**: `69adba93001355436a98`

Login with your **admin credentials** (the account that created the project).

### Step 2: Navigate to Storage

1. Click on your project
2. Go to **Storage** (left sidebar)
3. Click on **`status_media`** bucket

### Step 3: Set Permissions

Click on the **Permissions** tab and add these 4 permissions:

| # | Role | Permission | Action |
|---|------|------------|--------|
| 1 | `users` | Create | ✓ |
| 2 | `any` | Read | ✓ |
| 3 | `users` | Update | ✓ |
| 4 | `users` | Delete | ✓ |

**In the Appwrite UI:**
1. Click **"Add Permission"** button
2. Select **Role**: `users` → **Permission**: `Create` → Click **Save**
3. Click **"Add Permission"** button  
4. Select **Role**: `any` → **Permission**: `Read` → Click **Save**
5. Click **"Add Permission"** button
6. Select **Role**: `users` → **Permission**: `Update` → Click **Save**
7. Click **"Add Permission"** button
8. Select **Role**: `users` → **Permission**: `Delete` → Click **Save**

### Step 4: Verify Configuration

After setting permissions, run:

```bash
python check_status_permissions.py
```

You should see:
```
✓ All required permissions are set correctly!
```

---

## 🧪 Test Status Upload

After permissions are set:

1. Run your Flutter app:
   ```bash
   flutter run
   ```

2. Navigate to **Status** tab

3. Tap **"My Status"** (+) button

4. Select **"Photo Status"**

5. Pick an image from gallery

**Expected Result:**
- ✅ Success: "Status posted successfully!"
- Status appears in "My Status" section

---

## 🔍 Why This Happens

Appwrite has two types of API keys:

| Key Type | Capabilities |
|----------|--------------|
| **Standard Key** | Read/write data, upload files |
| **Admin Key** | All operations + manage permissions |

Your key (`standard_...`) is a **standard key** which can:
- ✅ Upload files to buckets
- ✅ Create database documents
- ✅ Read/write user data

But **cannot**:
- ❌ Modify bucket permissions
- ❌ Delete buckets
- ❌ Manage project settings

---

## 📋 Quick Reference

### Bucket ID
```
status_media
```

### Required Permissions
```
create("users")
read("any")
update("users")
delete("users")
```

### Console URL
```
https://api.edizo.in/v1
```
(Or your self-hosted console web URL)

---

## 🛠️ Alternative: Create Admin API Key

If you need to automate this in the future:

1. Go to **API Keys** in Appwrite Console
2. Click **"Add API Key"**
3. Set **Role**: `Admin`
4. Select **Scopes**: All permissions
5. Copy the new key
6. Update scripts with the new key

**Warning**: Admin keys have full access - keep them secure!

---

## ✅ Checklist

- [ ] Login to Appwrite Console
- [ ] Navigate to Storage → status_media
- [ ] Add permission: `create("users")`
- [ ] Add permission: `read("any")`
- [ ] Add permission: `update("users")`
- [ ] Add permission: `delete("users")`
- [ ] Run `python check_status_permissions.py`
- [ ] Test status upload in Flutter app

---

## 📞 Need Help?

If you're still having issues:

1. **Check console logs** when uploading:
   ```bash
   flutter run --verbose
   ```

2. **Look for error codes**:
   - `401 Permission denied` → Permissions not set
   - `404 Bucket not found` → Wrong bucket ID
   - `413 File too large` → File exceeds 30MB

3. **Verify user is authenticated**:
   - User must be logged in to upload statuses

---

**Last Updated**: 2026-03-22
**Appwrite Version**: 1.8.1
**Project ID**: 69adba93001355436a98
