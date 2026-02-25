/// Food guide data for PCOD/PCOS health management.
/// Provides meal suggestions and food recommendations
/// using simple language without medical jargon.
class FoodData {
  /// Daily meal plan suggestions
  static const List<MealPlan> mealPlans = [
    // ---- Plan 1: Balanced Day ----
    MealPlan(
      title: 'Balanced Day 🌿',
      meals: [
        Meal(
          time: 'Morning (7-8 AM)',
          icon: '🌅',
          items: [
            'Warm lemon water',
            'Overnight oats with berries & nuts',
            'Green tea or herbal tea',
          ],
          tip: 'Start your day with warm water to kickstart digestion!',
        ),
        Meal(
          time: 'Mid-Morning (10 AM)',
          icon: '🍎',
          items: [
            'A handful of almonds or walnuts',
            'One seasonal fruit',
          ],
          tip: 'Nuts are great for managing hormones naturally.',
        ),
        Meal(
          time: 'Lunch (12-1 PM)',
          icon: '🍽️',
          items: [
            'Brown rice or roti',
            'Dal / lentil soup',
            'Mixed veggie sabzi',
            'Curd / yogurt',
            'Salad with cucumber & carrots',
          ],
          tip: 'Include protein and fiber in every meal.',
        ),
        Meal(
          time: 'Evening (4-5 PM)',
          icon: '🥤',
          items: [
            'Spearmint tea',
            'Roasted makhana or chana',
          ],
          tip: 'Spearmint tea may help with excess androgen levels.',
        ),
        Meal(
          time: 'Dinner (7-8 PM)',
          icon: '🌙',
          items: [
            'Chapati / multigrain roti',
            'Paneer / tofu / grilled chicken',
            'Light soup',
            'Sautéed vegetables',
          ],
          tip: 'Keep dinner light and eat at least 2 hours before bed.',
        ),
      ],
    ),
    // ---- Plan 2: Energy Boost Day ----
    MealPlan(
      title: 'Energy Boost Day ⚡',
      meals: [
        Meal(
          time: 'Morning (7-8 AM)',
          icon: '🌅',
          items: [
            'Warm water with honey & cinnamon',
            'Sprouts bowl with tomatoes',
            'Herbal tea',
          ],
          tip: 'Cinnamon helps regulate blood sugar levels!',
        ),
        Meal(
          time: 'Mid-Morning (10 AM)',
          icon: '🍎',
          items: [
            'Banana smoothie with flaxseeds',
            'Handful of pumpkin seeds',
          ],
          tip: 'Flaxseeds and pumpkin seeds support hormone balance.',
        ),
        Meal(
          time: 'Lunch (12-1 PM)',
          icon: '🍽️',
          items: [
            'Quinoa or brown rice',
            'Rajma / chickpea curry',
            'Spinach salad',
            'Buttermilk',
          ],
          tip: 'Iron-rich foods like spinach help prevent anemia.',
        ),
        Meal(
          time: 'Evening (4-5 PM)',
          icon: '🥤',
          items: [
            'Green tea',
            'Sweet potato chaat',
          ],
          tip: 'Sweet potato is rich in fiber and helps you feel full.',
        ),
        Meal(
          time: 'Dinner (7-8 PM)',
          icon: '🌙',
          items: [
            'Vegetable khichdi',
            'Cucumber raita',
            'Steamed broccoli',
          ],
          tip: 'An easy-to-digest dinner promotes better sleep.',
        ),
      ],
    ),
    // ---- Plan 3: Protein Power Day ----
    MealPlan(
      title: 'Protein Power Day 💪',
      meals: [
        Meal(
          time: 'Morning (7-8 AM)',
          icon: '🌅',
          items: [
            'Warm turmeric water',
            'Egg white omelette with veggies',
            'Whole wheat toast',
          ],
          tip: 'Turmeric is anti-inflammatory and supports hormonal health.',
        ),
        Meal(
          time: 'Mid-Morning (10 AM)',
          icon: '🍎',
          items: [
            'Greek yogurt with chia seeds',
            'Mixed berries',
          ],
          tip: 'Chia seeds are loaded with omega-3 and fiber.',
        ),
        Meal(
          time: 'Lunch (12-1 PM)',
          icon: '🍽️',
          items: [
            'Millets (jowar / bajra roti)',
            'Grilled paneer / fish',
            'Palak dal',
            'Fresh salad',
          ],
          tip: 'Millets are low-GI and great for PCOS management.',
        ),
        Meal(
          time: 'Evening (4-5 PM)',
          icon: '🥤',
          items: [
            'Chamomile tea',
            'Trail mix (nuts + dried cranberries)',
          ],
          tip: 'Chamomile tea helps reduce stress and anxiety.',
        ),
        Meal(
          time: 'Dinner (7-8 PM)',
          icon: '🌙',
          items: [
            'Moong dal chilla',
            'Mint chutney',
            'Steamed veggies',
          ],
          tip: 'Moong dal is light, easy to digest, and protein-rich!',
        ),
      ],
    ),
  ];

