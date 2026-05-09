import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../constants/app_constants.dart';
import '../models/status_model.dart';
import '../core/constants/enums.dart';
import 'appwrite_service.dart';

/// Status upload result codes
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

  final int code;
  final String message;
  const StatusUploadCode(this.code, this.message);
}

/// Status operation result
class StatusResult {
  final bool success;
  final StatusUploadCode code;
  final String? message;
  final StatusModel? status;

  StatusResult({
    required this.success,
    required this.code,
    this.message,
    this.status,
  });

  factory StatusResult.success(StatusModel status) {
    return StatusResult(
      success: true,
      code: StatusUploadCode.success,
      status: status,
    );
  }

  factory StatusResult.failure(StatusUploadCode code, [String? message]) {
    return StatusResult(
      success: false,
      code: code,
      message: message ?? code.message,
    );
  }
}

class StatusService {
  static final StatusService _instance = StatusService._internal();
  factory StatusService() => _instance;
  StatusService._internal();

  final _appwriteService = AppwriteService();
  final _uuid = const Uuid();

  Databases get _databases => _appwriteService.databases;
  Storage get _storage => _appwriteService.storage;

  /// Validate file before upload
  StatusResult _validateFile(String filePath, String mediaType) {
    // Check file extension
    final extension = filePath.contains('.') 
        ? filePath.split('.').last.toLowerCase() 
        : '';
    
    final validExtensions = ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'gif', 'mov'];
    if (!validExtensions.contains(extension)) {
      return StatusResult.failure(
        StatusUploadCode.invalidFileType,
        'Unsupported file type: $extension. Allowed: ${validExtensions.join(", ")}',
      );
    }

    // Check media type
    StatusType? type;
    if (mediaType.toLowerCase() == 'image') type = StatusType.image;
    if (mediaType.toLowerCase() == 'video') type = StatusType.video;
    
    if (type == null) {
      return StatusResult.failure(
        StatusUploadCode.invalidFileType,
        'Invalid media type: $mediaType. Allowed: image, video',
      );
    }

