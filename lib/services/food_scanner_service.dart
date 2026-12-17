import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import '../config/api_keys.dart';
import '../models/food_scan_entry.dart';
import '../models/user_profile.dart';

class _FoodPreset {
  final String name;
  final List<String> keywords;
  final String portion;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fiber;
  final List<String> nutrients;
  final List<String> plus;
  final List<String> minus;
  final List<String> suggestions;
  final String nextMeal;

  const _FoodPreset({
    required this.name,
    required this.keywords,
    required this.portion,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fiber,
    required this.nutrients,
    required this.plus,
    required this.minus,
    required this.suggestions,
    required this.nextMeal,
  });
}

/// AI Food Photo Scanner & Nutrition Analyzer.
/// Supports optional backend AI proxy, Gemini Vision API, and built-in Indian/wellness
/// food analyzer with editable food name and portion scaling.
class FoodScannerService {
  static const List<_FoodPreset> presets = [
    _FoodPreset(
      name: 'Idli + Sambar',
      keywords: ['idli', 'sambar', 'south indian', 'tiffin'],
      portion: '2 medium idlis + 1 bowl sambar',
      kcal: 250,
      protein: 8.5,
      carbs: 44.0,
      fat: 3.5,
      fiber: 5.0,
      nutrients: ['B Vitamins', 'Iron (from dal)', 'Plant Protein', 'Probiotics'],
      plus: [
        'Provides gentle, easy-to-digest carbohydrates for steady morning energy.',
        'Sambar adds plant protein, lentils, and vegetables.',
        'Steamed preparation uses very little oil.',
      ],
      minus: [
        'Protein may be slightly low if only idli is eaten without generous sambar.',
        'White rice idlis alone can digest quickly without extra fiber or protein.',
      ],
      suggestions: [
        'Pair with a bowl of vegetable-rich sambar or a small portion of chutney/boiled egg.',
        '2–3 idlis is a balanced portion for most breakfast goals.',
        'Add sprouts, nuts, or extra veggies to stay fuller longer.',
      ],
      nextMeal: 'Mid-morning snack: soaked almonds & walnuts with seasonal fruit.',
    ),
    _FoodPreset(
      name: 'Masala Dosa / Plain Dosa + Chutney',
      keywords: ['dosa', 'masala dosa', 'chutney'],
      portion: '1 medium dosa + chutney',
      kcal: 340,
      protein: 7.0,
      carbs: 50.0,
      fat: 12.0,
      fiber: 4.0,
      nutrients: ['Carbohydrates', 'Fermented Gut Support', 'Iron'],
      plus: [
        'Fermented batter supports digestion and gut health.',
        'Provides quick energy for an active morning.',
      ],
      minus: [
        'Can be higher in oil/ghee depending on preparation.',
        'Potato filling raises simple carbs while protein stays modest.',
      ],
      suggestions: [
        'Choose ragi or moong dal (pesarattu) dosa when possible for extra protein and fiber.',
        'Enjoy 1 dosa with generous sambar instead of extra potato masala.',
      ],
      nextMeal: 'Lunch: multigrain roti or brown rice with dal, greens, and salad.',
    ),
    _FoodPreset(
      name: 'Moong Dal Chilla / Besan Chilla',
      keywords: ['chilla', 'moong', 'besan', 'pancake'],
      portion: '2 medium chillas + mint chutney',
      kcal: 270,
      protein: 14.0,
      carbs: 34.0,
      fat: 7.5,
      fiber: 6.5,
      nutrients: ['Plant Protein', 'Folate', 'Iron', 'Magnesium'],
      plus: [
        'High plant protein and low glycemic index — supportive for PCOS and steady energy.',
        'Rich in fiber to reduce mid-morning cravings.',
      ],
      minus: [
        'Needs minimal oil on a non-stick pan to stay light.',
      ],
      suggestions: [
        'Stuff with grated paneer/tofu, spinach, and carrots for an extra nutrient boost.',
        '2 chillas makes a well-balanced, satisfying meal.',
      ],
      nextMeal: 'Lunch: rajma or dal with veggies and salad.',
    ),
    _FoodPreset(
      name: 'Vegetable Poha / Upma with Peanuts',
      keywords: ['poha', 'upma', 'peanuts', 'flattened rice'],
      portion: '1 medium bowl (200 g)',
      kcal: 280,
      protein: 7.0,
      carbs: 45.0,
      fat: 8.0,
      fiber: 4.5,
      nutrients: ['Iron', 'Vitamin C (if lemon added)', 'Healthy Fats'],
      plus: [
        'Light on the stomach and quick to prepare.',
        'Peanuts, peas, and curry leaves add micronutrients and crunch.',
      ],
      minus: [
        'Moderate protein on its own; refined poha can raise blood sugar faster if veggies are low.',
      ],
      suggestions: [
        'Add sprouts, green peas, carrots, and a squeeze of fresh lemon for iron absorption.',
        'Pair with a cup of curd or boiled egg/roasted chana.',
      ],
      nextMeal: 'Snack: roasted makhana or buttermilk.',
    ),
    _FoodPreset(
      name: 'Chapati + Dal + Vegetable Sabzi',
      keywords: ['roti', 'chapati', 'dal', 'sabzi', 'lunch', 'dinner', 'thali'],
      portion: '2 rotis + 1 bowl dal + 1 bowl sabzi',
      kcal: 410,
      protein: 14.5,
      carbs: 62.0,
      fat: 10.0,
      fiber: 9.5,
      nutrients: ['Dietary Fiber', 'Iron', 'B Vitamins', 'Complex Carbs'],
      plus: [
        'Classic balanced Indian plate combining whole-grain carbs, lentil protein, and fiber.',
        'Supports steady energy and digestive health.',
      ],
      minus: [
        'Watch portion of extra ghee/oil in tadka or sabzi.',
        'If dal is very watery, protein may be on the lower side.',
      ],
      suggestions: [
        'Start by eating a small cucumber-carrot salad first, then dal and rotis.',
        'Use thick dal or add paneer/tofu/curd to boost protein.',
      ],
      nextMeal: 'Evening snack: spearmint tea with roasted chana.',
    ),
    _FoodPreset(
      name: 'Rice + Curry / Biryani / Pulao',
      keywords: ['rice', 'biryani', 'pulao', 'curry', 'chicken', 'fish', 'egg'],
      portion: '1 medium plate (300 g)',
      kcal: 460,
      protein: 16.0,
      carbs: 64.0,
      fat: 14.0,
      fiber: 4.5,
      nutrients: ['Energy Carbs', 'Protein', 'B12 (if non-veg/dairy)'],
      plus: [
        'Provides good energy and protein when paired with eggs, chicken, fish, or rajma/paneer.',
      ],
      minus: [
        'Restaurant biryani/curry can be higher in salt, oil, and refined white rice.',
        'Often low in raw vegetable fiber.',
      ],
      suggestions: [
        'Keep rice to ~1 fist/cup portion and fill half the plate with veggies or salad + raita.',
        'Take a gentle 10–15 minute walk after lunch or dinner.',
      ],
      nextMeal: 'Next meal: light vegetable soup, khichdi, or grilled protein with sautéed veggies.',
    ),
    _FoodPreset(
      name: 'Paneer / Tofu Bhurji + Multigrain Roti',
      keywords: ['paneer', 'tofu', 'bhurji', 'salad'],
      portion: '1 bowl bhurji + 2 rotis',
      kcal: 430,
      protein: 21.0,
      carbs: 42.0,
      fat: 18.0,
      fiber: 7.0,
      nutrients: ['High Protein', 'Calcium', 'Iron'],
      plus: [
        'Rich in protein and calcium, helping curb cravings and support muscle recovery.',
      ],
      minus: [
        'Full-fat paneer can be higher in saturated fat if cooked in lots of oil.',
      ],
      suggestions: [
        'Add bell peppers, onions, and spinach to increase fiber.',
      ],
      nextMeal: 'Evening snack: herbal tea and a small fruit.',
    ),
    _FoodPreset(
      name: 'Fruits, Nuts & Seeds Bowl / Smoothie',
      keywords: ['fruit', 'nuts', 'almond', 'apple', 'banana', 'berry', 'oats', 'smoothie'],
      portion: '1 medium bowl',
      kcal: 220,
      protein: 6.0,
      carbs: 28.0,
      fat: 10.0,
      fiber: 6.0,
      nutrients: ['Omega-3', 'Vitamin C', 'Magnesium', 'Antioxidants'],
      plus: [
        'Rich in antioxidants, fiber, and hormone-supportive healthy fats.',
        'Zero refined sugar when made fresh at home.',
      ],
      minus: [
        'Very large nut portions can add calories quickly; fruit-only bowls may be low in protein.',
      ],
      suggestions: [
        '1 small handful of nuts (5–8 almonds/walnuts) + 1 whole fruit is ideal.',
        'Add chia or flaxseeds for extra omega-3.',
      ],
      nextMeal: 'Main meal: balanced protein + vegetables + whole grains.',
    ),
    _FoodPreset(
      name: 'Fried Snack / Fast Food / Sweet',
      keywords: ['samosa', 'pakora', 'pizza', 'burger', 'fries', 'cake', 'sweet', 'chips', 'fried', 'junk'],
      portion: '1 serving',
      kcal: 380,
      protein: 6.5,
      carbs: 42.0,
      fat: 20.0,
      fiber: 2.0,
      nutrients: ['Quick Energy'],
      plus: [
        'Satisfies a craving and provides quick energy — enjoying treats occasionally is normal!',
      ],
      minus: [
        'Higher in refined carbs, unhealthy/deep-fried fats, and sodium.',
        'Low in dietary fiber and protein, which may cause an energy crash later.',
      ],
      suggestions: [
        'Enjoy mindfully without guilt — no need to skip your next meal!',
        'Drink a glass of water and pair with a light fiber-rich meal (salad, dal, or soup) next.',
      ],
      nextMeal: 'Next meal: light home-cooked dal, steamed veggies, or vegetable khichdi.',
    ),
  ];

