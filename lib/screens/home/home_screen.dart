import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/user_profile.dart';
import '../../providers/coach_provider.dart';
import '../../providers/food_scan_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/mood_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/step_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Advanced Analytics Dashboard (Tab 1: Home).
class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showMonthlyReport = false;
  bool _showStepsChart = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CoachProvider>().ensureAndAdaptPlan(
            profile: context.read<UserProvider>().profile,
            period: context.read<PeriodProvider>(),
            steps: context.read<StepProvider>(),
            water: context.read<WaterProvider>(),
            wellness: context.read<WellnessProvider>(),
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final userProvider = context.watch<UserProvider>();
    final waterProvider = context.watch<WaterProvider>();
    final periodProvider = context.watch<PeriodProvider>();
    final moodProvider = context.watch<MoodProvider>();
    final wellnessProvider = context.watch<WellnessProvider>();
    final stepProvider = context.watch<StepProvider>();
    final foodScanProvider = context.watch<FoodScanProvider>();
    final coachProvider = context.watch<CoachProvider>();
    final profile = userProvider.profile;

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final now = DateTime.now();
    final cs = Theme.of(context).colorScheme;
    final stepFmt = NumberFormat('#,###');

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGreeting(context, l10n, profile, now),
              const SizedBox(height: 14),

              // AI Daily Wellness Coach + Recovery Coach Banner
              GlowCard(
                gradient: AppColors.sunsetGradient,
                onTap: () => Navigator.pushNamed(context, '/daily-coach'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('✨', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Today\'s AI Wellness Plan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text(
                          '${coachProvider.completedCount}/${coachProvider.todayPlan.length}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Personalized morning-to-bedtime routine adapted to your cycle, steps, sleep & meals.',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/daily-coach'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.lavenderDark,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            minimumSize: const Size(0, 34),
                          ),
                          child: const Text('Open 10-Step Plan',
                              style: TextStyle(fontSize: 12)),
                        ),
                        OutlinedButton(
                          onPressed: () =>
                              Navigator.pushNamed(context, '/recovery-coach'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            minimumSize: const Size(0, 34),
                          ),
                          child: const Text('Missed a task?',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Smart Walking & Step Counter Summary Card
              GlowCard(
                onTap: () => Navigator.pushNamed(context, '/walking-tracker'),
                child: Row(
                  children: [
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: stepProvider.progress,
                            strokeWidth: 7,
                            backgroundColor:
                                AppColors.lavender.withValues(alpha: 0.16),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.lavenderDark),
                          ),
                          Text(
                            '${stepProvider.progressPercent}%',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.lavenderDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stepProvider.sensorAvailable || stepProvider.todaySteps > 0
                                ? 'Steps: ${stepFmt.format(stepProvider.todaySteps)} / ${stepFmt.format(stepProvider.goalSteps)}'
                                : 'Steps: Tap to enable sensor',
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            stepProvider.sensorAvailable || stepProvider.todaySteps > 0
                                ? '${stepProvider.distanceKm.toStringAsFixed(2)} km • ${stepProvider.estimatedCaloriesKcal.round()} kcal (est.) • ${stepProvider.walkingMinutes} min'
                                : 'Offline 24/7 step tracking • Check sensor & permission',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: cs.onSurface.withValues(alpha: 0.4)),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // AI Food Nutrition Summary Card
              GlowCard(
                onTap: () => Navigator.pushNamed(context, '/food-scanner'),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.mint.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                          child: Text('📸', style: TextStyle(fontSize: 22))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.t('nutrition_summary')}: ~${foodScanProvider.todayCalories} kcal (est.)',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            foodScanProvider.todayEntries.isEmpty
                                ? 'Scan or upload a meal photo for AI nutrition analysis'
                                : 'P: ${foodScanProvider.todayProtein.toStringAsFixed(0)}g • C: ${foodScanProvider.todayCarbs.toStringAsFixed(0)}g • F: ${foodScanProvider.todayFat.toStringAsFixed(0)}g • Fiber: ${foodScanProvider.todayFiber.toStringAsFixed(0)}g',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/food-scanner'),
                      child: const Text('Scan'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2x2 Summary Grid: Water, Exercise, Sleep, Diet
              SectionHeader(
                title: l10n.t('daily_progress'),
                icon: Icons.dashboard_rounded,
              ),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: l10n.t('water_intake'),
                      value: '${waterProvider.totalMl} ml',
                      subtitle:
                          'of ${waterProvider.goalMl} ml (${waterProvider.glassesConsumed}/${waterProvider.goalGlasses})',
                      progress: waterProvider.progress,
                      color: AppColors.skyBlue,
                      icon: Icons.water_drop_rounded,
                      actionLabel: '+${waterProvider.defaultCupMl}ml',
                      onAction: () => waterProvider.addGlass(),
                      onTap: () =>
                          Navigator.pushNamed(context, '/water-tracker'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: l10n.t('exercise_done'),
                      value: '${wellnessProvider.todayWorkouts.length} done',
                      subtitle:
                          '${wellnessProvider.weeklyWorkoutCount} this week',
                      progress: (wellnessProvider.todayWorkouts.length / 1)
                          .clamp(0.0, 1.0),
                      color: AppColors.lavender,
                      icon: Icons.self_improvement_rounded,
                      actionLabel: 'Workouts',
                      onAction: () => Navigator.pushNamed(context, '/exercise'),
                      onTap: () => Navigator.pushNamed(context, '/exercise'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      title: l10n.t('sleep_duration'),
                      value: wellnessProvider.todaySleepHours != null
                          ? '${wellnessProvider.todaySleepHours!.toStringAsFixed(1)}h'
                          : 'Log now',
                      subtitle: wellnessProvider.averageSleep7Days > 0
                          ? '7d avg: ${wellnessProvider.averageSleep7Days.toStringAsFixed(1)}h'
                          : 'Goal: ${profile.averageSleepHours.toStringAsFixed(1)}h',
                      progress: ((wellnessProvider.todaySleepHours ?? 0) /
                              profile.averageSleepHours)
                          .clamp(0.0, 1.0),
                      color: AppColors.lavenderDark,
                      icon: Icons.bedtime_rounded,
                      actionLabel: l10n.t('log_sleep'),
                      onAction: () =>
                          _showSleepDialog(context, wellnessProvider, profile),
                      onTap: () =>
                          _showSleepDialog(context, wellnessProvider, profile),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      title: l10n.t('diet_tracking'),
                      value:
                          '${wellnessProvider.todayMealsDone.length}/${WellnessProvider.mealSlots.length}',
                      subtitle: 'meals today',
                      progress: wellnessProvider.dietCompletionProgress,
                      color: AppColors.mintDark,
                      icon: Icons.restaurant_rounded,
                      actionLabel: 'Meal Plan',
                      onAction: () =>
                          Navigator.pushNamed(context, '/food-guide'),
                      onTap: () => Navigator.pushNamed(context, '/food-guide'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Period Cycle Status Card
              _buildCycleCard(context, l10n, periodProvider),
              const SizedBox(height: 18),

              // Daily Wellness Checklist
              SectionHeader(
                title: l10n.t('daily_checklist'),
                icon: Icons.checklist_rounded,
              ),
              GlowCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${wellnessProvider.todayChecklistDone.length}/${WellnessProvider.defaultChecklist.length} completed today',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                        Text(
                          '${(wellnessProvider.checklistProgress * 100).round()}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.mintDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: wellnessProvider.checklistProgress,
                        minHeight: 7,
                        backgroundColor: AppColors.mint.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.mintDark),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...WellnessProvider.defaultChecklist.map((item) {
                      final done = wellnessProvider.todayChecklistDone
                          .contains(item['id']);
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: done,
                        activeColor: AppColors.mintDark,
                        title: Text(
                          '${item['emoji']} ${item['title']}',
                          style: TextStyle(
                            fontSize: 13,
                            decoration:
                                done ? TextDecoration.lineThrough : null,
                            color: done
                                ? cs.onSurface.withValues(alpha: 0.45)
                                : cs.onSurface,
                          ),
                        ),
                        onChanged: (_) =>
                            wellnessProvider.toggleChecklist(item['id']!),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Mood & Symptoms Summary Card
              SectionHeader(
                title: l10n.t('mood_history'),
                icon: Icons.mood_rounded,
              ),
              GlowCard(
                onTap: () => Navigator.pushNamed(context, '/mood-tracker'),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.pink.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          moodProvider.todayEntry != null
                              ? moodProvider.todayEntry!.mood.split(' ').first
                              : '📝',
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            moodProvider.todayEntry != null
                                ? 'Today: ${moodProvider.todayEntry!.mood}'
                                : 'No mood logged today',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            moodProvider.topSymptoms.isNotEmpty
                                ? 'Recent symptoms: ${moodProvider.topSymptoms.take(3).join(', ')}'
                                : '7-day common mood: ${moodProvider.mostCommonMood ?? "Log daily to see patterns"}',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: cs.onSurface.withValues(alpha: 0.4)),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Weekly & Monthly Progress Reports
              SectionHeader(
                title: l10n.t('weekly_monthly_reports'),
                icon: Icons.bar_chart_rounded,
              ),
              _buildProgressReportCard(
                context,
                l10n,
                stepProvider,
                waterProvider,
                wellnessProvider,
                moodProvider,
                _showMonthlyReport,
              ),
              const SizedBox(height: 14),

              // Disclaimer
              GlowCard(
                backgroundColor: AppColors.coralLight.withValues(
                  alpha:
                      Theme.of(context).brightness == Brightness.dark ? 0.1 : 1,
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppColors.coral, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.disclaimer,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: cs.onSurface.withValues(alpha: 0.65),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(BuildContext context, LocaleProvider l10n,
      UserProfile profile, DateTime now) {
    String greetKey = 'good_morning';
    String emoji = '🌅';
    if (now.hour >= 12 && now.hour < 17) {
      greetKey = 'good_afternoon';
      emoji = '☀️';
    } else if (now.hour >= 17) {
      greetKey = 'good_evening';
      emoji = '🌙';
    }
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.t(greetKey)} $emoji',
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onSurface.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                profile.name.isNotEmpty ? profile.name : 'Glow User',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              Text(
                DateFormat('EEEE, MMM d').format(now),
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: () => Navigator.pushNamed(context, '/settings'),
          icon: const Icon(Icons.notifications_active_outlined),
          tooltip: 'Notifications & Settings',
        ),
      ],
    );
  }

  Widget _buildCycleCard(
    BuildContext context,
    LocaleProvider l10n,
    PeriodProvider periodProvider,
  ) {
    final cycleDay = periodProvider.currentCycleDay;
    final daysLeft = periodProvider.daysUntilNext;

    String headline;
    if (periodProvider.entries.isEmpty) {
      headline = 'No cycle logged yet';
    } else if (periodProvider.isCurrentlyOnPeriod) {
      headline = 'Period Day ${cycleDay ?? 1}';
    } else if (periodProvider.isIrregular) {
      headline = 'Cycle Day ${cycleDay ?? "-"} (Irregular)';
    } else if (daysLeft != null && daysLeft >= 0) {
      headline = '$daysLeft days until next period';
    } else {
      headline = 'Cycle Day ${cycleDay ?? "-"}';
    }

    return GlowCard(
      gradient: AppColors.pinkGradient,
      onTap: () => widget.onNavigateTab?.call(1),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.calendar_month_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('cycle_overview'),
                  style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  headline,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  periodProvider.statusMessage,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white),
        ],
      ),
    );
  }

  Widget _buildProgressReportCard(
    BuildContext context,
    LocaleProvider l10n,
    StepProvider steps,
    WaterProvider water,
    WellnessProvider wellness,
    MoodProvider mood,
    bool monthly,
  ) {
    final days = monthly ? 28 : 7;
    final stepHistory = steps.getHistoryDays(days);
    final waterHistory = water.getHistoryDays(days);
    final source = _showStepsChart ? stepHistory : waterHistory;

    final displayBars = monthly
        ? [
            for (int w = 0; w < 4; w++)
              source
                  .sublist(w * 7, ((w + 1) * 7).clamp(0, source.length))
                  .fold<int>(0, (s, e) => s + e.value)
          ]
        : source.map((e) => e.value).toList();

    final periodAvgWater = waterHistory.isEmpty
        ? 0.0
        : waterHistory.fold<int>(0, (s, e) => s + e.value) /
            waterHistory.length;

    final maxVal =
        displayBars.isEmpty ? 0 : displayBars.reduce((a, b) => a > b ? a : b);
    final double minBaseline = _showStepsChart ? 8000 : 8;
    final maxY =
        (maxVal < minBaseline ? minBaseline : (maxVal * 1.15)).toDouble();

    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(l10n.t('weekly'))),
                ButtonSegment(value: true, label: Text(l10n.t('monthly'))),
              ],
              selected: {_showMonthlyReport},
              onSelectionChanged: (s) =>
                  setState(() => _showMonthlyReport = s.first),
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Steps', style: TextStyle(fontSize: 11.5)),
                selected: _showStepsChart,
                onSelected: (_) => setState(() => _showStepsChart = true),
              ),
              ChoiceChip(
                label:
                    const Text('Hydration', style: TextStyle(fontSize: 11.5)),
                selected: !_showStepsChart,
                onSelected: (_) => setState(() => _showStepsChart = false),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _ReportStatPill(
                label: monthly ? '28d Avg Water' : '7d Avg Water',
                value: '${periodAvgWater.toStringAsFixed(1)} gl/d',
                color: AppColors.skyBlue,
              ),
              const SizedBox(width: 8),
              _ReportStatPill(
                label: monthly ? '28d Steps' : '7d Steps',
                value: NumberFormat.compact().format(
                  monthly
                      ? steps.getMonthlyTotalSteps()
                      : steps.getWeeklyTotalSteps(),
                ),
                color: AppColors.lavenderDark,
              ),
              const SizedBox(width: 8),
              _ReportStatPill(
                label: 'Avg Energy',
                value: '${mood.averageEnergy.toStringAsFixed(1)}/5',
                color: AppColors.pinkDark,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _showStepsChart
                ? (monthly
                    ? 'Monthly Steps (4 Weeks)'
                    : 'Weekly Steps (Steps / Day)')
                : (monthly
                    ? 'Monthly Hydration Totals (4 Weeks)'
                    : 'Weekly Hydration (Glasses / Day)'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxY,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= displayBars.length) {
                          return const SizedBox.shrink();
                        }
                        final label = monthly
                            ? 'W${idx + 1}'
                            : DateFormat('E').format(source[idx].key)[0];
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(displayBars.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: displayBars[i].toDouble(),
                        width: monthly ? 26 : 16,
                        borderRadius: BorderRadius.circular(6),
                        gradient: _showStepsChart
                            ? AppColors.lavenderGradient
                            : AppColors.sunsetGradient,
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxY,
                          color: AppColors.lavender.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSleepDialog(
    BuildContext context,
    WellnessProvider wellness,
    UserProfile profile,
  ) {
    double hours = wellness.todaySleepHours ?? profile.averageSleepHours;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Log Last Night\'s Sleep 🌙'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${hours.toStringAsFixed(1)} hours',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lavenderDark,
                ),
              ),
              Slider(
                value: hours,
                min: 3.0,
                max: 12.0,
                divisions: 18,
                activeColor: AppColors.lavenderDark,
                onChanged: (v) => setModalState(() => hours = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await wellness.logSleep(hours);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final double progress;
  final Color color;
  final IconData icon;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onTap;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.progress,
    required this.color,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GlowCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: cs.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                backgroundColor: color.withValues(alpha: 0.12),
                foregroundColor: color,
                padding: const EdgeInsets.symmetric(vertical: 4),
                minimumSize: const Size(0, 30),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                actionLabel,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportStatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ReportStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
