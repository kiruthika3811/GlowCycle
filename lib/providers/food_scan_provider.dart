import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/food_scan_entry.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/food_scanner_service.dart';

/// User-scoped provider for AI Food Photo Scans & Daily Nutrition Summary.
class FoodScanProvider extends ChangeNotifier {
  String _userId = 'guest';
  List<FoodScanEntry> _entries = [];
  int _loadEpoch = 0;

  List<FoodScanEntry> get entries => List.unmodifiable(_entries);

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<FoodScanEntry> get todayEntries {
    final tk = _dateKey(DateTime.now());
    return _entries.where((e) => _dateKey(e.timestamp) == tk).toList();
  }

  int get todayCalories =>
      todayEntries.fold<int>(0, (s, e) => s + e.caloriesKcal);

  double get todayProtein =>
      todayEntries.fold<double>(0, (s, e) => s + e.proteinGrams);

  double get todayCarbs =>
      todayEntries.fold<double>(0, (s, e) => s + e.carbsGrams);

  double get todayFat =>
      todayEntries.fold<double>(0, (s, e) => s + e.fatGrams);

  double get todayFiber =>
      todayEntries.fold<double>(0, (s, e) => s + e.fiberGrams);

  FoodScanProvider() {
    _load();
  }

  Future<void> bindUser(String uid) async {
    if (_userId == uid) return;
    _userId = uid;
    await _load();
  }

  Future<void> _load() async {
    final epoch = ++_loadEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw =
          prefs.getString(AuthService.scopedKey(_userId, 'food_scans_v1'));
      if (epoch != _loadEpoch) return;
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        _entries = list
            .map((e) => FoodScanEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
      } else {
        _entries = [];
      }
    } catch (e) {
      debugPrint('Error loading food scans: $e');
      if (epoch == _loadEpoch) _entries = [];
    } finally {
      if (epoch == _loadEpoch) notifyListeners();
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AuthService.scopedKey(_userId, 'food_scans_v1'),
        jsonEncode(_entries.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Error saving food scans: $e');
    }
  }

  Future<void> addScan(FoodScanEntry entry) async {
    _loadEpoch++;
    _entries.insert(0, entry);
    await _save();
    notifyListeners();
  }

  /// Correct food identification and/or portion size for an existing scan.
  Future<void> updateScanCorrection({
    required String id,
    required String correctedFoodName,
    required double portionMultiplier,
    required String portionLabel,
    UserProfile? profile,
  }) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    final current = _entries[idx];
    final updated = FoodScannerService.analyzeFromFoodName(
      foodQuery: correctedFoodName,
      mealSlot: current.mealSlot,
      imagePath: current.imagePath,
      profile: profile,
      portionMultiplier: portionMultiplier,
      customPortion: portionLabel,
    );
    _entries[idx] = FoodScanEntry(
      id: current.id,
      mealSlot: current.mealSlot,
      imagePath: current.imagePath,
      foodName: updated.foodName,
      portionSize: updated.portionSize,
      portionMultiplier: updated.portionMultiplier,
      caloriesKcal: updated.caloriesKcal,
      proteinGrams: updated.proteinGrams,
      carbsGrams: updated.carbsGrams,
      fatGrams: updated.fatGrams,
      fiberGrams: updated.fiberGrams,
      keyNutrients: updated.keyNutrients,
      plusBenefits: updated.plusBenefits,
      minusLimitations: updated.minusLimitations,
      suggestions: updated.suggestions,
      nextMealSuggestion: updated.nextMealSuggestion,
      isAiEstimate: true,
      timestamp: current.timestamp,
    );
    await _save();
    notifyListeners();
  }

  Future<void> removeScan(String id) async {
    _loadEpoch++;
    _entries.removeWhere((e) => e.id == id);
    await _save();
    notifyListeners();
  }
}
