import 'package:flutter/foundation.dart';
import '../models/status_model.dart';
import '../services/status_service.dart';

class StatusProvider extends ChangeNotifier {
  final StatusService _statusService = StatusService();

  List<StatusModel> _activeStatuses = [];
  List<StatusModel> _archivedStatuses = [];
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;
  StatusUploadCode? _lastUploadCode;

  List<StatusModel> get activeStatuses => _activeStatuses;
  List<StatusModel> get archivedStatuses => _archivedStatuses;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;
  StatusUploadCode? get lastUploadCode => _lastUploadCode;

  /// Load active statuses
  Future<void> loadActiveStatuses() async {
    debugPrint('[StatusProvider] Loading active statuses...');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final statuses = await _statusService.getActiveStatuses();
      debugPrint('[StatusProvider] Loaded ${statuses.length} active statuses');
      _activeStatuses = statuses;
    } catch (e) {
      _errorMessage = 'Failed to load statuses: ${e.toString()}';
      debugPrint('[StatusProvider] Load active statuses error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load archived statuses for a user
  Future<void> loadArchivedStatuses(String userPhone) async {
    debugPrint('[StatusProvider] Loading archived statuses for $userPhone...');
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _archivedStatuses = await _statusService.getArchivedStatuses(userPhone);
      debugPrint('[StatusProvider] Loaded ${_archivedStatuses.length} archived statuses');
    } catch (e) {
      _errorMessage = 'Failed to load archived statuses.';
      debugPrint('[StatusProvider] Load archived statuses error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Upload a new media status (image/video)
  Future<StatusResult> uploadStatus({
    required String userPhone,
    required String filePath,
    required String mediaType,
    String? caption,
  }) async {
    debugPrint('[StatusProvider] Starting upload: userPhone=$userPhone, mediaType=$mediaType');
    _isUploading = true;
    _errorMessage = null;
    _lastUploadCode = null;
    notifyListeners();

    try {
      final result = await _statusService.uploadStatus(
        userPhone: userPhone,
        filePath: filePath,
        mediaType: mediaType,
        caption: caption,
      );

      if (result.success) {
        debugPrint('[StatusProvider] Upload successful, refreshing statuses...');
        // Reload statuses to include the newly uploaded one
        await loadActiveStatuses();
        _isUploading = false;
        _lastUploadCode = result.code;
        notifyListeners();
        return result;
      }

      _errorMessage = result.message ?? 'Failed to upload status. Please try again.';
      _lastUploadCode = result.code;
      _isUploading = false;
      notifyListeners();
      return result;
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.startsWith('Exception: ')) {
        errorMsg = errorMsg.replaceFirst('Exception: ', '');
      }
      _errorMessage = errorMsg;
      _lastUploadCode = StatusUploadCode.unknownError;
      debugPrint('[StatusProvider] Upload status error: $e');
      _isUploading = false;
      notifyListeners();
      return StatusResult.failure(StatusUploadCode.unknownError, errorMsg);
    }
  }

  /// Upload a text-only status
  Future<StatusResult> uploadTextStatus({
    required String userPhone,
    required String text,
  }) async {
    debugPrint('[StatusProvider] Starting text status upload: userPhone=$userPhone');
    _isUploading = true;
    _errorMessage = null;
    _lastUploadCode = null;
    notifyListeners();

    try {
      final result = await _statusService.uploadTextStatus(
        userPhone: userPhone,
        text: text,
      );

      if (result.success) {
        debugPrint('[StatusProvider] Text status upload successful, refreshing...');
        // Reload statuses to include the newly uploaded one
        await loadActiveStatuses();
        _isUploading = false;
        _lastUploadCode = result.code;
        notifyListeners();
        return result;
      }

      _errorMessage = result.message ?? 'Failed to post status.';
      _lastUploadCode = result.code;
      _isUploading = false;
      notifyListeners();
      return result;
    } catch (e) {
      String errorMsg = e.toString();
      if (errorMsg.startsWith('Exception: ')) {
        errorMsg = errorMsg.replaceFirst('Exception: ', '');
      }
      _errorMessage = errorMsg;
      _lastUploadCode = StatusUploadCode.unknownError;
      debugPrint('[StatusProvider] Upload text status error: $e');
      _isUploading = false;
      notifyListeners();
      return StatusResult.failure(StatusUploadCode.unknownError, errorMsg);
    }
  }

  /// Delete a status
  Future<bool> deleteStatus(String statusId, String? mediaUrl) async {
    try {
      await _statusService.deleteStatus(statusId, mediaUrl);
      _activeStatuses.removeWhere((s) => s.statusId == statusId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[StatusProvider] Delete status error: $e');
      _errorMessage = 'Failed to delete status: $e';
      notifyListeners();
      return false;
    }
  }

  /// Archive a status
  Future<void> archiveStatus(String statusId) async {
    try {
      await _statusService.archiveStatus(statusId);
      _activeStatuses.removeWhere((s) => s.statusId == statusId);
      notifyListeners();
    } catch (e) {
      debugPrint('[StatusProvider] Archive status error: $e');
      _errorMessage = 'Failed to archive status: $e';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    _lastUploadCode = null;
    notifyListeners();
  }
}