    return StatusResult.success(
      StatusModel(
        userPhone: '',
        mediaUrl: '',
        mediaType: type,
        expiresAt: DateTime.now(),
      ),
    );
  }

  /// Upload status (Image/Video) - with comprehensive error handling
  Future<StatusResult> uploadStatus({
    required String userPhone,
    required String filePath,
    required String mediaType,
    String? caption,
  }) async {
    try {

      // Validate file
      final validationResult = _validateFile(filePath, mediaType);
      if (!validationResult.success) {
        return validationResult;
      }

      final fileId = _uuid.v4();
      final extension = filePath.contains('.') ? filePath.split('.').last : 'jpg';


      final file = InputFile.fromPath(
        path: filePath,
        filename: 'status_$fileId.$extension',
      );


      // Upload file to storage - with fallback for SDK parsing issues
      String uploadedFileId;
      try {
        final result = await _storage.createFile(
          bucketId: AppConstants.statusMediaBucketId,
          fileId: fileId,
          file: file,
        );
        uploadedFileId = result.$id;
      } catch (e) {
        // Check if it's the SDK parsing bug - file was uploaded but response parsing failed
        if (e.toString().contains("type 'Null' is not a subtype of type 'bool'")) {
          uploadedFileId = fileId;
          
          // Wait for upload to complete on server
          await Future.delayed(const Duration(milliseconds: 500));
        } else {
          // Handle other errors
          
          if (e.toString().contains('unable to open file')) {
            return StatusResult.failure(
              StatusUploadCode.fileNotFound,
              'Unable to open file. Please select another file.',
            );
          }
          
          // Check for AppwriteException details
          if (e is AppwriteException) {
            
            StatusUploadCode errorCode;
            if (e.code == 401 || e.message?.toLowerCase().contains('permission') == true) {
              errorCode = StatusUploadCode.permissionDenied;
            } else if (e.code == 404 && e.message?.toLowerCase().contains('bucket') == true) {
              errorCode = StatusUploadCode.bucketNotFound;
            } else if (e.code == 413 || e.message?.toLowerCase().contains('size') == true) {
              errorCode = StatusUploadCode.fileTooLarge;
            } else {
              errorCode = StatusUploadCode.unknownError;
            }
            
            return StatusResult.failure(errorCode, e.message);
          }
          
          return StatusResult.failure(
            StatusUploadCode.networkError,
            'Storage error: $e',
          );
        }
      }

      // Generate file URL
      final mediaUrl = AppConstants.getFileViewUrl(
        AppConstants.statusMediaBucketId,
        uploadedFileId,
      );

      // Create status document
      final statusId = _uuid.v4();
      final now = DateTime.now();
      final expiresAt = now.add(const Duration(hours: 24));


      final status = StatusModel(
        statusId: statusId,
        userPhone: userPhone,
        mediaUrl: mediaUrl,
        mediaType: mediaType.toLowerCase() == 'video' ? StatusType.video : StatusType.image,
        caption: caption,
        expiresAt: expiresAt,
        createdAt: now,
      );

      final statusData = status.toMap();

      // Save to database
      try {
        await _databases.createDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.statusesCollectionId,
          documentId: statusId,
          data: statusData,
        );
        return StatusResult.success(status);
      } on AppwriteException catch (e) {


        // Try to delete the uploaded file if database insert fails
        try {
          await _storage.deleteFile(
            bucketId: AppConstants.statusMediaBucketId,
            fileId: uploadedFileId,
          );

        } catch (deleteError) {

        }

        return StatusResult.failure(
          StatusUploadCode.databaseError,
          e.message ?? 'Failed to save status',
        );
      } catch (e) {
        
        // Try to delete the uploaded file if database insert fails
        try {
          await _storage.deleteFile(
            bucketId: AppConstants.statusMediaBucketId,
            fileId: uploadedFileId,
          );
        } catch (_) {}
        
        return StatusResult.failure(
          StatusUploadCode.databaseError,
          'Database error: $e',
        );
      }
    } on AppwriteException catch (e) {
      
      StatusUploadCode errorCode = e.code == 401 
          ? StatusUploadCode.permissionDenied 
          : StatusUploadCode.unknownError;
      
      return StatusResult.failure(errorCode, e.message);
    } catch (e) {
      return StatusResult.failure(
        StatusUploadCode.unknownError,
        'Upload failed: $e',
      );
    }
  }

  /// Upload text-only status
  Future<StatusResult> uploadTextStatus({
    required String userPhone,
    required String text,
  }) async {
    try {

      // Validate text is not empty
      if (text.trim().isEmpty) {

        return StatusResult.failure(
          StatusUploadCode.invalidFileType,
          'Status text cannot be empty',
        );
      }

      final statusId = _uuid.v4();
      final now = DateTime.now();
      final expiresAt = now.add(const Duration(hours: 24));

      final status = StatusModel(
        statusId: statusId,
        userPhone: userPhone,
        mediaUrl: '', // No media for text status
        mediaType: StatusType.text,
        caption: text,
        expiresAt: expiresAt,
        createdAt: now,
      );


      try {
        await _databases.createDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.statusesCollectionId,
          documentId: statusId,
          data: status.toMap(),
        );
        return StatusResult.success(status);
      } on AppwriteException catch (e) {


        return StatusResult.failure(
          StatusUploadCode.databaseError,
          e.message ?? 'Failed to save text status',
        );
      }
    } catch (e) {
      return StatusResult.failure(
        StatusUploadCode.unknownError,
        'Text status upload failed: $e',
      );
    }
  }

  /// Get active statuses (not expired and not archived)
  Future<List<StatusModel>> getActiveStatuses() async {
    try {
      final now = DateTime.now();

      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.statusesCollectionId,
        queries: [
          Query.greaterThan('expires_at', now.toIso8601String()),
          Query.equal('is_archived', false),
          Query.orderDesc('created_at'),
          Query.limit(100),
        ],
      );


      final statuses = result.documents
          .map((doc) {
            return StatusModel.fromMap(doc.data);
          })
          .toList();

      return statuses;
    } on AppwriteException catch (e) {
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Get archived statuses for a user
  Future<List<StatusModel>> getArchivedStatuses(String userPhone) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.statusesCollectionId,
        queries: [
          Query.equal('user_phone', userPhone),
          Query.equal('is_archived', true),
          Query.orderDesc('created_at'),
        ],
      );

      return result.documents
          .map((doc) => StatusModel.fromMap(doc.data))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Manually archive a status
  Future<void> archiveStatus(String statusId) async {
    try {
      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.statusesCollectionId,
        documentId: statusId,
        data: {'is_archived': true},
      );
    } catch (e) {
    }
  }

  /// Mark status as viewed by a user
  Future<void> markStatusAsViewed(String statusId, String userPhone) async {
    try {
      final doc = await _databases.getDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.statusesCollectionId,
        documentId: statusId,
      );

      final viewedUsers = List<String>.from(doc.data['viewed_users'] ?? []);
      if (!viewedUsers.contains(userPhone)) {
        viewedUsers.add(userPhone);
        await _databases.updateDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.statusesCollectionId,
          documentId: statusId,
          data: {
            'viewed_users': viewedUsers,
            'view_count': viewedUsers.length,
          },
        );
      }
    } catch (e) {
    }
  }

  /// Delete a status (and associated file)
  Future<void> deleteStatus(String statusId, String? mediaUrl) async {
    try {
      // Delete from database
      await _databases.deleteDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.statusesCollectionId,
        documentId: statusId,
      );

      // Delete file from storage if exists
      if (mediaUrl != null && mediaUrl.isNotEmpty) {
        try {
          // Extract file ID from URL
          final uri = Uri.parse(mediaUrl);
          final pathSegments = uri.pathSegments;
          // URL format: /v1/storage/buckets/{bucketId}/files/{fileId}/view
          final fileIdIndex = pathSegments.indexOf('files');
          if (fileIdIndex >= 0 && fileIdIndex + 1 < pathSegments.length) {
            final fileId = pathSegments[fileIdIndex + 1];
            await _storage.deleteFile(
              bucketId: AppConstants.statusMediaBucketId,
              fileId: fileId,
            );
          }
        } catch (e) {
        }
      }
    } catch (e) {
      rethrow;
    }
  }
}
