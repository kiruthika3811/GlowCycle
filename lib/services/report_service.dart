import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/user_profile.dart';
import '../providers/food_scan_provider.dart';
import '../providers/mood_provider.dart';
import '../providers/period_provider.dart';
import '../providers/step_provider.dart';
import '../providers/water_provider.dart';
import '../providers/weight_provider.dart';
import '../providers/wellness_provider.dart';

/// Generates and exports a comprehensive wellness report for the current user.
class ReportService {
  static String buildHealthReport({
    required UserProfile profile,
    required WaterProvider water,
    required PeriodProvider period,
    required MoodProvider mood,
    required WeightProvider weight,
    required WellnessProvider wellness,
    StepProvider? steps,
    FoodScanProvider? foodScans,
  }) {
    final now = DateTime.now();
    final df = DateFormat('yyyy-MM-dd');
    final buf = StringBuffer();

    buf.writeln('================================================');
    buf.writeln('          GLOW CYCLE - WELLNESS REPORT');
    buf.writeln('================================================');
    buf.writeln('Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(now)}');
    buf.writeln();

    buf.writeln('--- 1. USER PROFILE ---');
    buf.writeln('Name: ${profile.name}');
    buf.writeln('Age: ${profile.age}');
    buf.writeln(
        'Height: ${profile.height != null ? "${profile.height!.toStringAsFixed(0)} cm" : "Not provided"}');
    buf.writeln(
        'Weight: ${profile.weight != null ? "${profile.weight!.toStringAsFixed(1)} kg" : "Not provided"}');
    if (profile.bmi != null) {
      buf.writeln(
          'BMI: ${profile.bmi!.toStringAsFixed(1)} (${profile.bmiCategory})');
    }
    buf.writeln('Food Preference: ${profile.normalizedDiet}');
    buf.writeln('Activity Level: ${profile.activityLevel}');
    buf.writeln(
        'Target Sleep: ${profile.averageSleepHours.toStringAsFixed(1)} hrs/night');
    buf.writeln(
        'Health Concerns: ${profile.healthProblems.isEmpty ? "None specified" : profile.healthProblems.join(", ")}');
    buf.writeln();

    buf.writeln('--- 2. MENSTRUAL CYCLE SUMMARY ---');
    buf.writeln('Cycle Pattern: ${period.isIrregular ? "Irregular / Varies" : "Regular"}');
    buf.writeln('Average Cycle Length: ${period.averageCycleLength} days');
    buf.writeln('Logged Cycles: ${period.entries.length}');
    if (period.latestEntry != null) {
      buf.writeln(
          'Latest Period: ${df.format(period.latestEntry!.startDate)} to ${df.format(period.latestEntry!.effectiveEndDate)}');
    }
    if (period.predictedNextPeriod != null) {
      if (period.isIrregular && period.predictedPeriodWindow != null) {
        final w = period.predictedPeriodWindow!;
        buf.writeln(
            'Estimated Next Window (Irregular): ${df.format(w[0])} to ${df.format(w[1])}');
      } else {
        buf.writeln(
            'Estimated Next Period: ${df.format(period.predictedNextPeriod!)}');
      }
    }
    buf.writeln();

    buf.writeln('--- 3. HYDRATION, SLEEP & FITNESS (7 DAYS) ---');
    buf.writeln(
        'Today Water: ${water.glassesConsumed} / ${water.goalGlasses} glasses (${water.totalLiters.toStringAsFixed(2)} L)');
    buf.writeln(
        '7-Day Avg Water: ${water.weeklyAverageGlasses.toStringAsFixed(1)} glasses/day');
    buf.writeln('Days Water Goal Met (7d): ${water.weeklyGoalDaysMet}/7');
    buf.writeln(
        'Today Sleep: ${wellness.todaySleepHours != null ? "${wellness.todaySleepHours!.toStringAsFixed(1)} hrs" : "Not logged today"}');
    buf.writeln(
        '7-Day Avg Sleep: ${wellness.averageSleep7Days > 0 ? "${wellness.averageSleep7Days.toStringAsFixed(1)} hrs" : "No logs yet"}');
    buf.writeln(
        'Workouts Completed (7d / 30d): ${wellness.weeklyWorkoutCount} / ${wellness.monthlyWorkoutCount} (${wellness.weeklyWorkoutMinutes} min this week)');
    buf.writeln(
        'Today Meals Logged: ${wellness.todayMealsDone.length}/${WellnessProvider.mealSlots.length}');
    buf.writeln(
        'Today Wellness Checklist: ${wellness.todayChecklistDone.length}/${WellnessProvider.defaultChecklist.length}');
    if (steps != null) {
      buf.writeln(
          'Today Steps: ${steps.todaySteps} / ${steps.goalSteps} (${steps.distanceKm.toStringAsFixed(2)} km, ~${steps.estimatedCaloriesKcal.round()} kcal estimated, ${steps.walkingMinutes} min)');
      buf.writeln('7d / 28d Steps: ${steps.getWeeklyTotalSteps()} / ${steps.getMonthlyTotalSteps()}');
    }
    if (foodScans != null) {
      buf.writeln(
          'Today Food Nutrition (est.): ${foodScans.todayCalories} kcal | Protein ${foodScans.todayProtein.toStringAsFixed(0)}g | Carbs ${foodScans.todayCarbs.toStringAsFixed(0)}g | Fat ${foodScans.todayFat.toStringAsFixed(0)}g | Fiber ${foodScans.todayFiber.toStringAsFixed(0)}g');
    }
    buf.writeln();

    buf.writeln('--- 4. MOOD & SYMPTOM HISTORY (30 DAYS) ---');
    buf.writeln('Most Common Mood (7d): ${mood.mostCommonMood ?? "Not enough logs"}');
    buf.writeln('7-Day Avg Energy: ${mood.averageEnergy.toStringAsFixed(1)} / 5');
    final symFreq = mood.getSymptomFrequency(30);
    if (symFreq.isEmpty) {
      buf.writeln('Recorded Symptoms (30d): None logged');
    } else {
      buf.writeln('Top Symptoms (30d):');
      symFreq.forEach((k, v) => buf.writeln('  - $k: $v day(s)'));
    }
    buf.writeln();

    if (weight.entries.isNotEmpty) {
      buf.writeln('--- 5. WEIGHT LOGS ---');
      for (final w in weight.getRecentEntries(10)) {
        buf.writeln('  - ${df.format(w.date)}: ${w.weight.toStringAsFixed(1)} kg');
      }
      buf.writeln();
    }

    buf.writeln('------------------------------------------------');
    buf.writeln(
        'Disclaimer: Glow Cycle is a personal wellness companion and NOT a medical device. This report does not diagnose or treat any condition. Consult a qualified healthcare provider for medical advice.');
    buf.writeln('================================================');
    return buf.toString();
  }

  /// Save the report as a .txt file on device and return the saved file path.
  static Future<String?> saveReportToFile(String content) async {
    if (kIsWeb) return null;
    try {
      Directory? dir;
      if (Platform.isAndroid) {
        dir = await getExternalStorageDirectory();
      }
      dir ??= await getApplicationDocumentsDirectory();
      final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/glow_cycle_report_$ts.txt');
      await file.writeAsString(content);
      return file.path;
    } catch (e) {
      debugPrint('Error saving report file: $e');
      return null;
    }
  }
}
