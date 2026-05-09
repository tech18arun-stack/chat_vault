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

      final success = result['success'] as bool?;

      if (success == true) {
        _userProfile = result['profile'] as UserModel?;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result['error'] as String? ?? 'Update failed';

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

  // Update profile image
  Future<bool> updateProfileImage(String imagePath) async {
    if (_currentUser == null) {

      return false;
    }

    try {



      _isLoading = true;
      // Don't notify during async operation - will notify after completion

      final imageUrl = await _authService.uploadProfileImage(
        _currentUser!.$id,
        imagePath,
      );

      if (imageUrl != null) {

        final success = await updateProfile(profileImageUrl: imageUrl);

        if (!success) {

        }

        _isLoading = false;
        notifyListeners();
        return success;
      }

      _errorMessage = 'Upload returned null';
      _isLoading = false;
      notifyListeners();
      return false;
    } on Exception catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();

      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();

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

    }
  }
}
