import 'package:flutter/foundation.dart';
import 'package:appwrite/models.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final ChatService _chatService = ChatService();

  User? _currentUser;
  UserModel? _userProfile;
  bool _isLoading = false;
  String? _errorMessage;

  User? get currentUser => _currentUser;
  UserModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;

  // Initialize auth state
  Future<void> initAuth() async {
    try {
      final isLoggedIn = await _authService.isLoggedIn().timeout(
        const Duration(seconds: 15),
      );
      if (isLoggedIn) {
        _currentUser = await _authService.getCurrentUser().timeout(
          const Duration(seconds: 15),
        );
        _userProfile = await _authService.getCurrentUserProfile().timeout(
          const Duration(seconds: 15),
        );
      }
    } catch (e) {
      debugPrint('Init auth error: $e');
      // Don't set error — just treat as not logged in
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login
  Future<bool> login({
    required String phoneNumber,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        phoneNumber: phoneNumber,
        password: password,
      );

      if (result['success'] == true) {
        _currentUser = result['user'] as User;
        _userProfile = await _authService.getCurrentUserProfile();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] as String? ?? 'Login failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Register
  Future<bool> register({
    required String name,
    required String phoneNumber,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.register(
        name: name,
        phoneNumber: phoneNumber,
        password: password,
      );

      if (result['success'] == true) {
        _currentUser = result['user'] as User;
        _userProfile = result['profile'] as UserModel;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] as String? ?? 'Registration failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      if (_userProfile != null) {
        await updatePresence(false);
      }
    } catch (_) {}
    await _authService.logout();
    _currentUser = null;
    _userProfile = null;
    notifyListeners();
  }

  // Update profile
  Future<bool> updateProfile({
    String? name,
    String? about,
    String? profileImageUrl,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _authService.updateProfile(
        name: name,
        about: about,
        profileImageUrl: profileImageUrl,
      );

      debugPrint('[AuthProvider] UpdateProfile result: $result');

      if (result == null) {
        debugPrint('[AuthProvider] UpdateProfile returned null');
        _errorMessage = 'Profile update returned null';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final success = result['success'] as bool?;
      debugPrint('[AuthProvider] UpdateProfile success value: $success');

      if (success == true) {
        _userProfile = result['profile'] as UserModel?;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] as String? ?? 'Update failed';
        debugPrint('[AuthProvider] UpdateProfile failed: $_errorMessage');
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      debugPrint('[AuthProvider] UpdateProfile error: $e');
      return false;
    }
  }

  // Update profile image
  Future<bool> updateProfileImage(String imagePath) async {
    if (_currentUser == null) {
      debugPrint('[AuthProvider] Update profile image: User not logged in');
      return false;
    }

    try {
      debugPrint('[AuthProvider] Starting profile image upload...');
      debugPrint('[AuthProvider] User ID: ${_currentUser!.$id}');
      debugPrint('[AuthProvider] Image path: $imagePath');

      _isLoading = true;
      // Don't notify during async operation - will notify after completion

      final imageUrl = await _authService.uploadProfileImage(
        _currentUser!.$id,
        imagePath,
      );

      debugPrint('[AuthProvider] Upload result: $imageUrl');

      if (imageUrl != null) {
        debugPrint('[AuthProvider] Updating profile with new image URL...');
        final success = await updateProfile(profileImageUrl: imageUrl);

        if (!success) {
          debugPrint('[AuthProvider] Profile update failed: $_errorMessage');
        }

        _isLoading = false;
        notifyListeners();
        return success;
      }
      debugPrint('[AuthProvider] Upload returned null');
      _errorMessage = 'Upload returned null';
      _isLoading = false;
      notifyListeners();
      return false;
    } on Exception catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      debugPrint('[AuthProvider] Update profile image error: $_errorMessage');
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      debugPrint('[AuthProvider] Update profile image error: $e');
      return false;
    }
  }

  // Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Update online status (safe — won't crash if not logged in)
  Future<void> updatePresence(bool isOnline) async {
    try {
      if (_userProfile != null) {
        await _chatService.updateUserPresence(_userProfile!.phoneNumber, isOnline);
      }
    } catch (e) {
      debugPrint('Update presence error: $e');
    }
  }
}
