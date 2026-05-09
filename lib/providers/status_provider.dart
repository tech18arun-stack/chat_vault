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

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final statuses = await _statusService.getActiveStatuses();

      _activeStatuses = statuses;
    } catch (e) {
      _errorMessage = 'Failed to load statuses: ${e.toString()}';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load archived statuses for a user
  Future<void> loadArchivedStatuses(String userPhone) async {

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _archivedStatuses = await _statusService.getArchivedStatuses(userPhone);

    } catch (e) {
      _errorMessage = 'Failed to load archived statuses.';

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
