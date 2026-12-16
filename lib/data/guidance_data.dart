/// Smart guidance engine that provides personalized daily recommendations
/// based on user-selected health problems. Each condition has tailored
/// diet, exercise, yoga, lifestyle tips, and supportive messages.
import '../models/user_profile.dart';

/// A single daily guidance item (tip, suggestion, etc.)
class GuidanceItem {
  final String title;
  final String description;
  final String emoji;
  final String category; // 'diet', 'exercise', 'yoga', 'lifestyle', 'tip'

  const GuidanceItem({
    required this.title,
    required this.description,
    required this.emoji,
    required this.category,
  });
}

/// A complete daily guidance plan for a specific condition
class ConditionGuidance {
  final String condition;
  final String emoji;
  final String overview;
  final List<GuidanceItem> dietTips;
  final List<GuidanceItem> exerciseTips;
  final List<GuidanceItem> yogaTips;
  final List<GuidanceItem> lifestyleTips;
  final List<String> morningRoutine;
  final List<String> eveningRoutine;
  final List<String> supportiveMessages;
  final List<String> foodFocus;
  final List<String> foodsToAvoid;

  const ConditionGuidance({
    required this.condition,
    required this.emoji,
    required this.overview,
    required this.dietTips,
    required this.exerciseTips,
    required this.yogaTips,
    required this.lifestyleTips,
    required this.morningRoutine,
    required this.eveningRoutine,
    required this.supportiveMessages,
    required this.foodFocus,
    required this.foodsToAvoid,
  });
}

/// The main guidance data engine
class GuidanceData {
  /// Get all relevant guidance for a user based on their health problems
  static List<ConditionGuidance> getGuidanceForUser(UserProfile profile) {
    final List<ConditionGuidance> results = [];
    for (final problem in profile.healthProblems) {
      final guidance = _guidanceMap[problem];
      if (guidance != null) results.add(guidance);
    }
    // If nothing selected, return general wellness guidance
    if (results.isEmpty) results.add(_generalWellness);
    return results;
  }

  /// Get the daily food focus for the user (merged from all conditions)
  static List<String> getDailyFoodFocus(UserProfile profile) {
    final Set<String> foods = {};
    for (final g in getGuidanceForUser(profile)) {
      foods.addAll(g.foodFocus);
    }
    return foods.toList();
  }

  /// Get today's exercise suggestion
  static GuidanceItem getTodayExercise(UserProfile profile, int dayIndex) {
    final allExercises = <GuidanceItem>[];
    for (final g in getGuidanceForUser(profile)) {
      allExercises.addAll(g.exerciseTips);
    }
    if (allExercises.isEmpty) {
      return const GuidanceItem(
        title: 'Take a 15-minute walk',
        description: 'A gentle walk can boost your mood and energy levels.',
        emoji: '🚶‍♀️',
        category: 'exercise',
      );
    }
    return allExercises[dayIndex % allExercises.length];
  }

  /// Get today's yoga suggestion
  static GuidanceItem getTodayYoga(UserProfile profile, int dayIndex) {
    final allYoga = <GuidanceItem>[];
    for (final g in getGuidanceForUser(profile)) {
      allYoga.addAll(g.yogaTips);
    }
    if (allYoga.isEmpty) {
      return const GuidanceItem(
        title: 'Try 5 minutes of deep breathing',
        description: 'Deep breathing calms your mind and reduces stress.',
        emoji: '🧘',
        category: 'yoga',
      );
    }
    return allYoga[dayIndex % allYoga.length];
  }

  /// Get today's lifestyle tip
  static GuidanceItem getTodayLifestyleTip(UserProfile profile, int dayIndex) {
    final allTips = <GuidanceItem>[];
    for (final g in getGuidanceForUser(profile)) {
      allTips.addAll(g.lifestyleTips);
    }
    if (allTips.isEmpty) {
      return const GuidanceItem(
        title: 'Sleep 7-8 hours tonight',
        description: 'Good sleep is the foundation of good health.',
        emoji: '😴',
        category: 'lifestyle',
      );
    }
    return allTips[dayIndex % allTips.length];
  }

  /// Get today's supportive message
  static String getTodaySupportiveMessage(UserProfile profile, int dayIndex) {
    final allMessages = <String>[];
    for (final g in getGuidanceForUser(profile)) {
      allMessages.addAll(g.supportiveMessages);
    }
    allMessages.addAll(_universalMessages);
    return allMessages[dayIndex % allMessages.length];
  }

  /// Get today's diet tip
  static GuidanceItem getTodayDietTip(UserProfile profile, int dayIndex) {
    final allDiet = <GuidanceItem>[];
    for (final g in getGuidanceForUser(profile)) {
      allDiet.addAll(g.dietTips);
    }
    if (allDiet.isEmpty) {
      return const GuidanceItem(
        title: 'Eat the rainbow 🌈',
        description: 'Include colorful fruits and vegetables in every meal.',
        emoji: '🥗',
        category: 'diet',
      );
    }
    return allDiet[dayIndex % allDiet.length];
  }

