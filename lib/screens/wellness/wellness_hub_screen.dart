import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/food_scan_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/mood_provider.dart';
import '../../providers/step_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Tab 4: Wellness Hub — central place for Water, Exercise & Yoga,
/// Personalized Diet Planner, Mood & Symptoms, Weight, Self-Care Challenges,
/// Skin & Hair Care Tips, and Healthy Lifestyle Articles.
class WellnessHubScreen extends StatelessWidget {
  const WellnessHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final water = context.watch<WaterProvider>();
    final wellness = context.watch<WellnessProvider>();
    final mood = context.watch<MoodProvider>();
    final steps = context.watch<StepProvider>();
    final scans = context.watch<FoodScanProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('wellness_hub')} 🌿'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Core Trackers & AI Tools Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                _HubTile(
                  emoji: '👟',
                  title: l10n.t('walking_tracker'),
                  subtitle: '${steps.todaySteps}/${steps.goalSteps} steps',
                  color: AppColors.lavenderDark,
                  onTap: () => Navigator.pushNamed(context, '/walking-tracker'),
                ),
                _HubTile(
                  emoji: '📸',
                  title: l10n.t('food_scanner'),
                  subtitle: '~${scans.todayCalories} kcal today',
                  color: AppColors.mintDark,
                  onTap: () => Navigator.pushNamed(context, '/food-scanner'),
                ),
                _HubTile(
                  emoji: '✨',
                  title: l10n.t('daily_coach'),
                  subtitle: '10-step daily plan',
                  color: AppColors.pinkDark,
                  onTap: () => Navigator.pushNamed(context, '/daily-coach'),
                ),
                _HubTile(
                  emoji: '🤗',
                  title: l10n.t('recovery_coach'),
                  subtitle: 'Missed a task? Adapt',
                  color: AppColors.lavender,
                  onTap: () => Navigator.pushNamed(context, '/recovery-coach'),
                ),
                _HubTile(
                  emoji: '💧',
                  title: l10n.t('water_reminder'),
                  subtitle: '${water.totalMl}/${water.goalMl} ml',
                  color: AppColors.skyBlue,
                  onTap: () => Navigator.pushNamed(context, '/water-tracker'),
                ),
                _HubTile(
                  emoji: '🧘‍♀️',
                  title: l10n.t('exercise_yoga'),
                  subtitle: '${wellness.weeklyWorkoutCount} workouts (7d)',
                  color: AppColors.lavenderDark,
                  onTap: () => Navigator.pushNamed(context, '/exercise'),
                ),
                _HubTile(
                  emoji: '🥗',
                  title: l10n.t('diet_planner'),
                  subtitle:
                      '${wellness.todayMealsDone.length}/5 meals today',
                  color: AppColors.mintDark,
                  onTap: () => Navigator.pushNamed(context, '/food-guide'),
                ),
                _HubTile(
                  emoji: '💜',
                  title: l10n.t('mood_tracker'),
                  subtitle: mood.todayEntry?.mood ?? 'Log today',
                  color: AppColors.pinkDark,
                  onTap: () => Navigator.pushNamed(context, '/mood-tracker'),
                ),
                _HubTile(
                  emoji: '⚖️',
                  title: l10n.t('weight_tracker'),
                  subtitle: 'Weekly trends & BMI',
                  color: AppColors.peach,
                  onTap: () => Navigator.pushNamed(context, '/weight-tracker'),
                ),
                _HubTile(
                  emoji: '🌿',
                  title: 'Condition Guide',
                  subtitle: 'PCOS, stress & routines',
                  color: AppColors.mint,
                  onTap: () =>
                      Navigator.pushNamed(context, '/lifestyle-guide'),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Daily Self-Care Challenges
            SectionHeader(
              title: l10n.t('self_care_challenges'),
              icon: Icons.emoji_events_rounded,
            ),
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Complete at least 1 challenge today!',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.lavender.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '🔥 ${wellness.challengeStreak} streak',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.lavenderDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...WellnessProvider.selfCareChallenges.map((c) {
                    final done =
                        wellness.todayChallengesDone.contains(c['id']);
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: done,
                      activeColor: AppColors.lavenderDark,
                      title: Text('${c['emoji']} ${c['title']}',
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600)),
                      subtitle: Text(c['desc']!,
                          style: const TextStyle(fontSize: 11.5)),
                      onChanged: (_) => wellness.toggleChallenge(c['id']!),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Skin & Hair Care Tips
            SectionHeader(
              title: l10n.t('skin_hair_tips'),
              icon: Icons.face_retouching_natural_rounded,
            ),
            ..._skinHairTips.map((tip) => GlowCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip['emoji']!, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tip['title']!,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(
                              tip['body']!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 18),

            // Healthy Lifestyle Articles
            SectionHeader(
              title: l10n.t('lifestyle_articles'),
              icon: Icons.menu_book_rounded,
            ),
            ..._articles.map((article) => GlowCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  onTap: () => _showArticleDialog(context, article),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.pink.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(article['emoji']!,
                              style: const TextStyle(fontSize: 22)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(article['title']!,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              article['summary']!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  void _showArticleDialog(BuildContext context, Map<String, String> article) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(article['emoji']!, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    article['title']!,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              article['content']!,
              style: const TextStyle(fontSize: 14, height: 1.6),
            ),
            const SizedBox(height: 16),
            const Text(
              'Note: Educational wellness article only — consult a qualified healthcare professional for personal medical advice.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }

  static const List<Map<String, String>> _skinHairTips = [
    {
      'emoji': '✨',
      'title': 'Calm Acne From Inside & Out',
      'body':
          'Pair a gentle sulfate-free cleanser with low-GI foods (millets, oats, greens) and spearmint tea. Change pillowcases weekly.',
    },
    {
      'emoji': '💇‍♀️',
      'title': 'Nourish Roots & Reduce Hair Fall',
      'body':
          'Include protein (dal, paneer, tofu, eggs), iron (spinach, curry leaves) + vitamin C (amla/lemon), and avoid tight hairstyles.',
    },
    {
      'emoji': '💧',
      'title': 'Hydration Glow Habit',
      'body':
          'Steady water intake and 7–8 hours of sleep help skin barrier recovery and reduce under-eye dullness.',
    },
  ];

  static const List<Map<String, String>> _articles = [
    {
      'emoji': '🌸',
      'title': 'Understanding Your 4 Cycle Phases',
      'summary':
          'How energy, mood, and nutrition needs shift across Menstrual, Follicular, Ovulatory, and Luteal phases.',
      'content':
          '1. Menstrual Phase (Days 1–5): Focus on rest, warm soups/khichdi, iron-rich foods, and gentle yoga like Child\'s Pose.\n\n'
              '2. Follicular Phase (Days 6–13): Energy often rises — great time for brisk walks, strength exercises, and colorful salads.\n\n'
              '3. Ovulatory Window (around mid-cycle): Hydrate well and maintain balanced protein and fiber.\n\n'
              '4. Luteal Phase (last ~14 days): Cravings or bloating can occur; prioritize magnesium-rich nuts, complex carbs, and calming bedtime routines.',
    },
    {
      'emoji': '🩺',
      'title': 'Gentle Lifestyle Habits for PCOS / PCOD',
      'summary':
          'Why steady blood sugar, post-meal walks, and sleep matter more than crash dieting.',
      'content':
          'Crash diets can stress the body and worsen fatigue. Instead:\n\n'
              '• Pair carbohydrates with protein & fiber (e.g., roti + dal + sabzi).\n'
              '• Take a 10–15 minute walk after lunch or dinner to support healthy blood sugar.\n'
              '• Prioritize 7–8 hours of regular sleep and stress-reduction habits like deep breathing.',
    },
    {
      'emoji': '🌙',
      'title': 'Sleep Hygiene & Hormonal Rhythm',
      'summary':
          'Simple evening steps to fall asleep faster and wake up refreshed.',
      'content':
          '• Keep wake-up and bedtime consistent within 30 minutes.\n'
              '• Avoid caffeine after 2 PM and finish dinner 2 hours before sleep.\n'
              '• Dim bright screens 30 minutes before bed and try 4-7-8 breathing.',
    },
  ];
}

class _HubTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _HubTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 20))),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
