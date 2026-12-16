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

/// Represents a menstrual period entry with start/end dates & symptom tags
class PeriodEntry {
  final DateTime startDate;
  final DateTime? endDate;
  final int cycleLength;
  final int flowIntensity; // 1=Light, 2=Medium, 3=Heavy
  final List<String> symptomTags;
  final String? symptoms;
  final String? mood;

  PeriodEntry({
    required this.startDate,
    this.endDate,
    this.cycleLength = 28,
    this.flowIntensity = 2,
    this.symptomTags = const [],
    this.symptoms,
    this.mood,
  });

  /// Effective end date (recorded or estimated 5-day duration)
  DateTime get effectiveEndDate =>
      endDate ?? startDate.add(const Duration(days: 4));

  int get periodDurationDays =>
      effectiveEndDate.difference(startDate).inDays + 1;

  /// Predicted end date based on average 5-day period
  DateTime get predictedEndDate => startDate.add(const Duration(days: 4));

  /// Predicted next period start date
  DateTime get predictedNextStart =>
      startDate.add(Duration(days: cycleLength));

  Map<String, dynamic> toJson() => {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'cycleLength': cycleLength,
        'flowIntensity': flowIntensity,
        'symptomTags': symptomTags,
        'symptoms': symptoms,
        'mood': mood,
      };

  factory PeriodEntry.fromJson(Map<String, dynamic> json) => PeriodEntry(
        startDate: DateTime.parse(json['startDate']),
        endDate:
            json['endDate'] != null ? DateTime.parse(json['endDate']) : null,
        cycleLength: json['cycleLength'] ?? 28,
        flowIntensity: json['flowIntensity'] ?? 2,
        symptomTags: List<String>.from(json['symptomTags'] ?? []),
        symptoms: json['symptoms'],
        mood: json['mood'],
      );
}

/// Represents a mood/symptom diary entry
class MoodEntry {
  final DateTime date;
  final String mood;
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

/// Daily sleep log entry
class SleepEntry {
  final DateTime date;
  final double hours;

  SleepEntry({required this.date, required this.hours});

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'hours': hours,
      };

  factory SleepEntry.fromJson(Map<String, dynamic> json) => SleepEntry(
        date: DateTime.parse(json['date']),
        hours: (json['hours'] ?? 7.5).toDouble(),
      );
}

/// Completed workout log entry
class WorkoutLog {
  final DateTime date;
  final String title;
  final String category; // 'yoga', 'exercise', 'walk', 'routine'
  final int durationMinutes;

  WorkoutLog({
    required this.date,
    required this.title,
    required this.category,
    this.durationMinutes = 15,
  });

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'title': title,
        'category': category,
        'durationMinutes': durationMinutes,
      };

  factory WorkoutLog.fromJson(Map<String, dynamic> json) => WorkoutLog(
        date: DateTime.parse(json['date']),
        title: json['title'] ?? '',
        category: json['category'] ?? 'exercise',
        durationMinutes: json['durationMinutes'] ?? 15,
      );
}

/// Available moods and symptoms for selection
class MoodOptions {
  static const List<String> moods = [
    '😊 Happy',
    '😢 Sad',
    '😣 Stress',
    '😴 Tiredness',
    '😰 Anxiety',
    '😌 Calm',
    '😤 Irritable',
    '🥰 Grateful',
    '💪 Energetic',
  ];

  static const List<String> symptoms = [
    'Period cramps',
    'Headache',
    'Acne',
    'Bloating',
    'Back pain',
    'Fatigue',
    'Mood swings',
    'Breast tenderness',
    'Cravings',
    'Insomnia',
    'Hair fall',
    'Nausea',
  ];

  static const List<String> periodSymptoms = [
    'Cramps',
    'Mood changes',
    'Acne',
    'Bloating',
    'Headache',
    'Fatigue',
    'Back pain',
  ];

  static String moodEmoji(String mood) {
    if (mood.length >= 2) return mood.substring(0, 2).trim();
    return '😊';
  }
}
