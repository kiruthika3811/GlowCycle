import 'dart:convert';

/// Represents a daily water intake entry
class WaterEntry {
  final DateTime date;
  final int glassesConsumed;
  final int goalGlasses;

  WaterEntry({
    required this.date,
    required this.glassesConsumed,
    required this.goalGlasses,
  });

  double get progress => goalGlasses > 0 ? glassesConsumed / goalGlasses : 0;
  int get totalMl => glassesConsumed * 250;
  int get goalMl => goalGlasses * 250;
  bool get goalMet => glassesConsumed >= goalGlasses;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'glassesConsumed': glassesConsumed,
    'goalGlasses': goalGlasses,
  };

  factory WaterEntry.fromJson(Map<String, dynamic> json) => WaterEntry(
    date: DateTime.parse(json['date']),
    glassesConsumed: json['glassesConsumed'] ?? 0,
    goalGlasses: json['goalGlasses'] ?? 8,
  );
}

/// Represents a weight tracking entry
class WeightEntry {
  final DateTime date;
  final double weight;

  WeightEntry({
    required this.date,
    required this.weight,
  });

  /// Calculate BMI given height in cm
  double bmi(double heightCm) =>
      weight / ((heightCm / 100) * (heightCm / 100));

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'weight': weight,
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
    date: DateTime.parse(json['date']),
    weight: (json['weight'] ?? 0).toDouble(),
  );
}

/// Represents a menstrual period entry
class PeriodEntry {
  final DateTime startDate;
  final int cycleLength;
  final String? symptoms;
  final String? mood;

  PeriodEntry({
    required this.startDate,
    this.cycleLength = 28,
    this.symptoms,
    this.mood,
  });

  /// Predicted end date based on average 5-day period
  DateTime get predictedEndDate => startDate.add(const Duration(days: 5));

  /// Predicted next period start date
  DateTime get predictedNextStart =>
      startDate.add(Duration(days: cycleLength));

  Map<String, dynamic> toJson() => {
    'startDate': startDate.toIso8601String(),
    'cycleLength': cycleLength,
    'symptoms': symptoms,
    'mood': mood,
  };

  factory PeriodEntry.fromJson(Map<String, dynamic> json) => PeriodEntry(
    startDate: DateTime.parse(json['startDate']),
    cycleLength: json['cycleLength'] ?? 28,
    symptoms: json['symptoms'],
    mood: json['mood'],
  );
}

/// Represents a mood/symptom diary entry
class MoodEntry {
  final DateTime date;
  final String mood; // emoji + label like '😊 Happy'
  final int energyLevel; // 1-5
  final List<String> symptoms;
  final String? note;

  MoodEntry({
    required this.date,
    required this.mood,
    this.energyLevel = 3,
    this.symptoms = const [],
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'mood': mood,
    'energyLevel': energyLevel,
    'symptoms': symptoms,
    'note': note,
  };

  factory MoodEntry.fromJson(Map<String, dynamic> json) => MoodEntry(
    date: DateTime.parse(json['date']),
    mood: json['mood'] ?? '😊 Happy',
    energyLevel: json['energyLevel'] ?? 3,
    symptoms: List<String>.from(json['symptoms'] ?? []),
    note: json['note'],
  );
}

/// Available moods for selection
class MoodOptions {
  static const List<String> moods = [
    '😊 Happy',
    '😌 Calm',
    '😐 Neutral',
    '😢 Sad',
    '😤 Irritable',
    '😴 Tired',
    '🤢 Nauseous',
    '😰 Anxious',
    '🥰 Grateful',
    '💪 Energetic',
  ];

  static const List<String> symptoms = [
    'Cramps',
    'Headache',
    'Bloating',
    'Back pain',
    'Acne',
    'Fatigue',
    'Mood swings',
    'Breast tenderness',
    'Cravings',
    'Insomnia',
    'Nausea',
    'Dizziness',
    'Hot flashes',
    'Hair loss',
    'Weight change',
  ];

  static String moodEmoji(String mood) {
    if (mood.length >= 2) return mood.substring(0, 2).trim();
    return '😊';
  }
}