  static Future<FoodScanEntry> analyzeFoodPhoto({
    String? imagePath,
    required String mealSlot,
    String? userHint,
    UserProfile? profile,
    String languageCode = 'en',
  }) async {
    // 1. Try secure backend proxy if configured
    if (ApiKeys.backendBaseUrl.trim().isNotEmpty && imagePath != null) {
      try {
        final file = File(imagePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final resp = await http
              .post(
                Uri.parse('${ApiKeys.backendBaseUrl.trim()}/analyze-food'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'mealSlot': mealSlot,
                  'hint': userHint ?? '',
                  'language': languageCode,
                  'dietPreference': profile?.normalizedDiet ?? 'Vegetarian',
                  'imageBase64': base64Encode(bytes),
                }),
              )
              .timeout(const Duration(seconds: 20));
          if (resp.statusCode == 200) {
            final map = jsonDecode(resp.body) as Map<String, dynamic>;
            return _entryFromAiMap(map, mealSlot: mealSlot, imagePath: imagePath);
          }
        }
      } catch (e) {
        debugPrint('Backend food scan fallback: $e');
      }
    }

    // 2. Try direct Gemini Vision if a valid API key is configured
    final key = ApiKeys.gemini;
    if (key.isNotEmpty &&
        key != 'YOUR_GEMINI_API_KEY_HERE' &&
        imagePath != null) {
      try {
        final file = File(imagePath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final model = GenerativeModel(
            model: 'gemini-2.0-flash',
            apiKey: key,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
              temperature: 0.3,
            ),
          );
          final langNote = languageCode == 'ta'
              ? 'Write plusBenefits, minusLimitations, suggestions, and nextMealSuggestion in simple Tamil (தமிழ்).'
              : (languageCode == 'tanglish'
                  ? 'Write plusBenefits, minusLimitations, suggestions, and nextMealSuggestion in simple Tanglish (Tamil in English letters).'
                  : 'Write in simple English.');
          final prompt =
              'Analyze this food photo for a women\'s wellness app (meal: $mealSlot, user diet: ${profile?.normalizedDiet ?? "Vegetarian"}, user hint: "${userHint ?? ""}"). '
              '$langNote '
              'Return ONLY valid JSON with keys: '
              'foodName (string), portionSize (string), caloriesKcal (int), proteinGrams (number), carbsGrams (number), fatGrams (number), fiberGrams (number), '
              'keyNutrients (list of strings), plusBenefits (list of 2-3 strings), minusLimitations (list of 2-3 strings checking sugar, salt, unhealthy fat, low fiber), '
              'suggestions (list of 3 strings: what is good, what to improve/add, suitable portion), nextMealSuggestion (string). '
              'Remember: all numbers are visual estimates, never exact claims.';

          final response = await model.generateContent([
            Content.multi([
              TextPart(prompt),
              DataPart('image/jpeg', bytes),
            ]),
          ]);
          final raw = response.text;
          if (raw != null && raw.trim().isNotEmpty) {
            final map = jsonDecode(raw) as Map<String, dynamic>;
            return _entryFromAiMap(map, mealSlot: mealSlot, imagePath: imagePath);
          }
        }
      } catch (e) {
        debugPrint('Gemini Vision food scan fallback: $e');
      }
    }

    // 3. Smart built-in analyzer fallback (works offline and without API key)
    return analyzeFromFoodName(
      foodQuery: userHint ?? '',
      mealSlot: mealSlot,
      imagePath: imagePath,
      profile: profile,
      languageCode: languageCode,
    );
  }

  /// Build or re-analyze a meal entry from a food name/description.
  static FoodScanEntry analyzeFromFoodName({
    required String foodQuery,
    required String mealSlot,
    String? imagePath,
    UserProfile? profile,
    double portionMultiplier = 1.0,
    String? customPortion,
    String languageCode = 'en',
  }) {
    final q = foodQuery.toLowerCase().trim();
    _FoodPreset matched = presets.first;

    if (q.isNotEmpty) {
      matched = presets.firstWhere(
        (p) => p.keywords.any((kw) => q.contains(kw)) || p.name.toLowerCase().contains(q),
        orElse: () {
          // Meal-slot smart default when custom dish name isn't in preset list
          return _defaultPresetForSlot(mealSlot, customName: foodQuery.trim());
        },
      );
    } else {
      matched = _defaultPresetForSlot(mealSlot);
    }

    final displayName = (q.isNotEmpty &&
            !presets.any(
                (p) => p.keywords.any((kw) => q.contains(kw)) || p.name.toLowerCase() == q))
        ? foodQuery.trim()
        : matched.name;

    final base = FoodScanEntry(
      id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
      mealSlot: mealSlot,
      imagePath: imagePath,
      foodName: displayName,
      portionSize: customPortion ?? matched.portion,
      portionMultiplier: 1.0,
      caloriesKcal: matched.kcal,
      proteinGrams: matched.protein,
      carbsGrams: matched.carbs,
      fatGrams: matched.fat,
      fiberGrams: matched.fiber,
      keyNutrients: matched.nutrients,
      plusBenefits: languageCode == 'ta'
          ? [
              '${matched.name} உங்கள் உடலுக்கு சக்தியும் (${matched.carbs.round()}g கார்ப்ஸ்) தேவையான ஊட்டச்சத்தையும் தருகிறது.',
              'நார்ச்சத்து (${matched.fiber.toStringAsFixed(0)}g) செரிமானத்திற்கு உதவுகிறது.',
            ]
          : (languageCode == 'tanglish'
              ? [
                  '${matched.name} ungaluku energy (${matched.carbs.round()}g carbs) & nutrients tharum.',
                  'Fiber (${matched.fiber.toStringAsFixed(0)}g) digestion ku nalla help pannum.',
                ]
              : matched.plus),
      minusLimitations: languageCode == 'ta'
          ? [
              'புரதம் (${matched.protein.toStringAsFixed(0)}g) போதுமானதா என உணவின் அளவைக் கவனிக்கவும்.',
              'சமைக்கும் எண்ணெய், உப்பு, சர்க்கரை அளவைப் பொறுத்து ஊட்டச்சத்து மாறுபடும்.',
            ]
          : (languageCode == 'tanglish'
              ? [
                  'Protein (${matched.protein.toStringAsFixed(0)}g) konjam kammi ah iruntha dal/paneer/egg serunga.',
                  'Oil, salt, and portion size poruthu exact calories maaraalam.',
                ]
              : matched.minus),
      suggestions: languageCode == 'ta'
          ? [
              'இத்துடன் கூடுதல் காய்கறி சாலட் அல்லது பருப்பு/சுண்டல்/தயிர் சேர்த்தால் இன்னும் சமநிலையாக இருக்கும்.',
              'உணவின் அளவை மாற்ற கீழே உள்ள "Edit" பொத்தானைப் பயன்படுத்தலாம்.',
            ]
          : (languageCode == 'tanglish'
              ? [
                  'Kooda konjam vegetable salad, dal, or sundal/curd sertha meal innum balanced ah irukum.',
                  'Quantity adjust panna keela irukura "Edit" button use pannunga.',
                ]
              : matched.suggestions),
      nextMealSuggestion: languageCode == 'ta'
          ? 'அடுத்த வேளை: காய்கறிகள், பருப்பு மற்றும் போதுமான தண்ணீருடன் எளிய வீட்டு உணவு.'
          : (languageCode == 'tanglish'
              ? 'Next meal: Light home-cooked veggies, dal/protein, and steady water intake.'
              : matched.nextMeal),
      isAiEstimate: true,
      timestamp: DateTime.now(),
    );

    if (portionMultiplier != 1.0) {
      return base.copyWithScaledPortion(
        newPortionSize: customPortion ?? '${portionMultiplier}x (${matched.portion})',
        newMultiplier: portionMultiplier,
      );
    }
    return base;
  }

  static _FoodPreset _defaultPresetForSlot(String mealSlot, {String? customName}) {
    switch (mealSlot) {
      case 'Breakfast':
        return customName == null ? presets[0] : _genericPreset(customName, 280, 10, 40, 8, 5);
      case 'Morning Snack':
      case 'Evening Snack':
        return customName == null ? presets[7] : _genericPreset(customName, 190, 6, 22, 8, 4);
      case 'Lunch':
        return customName == null ? presets[4] : _genericPreset(customName, 420, 15, 58, 12, 8);
      case 'Dinner':
        return customName == null ? presets[6] : _genericPreset(customName, 360, 14, 46, 11, 7);
      default:
        return presets[4];
    }
  }

  static _FoodPreset _genericPreset(
      String name, int kcal, double p, double c, double f, double fib) {
    return _FoodPreset(
      name: name,
      keywords: const [],
      portion: '1 regular serving (please adjust portion if needed)',
      kcal: kcal,
      protein: p,
      carbs: c,
      fat: f,
      fiber: fib,
      nutrients: const ['Energy Carbs', 'Dietary Fiber', 'Macronutrients'],
      plus: const [
        'Provides energy and essential nutrients to fuel your day.',
        'Homemade or lightly cooked meals usually keep sodium and added fats lower.',
      ],
      minus: const [
        'Exact sugar, salt, and oil depend on cooking style and serving size.',
        'Ensure an adequate protein & vegetable portion alongside carbs.',
      ],
      suggestions: const [
        'Pair with a fresh vegetable salad or curd/lentils for better protein & fiber balance.',
        'Use the "Edit Food / Portion" button below to refine portion size for better estimates.',
      ],
      nextMeal: 'Next meal: light protein-rich Indian dish with greens and steady water intake.',
    );
  }

  static FoodScanEntry _entryFromAiMap(
    Map<String, dynamic> map, {
    required String mealSlot,
    required String imagePath,
  }) {
    return FoodScanEntry(
      id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
      mealSlot: mealSlot,
      imagePath: imagePath,
      foodName: (map['foodName'] ?? 'Analyzed Meal').toString(),
      portionSize: (map['portionSize'] ?? '1 serving (estimated)').toString(),
      portionMultiplier: 1.0,
      caloriesKcal: ((map['caloriesKcal'] as num?) ?? 280).round(),
      proteinGrams: ((map['proteinGrams'] as num?) ?? 9).toDouble(),
      carbsGrams: ((map['carbsGrams'] as num?) ?? 38).toDouble(),
      fatGrams: ((map['fatGrams'] as num?) ?? 8).toDouble(),
      fiberGrams: ((map['fiberGrams'] as num?) ?? 5).toDouble(),
      keyNutrients: List<String>.from(map['keyNutrients'] ?? const ['Macronutrients']),
      plusBenefits: List<String>.from(map['plusBenefits'] ?? const []),
      minusLimitations: List<String>.from(map['minusLimitations'] ?? const []),
      suggestions: List<String>.from(map['suggestions'] ?? const []),
      nextMealSuggestion: (map['nextMealSuggestion'] ?? '').toString(),
      isAiEstimate: true,
      timestamp: DateTime.now(),
    );
  }
}
