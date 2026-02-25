import 'dart:convert';

/// All supported women's health problems for multi-select.
class HealthProblems {
  static const String pcod = 'PCOD';
  static const String pcos = 'PCOS';
  static const String irregularPeriods = 'Irregular periods';
  static const String delayedPeriods = 'Delayed periods';
  static const String painfulPeriods = 'Painful periods';
  static const String heavyBleeding = 'Heavy bleeding';
  static const String hormonalImbalance = 'Hormonal imbalance';
  static const String weightGain = 'Weight gain';
  static const String stressMoodSwings = 'Stress / mood swings';
  static const String thyroid = 'Thyroid';
  static const String notSure = 'Not sure / I don\'t know';

  static const List<String> all = [
    pcod,
    pcos,
    irregularPeriods,
    delayedPeriods,
    painfulPeriods,
    heavyBleeding,
    hormonalImbalance,
    weightGain,
    stressMoodSwings,
    thyroid,
    notSure,
  ];

  /// Emoji icons for each problem
  static String emoji(String problem) {
    switch (problem) {
      case pcod: return '🔬';
      case pcos: return '🩺';
      case irregularPeriods: return '〰️';
      case delayedPeriods: return '⏳';
      case painfulPeriods: return '😣';
      case heavyBleeding: return '🩸';
      case hormonalImbalance: return '⚖️';
      case weightGain: return '📈';
      case stressMoodSwings: return '😰';
      case thyroid: return '🦋';
      case notSure: return '🤷';
      default: return '❓';
    }
  }
}

/// Represents the user's health profile with all relevant information
/// for personalized health recommendations.
class UserProfile {
  final String name;
  final int age;
  final double height; // in cm
  final double weight; // in kg
  final String dietPreference; // 'Veg' or 'Non-veg'
  final String activityLevel; // 'Low', 'Medium', or 'High'

  // Health problems — multi-select
  final List<String> healthProblems;

  // Period details
  final String cycleRegularity; // 'Regular', 'Irregular', or 'Not sure'
  final DateTime? lastPeriodDate;
  final int averageCycleLength; // in days, default 28

  final DateTime createdAt;

  UserProfile({
    required this.name,
    required this.age,
    required this.height,
    required this.weight,
    required this.dietPreference,
    required this.activityLevel,
    this.healthProblems = const [],
    this.cycleRegularity = 'Regular',
    this.lastPeriodDate,
    this.averageCycleLength = 28,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // --- Backward compatibility ---
  bool get hasPCOD =>
      healthProblems.contains(HealthProblems.pcod) ||
      healthProblems.contains(HealthProblems.pcos);

  String get periodType =>
      cycleRegularity == 'Regular' ? 'Regular' : 'Irregular';

  // --- Computed helpers ---

  /// Calculate BMI from height and weight
  double get bmi => weight / ((height / 100) * (height / 100));

  /// Get BMI category
  String get bmiCategory {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  /// Calculate recommended daily water intake in liters
  double get recommendedWaterIntake {
    double base = weight * 30 / 1000;
    if (activityLevel == 'Medium') base += 0.3;
    if (activityLevel == 'High') base += 0.6;
    return (base * 10).round() / 10;
  }

  /// Whether user has period-related problems
  bool get hasPeriodIssues =>
      healthProblems.contains(HealthProblems.irregularPeriods) ||
      healthProblems.contains(HealthProblems.delayedPeriods) ||
      healthProblems.contains(HealthProblems.painfulPeriods) ||
      healthProblems.contains(HealthProblems.heavyBleeding);

  /// Whether user has hormonal/metabolic issues
  bool get hasHormonalIssues =>
      hasPCOD ||
      healthProblems.contains(HealthProblems.hormonalImbalance) ||
      healthProblems.contains(HealthProblems.thyroid);

  /// Whether the user has stress/mood concerns
  bool get hasStressConcerns =>
      healthProblems.contains(HealthProblems.stressMoodSwings);

  /// Whether the user has weight concerns
  bool get hasWeightConcerns =>
      healthProblems.contains(HealthProblems.weightGain);

  /// Create from JSON map
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Handle backward compatibility: old profiles had hasPCOD bool
    List<String> problems = [];
    if (json['healthProblems'] != null) {
      problems = List<String>.from(json['healthProblems']);
    } else if (json['hasPCOD'] == true) {
      problems = [HealthProblems.pcod];
    }

    return UserProfile(
      name: json['name'] ?? '',
      age: json['age'] ?? 0,
      height: (json['height'] ?? 0).toDouble(),
      weight: (json['weight'] ?? 0).toDouble(),
      dietPreference: json['dietPreference'] ?? 'Veg',
      activityLevel: json['activityLevel'] ?? 'Low',
      healthProblems: problems,
      cycleRegularity: json['cycleRegularity'] ?? json['periodType'] ?? 'Regular',
      lastPeriodDate: json['lastPeriodDate'] != null
          ? DateTime.parse(json['lastPeriodDate'])
          : null,
      averageCycleLength: json['averageCycleLength'] ?? 28,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'age': age,
      'height': height,
      'weight': weight,
      'dietPreference': dietPreference,
      'activityLevel': activityLevel,
      'healthProblems': healthProblems,
      'cycleRegularity': cycleRegularity,
      'lastPeriodDate': lastPeriodDate?.toIso8601String(),
      'averageCycleLength': averageCycleLength,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Encode to JSON string
  String toJsonString() => jsonEncode(toJson());

  /// Decode from JSON string
  factory UserProfile.fromJsonString(String jsonString) {
    return UserProfile.fromJson(jsonDecode(jsonString));
  }

  /// Create a copy with modified fields
  UserProfile copyWith({
    String? name,
    int? age,
    double? height,
    double? weight,
    String? dietPreference,
    String? activityLevel,
    List<String>? healthProblems,
    String? cycleRegularity,
    DateTime? lastPeriodDate,
    int? averageCycleLength,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      dietPreference: dietPreference ?? this.dietPreference,
      activityLevel: activityLevel ?? this.activityLevel,
      healthProblems: healthProblems ?? this.healthProblems,
      cycleRegularity: cycleRegularity ?? this.cycleRegularity,
      lastPeriodDate: lastPeriodDate ?? this.lastPeriodDate,
      averageCycleLength: averageCycleLength ?? this.averageCycleLength,
      createdAt: createdAt,
    );
  }
}
