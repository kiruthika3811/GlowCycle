import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/coach_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/step_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../widgets/shared_widgets.dart';

/// AI Daily Wellness Coach screen showing the personalized 10-step
/// "GOOD MORNING! Today's Wellness Plan" with Done / Skip / Adapt actions.
class DailyCoachScreen extends StatefulWidget {
  const DailyCoachScreen({super.key});

  @override
  State<DailyCoachScreen> createState() => _DailyCoachScreenState();
}

class _DailyCoachScreenState extends State<DailyCoachScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncPlan();
    });
  }

  void _syncPlan() {
    if (!mounted) return;
    context.read<CoachProvider>().ensureAndAdaptPlan(
          profile: context.read<UserProvider>().profile,
          period: context.read<PeriodProvider>(),
          steps: context.read<StepProvider>(),
          water: context.read<WaterProvider>(),
          wellness: context.read<WellnessProvider>(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final coach = context.watch<CoachProvider>();
    final profile = context.watch<UserProvider>().profile;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Daily Wellness Coach ✨'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/recovery-coach'),
            icon: const Icon(Icons.support_agent_rounded, size: 18),
            label: const Text('Struggling?'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // GOOD MORNING Header Card
            GlowCard(
              gradient: AppColors.sunsetGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GOOD MORNING${profile != null && profile.name.isNotEmpty ? ", ${profile.name.toUpperCase()}" : ""}!',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white70,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Today\'s Wellness Plan 🌸',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${coach.completedCount} of ${coach.todayPlan.length} completed',
                        style: const TextStyle(
                            fontSize: 12.5, color: Colors.white),
                      ),
                      Text(
                        '${(coach.completionRatio * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: coach.completionRatio,
                      minHeight: 7,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Active Recovery Plans (if any)
            if (coach.recoveryPlans.isNotEmpty) ...[
              const SectionHeader(
                title: 'Active Recovery Mini-Goals',
                icon: Icons.favorite_outline_rounded,
              ),
              ...coach.recoveryPlans.map((r) => GlowCard(
                    backgroundColor: AppColors.mintLight.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.14
                          : 0.85,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: r.completed,
                      activeColor: AppColors.mintDark,
                      onChanged: (_) => coach.toggleRecoveryGoalDone(r.id),
                      title: Text(
                        r.smallerGoal,
                        style: const TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        r.reassuringMessage,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  )),
            ],

            const SectionHeader(
              title: '10-Step Daily Plan',
              icon: Icons.wb_sunny_outlined,
            ),
            ...coach.todayPlan.map((item) {
              final isDone = item.status == 'done';
              final isSkipped = item.status == 'skipped';
              return GlowCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: isDone
                                ? AppColors.mint.withValues(alpha: 0.2)
                                : AppColors.lavender.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                              child: Text(item.emoji,
                                  style: const TextStyle(fontSize: 18))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${item.order}. ${item.title}',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              decoration:
                                  isDone ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                        if (isDone)
                          const Icon(Icons.check_circle_rounded,
                              color: AppColors.mintDark, size: 22)
                        else if (isSkipped)
                          const Chip(
                            label:
                                Text('Skipped', style: TextStyle(fontSize: 10)),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.suggestion,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.75),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => coach.setItemStatus(
                              item.id, isDone ? 'pending' : 'done'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            minimumSize: const Size(0, 32),
                          ),
                          child: Text(isDone ? 'Undo' : 'Complete'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => coach.setItemStatus(
                              item.id, isSkipped ? 'pending' : 'skipped'),
                          child: Text(isSkipped ? 'Restore' : 'Skip'),
                        ),
                        const Spacer(),
                        if (!isDone)
                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              '/recovery-coach',
                              arguments: item.title,
                            ),
                            child: const Text('Need alternative?'),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
