import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/notification_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/shared_widgets.dart';

/// Smart Water Tracker & Interactive Reminder screen.
class WaterTrackerScreen extends StatefulWidget {
  const WaterTrackerScreen({super.key});

  @override
  State<WaterTrackerScreen> createState() => _WaterTrackerScreenState();
}

class _WaterTrackerScreenState extends State<WaterTrackerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _addWater(WaterProvider waterProvider, NotificationProvider notif) {
    notif.handleWaterAction(NotificationService.waterActionDrank,
        customMl: waterProvider.defaultCupMl);
    _animController.forward().then((_) => _animController.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final waterProvider = context.watch<WaterProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final cs = Theme.of(context).colorScheme;
    final history7 = waterProvider.getHistoryDays(7);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Water Reminder 💧'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Adjust Daily Goal',
            onPressed: () => _showGoalDialog(context, waterProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Interactive Smart Reminder Prompt Card
            if (!waterProvider.goalMet)
              GlowCard(
                gradient: const LinearGradient(
                  colors: [Color(0xFF81D4FA), Color(0xFFB39DDB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Hey! It's time to drink some water. Stay hydrated! 💧",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Selected sip size: ${waterProvider.defaultCupMl} ml',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () =>
                              _addWater(waterProvider, notifProvider),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.lavenderDark,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('I Drank Water'),
                        ),
                        OutlinedButton(
                          onPressed: () => notifProvider.handleWaterAction(
                              NotificationService.waterActionSnooze),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                          ),
                          child: Text(
                              'Remind Later (${notifProvider.waterSnoozeMinutes}m)'),
                        ),
                        TextButton(
                          onPressed: () => notifProvider.handleWaterAction(
                              NotificationService.waterActionSkip),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              GlowCard(
                backgroundColor: AppColors.mintLight.withValues(
                  alpha:
                      Theme.of(context).brightness == Brightness.dark ? 0.16 : 1,
                ),
                child: const Row(
                  children: [
                    Text('🎉', style: TextStyle(fontSize: 28)),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Great job! You've completed your hydration goal today. Regular reminders are paused until tomorrow.",
                        style: TextStyle(
                            fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

            if (notifProvider.lastWaterFeedback != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  notifProvider.lastWaterFeedback!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
            const SizedBox(height: 14),

            // Circular Hydration Ring
            SizedBox(
              width: 205,
              height: 205,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 205,
                    height: 205,
                    child: CustomPaint(
                      painter: _WaterProgressPainter(
                        progress: waterProvider.progress,
                        color: AppColors.skyBlue,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: _scaleAnimation,
                        child: const Icon(
                          Icons.local_drink_rounded,
                          size: 34,
                          color: AppColors.skyBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${waterProvider.totalMl} ml',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppColors.skyBlue,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        'of ${waterProvider.goalMl} ml (${waterProvider.glassesConsumed}/${waterProvider.goalGlasses} glasses)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Quantity selector + Add/Undo buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [150, 250, 350].map((ml) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text('${ml}ml', style: const TextStyle(fontSize: 12)),
                    selected: waterProvider.defaultCupMl == ml,
                    selectedColor: AppColors.skyBlueLight,
                    onSelected: (_) => waterProvider.setDefaultCupMl(ml),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => waterProvider.removeGlass(),
                    icon: const Icon(Icons.remove_rounded),
                    label: const Text('Undo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coral,
                      side: const BorderSide(color: AppColors.coral),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _addWater(waterProvider, notifProvider),
                    icon: const Icon(Icons.add_rounded),
                    label: Text('Drink +${waterProvider.defaultCupMl}ml'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.skyBlue,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Reminder Preferences Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded,
                          color: AppColors.skyBlue),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Smart Reminder Preferences',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Switch(
                        value: notifProvider.waterEnabled,
                        onChanged: (v) =>
                            notifProvider.setWaterReminder(enabled: v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('Reminder Interval:',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [1, 2, 3, 4].map((hrs) {
                      return ChoiceChip(
                        label: Text('Every ${hrs}h'),
                        selected: notifProvider.waterIntervalHours == hrs,
                        onSelected: notifProvider.waterEnabled
                            ? (_) => notifProvider.setWaterReminder(
                                intervalHours: hrs)
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  const Text('Snooze ("Remind Me Later") Duration:',
                      style:
                          TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [10, 15, 30].map((m) {
                      return ChoiceChip(
                        label: Text('${m} min'),
                        selected: notifProvider.waterSnoozeMinutes == m,
                        onSelected: (_) =>
                            notifProvider.setWaterReminder(snoozeMinutes: m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Medical Fluid Limit Mode',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                      'Uses a gentler 1.5 L target and avoids pressure if advised by a doctor.',
                      style: TextStyle(fontSize: 11.5),
                    ),
                    value: waterProvider.medicalFluidCaution,
                    onChanged: (v) => waterProvider.setMedicalFluidCaution(v),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          notifProvider.sendInteractiveWaterCheckIn(),
                      icon: const Icon(Icons.notifications_outlined, size: 16),
                      label: const Text('Test Interactive Notification'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 7-Day Hydration History
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '7-Day Hydration History',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: history7.map((entry) {
                      final ratio = (entry.value / waterProvider.goalGlasses)
                          .clamp(0.0, 1.0);
                      return Column(
                        children: [
                          Text('${entry.value}',
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Container(
                            width: 22,
                            height: 60,
                            alignment: Alignment.bottomCenter,
                            decoration: BoxDecoration(
                              color: AppColors.skyBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Container(
                              width: 22,
                              height: 60 * ratio,
                              decoration: BoxDecoration(
                                color: AppColors.skyBlue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('E').format(entry.key)[0],
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGoalDialog(BuildContext context, WaterProvider water) {
    int tempGoal = water.goalGlasses;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Daily Hydration Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$tempGoal glasses (${(tempGoal * 0.25).toStringAsFixed(2)} L)',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.skyBlue,
                ),
              ),
              Slider(
                value: tempGoal.toDouble(),
                min: 4,
                max: 14,
                divisions: 10,
                activeColor: AppColors.skyBlue,
                onChanged: (v) => setModalState(() => tempGoal = v.round()),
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
                await water.setGoal(tempGoal);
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

class _WaterProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  _WaterProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const strokeWidth = 12.0;

    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -pi / 2,
        endAngle: 3 * pi / 2,
        colors: [color.withValues(alpha: 0.5), color],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress.clamp(0, 1),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WaterProgressPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
