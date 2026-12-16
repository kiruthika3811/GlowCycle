import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Provider for managing authenticated user session and health profile.
/// All profile data is scoped by userId in SharedPreferences.
class UserProvider extends ChangeNotifier {
  AuthAccount? _account;
  UserProfile? _profile;
  bool _isLoading = true;
  bool _isOnboarded = false;
  bool _pinUnlocked = true;

  AuthAccount? get account => _account;
  String get userId => _account?.userId ?? 'guest';
  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _account != null;
  bool get isOnboarded => _isOnboarded;
  bool get hasProfile => _profile != null;
  bool get hasAppPin => (_account?.pinHash ?? '').isNotEmpty;
  bool get isPinLocked => hasAppPin && !_pinUnlocked;

  UserProvider() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      _account = await AuthService.migrateLegacyIfNeeded();
      _account ??= await AuthService.getActiveAccount();
      if (_account != null) {
        _pinUnlocked = (_account!.pinHash ?? '').isEmpty;
        await _loadProfileFor(_account!.userId);
      }
    } catch (e) {
      debugPrint('Error initializing UserProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadProfileFor(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    _isOnboarded =
        prefs.getBool(AuthService.scopedKey(uid, 'isOnboarded')) ?? false;
    final profileJson =
        prefs.getString(AuthService.scopedKey(uid, 'userProfile'));
    if (profileJson != null) {
      _profile = UserProfile.fromJsonString(profileJson);
    } else {
      _profile = null;
    }
  }

  Future<AuthResult> register({
    required String name,
    required String identifier,
    required String password,
  }) async {
    final res = await AuthService.register(
      name: name,
      identifier: identifier,
      password: password,
    );
    if (res.success && res.account != null) {
      _account = res.account;
      _pinUnlocked = true;
      _profile = null;
      _isOnboarded = false;
      notifyListeners();
    }
    return res;
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    final res = await AuthService.login(
      identifier: identifier,
      password: password,
    );
    if (res.success && res.account != null) {
      _account = res.account;
      _pinUnlocked = (_account!.pinHash ?? '').isEmpty;
      await _loadProfileFor(_account!.userId);
      notifyListeners();
    }
    return res;
  }

  Future<void> unlockWithPin(String pin) async {
    if (_account == null) return;
    final ok = await AuthService.verifyAppPin(_account!.userId, pin);
    if (ok) {
      _pinUnlocked = true;
      notifyListeners();
    }
  }

  Future<bool> checkPin(String pin) async {
    if (_account == null) return true;
    final ok = await AuthService.verifyAppPin(_account!.userId, pin);
    if (ok) {
      _pinUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  Future<void> setAppPin(String? pin) async {
    if (_account == null) return;
    await AuthService.setAppPin(_account!.userId, pin);
    _account = await AuthService.getActiveAccount();
    _pinUnlocked = true;
    notifyListeners();
  }

  /// Save user profile to user-scoped local storage
  Future<void> saveProfile(UserProfile profile) async {
    final uid = userId;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AuthService.scopedKey(uid, 'userProfile'),
        profile.toJsonString(),
      );
      await prefs.setBool(AuthService.scopedKey(uid, 'isOnboarded'), true);
      _profile = profile;
      _isOnboarded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving profile: $e');
    }
  }

  Future<void> updateProfile({
    String? name,
    int? age,
    double? height,
    double? weight,
    bool clearHeight = false,
    bool clearWeight = false,
    List<String>? healthProblems,
    String? cycleRegularity,
    DateTime? lastPeriodDate,
    int? averageCycleLength,
    String? dietPreference,
    String? activityLevel,
    double? averageSleepHours,
    bool? skippedSensitiveQuestions,
  }) async {
    if (_profile == null) return;
    final updated = _profile!.copyWith(
      name: name,
      age: age,
      height: height,
      weight: weight,
      clearHeight: clearHeight,
      clearWeight: clearWeight,
      healthProblems: healthProblems,
      cycleRegularity: cycleRegularity,
      lastPeriodDate: lastPeriodDate,
      averageCycleLength: averageCycleLength,
      dietPreference: dietPreference,
      activityLevel: activityLevel,
      averageSleepHours: averageSleepHours,
      skippedSensitiveQuestions: skippedSensitiveQuestions,
    );
    await saveProfile(updated);
  }

  Future<void> completeOnboarding() async {
    final uid = userId;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AuthService.scopedKey(uid, 'isOnboarded'), true);
      _isOnboarded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving onboarding status: $e');
    }
  }

  /// Log out while keeping user's health data safely stored for next login
  Future<void> logout() async {
    await AuthService.logout();
    _account = null;
    _profile = null;
    _isOnboarded = false;
    _pinUnlocked = true;
    notifyListeners();
  }

  /// Permanently delete current account and all user-scoped health records
  Future<void> resetProfile() async {
    final uid = _account?.userId;
    if (uid != null) {
      await AuthService.deleteAccountAndData(uid);
    }
    _account = null;
    _profile = null;
    _isOnboarded = false;
    _pinUnlocked = true;
    notifyListeners();
  }
}
