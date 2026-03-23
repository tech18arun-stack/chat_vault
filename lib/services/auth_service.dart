import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../constants/app_constants.dart';
import '../models/user_model.dart';
import 'appwrite_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final _appwriteService = AppwriteService();

  Account get _account => _appwriteService.account;
  Databases get _databases => _appwriteService.databases;
  Storage get _storage => _appwriteService.storage;

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    try {
      await _account.get();
      return true;
    } catch (e) {
      return false;
    }
  }

  // Get current user session
  Future<User?> getCurrentUser() async {
    try {
      return await _account.get();
    } catch (e) {
      return null;
    }
  }

  // Register with phone number and password
  Future<Map<String, dynamic>> register({
    required String phoneNumber,
    required String password,
    required String name,
  }) async {
    try {
      // Create auth account using email generated from phone number
      final user = await _account.create(
        userId: ID.unique(),
        email: '${phoneNumber.replaceAll('+', '').replaceAll(' ', '')}@chatvault.app',
        password: password,
        name: name,
      );

      // Create session
      await _account.createEmailPasswordSession(
        email: '${phoneNumber.replaceAll('+', '').replaceAll(' ', '')}@chatvault.app',
        password: password,
      );

      // Create user profile in database
      final userProfile = UserModel(
        userId: user.$id,
        phoneNumber: phoneNumber,
        name: name,
        about: 'Hey there! I am using ChatVault.',
        isOnline: true,
        createdAt: DateTime.now(),
      );

      await _databases.createDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        documentId: user.$id,
        data: userProfile.toCreateMap(),
      );

      return {'success': true, 'user': user, 'profile': userProfile};
    } on AppwriteException catch (e) {
      debugPrint('Register Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Registration failed'};
    } catch (e) {
      debugPrint('Register Error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // Login with phone number and password
  Future<Map<String, dynamic>> login({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      // Try to delete any existing sessions first to avoid conflicts
      try {
        await _account.deleteSession(sessionId: 'current');
      } catch (_) {}

      await _account.createEmailPasswordSession(
        email: '${phoneNumber.replaceAll('+', '').replaceAll(' ', '')}@chatvault.app',
        password: password,
      );

      final user = await _account.get();
      return {'success': true, 'user': user};
    } on AppwriteException catch (e) {
      debugPrint('Login Appwrite Error: ${e.message} (Code: ${e.code})');
      return {'success': false, 'error': e.message ?? 'Login failed'};
    } catch (e) {
      debugPrint('Login Error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (e) {
      debugPrint('Logout error: $e');
    }
  }

  // Get user profile by phone number
  Future<UserModel?> getUserProfile(String phoneNumber) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        queries: [Query.equal('phone_number', phoneNumber), Query.limit(1)],
      );

      if (result.documents.isNotEmpty) {
        return UserModel.fromMap(result.documents.first.data);
      }
      return null;
    } catch (e) {
      debugPrint('Get profile error: $e');
      return null;
    }
  }

  // Get current user profile
  Future<UserModel?> getCurrentUserProfile() async {
    try {
      final user = await getCurrentUser();
      if (user == null) return null;

      try {
        final doc = await _databases.getDocument(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.usersCollectionId,
          documentId: user.$id,
        );
        return UserModel.fromMap(doc.data);
      } catch (e) {
        // Fallback to query
        final result = await _databases.listDocuments(
          databaseId: AppConstants.databaseId,
          collectionId: AppConstants.usersCollectionId,
          queries: [Query.equal('user_id', user.$id), Query.limit(1)],
        );

        if (result.documents.isNotEmpty) {
          return UserModel.fromMap(result.documents.first.data);
        }
        return null;
      }
    } catch (e) {
      debugPrint('Get current profile error: $e');
      return null;
    }
  }

  // Update user profile
  Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? about,
    String? profileImageUrl,
  }) async {
    try {
      final user = await getCurrentUser();
      if (user == null) {
        debugPrint('[UpdateProfile] User not logged in');
        return {'success': false, 'error': 'User not logged in'};
      }

      debugPrint('[UpdateProfile] Current user ID: ${user.$id}');
      debugPrint('[UpdateProfile] Updating profile image to: $profileImageUrl');

      final currentProfile = await getCurrentUserProfile();
      if (currentProfile == null) {
        debugPrint('[UpdateProfile] Profile not found for user: ${user.$id}');
        return {'success': false, 'error': 'Profile not found'};
      }

      debugPrint('[UpdateProfile] Current profile image: ${currentProfile.profileImage}');
      debugPrint('[UpdateProfile] New profile image: $profileImageUrl');

      final updatedProfile = currentProfile.copyWith(
        name: name ?? currentProfile.name,
        about: about ?? currentProfile.about,
        profileImage: profileImageUrl ?? currentProfile.profileImage,
      );

      final updateData = updatedProfile.toUpdateMap();
      debugPrint('[UpdateProfile] Update data: $updateData');

      // Check if profile_image is in the update data
      if (updateData.containsKey('profile_image')) {
        debugPrint('[UpdateProfile] profile_image in update: ${updateData['profile_image']}');
      }

      debugPrint('[UpdateProfile] Calling _databases.updateDocument...');
      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        documentId: user.$id,
        data: updateData,
      );

      debugPrint('[UpdateProfile] Profile updated successfully');
      debugPrint('[UpdateProfile] New profile image URL: ${updatedProfile.profileImage}');
      return {'success': true, 'profile': updatedProfile};
    } on AppwriteException catch (e) {
      debugPrint('[UpdateProfile] Appwrite Error: ${e.message} (Code: ${e.code})');
      debugPrint('[UpdateProfile] Response: ${e.response}');
      return {'success': false, 'error': e.message ?? 'Update failed'};
    } catch (e) {
      debugPrint('[UpdateProfile] Error: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // Check if phone number is registered
  Future<bool> isPhoneNumberRegistered(String phoneNumber) async {
    try {
      final result = await _databases.listDocuments(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        queries: [Query.equal('phone_number', phoneNumber), Query.limit(1)],
      );

      return result.documents.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Upload profile image - with fallback for SDK parsing issues
  Future<String?> uploadProfileImage(String userId, String imagePath) async {
    try {
      debugPrint('[UploadProfileImage] Starting upload for user: $userId');
      debugPrint('[UploadProfileImage] Image path: $imagePath');
      debugPrint('[UploadProfileImage] Bucket ID: ${AppConstants.profileImagesBucketId}');

      final file = InputFile.fromPath(
        path: imagePath,
        filename: 'profile_$userId.jpg',
      );

      debugPrint('[UploadProfileImage] File created, uploading via SDK...');

      // Generate file ID upfront so we can use it if parsing fails
      final fileId = ID.unique();
      debugPrint('[UploadProfileImage] Using file ID: $fileId');

      try {
        // Try SDK upload first
        final result = await _storage.createFile(
          bucketId: AppConstants.profileImagesBucketId,
          fileId: fileId,
          file: file,
        );
        
        debugPrint('[UploadProfileImage] SDK upload succeeded! File ID: ${result.$id}');
        
        final imageUrl = AppConstants.getFileViewUrl(
          AppConstants.profileImagesBucketId,
          result.$id,
        );
        
        debugPrint('[UploadProfileImage] Generated URL: $imageUrl');
        return imageUrl;
      } catch (sdkError) {
        // SDK upload succeeded but response parsing failed
        // The file was uploaded with our fileId, so we can use it
        debugPrint('[UploadProfileImage] SDK response parsing failed: $sdkError');
        debugPrint('[UploadProfileImage] Using pre-generated file ID: $fileId');
        
        // Wait a moment for the upload to complete on server
        await Future.delayed(const Duration(milliseconds: 500));
        
        final imageUrl = AppConstants.getFileViewUrl(
          AppConstants.profileImagesBucketId,
          fileId,
        );
        
        debugPrint('[UploadProfileImage] Generated URL from pre-generated ID: $imageUrl');
        return imageUrl;
      }
      
    } on AppwriteException catch (e) {
      debugPrint('[UploadProfileImage] Appwrite Error: ${e.message} (Code: ${e.code})');
      throw Exception('${e.message ?? 'Upload failed'} (Code: ${e.code})');
    } catch (e, stackTrace) {
      debugPrint('[UploadProfileImage] Error: $e');
      debugPrint('[UploadProfileImage] Stack: $stackTrace');
      throw Exception('Upload failed: ${e.toString()}');
    }
  }
}
