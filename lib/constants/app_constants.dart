class AppConstants {
  // Appwrite Configuration
  static const String appwriteEndpoint = 'https://api.websitescorp.com/v1';
  static const String appwriteProjectId = '69fd9533001a28024546';

  // Database IDs
  static const String databaseId = '69fd95aa000e8d49ce20';

  // Collection IDs
  static const String usersCollectionId = 'users';
  static const String chatsCollectionId = 'chats';
  static const String messagesCollectionId = 'messages';
  static const String mediaCollectionId = 'media_files';
  static const String statusesCollectionId = 'statuses';

  // Storage Bucket IDs
  static const String profileImagesBucketId = 'profile_images';
  static const String chatMediaBucketId = 'chat_media';
  static const String documentsBucketId = 'chat_media';
  static const String statusMediaBucketId = 'status_media';

  // App Info
  static const String appName = 'ChatVault';
  static const String appVersion = '2.0.0';

  /// Generate a proper Appwrite file view URL
  static String getFileViewUrl(String bucketId, String fileId) {
    return '$appwriteEndpoint/storage/buckets/$bucketId/files/$fileId/view?project=$appwriteProjectId';
  }

  /// Generate a proper Appwrite file preview URL (for images - with resize)
  static String getFilePreviewUrl(
    String bucketId,
    String fileId, {
    int width = 400,
    int height = 400,
  }) {
    return '$appwriteEndpoint/storage/buckets/$bucketId/files/$fileId/preview?project=$appwriteProjectId&width=$width&height=$height';
  }

  /// Headers required for Appwrite storage requests
  static Map<String, String> get appwriteHeaders => {
    'X-Appwrite-Project': appwriteProjectId,
  };
}
