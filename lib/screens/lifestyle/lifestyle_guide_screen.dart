import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../data/guidance_data.dart';
import '../../providers/user_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Lifestyle Guide Screen — personalized condition-specific
/// health guidance with tabs for Diet, Exercise, Yoga, Lifestyle.
/// All data is driven by the user's selected health problems.
class LifestyleGuideScreen extends StatefulWidget {
  const LifestyleGuideScreen({super.key});

  @override
  State<LifestyleGuideScreen> createState() => _LifestyleGuideScreenState();
}

class _LifestyleGuideScreenState extends State<LifestyleGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<UserProvider>().profile;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final guidances = GuidanceData.getGuidanceForUser(profile);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lifestyle Guide 🌿'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.lavender,
          unselectedLabelColor: AppColors.textLight,
          indicatorColor: AppColors.lavender,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabAlignment: TabAlignment.center,
          tabs: const [
            Tab(text: '🍽️ Diet'),
            Tab(text: '💪 Exercise'),
            Tab(text: '🧘 Yoga'),
            Tab(text: '🌿 Lifestyle'),
            Tab(text: '📋 Routines'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDietTab(guidances),
          _buildExerciseTab(guidances),
          _buildYogaTab(guidances),
          _buildLifestyleTab(guidances),
          _buildRoutinesTab(guidances),
        ],
      ),
    );
  }

  // ====== DIET TAB ======
  Widget _buildDietTab(List<ConditionGuidance> guidances) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final g in guidances) ...[
            _buildConditionHeader(g.condition, g.emoji),
            const SizedBox(height: 8),
            ...g.dietTips.map((tip) => _buildGuidanceTile(tip, AppColors.mint, AppColors.mintLight)),
            if (g.foodFocus.isNotEmpty) ...[
              const SizedBox(height: 12),
              GlowCard(
                backgroundColor: AppColors.mintLight.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '✅ Focus Foods',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.mintDark),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: g.foodFocus.map((f) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.mint.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(f, style: const TextStyle(fontSize: 12, color: AppColors.mintDark, fontWeight: FontWeight.w500)),
                      )).toList(),
                    ),
                  ],
                ),
              ),
            ],
            if (g.foodsToAvoid.isNotEmpty) ...[
              const SizedBox(height: 8),
              GlowCard(
                backgroundColor: AppColors.coralLight.withValues(alpha: 0.5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '⚠️ Limit / Avoid',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.coral),
                    ),
                    const SizedBox(height: 8),
                    ...g.foodsToAvoid.map((f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          const Text('❌ ', style: TextStyle(fontSize: 12)),
                          Expanded(
                            child: Text(f, style: TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.4)),
                          ),
                        ],
                      ),
                    )),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  // ====== EXERCISE TAB ======
  Widget _buildExerciseTab(List<ConditionGuidance> guidances) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overview
          GlowCard(
            gradient: AppColors.sunsetGradient,
            child: const Column(
              children: [
                Text(
                  '💪 Exercise for You',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                SizedBox(height: 8),
                Text(
                  'These exercises are recommended based on your health profile. '
                  'Start gentle and listen to your body!',
                  style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          for (final g in guidances) ...[
            _buildConditionHeader(g.condition, g.emoji),
            const SizedBox(height: 8),
            ...g.exerciseTips.map((tip) => _buildGuidanceTile(tip, AppColors.lavender, AppColors.lavenderLight)),
            const SizedBox(height: 12),
          ],

          // Link to full exercise screen
          GlowCard(
            onTap: () => Navigator.pushNamed(context, '/exercise'),
            backgroundColor: AppColors.lavenderLight.withValues(alpha: 0.5),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.lavender.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.fitness_center_rounded, color: AppColors.lavender, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'View Full Exercise Routines & Workouts →',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.lavender),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ====== YOGA TAB ======
  Widget _buildYogaTab(List<ConditionGuidance> guidances) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overview
          GlowCard(
            gradient: AppColors.lavenderGradient,
            child: const Column(
              children: [
                Text(
                  '🧘 Yoga for Healing',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                SizedBox(height: 8),
                Text(
                  'Yoga is one of the most effective natural therapies for hormonal health. '
                  'These poses are selected for your specific needs.',
                  style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          for (final g in guidances) ...[
            _buildConditionHeader(g.condition, g.emoji),
            const SizedBox(height: 8),
            ...g.yogaTips.map((tip) => _buildGuidanceTile(tip, AppColors.pink, AppColors.pinkLight)),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  // ====== LIFESTYLE TAB ======
  Widget _buildLifestyleTab(List<ConditionGuidance> guidances) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final g in guidances) ...[
            _buildConditionHeader(g.condition, g.emoji),
            const SizedBox(height: 4),
            // Overview
            GlowCard(
              backgroundColor: AppColors.peachLight.withValues(alpha: 0.5),
              padding: const EdgeInsets.all(14),
              child: Text(
                g.overview,
                style: TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.5),
              ),
            ),
            const SizedBox(height: 8),
            ...g.lifestyleTips.map((tip) => _buildGuidanceTile(tip, AppColors.peach, AppColors.peachLight)),

            // Supportive messages
            const SizedBox(height: 8),
            ...g.supportiveMessages.map((msg) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Text('💕 ', style: TextStyle(fontSize: 14)),
                  Expanded(
                    child: Text(
                      msg,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textDark,
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  // ====== ROUTINES TAB ======
  Widget _buildRoutinesTab(List<ConditionGuidance> guidances) {
    // Merge all routines
    final Set<String> morningSet = {};
    final Set<String> eveningSet = {};
    for (final g in guidances) {
      morningSet.addAll(g.morningRoutine);
      eveningSet.addAll(g.eveningRoutine);
    }
    final morningRoutine = morningSet.toList();
    final eveningRoutine = eveningSet.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Morning
          GlowCard(
            backgroundColor: AppColors.peachLight.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '☀️ Your Morning Routine',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const SizedBox(height: 4),
                Text(
                  'Start your day right with these steps',
                  style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                ),
                const SizedBox(height: 16),
                ...morningRoutine.asMap().entries.map((e) => _RoutineStep(
                  index: e.key + 1,
                  text: e.value,
                  color: AppColors.peach,
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Evening
          GlowCard(
            backgroundColor: AppColors.lavenderLight.withValues(alpha: 0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🌙 Your Evening Routine',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark),
                ),
                const SizedBox(height: 4),
                Text(
                  'Wind down for better sleep and recovery',
                  style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                ),
                const SizedBox(height: 16),
                ...eveningRoutine.asMap().entries.map((e) => _RoutineStep(
                  index: e.key + 1,
                  text: e.value,
                  color: AppColors.lavender,
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Personalized info
          GlowCard(
            backgroundColor: AppColors.mintLight.withValues(alpha: 0.3),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.mintDark, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'These routines are personalized based on your health concerns: '
                    '${guidances.map((g) => g.condition).join(", ")}',
                    style: TextStyle(fontSize: 12, color: AppColors.textMedium, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ====== SHARED WIDGETS ======
  Widget _buildConditionHeader(String condition, String emoji) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Text(
            condition,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceTile(GuidanceItem item, Color color, Color bgColor) {
    return GlowCard(
      margin: const EdgeInsets.only(bottom: 8),
      backgroundColor: bgColor.withValues(alpha: 0.4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Text(item.emoji, style: const TextStyle(fontSize: 16))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineStep extends StatelessWidget {
  final int index;
  final String text;
  final Color color;

  const _RoutineStep({
    required this.index,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '$index',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: AppColors.textDark, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
