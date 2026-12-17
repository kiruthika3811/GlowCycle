import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/locale_provider.dart';
import '../../providers/step_provider.dart';
import '../../widgets/shared_widgets.dart';

/// 24/7 Offline Background Step Counter screen with circular progress ring,
/// hardware sensor & foreground service status, battery guidance, and daily/weekly/monthly reports.
class WalkingTrackerScreen extends StatefulWidget {
  const WalkingTrackerScreen({super.key});

  @override
  State<WalkingTrackerScreen> createState() => _WalkingTrackerScreenState();
}

class _WalkingTrackerScreenState extends State<WalkingTrackerScreen> {
  int _reportMode = 0; // 0=Daily, 1=Weekly, 2=Monthly

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StepProvider>().initSensors();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final stepProv = context.watch<StepProvider>();
    final cs = Theme.of(context).colorScheme;
    final fmt = NumberFormat('#,###');

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('walking_tracker')} 🚶‍♀️'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync from device SQLite',
            onPressed: () => stepProv.refreshFromDatabase(),
          ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: 'Set Daily Step Goal',
            onPressed: () => _showGoalDialog(context, stepProv),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Sensor Unavailable / Permission / Active 24/7 Status Banner
            if (!stepProv.sensorAvailable)
              GlowCard(
                backgroundColor: AppColors.coralLight.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.14
                      : 1,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.sensors_off_rounded,
                        color: AppColors.coral, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Step Counter Sensor Unavailable',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'This device does not expose a hardware step counter or step detector sensor. Glow Cycle does not generate fake or timer-simulated steps.',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurface.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else if (!stepProv.hasPermission)
              GlowCard(
                backgroundColor: AppColors.peachLight.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.14
                      : 1,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.directions_walk_rounded,
                            color: Colors.deepOrange, size: 22),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Background Activity Permission Needed',
                            style: TextStyle(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Glow Cycle needs Activity Recognition permission so your phone\'s low-power hardware step sensor can count steps 24/7 even when your screen is locked or internet is off.',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.75),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => stepProv.requestPermissionAndStart(),
                        icon: const Icon(Icons.verified_user_outlined, size: 18),
                        label: const Text('Allow Activity & Step Tracking'),
                      ),
                    ),
                  ],
                ),
              )
            else
              GlowCard(
                backgroundColor: AppColors.mintLight.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.12
                      : 0.75,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.sensors_rounded,
                        color: AppColors.mintDark, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stepProv.backgroundRunning
                                ? '24/7 Offline Sensor Active'
                                : 'Hardware Step Sensor Ready',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Sensor: ${stepProv.sensorType} • Stored offline in SQLite',
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${stepProv.progressPercent}%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.mintDark,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),

            // Battery Optimization Guidance (transparent, user-controlled)
            if (stepProv.sensorAvailable && !stepProv.batteryOptimizationIgnored)
              GlowCard(
                backgroundColor: AppColors.lavenderLight.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.14
                      : 0.65,
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.battery_saver_rounded,
                        color: AppColors.lavenderDark, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'To keep counting steps reliably when the phone is locked or restarted, allow "Unrestricted" battery usage for Glow Cycle.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurface.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => stepProv.openBatterySettings(),
                      child: const Text('Battery Settings'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),

            // Circular Step Progress Ring
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CustomPaint(
                      painter: _StepRingPainter(progress: stepProv.progress),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('👟', style: TextStyle(fontSize: 28)),
                      const SizedBox(height: 4),
                      Text(
                        stepProv.sensorAvailable
                            ? fmt.format(stepProv.todaySteps)
                            : '--',
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: AppColors.lavenderDark,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        'of ${fmt.format(stepProv.goalSteps)} steps',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.pink.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${stepProv.progressPercent}% of goal',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pinkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Metrics Row: Distance, Calories (estimated), Walking Time
            Row(
              children: [
                _WalkStatTile(
                  icon: Icons.route_rounded,
                  color: AppColors.skyBlue,
                  value: '${stepProv.distanceKm.toStringAsFixed(2)} km',
                  label: 'Distance',
                ),
                const SizedBox(width: 8),
                _WalkStatTile(
                  icon: Icons.local_fire_department_rounded,
                  color: AppColors.pinkDark,
                  value: '${stepProv.estimatedCaloriesKcal.round()} kcal',
                  label: 'Burned (est.)',
                ),
                const SizedBox(width: 8),
                _WalkStatTile(
                  icon: Icons.timer_rounded,
                  color: AppColors.lavenderDark,
                  value: '${stepProv.walkingMinutes} min',
                  label: 'Walking Time',
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Offline Storage & Cloud Sync Status Card
            GlowCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    stepProv.isOnline
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_rounded,
                    color: stepProv.isOnline
                        ? AppColors.mintDark
                        : AppColors.textLight,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stepProv.isOnline
                          ? 'SQLite offline database active • Sync-ready when backend connected'
                          : 'Offline mode: steps saved safely in local SQLite (${stepProv.unsyncedDaysCount} day(s) queued)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Milestone Badges (25%, 50%, 75%, 100%)
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Goal Milestones',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [25, 50, 75, 100].map((m) {
                      final reached = stepProv.progressPercent >= m;
                      return Column(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: reached
                                ? AppColors.mintDark
                                : AppColors.lavender.withValues(alpha: 0.16),
                            child: Text(
                              reached ? '✓' : '$m%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: reached
                                    ? Colors.white
                                    : cs.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('$m%', style: const TextStyle(fontSize: 11)),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Daily / Weekly / Monthly Walking Reports
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Daily')),
                  ButtonSegment(value: 1, label: Text('Weekly')),
                  ButtonSegment(value: 2, label: Text('Monthly')),
                ],
                selected: {_reportMode},
                onSelectionChanged: (s) =>
                    setState(() => _reportMode = s.first),
              ),
            ),
            const SizedBox(height: 12),
            _buildReportCard(context, stepProv, fmt),
            const SizedBox(height: 12),

            // Calorie estimation disclaimer
            GlowCard(
              backgroundColor: AppColors.coralLight.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.1
                    : 0.85,
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.coral, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Calorie burn and distance values are estimates based on your step count, height, weight, and age — not exact measurements.',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(
      BuildContext context, StepProvider stepProv, NumberFormat fmt) {
    if (_reportMode == 0) {
      return GlowCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Today\'s Walking Summary',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
                '• Steps: ${fmt.format(stepProv.todaySteps)} / ${fmt.format(stepProv.goalSteps)}'),
            Text(
                '• Estimated Distance: ${stepProv.distanceKm.toStringAsFixed(2)} km'),
            Text(
                '• Estimated Calories: ${stepProv.estimatedCaloriesKcal.round()} kcal (estimated)'),
            Text('• Walking Duration: ${stepProv.walkingMinutes} minutes'),
          ],
        ),
      );
    }

    final isMonthly = _reportMode == 2;
    final history = stepProv.getHistoryDays(isMonthly ? 28 : 7);
    final bars = isMonthly
        ? [
            for (int w = 0; w < 4; w++)
              history
                  .sublist(w * 7, (w + 1) * 7)
                  .fold<int>(0, (s, e) => s + e.value)
          ]
        : history.map((e) => e.value).toList();

    final maxVal = bars.isEmpty ? 8000 : bars.reduce((a, b) => a > b ? a : b);
    final maxY = (maxVal < stepProv.goalSteps && !isMonthly
            ? stepProv.goalSteps
            : (maxVal + 1000))
        .toDouble();

    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMonthly
                ? 'Monthly Steps (28d total: ${fmt.format(stepProv.getMonthlyTotalSteps())})'
                : 'Weekly Steps (7d total: ${fmt.format(stepProv.getWeeklyTotalSteps())})',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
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
                      reservedSize: 26,
                      getTitlesWidget: (v, meta) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        final label = isMonthly
                            ? 'W${idx + 1}'
                            : DateFormat('E').format(history[idx].key)[0];
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(label, style: const TextStyle(fontSize: 11)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(bars.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: bars[i].toDouble(),
                        width: isMonthly ? 26 : 16,
                        borderRadius: BorderRadius.circular(6),
                        gradient: AppColors.lavenderGradient,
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

  void _showGoalDialog(BuildContext context, StepProvider stepProv) {
    int goal = stepProv.goalSteps;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Daily Walking Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${NumberFormat('#,###').format(goal)} steps',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lavenderDark,
                ),
              ),
              Slider(
                value: goal.toDouble(),
                min: 2000,
                max: 15000,
                divisions: 26,
                activeColor: AppColors.lavenderDark,
                onChanged: (v) =>
                    setModalState(() => goal = (v / 500).round() * 500),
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
                await stepProv.setGoal(goal);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Goal'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalkStatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _WalkStatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlowCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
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

class _StepRingPainter extends CustomPainter {
  final double progress;

  _StepRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const strokeWidth = 14.0;

    final bgPaint = Paint()
      ..color = AppColors.lavender.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final fgPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -pi / 2,
        endAngle: 3 * pi / 2,
        colors: [AppColors.lavender, AppColors.pink],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _StepRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
