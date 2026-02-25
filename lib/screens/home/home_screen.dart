import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/user_profile.dart';
import '../../data/guidance_data.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/mood_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Main dashboard — a personalized daily health guide that feels like
/// a caring best friend greeting you every time you open the app.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final waterProvider = context.watch<WaterProvider>();
    final periodProvider = context.watch<PeriodProvider>();
    final moodProvider = context.watch<MoodProvider>();
    final profile = userProvider.profile;

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Greeting Section ----
              _buildGreeting(profile, now),
              const SizedBox(height: 20),

              // ---- Mood Check-in (if not logged today) ----
              if (!moodProvider.hasLoggedToday)
                _buildMoodCheckCard(context),

              // ---- Today's Supportive Message ----
              _buildSupportMessage(profile, dayOfYear),
              const SizedBox(height: 16),

              // ---- Water Progress Card ----
              _buildWaterCard(context, waterProvider),
              const SizedBox(height: 16),

              // ---- Period Status Card ----
              _buildPeriodCard(context, periodProvider),
              const SizedBox(height: 20),

              // ---- Today's Daily Guide ----
              const SectionHeader(
                title: 'Today\'s Guide',
                icon: Icons.auto_awesome_rounded,
              ),

              // Food Focus
              _buildDailyFoodFocus(profile, dayOfYear),
              const SizedBox(height: 12),

              // Exercise Suggestion
              _buildDailyExercise(profile, dayOfYear),
              const SizedBox(height: 12),

              // Yoga Suggestion
              _buildDailyYoga(profile, dayOfYear),
              const SizedBox(height: 12),

              // Lifestyle Tip
              _buildDailyLifestyle(profile, dayOfYear),
              const SizedBox(height: 20),

              // ---- Quick Access ----
              const SectionHeader(
                title: 'Quick Actions',
                icon: Icons.apps_rounded,
              ),
              _buildQuickAccess(context),
              const SizedBox(height: 20),

              // ---- Routines Section ----
              _buildRoutinesSection(profile),
              const SizedBox(height: 20),

              // ---- Health Tips Carousel ----
              _buildHealthTipCard(dayOfYear),
              const SizedBox(height: 24),

              // ---- Disclaimer ----
              _buildDisclaimer(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ======= GREETING =======
  Widget _buildGreeting(UserProfile profile, DateTime now) {
    String timeGreeting;
    String emoji;
    if (now.hour < 12) {
      timeGreeting = 'Good Morning';
      emoji = '🌅';
    } else if (now.hour < 17) {
      timeGreeting = 'Good Afternoon';
      emoji = '☀️';
    } else {
      timeGreeting = 'Good Evening';
      emoji = '🌙';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$timeGreeting $emoji',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textMedium,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.name.isNotEmpty ? profile.name : 'Hey there!',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            // Settings button
            Builder(
              builder: (context) {
                return GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/settings'),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.lavender.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.settings_rounded, color: AppColors.lavender, size: 22),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          DateFormat('EEEE, MMMM d').format(DateTime.now()),
          style: TextStyle(fontSize: 13, color: AppColors.textLight),
        ),
      ],
    );
  }

  // ======= MOOD CHECK-IN =======
  Widget _buildMoodCheckCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlowCard(
        gradient: AppColors.lavenderGradient,
        onTap: () => Navigator.pushNamed(context, '/mood-tracker'),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                child: Text('💜', style: TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How are you feeling today?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Tap to log your mood & symptoms',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  // ======= SUPPORTIVE MESSAGE =======
  Widget _buildSupportMessage(UserProfile profile, int dayIndex) {
    final message = GuidanceData.getTodaySupportiveMessage(profile, dayIndex);
    return GlowCard(
      backgroundColor: AppColors.peachLight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Text('✨', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDark,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======= WATER CARD =======
  Widget _buildWaterCard(BuildContext context, WaterProvider waterProvider) {
    return GlowCard(
      onTap: () => Navigator.pushNamed(context, '/water-tracker'),
      child: Row(
        children: [
          // Progress circle
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: waterProvider.progress.clamp(0, 1),
                  strokeWidth: 6,
                  backgroundColor: AppColors.skyBlue.withValues(alpha: 0.15),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.skyBlue),
                  strokeCap: StrokeCap.round,
                ),
                Text(
                  '💧',
                  style: const TextStyle(fontSize: 22),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Water Intake',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  waterProvider.goalMet
                      ? 'Goal complete! 🎉'
                      : '${waterProvider.glassesConsumed} / ${waterProvider.goalGlasses} glasses',
                  style: TextStyle(
                    fontSize: 13,
                    color: waterProvider.goalMet ? AppColors.mint : AppColors.textMedium,
                    fontWeight: waterProvider.goalMet ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          // Quick add button
          GestureDetector(
            onTap: () => waterProvider.addGlass(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.skyBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_rounded, color: AppColors.skyBlue),
            ),
          ),
        ],
      ),
    );
  }

  // ======= PERIOD CARD =======
  Widget _buildPeriodCard(BuildContext context, PeriodProvider periodProvider) {
    return GlowCard(
      onTap: () => Navigator.pushNamed(context, '/period-tracker'),
      backgroundColor: AppColors.pinkLight.withValues(alpha: 0.5),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.pink.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(child: Text('🌸', style: TextStyle(fontSize: 22))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Period Tracker',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  periodProvider.statusMessage,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textLight),
        ],
      ),
    );
  }

  // ======= DAILY FOOD FOCUS =======
  Widget _buildDailyFoodFocus(UserProfile profile, int dayIndex) {
    final dietTip = GuidanceData.getTodayDietTip(profile, dayIndex);
    final foodFocus = GuidanceData.getDailyFoodFocus(profile);

    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.mintLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: Text(dietTip.emoji, style: const TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🥗 Food Focus Today',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dietTip.title,
                      style: const TextStyle(fontSize: 12, color: AppColors.mint, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            dietTip.description,
            style: TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.4),
          ),
          if (foodFocus.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: foodFocus.take(4).map((f) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(f, style: const TextStyle(fontSize: 11, color: AppColors.mintDark, fontWeight: FontWeight.w500)),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ======= DAILY EXERCISE =======
  Widget _buildDailyExercise(UserProfile profile, int dayIndex) {
    final exercise = GuidanceData.getTodayExercise(profile, dayIndex);
    return _buildGuidanceCard(
      exercise,
      '💪 Exercise Suggestion',
      AppColors.lavender,
      AppColors.lavenderLight,
    );
  }

  // ======= DAILY YOGA =======
  Widget _buildDailyYoga(UserProfile profile, int dayIndex) {
    final yoga = GuidanceData.getTodayYoga(profile, dayIndex);
    return _buildGuidanceCard(
      yoga,
      '🧘 Yoga Suggestion',
      AppColors.pink,
      AppColors.pinkLight,
    );
  }

  // ======= DAILY LIFESTYLE TIP =======
  Widget _buildDailyLifestyle(UserProfile profile, int dayIndex) {
    final tip = GuidanceData.getTodayLifestyleTip(profile, dayIndex);
    return _buildGuidanceCard(
      tip,
      '🌿 Lifestyle Tip',
      AppColors.peach,
      AppColors.peachLight,
    );
  }

  Widget _buildGuidanceCard(GuidanceItem item, String header, Color color, Color bgColor) {
    return GlowCard(
      backgroundColor: bgColor.withValues(alpha: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(item.emoji, style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(header, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: TextStyle(fontSize: 12, color: AppColors.textMedium, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======= QUICK ACCESS =======
  Widget _buildQuickAccess(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 16,
      children: [
        GlowIconButton(
          icon: Icons.water_drop_rounded,
          label: 'Water',
          color: AppColors.skyBlue,
          onTap: () => Navigator.pushNamed(context, '/water-tracker'),
        ),
        GlowIconButton(
          icon: Icons.restaurant_rounded,
          label: 'Food',
          color: AppColors.mint,
          onTap: () => Navigator.pushNamed(context, '/food-guide'),
        ),
        GlowIconButton(
          icon: Icons.self_improvement_rounded,
          label: 'Exercise',
          color: AppColors.lavender,
          onTap: () => Navigator.pushNamed(context, '/exercise'),
        ),
        GlowIconButton(
          icon: Icons.calendar_month_rounded,
          label: 'Period',
          color: AppColors.pink,
          onTap: () => Navigator.pushNamed(context, '/period-tracker'),
        ),
        GlowIconButton(
          icon: Icons.monitor_weight_rounded,
          label: 'Weight',
          color: AppColors.peach,
          onTap: () => Navigator.pushNamed(context, '/weight-tracker'),
        ),
        GlowIconButton(
          icon: Icons.mood_rounded,
          label: 'Mood',
          color: AppColors.coral,
          onTap: () => Navigator.pushNamed(context, '/mood-tracker'),
        ),
        GlowIconButton(
          icon: Icons.spa_rounded,
          label: 'Lifestyle',
          color: AppColors.mintDark,
          onTap: () => Navigator.pushNamed(context, '/lifestyle-guide'),
        ),
        GlowIconButton(
          icon: Icons.settings_rounded,
          label: 'Settings',
          color: AppColors.textLight,
          onTap: () => Navigator.pushNamed(context, '/settings'),
        ),
      ],
    );
  }

  // ======= ROUTINES SECTION =======
  Widget _buildRoutinesSection(UserProfile profile) {
    final morningRoutine = GuidanceData.getMorningRoutine(profile);
    final eveningRoutine = GuidanceData.getEveningRoutine(profile);

    return Column(
      children: [
        const SectionHeader(
          title: 'Daily Routines',
          icon: Icons.wb_sunny_rounded,
        ),
        // Morning routine
        GlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '☀️ Morning Routine',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
              const SizedBox(height: 10),
              ...morningRoutine.take(5).map((step) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(step, style: const TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.5)),
              )),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Evening routine
        GlowCard(
          backgroundColor: AppColors.lavenderLight.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '🌙 Evening Routine',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
              ),
              const SizedBox(height: 10),
              ...eveningRoutine.take(5).map((step) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(step, style: const TextStyle(fontSize: 13, color: AppColors.textMedium, height: 1.5)),
              )),
            ],
          ),
        ),
      ],
    );
  }

  // ======= HEALTH TIP =======
  Widget _buildHealthTipCard(int dayOfYear) {
    final tip = AppStrings.healthTips[dayOfYear % AppStrings.healthTips.length];
    return GlowCard(
      gradient: AppColors.sunsetGradient,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: Text('💡', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Health Tip of the Day',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======= DISCLAIMER =======
  Widget _buildDisclaimer() {
    return GlowCard(
      backgroundColor: AppColors.coralLight,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.coral, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppStrings.disclaimer,
              style: TextStyle(fontSize: 10, color: AppColors.textMedium, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
