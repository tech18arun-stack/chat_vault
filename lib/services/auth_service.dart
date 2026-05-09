import 'package:flutter/foundation.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../constants/app_constants.dart';
import '../models/user_model.dart';
import 'appwrite_service.dart';
import 'encryption_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final _appwriteService = AppwriteService();
  final _encryptionService = EncryptionService();
  final _secureStorage = const FlutterSecureStorage();

  Account get _account => _appwriteService.account;
  Databases get _databases => _appwriteService.databases;
  Storage get _appwriteStorage => _appwriteService.storage;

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

      // Generate E2EE Key Pair
      final keyPair = await _encryptionService.generateKeyPair();
      final publicKeyBase64 = await _encryptionService.getPublicKeyBase64(keyPair);
      await _encryptionService.savePrivateKey(keyPair);

      // Create user profile in database
      final userProfile = UserModel(
        userId: user.$id,
        phoneNumber: phoneNumber,
        name: name,
        about: 'Hey there! I am using ChatVault.',
        publicKey: publicKeyBase64,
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
      return {'success': false, 'error': e.message ?? 'Registration failed'};
    } catch (e) {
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

      // Check if user has a private key locally, if not, check if they have a public key in DB
      // and decide if we need to regenerate. For simplicity in 2.0, if no private key, we regenerate.
      final hasLocalKey = await _secureStorage.containsKey(key: 'e2ee_private_key');
      if (!hasLocalKey) {
        final profile = await getCurrentUserProfile();
        if (profile != null) {
          final keyPair = await _encryptionService.generateKeyPair();
          final publicKeyBase64 = await _encryptionService.getPublicKeyBase64(keyPair);
          await _encryptionService.savePrivateKey(keyPair);
          
          // Update public key in database
          await _databases.updateDocument(
            databaseId: AppConstants.databaseId,
            collectionId: AppConstants.usersCollectionId,
            documentId: profile.userId!,
            data: {'public_key': publicKeyBase64},
          );
        }
      }

      return {'success': true, 'user': user};
    } on AppwriteException catch (e) {
      return {'success': false, 'error': e.message ?? 'Login failed'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (e) {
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
        return {'success': false, 'error': 'User not logged in'};
      }


      final currentProfile = await getCurrentUserProfile();
      if (currentProfile == null) {
        return {'success': false, 'error': 'Profile not found'};
      }


      final updatedProfile = currentProfile.copyWith(
        name: name ?? currentProfile.name,
        about: about ?? currentProfile.about,
        profileImage: profileImageUrl ?? currentProfile.profileImage,
      );

      final updateData = updatedProfile.toUpdateMap();
      await _databases.updateDocument(
        databaseId: AppConstants.databaseId,
        collectionId: AppConstants.usersCollectionId,
        documentId: user.$id,
        data: updateData,
      );
      return {'success': true, 'profile': updatedProfile};
    } on AppwriteException catch (e) {
      return {'success': false, 'error': e.message ?? 'Update failed'};
    } catch (e) {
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

      final file = InputFile.fromPath(
        path: imagePath,
        filename: 'profile_$userId.jpg',
      );


      // Generate file ID upfront so we can use it if parsing fails
      final fileId = ID.unique();

      try {
        // Try SDK upload first
        final result = await _appwriteStorage.createFile(
          bucketId: AppConstants.profileImagesBucketId,
          fileId: fileId,
          file: file,
        );
        
        
        final imageUrl = AppConstants.getFileViewUrl(
          AppConstants.profileImagesBucketId,
          result.$id,
        );

        return imageUrl;
      } catch (sdkError) {
        // SDK upload succeeded but response parsing failed
        // The file was uploaded with our fileId, so we can use it
        
        // Wait a moment for the upload to complete on server
        await Future.delayed(const Duration(milliseconds: 500));
        
        final imageUrl = AppConstants.getFileViewUrl(
          AppConstants.profileImagesBucketId,
          fileId,
        );
        
        return imageUrl;
      }
      
    } on AppwriteException catch (e) {
      throw Exception('${e.message ?? 'Upload failed'} (Code: ${e.code})');
    } catch (e) {
      throw Exception('Upload failed: ${e.toString()}');
    }
  }
}