  /// Get morning routine steps (merged) for the user
  static List<String> getMorningRoutine(UserProfile profile) {
    final Set<String> routine = {};
    for (final g in getGuidanceForUser(profile)) {
      routine.addAll(g.morningRoutine);
    }
    if (routine.isEmpty) {
      return _generalWellness.morningRoutine;
    }
    return routine.toList();
  }

  /// Get evening routine steps (merged) for the user
  static List<String> getEveningRoutine(UserProfile profile) {
    final Set<String> routine = {};
    for (final g in getGuidanceForUser(profile)) {
      routine.addAll(g.eveningRoutine);
    }
    if (routine.isEmpty) {
      return _generalWellness.eveningRoutine;
    }
    return routine.toList();
  }

  // --------------- DATA ---------------

  static const List<String> _universalMessages = [
    'You\'re doing amazing, one step at a time! 🌟',
    'Progress is progress, no matter how small. 💕',
    'Be gentle with yourself today. You deserve it. 🤗',
    'Your body is incredible and so are you! 💪',
    'Small changes add up to big transformations. 🦋',
    'Rest is productive too. Don\'t forget to breathe. 🌸',
    'Every healthy choice is a gift to your future self. 🎁',
    'You are stronger than you think! 🌺',
    'Healing is not linear — it\'s okay to have off days. 💜',
    'Your wellness journey is uniquely yours. Own it! ✨',
  ];

  static final Map<String, ConditionGuidance> _guidanceMap = {
    HealthProblems.pcosPcod: _pcodGuidance,
    HealthProblems.pcod: _pcodGuidance,
    HealthProblems.pcos: _pcodGuidance,
    HealthProblems.irregularPeriods: _irregularPeriodsGuidance,
    HealthProblems.delayedPeriods: _delayedPeriodsGuidance,
    HealthProblems.periodPain: _painfulPeriodsGuidance,
    HealthProblems.painfulPeriods: _painfulPeriodsGuidance,
    HealthProblems.heavyBleeding: _heavyBleedingGuidance,
    HealthProblems.hormonalImbalance: _hormonalImbalanceGuidance,
    HealthProblems.weightManagement: _weightGainGuidance,
    HealthProblems.weightGain: _weightGainGuidance,
    HealthProblems.stress: _stressMoodGuidance,
    HealthProblems.stressMoodSwings: _stressMoodGuidance,
    HealthProblems.thyroid: _thyroidGuidance,
    HealthProblems.acne: _acneGuidance,
    HealthProblems.hairFall: _hairFallGuidance,
    HealthProblems.sleepProblems: _sleepProblemsGuidance,
    HealthProblems.generalWellness: _generalWellness,
    HealthProblems.notSure: _generalWellness,
  };

  static const _acneGuidance = ConditionGuidance(
    condition: 'Acne & Skin Balance',
    emoji: '✨',
    overview: 'Hormonal acne often improves with lower-glycemic foods, steady hydration, gentle skincare, and stress care.',
    dietTips: [
      GuidanceItem(
        title: 'Choose low-GI whole foods',
        description: 'Swap sugary snacks for millets, oats, sprouts, and fresh vegetables to avoid insulin spikes.',
        emoji: '🥗',
        category: 'diet',
      ),
      GuidanceItem(
        title: 'Try spearmint or green tea',
        description: 'Antioxidant-rich herbal teas support calm skin and hydration.',
        emoji: '🍵',
        category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: '30-minute brisk walk',
        description: 'Improves circulation and helps lower stress hormones linked to breakouts.',
        emoji: '🚶‍♀️',
        category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Pranayama & Anulom Vilom',
        description: 'Calms cortisol levels and supports balanced skin.',
        emoji: '🧘',
        category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Gentle non-comedogenic routine',
        description: 'Use a mild cleanser, wash pillowcases weekly, and avoid picking breakouts.',
        emoji: '🧴',
        category: 'lifestyle',
      ),
    ],
    morningRoutine: ['💧 Warm water on waking', '🧴 Gentle cleanser + sunscreen', '🥣 Low-GI breakfast'],
    eveningRoutine: ['🧼 Wash face before sleep', '🍵 Herbal tea', '🌙 Clean pillowcase & 7-8h sleep'],
    supportiveMessages: ['Your skin is healing step by step — be gentle with yourself ✨'],
    foodFocus: ['🥒 Cucumber', '🥬 Spinach', '🫐 Berries', '🎃 Pumpkin seeds'],
    foodsToAvoid: ['Sugary drinks', 'Excess fried foods', 'High-sugar snacks'],
  );

