import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../data/food_data.dart';
import '../../models/user_profile.dart';
import '../../providers/user_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Personalized Indian Diet Planner supporting Vegetarian, Non-Vegetarian,
/// and Vegan preferences, PCOS/PCOD-friendly meals, 5-meal daily tracking,
/// and balanced nutrition guidance without medical cure promises.
class FoodGuideScreen extends StatefulWidget {
  const FoodGuideScreen({super.key});

  @override
  State<FoodGuideScreen> createState() => _FoodGuideScreenState();
}

class _FoodGuideScreenState extends State<FoodGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedDietFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<UserProvider>().profile;
    final wellness = context.watch<WellnessProvider>();
    final activeDiet =
        _selectedDietFilter ?? profile?.normalizedDiet ?? 'Vegetarian';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Personalized Diet Planner 🥗'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_rounded),
            tooltip: 'AI Food Photo Scanner',
            onPressed: () => Navigator.pushNamed(context, '/food-scanner'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.lavenderDark,
          unselectedLabelColor: AppColors.textLight,
          indicatorColor: AppColors.lavenderDark,
          tabs: const [
            Tab(text: 'Today\'s Meals'),
            Tab(text: 'Indian Plans'),
            Tab(text: 'Good & Limit'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTodayPersonalizedTab(context, profile, wellness, activeDiet),
          _buildAllMealPlansTab(context),
          _buildGoodAndAvoidTab(context),
        ],
      ),
    );
  }

  Widget _buildTodayPersonalizedTab(
    BuildContext context,
    UserProfile? profile,
    WellnessProvider wellness,
    String activeDiet,
  ) {
    final hasPcos = profile?.hasPCOD ?? false;
    final hasWeight = profile?.hasWeightConcerns ?? false;
    final plan = _personalizedMealsFor(activeDiet, hasPcos: hasPcos, hasWeight: hasWeight);
    final cs = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Diet preference filter chips
          GlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tailored for: $activeDiet${hasPcos ? " • PCOS-Friendly" : ""}${hasWeight ? " • Weight Balance" : ""}',
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['Vegetarian', 'Non-Vegetarian', 'Vegan'].map((d) {
                    return ChoiceChip(
                      label: Text(d, style: const TextStyle(fontSize: 12)),
                      selected: activeDiet == d,
                      selectedColor: AppColors.mintLight,
                      onSelected: (_) =>
                          setState(() => _selectedDietFilter = d),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Today\'s Meals Logged: ${wellness.todayMealsDone.length}/5',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    Text(
                      '${(wellness.dietCompletionProgress * 100).round()}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.mintDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: wellness.dietCompletionProgress,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: AppColors.mint.withValues(alpha: 0.2),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.mintDark),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 5 Meal Cards with check-off tracking
          ...plan.map((m) {
            final slot = m['slot']!;
            final done = wellness.todayMealsDone.contains(slot);
            return GlowCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: done,
                activeColor: AppColors.mintDark,
                onChanged: (_) => wellness.toggleMeal(slot),
                title: Text(
                  '${m['icon']} $slot (${m['time']})',
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${m['items']}\n💡 ${m['tip']}',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: cs.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                ),
              ),
            );
          }),

          // Non-curing disclaimer
          GlowCard(
            backgroundColor: AppColors.coralLight.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark ? 0.1 : 1,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppColors.coral, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Balanced nutrition supports energy, digestion, and hormone wellness, but no diet cures a medical condition. Consult a doctor or registered dietitian for personalized medical nutrition.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.7),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, String>> _personalizedMealsFor(
    String diet, {
    required bool hasPcos,
    required bool hasWeight,
  }) {
    final pcosNote = hasPcos
        ? 'Low-GI pairing helps keep blood sugar steady.'
        : (hasWeight
            ? 'Rich in protein & fiber to keep you satisfied.'
            : 'Balanced home-style nutrition.');

    if (diet == 'Vegan') {
      return [
        {
          'slot': 'Breakfast',
          'time': '7:30–8:30 AM',
          'icon': '🌅',
          'items':
              '2 Ragi dosas or Moong dal chilla with mint chutney + soaked chia/flaxseeds in warm water',
          'tip': pcosNote,
        },
        {
          'slot': 'Morning Snack',
          'time': '10:30 AM',
          'icon': '🍎',
          'items': 'Handful of soaked almonds & walnuts + 1 guava or apple',
          'tip': 'Healthy fats support hormone and skin health.',
        },
        {
          'slot': 'Lunch',
          'time': '12:30–1:30 PM',
          'icon': '🍽️',
          'items':
              'Millet/brown rice or 2 phulkas + palak dal + stir-fried tofu & bhindi + cucumber-carrot salad',
          'tip': 'Eat vegetables first, then protein & carbs.',
        },
        {
          'slot': 'Evening Snack',
          'time': '4:30 PM',
          'icon': '🍵',
          'items': 'Spearmint or ginger tea + roasted chana or boiled black chana sundal',
          'tip': 'Plant protein curbs evening sugar cravings.',
        },
        {
          'slot': 'Dinner',
          'time': '7:30 PM',
          'icon': '🌙',
          'items': 'Vegetable moong khichdi with lauki/spinach + light lemon soup',
          'tip': 'Finish dinner 2 hours before sleep.',
        },
      ];
    }

    if (diet == 'Non-Vegetarian') {
      return [
        {
          'slot': 'Breakfast',
          'time': '7:30–8:30 AM',
          'icon': '🌅',
          'items':
              '2 boiled eggs or vegetable omelette + 1–2 idlis with sambar (or multigrain toast)',
          'tip': pcosNote,
        },
        {
          'slot': 'Morning Snack',
          'time': '10:30 AM',
          'icon': '🍎',
          'items': '5 soaked almonds + pumpkin seeds + 1 seasonal fruit',
          'tip': 'Zinc and omega-3s support hair and skin.',
        },
        {
          'slot': 'Lunch',
          'time': '12:30–1:30 PM',
          'icon': '🍽️',
          'items':
              '2 multigrain rotis or brown rice + home-style grilled fish/chicken curry + leafy greens + buttermilk',
          'tip': 'Pair lean protein with high-fiber veggies.',
        },
        {
          'slot': 'Evening Snack',
          'time': '4:30 PM',
          'icon': '🍵',
          'items': 'Green or spearmint tea + roasted makhana or sprout chaat',
          'tip': 'Light, high-fiber snack prevents overeating at night.',
        },
        {
          'slot': 'Dinner',
          'time': '7:30 PM',
          'icon': '🌙',
          'items':
              'Clear chicken/vegetable soup + sautéed veggies + 1–2 phulkas or grilled paneer/fish',
          'tip': 'Keep dinner light for better sleep quality.',
        },
      ];
    }

    // Vegetarian
    return [
      {
        'slot': 'Breakfast',
        'time': '7:30–8:30 AM',
        'icon': '🌅',
        'items':
            '2 Moong dal chillas / Poha with sprouts & peanuts / 2 Idlis with thick vegetable sambar',
        'tip': pcosNote,
      },
      {
        'slot': 'Morning Snack',
        'time': '10:30 AM',
        'icon': '🍎',
        'items': '5 soaked almonds, 2 walnuts + 1 bowl papaya or berries',
        'tip': 'Great mid-morning nourishment without sugar spikes.',
      },
      {
        'slot': 'Lunch',
        'time': '12:30–1:30 PM',
        'icon': '🍽️',
        'items':
            '2 phulkas or hand-pounded/brown rice + rajma/dal + methi or palak sabzi + curd/buttermilk + salad',
        'tip': 'Probiotic curd & fiber-rich greens aid gut health.',
      },
      {
        'slot': 'Evening Snack',
        'time': '4:30 PM',
        'icon': '🍵',
        'items': 'Spearmint or cinnamon herbal tea + roasted makhana / chana sundal',
        'tip': 'Traditional Indian snacks packed with protein and crunch.',
      },
      {
        'slot': 'Dinner',
        'time': '7:30 PM',
        'icon': '🌙',
        'items':
            'Paneer bhurji with 1–2 multigrain rotis OR vegetable dalia/millet khichdi + cucumber raita',
        'tip': 'Light, warm dinner 2 hours before bedtime.',
      },
    ];
  }

  Widget _buildAllMealPlansTab(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: FoodData.mealPlans.length,
      itemBuilder: (context, index) {
        final plan = FoodData.mealPlans[index];
        return GlowCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            title: Text(plan.title,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            children: plan.meals
                .map((m) => ListTile(
                      leading: Text(m.icon, style: const TextStyle(fontSize: 20)),
                      title: Text(m.time,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600)),
                      subtitle: Text('${m.items.join(", ")}\n💡 ${m.tip}'),
                    ))
                .toList(),
          ),
        );
      },
    );
  }

  Widget _buildGoodAndAvoidTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeader(
          title: 'Supportive Foods',
          icon: Icons.check_circle_outline_rounded,
        ),
        ...FoodData.helpfulFoods.map((cat) => GlowCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${cat.icon} ${cat.title}',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...cat.items.map((i) => Text('${i.emoji} ${i.name} — ${i.benefit}',
                      style: const TextStyle(fontSize: 12.5, height: 1.4))),
                ],
              ),
            )),
        const SizedBox(height: 12),
        const SectionHeader(
          title: 'Foods to Limit',
          icon: Icons.remove_circle_outline_rounded,
        ),
        ...FoodData.foodsToAvoid.map((f) => GlowCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text(f.emoji, style: const TextStyle(fontSize: 22)),
                title: Text(f.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(f.benefit),
              ),
            )),
      ],
    );
  }
}
