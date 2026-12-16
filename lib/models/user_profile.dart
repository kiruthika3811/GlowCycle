import 'dart:convert';

/// All supported women's health concerns for multi-select.
class HealthProblems {
  // Primary prompt-specified concerns
  static const String pcosPcod = 'PCOS / PCOD';
  static const String irregularPeriods = 'Irregular periods';
  static const String periodPain = 'Period pain';
  static const String acne = 'Acne';
  static const String hairFall = 'Hair fall';
  static const String weightManagement = 'Weight management';
  static const String stress = 'Stress';
  static const String sleepProblems = 'Sleep problems';
  static const String generalWellness = 'General wellness';

  // Legacy constants kept for backward compatibility with guidance_data.dart
  static const String pcod = 'PCOD';
  static const String pcos = 'PCOS';
  static const String delayedPeriods = 'Delayed periods';
  static const String painfulPeriods = 'Painful periods';
  static const String heavyBleeding = 'Heavy bleeding';
  static const String hormonalImbalance = 'Hormonal imbalance';
  static const String weightGain = 'Weight gain';
  static const String stressMoodSwings = 'Stress / mood swings';
  static const String thyroid = 'Thyroid';
  static const String notSure = 'Not sure / I don\'t know';

  static const List<String> all = [
    pcosPcod,
    irregularPeriods,
    periodPain,
    acne,
    hairFall,
    weightManagement,
    stress,
    sleepProblems,
    generalWellness,
    heavyBleeding,
    thyroid,
  ];

  /// Emoji icons for each concern
  static String emoji(String problem) {
    switch (problem) {
      case pcosPcod:
      case pcod:
      case pcos:
        return '🩺';
      case irregularPeriods:
      case delayedPeriods:
        return '〰️';
      case periodPain:
      case painfulPeriods:
        return '😣';
      case acne:
        return '✨';
      case hairFall:
        return '💇‍♀️';
      case weightManagement:
      case weightGain:
        return '⚖️';
      case stress:
      case stressMoodSwings:
        return '🧘‍♀️';
      case sleepProblems:
        return '😴';
      case generalWellness:
        return '🌸';
      case heavyBleeding:
        return '🩸';
      case hormonalImbalance:
        return '🌿';
      case thyroid:
        return '🦋';
      default:
        return '💜';
    }
  }
}

/// Represents the user's health profile with all relevant information
/// for personalized wellness recommendations.
class UserProfile {
  final String name;
  final int age;
  final double? height; // optional, in cm
  final double? weight; // optional, in kg
  final String dietPreference; // 'Vegetarian', 'Non-Vegetarian', 'Vegan'
  final String activityLevel; // 'Low', 'Medium', or 'High'
  final double averageSleepHours; // e.g. 7.5
  final List<String> healthProblems;

  // Menstrual cycle details (optional / skippable)
  final String cycleRegularity; // 'Regular', 'Irregular', 'Not sure', 'Prefer not to say'
  final DateTime? lastPeriodDate;
  final int averageCycleLength; // in days, default 28
  final bool skippedSensitiveQuestions;

  final DateTime createdAt;