  static const _hairFallGuidance = ConditionGuidance(
    condition: 'Hair Fall Support',
    emoji: '💇‍♀️',
    overview: 'Hair health depends closely on protein, iron, zinc, thyroid/hormone balance, and stress management.',
    dietTips: [
      GuidanceItem(
        title: 'Protein + iron in meals',
        description: 'Include dal, paneer/tofu, eggs/fish (if non-veg), curry leaves, spinach, and vitamin C for iron absorption.',
        emoji: '🍲',
        category: 'diet',
      ),
      GuidanceItem(
        title: 'Seeds & nuts daily',
        description: 'Soaked almonds, walnuts, flaxseeds, and pumpkin seeds provide zinc and omega-3s.',
        emoji: '🌰',
        category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Regular cardio & circulation walk',
        description: 'Improves blood flow throughout the scalp and body.',
        emoji: '🏃‍♀️',
        category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Adho Mukha Svanasana (Downward Dog)',
        description: 'Gently increases blood circulation toward the scalp while stretching the back.',
        emoji: '🧘‍♀️',
        category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Gentle scalp care',
        description: 'Avoid tight hairstyles and harsh heat styling; massage scalp lightly weekly.',
        emoji: '💆‍♀️',
        category: 'lifestyle',
      ),
    ],
    morningRoutine: ['🌰 4-5 soaked almonds + seeds', '🍳 Protein-rich breakfast', '💧 Stay hydrated'],
    eveningRoutine: ['💆‍♀️ 2-min gentle scalp massage', '🌙 Early restful sleep'],
    supportiveMessages: ['Nourishing your body from within takes patience — keep going 💜'],
    foodFocus: ['🥬 Curry leaves & spinach', '🫘 Moong dal', '🎃 Pumpkin seeds', '🍊 Amla / citrus'],
    foodsToAvoid: ['Crash dieting', 'Skipping protein', 'Excess heat styling'],
  );

  static const _sleepProblemsGuidance = ConditionGuidance(
    condition: 'Sleep & Recovery',
    emoji: '😴',
    overview: 'Consistent sleep timing helps regulate cortisol, mood, energy, and menstrual hormones.',
    dietTips: [
      GuidanceItem(
        title: 'Avoid caffeine after 2 PM',
        description: 'Switch afternoon coffee/tea to chamomile, spearmint, or warm water.',
        emoji: '🍵',
        category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Daytime sunlight & walk',
        description: 'Morning light and daytime movement set a healthy circadian rhythm.',
        emoji: '☀️',
        category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Legs-Up-the-Wall & Yoga Nidra',
        description: 'Relaxes the nervous system before bedtime.',
        emoji: '🌙',
        category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: '30-minute screen wind-down',
        description: 'Dim lights and put phones away 30 minutes before your target bedtime.',
        emoji: '📵',
        category: 'lifestyle',
      ),
    ],
    morningRoutine: ['☀️ 10 min morning sunlight', '💧 Glass of water'],
    eveningRoutine: ['🍽️ Dinner 2-3h before bed', '📵 Screens off 30 min prior', '🌬️ 4-7-8 breathing'],
    supportiveMessages: ['Rest is essential self-care. Give yourself permission to unwind tonight 🌙'],
    foodFocus: ['🥛 Warm turmeric milk / almond milk', '🍌 Banana', '🌰 Walnuts', '🌼 Chamomile tea'],
    foodsToAvoid: ['Late-night caffeine', 'Heavy spicy meals right before bed', 'Late screen scrolling'],
  );

