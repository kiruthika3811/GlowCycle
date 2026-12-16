/// Represents an AI-analyzed meal photo or logged food scan entry.
class FoodScanEntry {
  final String id;
  final String mealSlot; // Breakfast, Morning Snack, Lunch, Evening Snack, Dinner
  final String? imagePath;
  final String foodName;
  final String portionSize;
  final double portionMultiplier;
  final int caloriesKcal;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double fiberGrams;
  final List<String> keyNutrients;
  final List<String> plusBenefits;
  final List<String> minusLimitations;
  final List<String> suggestions;
  final String nextMealSuggestion;
  final bool isAiEstimate;
  final DateTime timestamp;

  const FoodScanEntry({
    required this.id,
    required this.mealSlot,
    this.imagePath,
    required this.foodName,
    required this.portionSize,
    this.portionMultiplier = 1.0,
    required this.caloriesKcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    required this.fiberGrams,
    required this.keyNutrients,
    required this.plusBenefits,
    required this.minusLimitations,
    required this.suggestions,
    required this.nextMealSuggestion,
    this.isAiEstimate = true,
    required this.timestamp,
  });

  FoodScanEntry copyWithScaledPortion({
    required String newPortionSize,
    required double newMultiplier,
  }) {
    final factor =
        portionMultiplier > 0 ? (newMultiplier / portionMultiplier) : 1.0;
    return FoodScanEntry(
      id: id,
      mealSlot: mealSlot,
      imagePath: imagePath,
      foodName: foodName,
      portionSize: newPortionSize,
      portionMultiplier: newMultiplier,
      caloriesKcal: (caloriesKcal * factor).round(),
      proteinGrams: double.parse((proteinGrams * factor).toStringAsFixed(1)),
      carbsGrams: double.parse((carbsGrams * factor).toStringAsFixed(1)),
      fatGrams: double.parse((fatGrams * factor).toStringAsFixed(1)),
      fiberGrams: double.parse((fiberGrams * factor).toStringAsFixed(1)),
      keyNutrients: keyNutrients,
      plusBenefits: plusBenefits,
      minusLimitations: minusLimitations,
      suggestions: suggestions,
      nextMealSuggestion: nextMealSuggestion,
      isAiEstimate: isAiEstimate,
      timestamp: timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mealSlot': mealSlot,
        'imagePath': imagePath,
        'foodName': foodName,
        'portionSize': portionSize,
        'portionMultiplier': portionMultiplier,
        'caloriesKcal': caloriesKcal,
        'proteinGrams': proteinGrams,
        'carbsGrams': carbsGrams,
        'fatGrams': fatGrams,
        'fiberGrams': fiberGrams,
        'keyNutrients': keyNutrients,
        'plusBenefits': plusBenefits,
        'minusLimitations': minusLimitations,
        'suggestions': suggestions,
        'nextMealSuggestion': nextMealSuggestion,
        'isAiEstimate': isAiEstimate,
        'timestamp': timestamp.toIso8601String(),
      };

  factory FoodScanEntry.fromJson(Map<String, dynamic> json) => FoodScanEntry(
        id: json['id'] ?? '',
        mealSlot: json['mealSlot'] ?? 'Breakfast',
        imagePath: json['imagePath'],
        foodName: json['foodName'] ?? 'Balanced Meal',
        portionSize: json['portionSize'] ?? '1 serving',
        portionMultiplier: (json['portionMultiplier'] ?? 1.0).toDouble(),
        caloriesKcal: (json['caloriesKcal'] ?? 250).toInt(),
        proteinGrams: (json['proteinGrams'] ?? 8).toDouble(),
        carbsGrams: (json['carbsGrams'] ?? 35).toDouble(),
        fatGrams: (json['fatGrams'] ?? 7).toDouble(),
        fiberGrams: (json['fiberGrams'] ?? 4).toDouble(),
        keyNutrients: List<String>.from(json['keyNutrients'] ?? const []),
        plusBenefits: List<String>.from(json['plusBenefits'] ?? const []),
        minusLimitations:
            List<String>.from(json['minusLimitations'] ?? const []),
        suggestions: List<String>.from(json['suggestions'] ?? const []),
        nextMealSuggestion: json['nextMealSuggestion'] ?? '',
        isAiEstimate: json['isAiEstimate'] ?? true,
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'])
            : DateTime.now(),
      );
}