  UserProfile({
    required this.name,
    required this.age,
    this.height,
    this.weight,
    required this.dietPreference,
    required this.activityLevel,
    this.averageSleepHours = 7.5,
    this.healthProblems = const [],
    this.cycleRegularity = 'Regular',
    this.lastPeriodDate,
    this.averageCycleLength = 28,
    this.skippedSensitiveQuestions = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // --- Backward compatibility & normalized helpers ---
  bool get hasPCOD =>
      healthProblems.contains(HealthProblems.pcosPcod) ||
      healthProblems.contains(HealthProblems.pcod) ||
      healthProblems.contains(HealthProblems.pcos);

  String get normalizedDiet {
    final d = dietPreference.toLowerCase();
    if (d == 'vegan') return 'Vegan';
    if (d.contains('non')) return 'Non-Vegetarian';
    return 'Vegetarian';
  }

  bool get isVegan => normalizedDiet == 'Vegan';
  bool get isVegetarian => normalizedDiet == 'Vegetarian';
  bool get isNonVegetarian => normalizedDiet == 'Non-Vegetarian';

  String get periodType =>
      cycleRegularity == 'Regular' ? 'Regular' : 'Irregular';

  bool get isCycleIrregular =>
      cycleRegularity == 'Irregular' ||
      healthProblems.contains(HealthProblems.irregularPeriods);

  /// Calculate BMI from height and weight (if both provided)
  double? get bmi {
    if (height == null || weight == null || height! <= 0 || weight! <= 0) {
      return null;
    }
    return weight! / ((height! / 100) * (height! / 100));
  }

  /// Get BMI category
  String get bmiCategory {
    final val = bmi;
    if (val == null) return 'Not set';
    if (val < 18.5) return 'Underweight';
    if (val < 25) return 'Normal';
    if (val < 30) return 'Overweight';
    return 'Obese';
  }

  /// Calculate recommended daily water intake in liters
  double get recommendedWaterIntake {
    double base = (weight != null && weight! > 0) ? weight! * 30 / 1000 : 2.0;
    if (activityLevel == 'Medium' || activityLevel == 'Moderate') base += 0.3;
    if (activityLevel == 'High') base += 0.6;
    return (base.clamp(1.5, 4.0) * 10).round() / 10;
  }

  int get recommendedWaterGlasses =>
      ((recommendedWaterIntake * 1000) / 250).ceil().clamp(6, 16);

  bool get hasPeriodIssues =>
      healthProblems.contains(HealthProblems.irregularPeriods) ||
      healthProblems.contains(HealthProblems.delayedPeriods) ||
      healthProblems.contains(HealthProblems.periodPain) ||
      healthProblems.contains(HealthProblems.painfulPeriods) ||
      healthProblems.contains(HealthProblems.heavyBleeding);

  bool get hasHormonalIssues =>
      hasPCOD ||
      healthProblems.contains(HealthProblems.hormonalImbalance) ||
      healthProblems.contains(HealthProblems.thyroid) ||
      healthProblems.contains(HealthProblems.acne) ||
      healthProblems.contains(HealthProblems.hairFall);

  bool get hasStressConcerns =>
      healthProblems.contains(HealthProblems.stress) ||
      healthProblems.contains(HealthProblems.stressMoodSwings) ||
      healthProblems.contains(HealthProblems.sleepProblems);

  bool get hasWeightConcerns =>
      healthProblems.contains(HealthProblems.weightManagement) ||
      healthProblems.contains(HealthProblems.weightGain);

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    List<String> problems = [];
    if (json['healthProblems'] != null) {
      problems = List<String>.from(json['healthProblems']);
    } else if (json['hasPCOD'] == true) {
      problems = [HealthProblems.pcosPcod];
    }

    final rawHeight = json['height'];
    final rawWeight = json['weight'];
    final h = rawHeight != null ? (rawHeight as num).toDouble() : null;
    final w = rawWeight != null ? (rawWeight as num).toDouble() : null;

    return UserProfile(
      name: json['name'] ?? '',
      age: json['age'] ?? 22,
      height: (h != null && h > 0) ? h : null,
      weight: (w != null && w > 0) ? w : null,
      dietPreference: json['dietPreference'] ?? 'Vegetarian',
      activityLevel: json['activityLevel'] ?? 'Low',
      averageSleepHours: (json['averageSleepHours'] ?? 7.5).toDouble(),
      healthProblems: problems,
      cycleRegularity:
          json['cycleRegularity'] ?? json['periodType'] ?? 'Regular',
      lastPeriodDate: json['lastPeriodDate'] != null
          ? DateTime.parse(json['lastPeriodDate'])
          : null,
      averageCycleLength: json['averageCycleLength'] ?? 28,
      skippedSensitiveQuestions: json['skippedSensitiveQuestions'] ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'height': height,
      'weight': weight,
      'dietPreference': dietPreference,
      'activityLevel': activityLevel,
      'averageSleepHours': averageSleepHours,
      'healthProblems': healthProblems,
      'cycleRegularity': cycleRegularity,
      'lastPeriodDate': lastPeriodDate?.toIso8601String(),
      'averageCycleLength': averageCycleLength,
      'skippedSensitiveQuestions': skippedSensitiveQuestions,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory UserProfile.fromJsonString(String jsonString) {
    return UserProfile.fromJson(jsonDecode(jsonString));
  }

  UserProfile copyWith({
    String? name,
    int? age,
    double? height,
    double? weight,
    bool clearHeight = false,
    bool clearWeight = false,
    String? dietPreference,
    String? activityLevel,
    double? averageSleepHours,
    List<String>? healthProblems,
    String? cycleRegularity,
    DateTime? lastPeriodDate,
    int? averageCycleLength,
    bool? skippedSensitiveQuestions,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      height: clearHeight ? null : (height ?? this.height),
      weight: clearWeight ? null : (weight ?? this.weight),
      dietPreference: dietPreference ?? this.dietPreference,
      activityLevel: activityLevel ?? this.activityLevel,
      averageSleepHours: averageSleepHours ?? this.averageSleepHours,
      healthProblems: healthProblems ?? this.healthProblems,
      cycleRegularity: cycleRegularity ?? this.cycleRegularity,
      lastPeriodDate: lastPeriodDate ?? this.lastPeriodDate,
      averageCycleLength: averageCycleLength ?? this.averageCycleLength,
      skippedSensitiveQuestions:
          skippedSensitiveQuestions ?? this.skippedSensitiveQuestions,
      createdAt: createdAt,
    );
  }
}