  // ======= PCOD / PCOS Guidance =======
  static const _pcodGuidance = ConditionGuidance(
    condition: 'PCOD / PCOS',
    emoji: '🔬',
    overview: 'PCOD/PCOS can be managed beautifully with the right lifestyle changes. '
        'Focus on anti-inflammatory foods, regular gentle exercise, and stress management.',
    dietTips: [
      GuidanceItem(
        title: 'Add cinnamon to your meals',
        description: 'Cinnamon helps improve insulin sensitivity, which is key for PCOS management.',
        emoji: '🫚', category: 'diet',
      ),
      GuidanceItem(
        title: 'Enjoy spearmint tea daily',
        description: 'Spearmint tea may help reduce excess androgen levels naturally.',
        emoji: '🍵', category: 'diet',
      ),
      GuidanceItem(
        title: 'Include flaxseeds in breakfast',
        description: 'Flaxseeds are rich in lignans that help balance estrogen levels.',
        emoji: '🌰', category: 'diet',
      ),
      GuidanceItem(
        title: 'Choose low-GI grains',
        description: 'Millets, oats, and brown rice help keep blood sugar levels stable.',
        emoji: '🌾', category: 'diet',
      ),
      GuidanceItem(
        title: 'Add omega-3 rich foods',
        description: 'Walnuts, chia seeds, and fatty fish reduce inflammation.',
        emoji: '🐟', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: '20-min brisk walking',
        description: 'Walking is the best exercise for PCOS — helps with insulin and weight.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
      GuidanceItem(
        title: 'Gentle strength training',
        description: 'Light resistance exercises help build lean muscle and boost metabolism.',
        emoji: '💪', category: 'exercise',
      ),
      GuidanceItem(
        title: 'Swimming or water aerobics',
        description: 'Low-impact, full-body workout that\'s gentle on joints.',
        emoji: '🏊‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Butterfly Pose (Baddha Konasana)',
        description: 'Improves blood flow to the pelvic area and helps with ovarian health.',
        emoji: '🦋', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Bridge Pose (Setu Bandhasana)',
        description: 'Stimulates thyroid gland and helps hormonal balance.',
        emoji: '🌉', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Cobra Pose (Bhujangasana)',
        description: 'Strengthens the back and may help regulate hormones.',
        emoji: '🐍', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Pranayama (Anulom Vilom)',
        description: 'Alternate nostril breathing helps balance hormones and reduce stress.',
        emoji: '🌬️', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Sleep by 10:30 PM',
        description: 'Good sleep regulates cortisol and insulin — both crucial for PCOS.',
        emoji: '🌙', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Limit screen time before bed',
        description: 'Blue light affects melatonin production and sleep quality.',
        emoji: '📱', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Practice 10-min meditation',
        description: 'Meditation reduces cortisol, which directly impacts hormonal balance.',
        emoji: '🧘', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Stay hydrated throughout the day',
        description: 'Proper hydration supports all bodily functions including hormone transport.',
        emoji: '💧', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '🌅 Wake up before 7 AM',
      '💧 Drink warm lemon water',
      '🧘 5-min deep breathing or meditation',
      '🤸 10-min gentle stretching',
      '🥣 Anti-inflammatory breakfast (oats, berries, nuts)',
      '🍵 Spearmint or green tea',
    ],
    eveningRoutine: [
      '🚶 15-min evening walk',
      '🍽️ Light dinner by 7:30 PM',
      '🍵 Chamomile tea',
      '📖 Read or journal',
      '📴 No screens 30 min before bed',
      '🌙 Sleep by 10:30 PM',
    ],
    supportiveMessages: [
      'PCOD is manageable — you\'re already on the right path! 🌟',
      'Thousands of women thrive with PCOS. You can too! 💪',
      'Small daily habits make a huge difference with PCOD. Keep going! 🦋',
      'Your body is healing every day with each healthy choice. 🌸',
    ],
    foodFocus: [
      '🫚 Cinnamon', '🍵 Spearmint tea', '🌰 Flaxseeds',
      '🌾 Millets & Oats', '🥜 Walnuts', '🥬 Leafy greens',
      '🟡 Turmeric', '🫐 Berries',
    ],
    foodsToAvoid: [
      'Sugary drinks & sodas', 'White bread & maida',
      'Deep fried foods', 'Excess dairy', 'Processed foods',
    ],
  );

  // ======= Irregular Periods =======
  static const _irregularPeriodsGuidance = ConditionGuidance(
    condition: 'Irregular Periods',
    emoji: '〰️',
    overview: 'Irregular periods can be supported with balanced nutrition, '
        'stress management, and consistent daily routines.',
    dietTips: [
      GuidanceItem(
        title: 'Include iron-rich foods',
        description: 'Spinach, dates, and beetroot help maintain healthy iron levels.',
        emoji: '🥬', category: 'diet',
      ),
      GuidanceItem(
        title: 'Add Vitamin B6 foods',
        description: 'Bananas, chickpeas, and potatoes support progesterone production.',
        emoji: '🍌', category: 'diet',
      ),
      GuidanceItem(
        title: 'Eat seeds for seed cycling',
        description: 'Flax + pumpkin seeds (Day 1-14), Sunflower + sesame (Day 15-28).',
        emoji: '🌻', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Moderate-intensity walking',
        description: 'Regular walking helps regulate the menstrual cycle.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
      GuidanceItem(
        title: 'Light cycling or dancing',
        description: 'Fun cardio that helps maintain hormonal balance.',
        emoji: '🚴‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Supta Baddha Konasana',
        description: 'Reclining butterfly pose opens the pelvic area and supports cycle regularity.',
        emoji: '🦋', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Viparita Karani (Legs Up Wall)',
        description: 'Improves blood flow and helps regulate the reproductive system.',
        emoji: '🦵', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Maintain a regular sleep schedule',
        description: 'Going to bed and waking up at the same time supports your hormonal clock.',
        emoji: '⏰', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Track your cycle regularly',
        description: 'Tracking helps you understand patterns and predict changes.',
        emoji: '📅', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '🌅 Wake at a consistent time',
      '💧 Warm water with honey',
      '🧘 5-min yoga stretches',
      '🥗 Nutrient-dense breakfast',
    ],
    eveningRoutine: [
      '🍽️ Early, balanced dinner',
      '📖 Relaxation before bed',
      '🌙 Consistent bedtime',
    ],
    supportiveMessages: [
      'Irregular cycles are more common than you think. You\'re not alone! 💜',
      'With consistent care, your body can find its rhythm. 🎵',
    ],
    foodFocus: [
      '🥬 Spinach', '🌰 Flaxseeds', '🎃 Pumpkin seeds',
      '🍌 Bananas', '🫘 Chickpeas',
    ],
    foodsToAvoid: [
      'Excess sugar', 'Excessive caffeine', 'Highly processed foods',
    ],
  );

  // ======= Delayed Periods =======
  static const _delayedPeriodsGuidance = ConditionGuidance(
    condition: 'Delayed Periods',
    emoji: '⏳',
    overview: 'Delayed periods can be linked to stress, weight changes, or hormonal fluctuations. '
        'Nourishing your body and managing stress can help.',
    dietTips: [
      GuidanceItem(
        title: 'Eat warm, nourishing foods',
        description: 'Warm soups, stews, and cooked meals support digestion and hormonal flow.',
        emoji: '🍲', category: 'diet',
      ),
      GuidanceItem(
        title: 'Include healthy fats daily',
        description: 'Avocado, ghee, and nuts provide building blocks for hormones.',
        emoji: '🥑', category: 'diet',
      ),
      GuidanceItem(
        title: 'Try ginger and jaggery water',
        description: 'Ginger is traditionally known to help stimulate menstrual flow.',
        emoji: '🫚', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Moderate walking daily',
        description: 'Consistent gentle movement helps regulate your cycle.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Malasana (Garland Pose)',
        description: 'Opens up the hips and helps with pelvic circulation.',
        emoji: '🧘', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Paschimottanasana (Seated Forward Bend)',
        description: 'Gentle compression on the abdomen may help stimulate the uterus.',
        emoji: '🤸', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Reduce stress actively',
        description: 'Stress is a major cause of delayed periods. Try journaling or meditation.',
        emoji: '📝', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Avoid extreme dieting',
        description: 'Very low calorie intake can delay periods. Eat enough to fuel your body.',
        emoji: '🍽️', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Warm water with ginger',
      '🧘 Gentle hip-opening yoga',
      '🥣 Warm, nourishing breakfast',
    ],
    eveningRoutine: [
      '🍵 Ginger or cinnamon tea',
      '🛁 Warm bath or foot soak',
      '📝 Journal your thoughts',
      '🌙 Early bedtime',
    ],
    supportiveMessages: [
      'Your body knows what it needs. Give it time and love! 🌸',
      'A delayed period doesn\'t define you. Focus on nourishment. 💕',
    ],
    foodFocus: [
      '🫚 Ginger', '🥑 Avocado', '🍲 Warm soups',
      '🥜 Nuts & seeds', '🧈 Ghee',
    ],
    foodsToAvoid: [
      'Cold beverages', 'Extreme fasting', 'Excess raw foods',
    ],
  );

  // ======= Painful Periods =======
  static const _painfulPeriodsGuidance = ConditionGuidance(
    condition: 'Painful Periods',
    emoji: '😣',
    overview: 'Painful periods (dysmenorrhea) can be eased with anti-inflammatory foods, '
        'gentle movement, and warmth therapy.',
    dietTips: [
      GuidanceItem(
        title: 'Anti-inflammatory foods',
        description: 'Turmeric milk, ginger tea, and berries help reduce inflammation and pain.',
        emoji: '🟡', category: 'diet',
      ),
      GuidanceItem(
        title: 'Magnesium-rich foods',
        description: 'Dark chocolate, bananas, and spinach help relax muscles and ease cramps.',
        emoji: '🍫', category: 'diet',
      ),
      GuidanceItem(
        title: 'Omega-3 fatty acids',
        description: 'Fish, walnuts, and chia seeds reduce prostaglandins that cause cramps.',
        emoji: '🐟', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Gentle walking during periods',
        description: 'Light walking releases endorphins that act as natural painkillers.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Child\'s Pose (Balasana)',
        description: 'A calming pose that gently compresses the abdomen and relieves cramps.',
        emoji: '🧘', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Cat-Cow Stretch',
        description: 'Gently massages the spine and abdomen, easing lower back pain.',
        emoji: '🐱', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Supine Twist',
        description: 'Helps release tension in the lower back and abdomen.',
        emoji: '🔄', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Use a warm compress',
        description: 'Placing a hot water bottle on your lower abdomen can relieve cramps significantly.',
        emoji: '🔥', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Rest when your body asks',
        description: 'It\'s okay to slow down during painful days. Listen to your body.',
        emoji: '🛌', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Warm water with turmeric',
      '🧘 Gentle stretches only',
      '🥣 Light, warm breakfast',
      '🔥 Hot compress if needed',
    ],
    eveningRoutine: [
      '🍵 Ginger or chamomile tea',
      '🛁 Warm bath',
      '🌙 Extra sleep is okay!',
    ],
    supportiveMessages: [
      'Period pain is valid. Take it easy today, you deserve rest. 🤗',
      'Warmth and gentle care can make a real difference. 🌸',
    ],
    foodFocus: [
      '🟡 Turmeric', '🫚 Ginger', '🍫 Dark chocolate',
      '🍌 Bananas', '🥬 Spinach', '🐟 Omega-3 foods',
    ],
    foodsToAvoid: [
      'Cold drinks', 'Excess salt', 'Caffeine', 'Spicy food',
    ],
  );

  // ======= Heavy Bleeding =======
  static const _heavyBleedingGuidance = ConditionGuidance(
    condition: 'Heavy Bleeding',
    emoji: '🩸',
    overview: 'Heavy bleeding (menorrhagia) can lead to fatigue. '
        'Focus on iron-rich foods and hydration to support your body.',
    dietTips: [
      GuidanceItem(
        title: 'Eat iron-rich foods daily',
        description: 'Spinach, jaggery, dates, pomegranate, and beetroot help replenish iron.',
        emoji: '🥬', category: 'diet',
      ),
      GuidanceItem(
        title: 'Pair iron with Vitamin C',
        description: 'Lime, oranges, and amla help your body absorb iron better.',
        emoji: '🍊', category: 'diet',
      ),
      GuidanceItem(
        title: 'Stay well hydrated',
        description: 'Drink water, coconut water, and soups to replace lost fluids.',
        emoji: '💧', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Very light activity on heavy days',
        description: 'Rest is priority. Only do gentle movements if you feel up to it.',
        emoji: '🌿', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Legs Up The Wall',
        description: 'A restorative pose that helps reduce fatigue and improve circulation.',
        emoji: '🦵', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Savasana (Corpse Pose)',
        description: 'Deep rest and relaxation to conserve energy.',
        emoji: '🧘', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Track your flow pattern',
        description: 'Noting heavy vs. light days helps you understand your body better.',
        emoji: '📊', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Get your iron levels checked',
        description: 'If you feel consistently tired, a blood test for iron can help.',
        emoji: '🩺', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Warm water with honey',
      '🥣 Iron-rich breakfast',
      '🍊 A citrus fruit',
    ],
    eveningRoutine: [
      '🍽️ Nutrient-dense dinner',
      '🌙 Extra rest tonight',
    ],
    supportiveMessages: [
      'Your body is working hard. Nourish it with love and iron-rich foods. 💪',
      'Heavy days are tough, but you\'re tougher. Rest well tonight. 🤗',
    ],
    foodFocus: [
      '🥬 Spinach & greens', '🍊 Citrus fruits', '📿 Dates & jaggery',
      '🫐 Pomegranate', '🥛 Beetroot',
    ],
    foodsToAvoid: [
      'Excess salt (causes bloating)', 'Cold drinks',
      'Blood-thinning herbs in excess',
    ],
  );

  // ======= Hormonal Imbalance =======
  static const _hormonalImbalanceGuidance = ConditionGuidance(
    condition: 'Hormonal Imbalance',
    emoji: '⚖️',
    overview: 'Hormonal balance is all about consistent healthy habits. '
        'Small daily changes in food, sleep, and stress create big shifts.',
    dietTips: [
      GuidanceItem(
        title: 'Try seed cycling',
        description: 'Rotate flax, pumpkin, sunflower, and sesame seeds through your cycle.',
        emoji: '🌻', category: 'diet',
      ),
      GuidanceItem(
        title: 'Eat cruciferous vegetables',
        description: 'Broccoli, cauliflower, and cabbage help with estrogen metabolism.',
        emoji: '🥦', category: 'diet',
      ),
      GuidanceItem(
        title: 'Include adaptogenic herbs',
        description: 'Ashwagandha in warm milk helps the body adapt to stress.',
        emoji: '🍶', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Balanced moderate exercise',
        description: 'Neither too intense nor too sedentary — 30 min is ideal.',
        emoji: '🏃‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Sun Salutation (Surya Namaskar)',
        description: 'A complete body workout that stimulates the endocrine system.',
        emoji: '☀️', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Pranayama (Breathing exercises)',
        description: 'Anulom Vilom and Bhramari help balance the nervous system.',
        emoji: '🌬️', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Cut down on plastic',
        description: 'BPA in plastics can act as endocrine disruptors. Use glass or steel containers.',
        emoji: '♻️', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Prioritize quality sleep',
        description: '7-8 hours of uninterrupted sleep is crucial for hormone regulation.',
        emoji: '😴', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Warm water on waking',
      '🧘 10-min yoga or stretching',
      '🌻 Seeds with breakfast',
      '☀️ Get morning sunlight',
    ],
    eveningRoutine: [
      '📴 Digital detox by 9 PM',
      '🍵 Herbal tea',
      '🌙 Sleep by 10:30 PM',
    ],
    supportiveMessages: [
      'Your hormones respond to love and care. Every small change counts! 🌸',
      'Balance is a journey, not a destination. You\'re on the right path! ⚖️',
    ],
    foodFocus: [
      '🌻 Seeds (flax, pumpkin, sesame)', '🥦 Broccoli & cauliflower',
      '🍶 Ashwagandha', '🟡 Turmeric',
    ],
    foodsToAvoid: [
      'Soy products (in excess)', 'Plastic-packaged hot foods',
      'Excess caffeine & alcohol',
    ],
  );

  // ======= Weight Gain =======
  static const _weightGainGuidance = ConditionGuidance(
    condition: 'Weight Management',
    emoji: '📈',
    overview: 'Sustainable weight management is about nourishing your body, not starving it. '
        'Focus on mindful eating, regular movement, and self-compassion.',
    dietTips: [
      GuidanceItem(
        title: 'Eat protein with every meal',
        description: 'Protein keeps you full longer and supports muscle maintenance.',
        emoji: '💪', category: 'diet',
      ),
      GuidanceItem(
        title: 'Practice mindful eating',
        description: 'Eat slowly, chew well, and stop when you feel 80% full.',
        emoji: '🍽️', category: 'diet',
      ),
      GuidanceItem(
        title: 'Reduce added sugars',
        description: 'Replace sugary snacks with fruits, nuts, and seeds.',
        emoji: '🍎', category: 'diet',
      ),
      GuidanceItem(
        title: 'Don\'t skip meals',
        description: 'Regular meals prevent overeating and keep metabolism steady.',
        emoji: '⏰', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: '30-min brisk walking',
        description: 'Walking is the most sustainable and effective exercise for weight management.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
      GuidanceItem(
        title: 'Add light strength training',
        description: 'Building muscle boosts your resting metabolic rate.',
        emoji: '🏋️‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Surya Namaskar (Sun Salutation)',
        description: 'A full-body workout that improves metabolism.',
        emoji: '☀️', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Boat Pose (Navasana)',
        description: 'Strengthens core and improves digestion.',
        emoji: '🚣', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Don\'t weigh yourself daily',
        description: 'Weekly weigh-ins are healthier for your mindset. Weight fluctuates daily.',
        emoji: '⚖️', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Focus on how you feel, not the number',
        description: 'Energy, mood, and strength are better indicators than the scale.',
        emoji: '💕', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Warm water with lemon',
      '🏃‍♀️ 20-30 min walk or exercise',
      '🥗 Protein-rich breakfast',
      '🍵 Green tea',
    ],
    eveningRoutine: [
      '🍽️ Light dinner by 7:30 PM',
      '🚶 Short post-dinner walk',
      '🌙 Early sleep',
    ],
    supportiveMessages: [
      'Weight is just a number. Your worth is immeasurable! 💕',
      'Consistency beats perfection. One good meal at a time! 🌟',
      'Your body is not the enemy — it\'s your partner in this journey. 🤗',
    ],
    foodFocus: [
      '🥚 Protein sources', '🥗 Fiber-rich vegetables',
      '🍵 Green tea', '🍎 Whole fruits',
    ],
    foodsToAvoid: [
      'Sugary drinks', 'Fried snacks', 'White bread & maida',
      'Late-night eating',
    ],
  );

  // ======= Stress / Mood Swings =======
  static const _stressMoodGuidance = ConditionGuidance(
    condition: 'Stress & Mood Support',
    emoji: '😰',
    overview: 'Managing stress is essential for overall hormone health. '
        'Small daily self-care rituals can transform your mood and energy.',
    dietTips: [
      GuidanceItem(
        title: 'Magnesium-rich foods for calm',
        description: 'Dark chocolate, spinach, and pumpkin seeds help relax the nervous system.',
        emoji: '🍫', category: 'diet',
      ),
      GuidanceItem(
        title: 'B-vitamin foods for mood',
        description: 'Eggs, bananas, and whole grains support neurotransmitter production.',
        emoji: '🍳', category: 'diet',
      ),
      GuidanceItem(
        title: 'Ashwagandha milk before bed',
        description: 'An adaptogenic herb that helps the body cope with stress.',
        emoji: '🥛', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Nature walks for mental clarity',
        description: 'Walking in nature reduces cortisol by up to 16%.',
        emoji: '🌳', category: 'exercise',
      ),
      GuidanceItem(
        title: 'Dance it out!',
        description: 'Put on your favorite music and dance for 10 minutes. It\'s therapy!',
        emoji: '💃', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Shavasana (Deep Relaxation)',
        description: 'Lie flat and focus on breathing. 10 minutes can reset your entire day.',
        emoji: '🧘', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Bhramari Pranayama (Bee Breathing)',
        description: 'The humming vibration calms the mind and reduces anxiety.',
        emoji: '🐝', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Journal for 5 minutes daily',
        description: 'Writing down thoughts reduces mental load and improves clarity.',
        emoji: '📝', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Practice gratitude',
        description: 'Write 3 things you\'re grateful for. It rewires your brain for positivity!',
        emoji: '🙏', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Limit social media',
        description: 'Comparison is the thief of joy. Your journey is unique!',
        emoji: '📱', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '🌅 5-min gratitude journaling',
      '🧘 10-min meditation or breathing',
      '🥣 Mood-boosting breakfast',
      '☀️ Get morning sunlight for 10 min',
    ],
    eveningRoutine: [
      '📝 Journal your day',
      '🍵 Calming herbal tea',
      '📴 Social media break',
      '🛁 Relaxing self-care ritual',
      '🌙 Consistent sleep time',
    ],
    supportiveMessages: [
      'It\'s okay to not be okay. Tomorrow is a fresh start. 💜',
      'You\'re doing better than you think. Give yourself credit! 🌟',
      'Bad days don\'t mean a bad life. This too shall pass. 🌸',
    ],
    foodFocus: [
      '🍫 Dark chocolate', '🍌 Bananas', '🥬 Spinach',
      '🍳 Eggs', '🥛 Ashwagandha milk',
    ],
    foodsToAvoid: [
      'Excess caffeine', 'Alcohol', 'Highly processed foods',
      'Excess sugar',
    ],
  );

  // ======= Thyroid =======
  static const _thyroidGuidance = ConditionGuidance(
    condition: 'Thyroid Support',
    emoji: '🦋',
    overview: 'Thyroid health is closely linked to metabolism, energy, and mood. '
        'Diet and lifestyle play a huge role in supporting thyroid function.',
    dietTips: [
      GuidanceItem(
        title: 'Selenium-rich foods',
        description: 'Brazil nuts, sunflower seeds, and mushrooms support thyroid conversion.',
        emoji: '🥜', category: 'diet',
      ),
      GuidanceItem(
        title: 'Iodine in moderation',
        description: 'Sea salt, dairy, and eggs provide necessary iodine for thyroid function.',
        emoji: '🧂', category: 'diet',
      ),
      GuidanceItem(
        title: 'Zinc-rich foods',
        description: 'Pumpkin seeds, lentils, and chickpeas support thyroid hormone production.',
        emoji: '🎃', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: 'Consistent moderate exercise',
        description: 'Regular walking and light cardio help boost metabolism.',
        emoji: '🚶‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Shoulder Stand (Sarvangasana)',
        description: 'Directly stimulates the thyroid gland (do with guidance).',
        emoji: '🤸', category: 'yoga',
      ),
      GuidanceItem(
        title: 'Fish Pose (Matsyasana)',
        description: 'Opens the throat and stimulates the thyroid and parathyroid.',
        emoji: '🐟', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Take medications on time',
        description: 'If on thyroid medication, take it on an empty stomach with water.',
        emoji: '💊', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Get regular thyroid checkups',
        description: 'Monitor TSH levels every 3-6 months.',
        emoji: '🩺', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💊 Thyroid medication (if prescribed)',
      '💧 Wait 30 min before breakfast',
      '🥗 Selenium-rich breakfast',
      '☀️ Morning sunlight',
    ],
    eveningRoutine: [
      '🍽️ Early dinner',
      '🧘 Gentle neck stretches',
      '🌙 Quality sleep (7-8 hrs)',
    ],
    supportiveMessages: [
      'Thyroid management is a marathon, not a sprint. You\'re doing great! 🦋',
      'Consistent small habits make a huge difference for thyroid health. 💪',
    ],
    foodFocus: [
      '🥜 Brazil nuts (selenium)', '🎃 Pumpkin seeds (zinc)',
      '🍳 Eggs', '🧂 Iodized salt',
    ],
    foodsToAvoid: [
      'Raw cruciferous vegetables in excess (cook them instead)',
      'Soy products near medication time',
      'Excess gluten (if sensitive)',
    ],
  );

  // ======= General Wellness (fallback) =======
  static const _generalWellness = ConditionGuidance(
    condition: 'General Wellness',
    emoji: '🌸',
    overview: 'Focus on a balanced diet, regular movement, good sleep, and self-care. '
        'Every small healthy choice adds up!',
    dietTips: [
      GuidanceItem(
        title: 'Eat the rainbow',
        description: 'Include colorful fruits and vegetables in every meal for a range of nutrients.',
        emoji: '🌈', category: 'diet',
      ),
      GuidanceItem(
        title: 'Stay hydrated',
        description: 'Aim for 8 glasses of water daily. Add lemon or cucumber for flavor!',
        emoji: '💧', category: 'diet',
      ),
      GuidanceItem(
        title: 'Include protein in every meal',
        description: 'Protein keeps you energized and satisfied throughout the day.',
        emoji: '🥚', category: 'diet',
      ),
    ],
    exerciseTips: [
      GuidanceItem(
        title: '30-minute daily movement',
        description: 'Walk, dance, swim, or play — any movement counts!',
        emoji: '🏃‍♀️', category: 'exercise',
      ),
    ],
    yogaTips: [
      GuidanceItem(
        title: 'Start with 5-min deep breathing',
        description: 'Deep breathing is the simplest and most powerful wellness tool.',
        emoji: '🌬️', category: 'yoga',
      ),
    ],
    lifestyleTips: [
      GuidanceItem(
        title: 'Get 7-8 hours of sleep',
        description: 'Good sleep is the foundation of everything — mood, energy, and health.',
        emoji: '😴', category: 'lifestyle',
      ),
      GuidanceItem(
        title: 'Take breaks from screens',
        description: 'The 20-20-20 rule: Every 20 min, look at something 20 feet away for 20 sec.',
        emoji: '👁️', category: 'lifestyle',
      ),
    ],
    morningRoutine: [
      '💧 Start with warm water',
      '🧘 5-10 min stretching',
      '🥣 Nutritious breakfast',
      '☀️ Get some sunlight',
    ],
    eveningRoutine: [
      '🍽️ Light dinner',
      '📖 Read or relax',
      '🌙 Consistent bedtime',
    ],
    supportiveMessages: [
      'You\'re taking care of yourself, and that\'s beautiful! 🌸',
      'Every day is a new chance to feel great. You\'ve got this! ✨',
    ],
    foodFocus: [
      '🌈 Colorful vegetables', '🥚 Protein', '💧 Water',
      '🍎 Whole fruits',
    ],
    foodsToAvoid: [
      'Excess processed foods', 'Too much sugar',
      'Skipping meals',
    ],
  );
}