  /// Foods that help with PCOD/PCOS management
  static const List<FoodCategory> helpfulFoods = [
    FoodCategory(
      title: 'Hormone Helpers 🌿',
      icon: '💚',
      color: 0xFFA5D6A7,
      items: [
        FoodItem(
          name: 'Flaxseeds',
          benefit: 'Rich in lignans that help balance estrogen',
          emoji: '🌰',
        ),
        FoodItem(
          name: 'Spearmint Tea',
          benefit: 'May help reduce excess androgen levels',
          emoji: '🍵',
        ),
        FoodItem(
          name: 'Cinnamon',
          benefit: 'Helps improve insulin sensitivity',
          emoji: '🫚',
        ),
        FoodItem(
          name: 'Turmeric',
          benefit: 'Anti-inflammatory, supports hormonal health',
          emoji: '🟡',
        ),
      ],
    ),
    FoodCategory(
      title: 'Fiber & Energy 🌾',
      icon: '🟤',
      color: 0xFFFFCC80,
      items: [
        FoodItem(
          name: 'Oats & Millets',
          benefit: 'Low GI grains that keep blood sugar stable',
          emoji: '🌾',
        ),
        FoodItem(
          name: 'Sweet Potato',
          benefit: 'Rich in fiber and keeps you feeling full',
          emoji: '🍠',
        ),
        FoodItem(
          name: 'Lentils (Dal)',
          benefit: 'Great source of plant protein and fiber',
          emoji: '🫘',
        ),
        FoodItem(
          name: 'Quinoa',
          benefit: 'Complete protein with all amino acids',
          emoji: '🍚',
        ),
      ],
    ),
    FoodCategory(
      title: 'Healthy Fats 🥑',
      icon: '💛',
      color: 0xFF81D4FA,
      items: [
        FoodItem(
          name: 'Walnuts & Almonds',
          benefit: 'Omega-3 rich, great for brain & hormones',
          emoji: '🥜',
        ),
        FoodItem(
          name: 'Avocado',
          benefit: 'Healthy fats that support hormone production',
          emoji: '🥑',
        ),
        FoodItem(
          name: 'Olive Oil',
          benefit: 'Anti-inflammatory healthy fat',
          emoji: '🫒',
        ),
        FoodItem(
          name: 'Chia Seeds',
          benefit: 'Omega-3, fiber, and protein powerhouse',
          emoji: '🌱',
        ),
      ],
    ),
    FoodCategory(
      title: 'Vitamins & Minerals 🍓',
      icon: '❤️',
      color: 0xFFF48FB1,
      items: [
        FoodItem(
          name: 'Spinach & Leafy Greens',
          benefit: 'Iron and magnesium for energy & cycles',
          emoji: '🥬',
        ),
        FoodItem(
          name: 'Berries',
          benefit: 'Antioxidants that fight inflammation',
          emoji: '🫐',
        ),
        FoodItem(
          name: 'Oranges & Citrus',
          benefit: 'Vitamin C helps with iron absorption',
          emoji: '🍊',
        ),
        FoodItem(
          name: 'Yogurt / Curd',
          benefit: 'Probiotics for gut health & immunity',
          emoji: '🥛',
        ),
      ],
    ),
  ];

  /// Foods to avoid or limit for PCOD/PCOS
  static const List<FoodItem> foodsToAvoid = [
    FoodItem(
      name: 'Sugary drinks & sodas',
      benefit: 'Can spike blood sugar and worsen insulin resistance',
      emoji: '🥤',
    ),
    FoodItem(
      name: 'White bread & refined flour (maida)',
      benefit: 'High GI foods that can worsen hormonal imbalance',
      emoji: '🍞',
    ),
    FoodItem(
      name: 'Deep fried & oily snacks',
      benefit: 'Can increase inflammation and weight gain',
      emoji: '🍟',
    ),
    FoodItem(
      name: 'Excessive dairy (in some cases)',
      benefit: 'Can increase androgen levels for some people',
      emoji: '🧀',
    ),
    FoodItem(
      name: 'Processed & packaged foods',
      benefit: 'Contain preservatives that affect hormones',
      emoji: '📦',
    ),
    FoodItem(
      name: 'Too much caffeine',
      benefit: 'Excess coffee can affect estrogen levels',
      emoji: '☕',
    ),
    FoodItem(
      name: 'Red meat (in excess)',
      benefit: 'Can increase inflammation in the body',
      emoji: '🥩',
    ),
  ];
}

/// Represents a daily meal plan
class MealPlan {
  final String title;
  final List<Meal> meals;

  const MealPlan({required this.title, required this.meals});
}

/// Represents a single meal with its items
class Meal {
  final String time;
  final String icon;
  final List<String> items;
  final String tip;

  const Meal({
    required this.time,
    required this.icon,
    required this.items,
    required this.tip,
  });
}

/// Represents a food category
class FoodCategory {
  final String title;
  final String icon;
  final int color;
  final List<FoodItem> items;

  const FoodCategory({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });
}

/// Represents a single food item with its benefit
class FoodItem {
  final String name;
  final String benefit;
  final String emoji;

  const FoodItem({
    required this.name,
    required this.benefit,
    required this.emoji,
  });
}
