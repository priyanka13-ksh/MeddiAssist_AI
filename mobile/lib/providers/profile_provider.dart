import 'package:flutter/foundation.dart';

import '../core/models/models.dart';
import '../services/profile_api_service.dart';

/// App-wide Family Profiles state: the list of profiles for the signed-in
/// user, and which one is currently "active" (whose data the person is
/// viewing/adding to).
///
/// Scope note: this provider only tracks the active profile — it does not
/// yet thread `activeProfileId` into AppointmentApiService,
/// MedicationApiService, HistoryApiService, SymptomApiService, or
/// ImageApiService, all of which currently implicitly use the backend's
/// default "Self" profile (profile_id omitted). Wiring that through is the
/// natural next step once this UI lands.
class ProfileProvider extends ChangeNotifier {
  final ProfileApiService _apiService;

  ProfileProvider({ProfileApiService? apiService}) : _apiService = apiService ?? ProfileApiService();

  List<FamilyProfile> _profiles = [];
  String? _activeProfileId;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<FamilyProfile> get profiles => _profiles;
  String? get activeProfileId => _activeProfileId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  FamilyProfile? get activeProfile {
    if (_activeProfileId == null) return null;
    for (final p in _profiles) {
      if (p.id == _activeProfileId) return p;
    }
    return null;
  }

  /// Call from a screen's initState — safe to call repeatedly, only
  /// actually fetches once per app session.
  Future<void> loadIfNeeded() async {
    if (_hasLoaded || _isLoading) return;
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profiles = await _apiService.getProfiles();
      _hasLoaded = true;
      _ensureActiveProfileIsValid();
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _ensureActiveProfileIsValid() {
    final stillExists = _profiles.any((p) => p.id == _activeProfileId);
    if (_activeProfileId != null && stillExists) return;

    if (_profiles.isEmpty) {
      _activeProfileId = null;
      return;
    }

    final self = _profiles.where((p) => p.relation == 'Self');
    _activeProfileId = self.isNotEmpty ? self.first.id : _profiles.first.id;
  }

  void switchActiveProfile(String profileId) {
    if (!_profiles.any((p) => p.id == profileId)) return;
    _activeProfileId = profileId;
    notifyListeners();
  }

  Future<bool> addProfile({required String name, required String relation}) async {
    try {
      final created = await _apiService.createProfile(name: name, relation: relation);
      _profiles.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProfileName({
    required String profileId,
    required String newName,
  }) async {
    try {
      final updated = await _apiService.updateProfile(profileId: profileId, name: newName);
      final idx = _profiles.indexWhere((p) => p.id == profileId);
      if (idx != -1) {
        _profiles[idx] = updated;
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  /// Backend blocks deleting the Self profile and cascades to delete
  /// everything else the profile owns — callers should confirm with the
  /// person before calling this.
  Future<bool> deleteProfile(String profileId) async {
    try {
      await _apiService.deleteProfile(profileId);
      _profiles.removeWhere((p) => p.id == profileId);
      _ensureActiveProfileIsValid();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
