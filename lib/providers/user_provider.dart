import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

/// Provider for managing user profile data.
/// Handles loading and saving profile to SharedPreferences.
class UserProvider extends ChangeNotifier {
  UserProfile? _profile;
  bool _isLoading = true;
  bool _isOnboarded = false;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isOnboarded => _isOnboarded;
  bool get hasProfile => _profile != null;

  UserProvider() {
    _loadProfile();
  }

  /// Load the user profile from local storage
  Future<void> _loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isOnboarded = prefs.getBool('isOnboarded') ?? false;
      final profileJson = prefs.getString('userProfile');
      if (profileJson != null) {
        _profile = UserProfile.fromJsonString(profileJson);
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Save user profile to local storage
  Future<void> saveProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userProfile', profile.toJsonString());
      _profile = profile;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving profile: $e');
    }
  }

  /// Update specific profile fields
  Future<void> updateProfile({
    String? name,
    int? age,
    double? height,
    double? weight,
    List<String>? healthProblems,
    String? cycleRegularity,
    DateTime? lastPeriodDate,
    int? averageCycleLength,
    String? dietPreference,
    String? activityLevel,
  }) async {
    if (_profile == null) return;
    final updated = _profile!.copyWith(
      name: name,
      age: age,
      height: height,
      weight: weight,
      healthProblems: healthProblems,
      cycleRegularity: cycleRegularity,
      lastPeriodDate: lastPeriodDate,
      averageCycleLength: averageCycleLength,
      dietPreference: dietPreference,
      activityLevel: activityLevel,
    );
    await saveProfile(updated);
  }

  /// Mark onboarding as completed
  Future<void> completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isOnboarded', true);
      _isOnboarded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving onboarding status: $e');
    }
  }

  /// Reset all user data (for logout/reset)
  Future<void> resetProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userProfile');
      await prefs.remove('isOnboarded');
      _profile = null;
      _isOnboarded = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error resetting profile: $e');
    }
  }
}
