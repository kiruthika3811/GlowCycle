import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/water_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Water tracker screen showing daily water intake progress
/// with a circular indicator and bottle tap interaction.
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

  void _addWater() {
    context.read<WaterProvider>().addGlass();
    _animController.forward().then((_) => _animController.reverse());
  }

  @override
  Widget build(BuildContext context) {
    final waterProvider = context.watch<WaterProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Water Tracker 💧'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // Circular progress indicator
            SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background circle
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CustomPaint(
                      painter: _WaterProgressPainter(
                        progress: waterProvider.progress,
                        color: AppColors.skyBlue,
                      ),
                    ),
                  ),
                  // Center content
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: _scaleAnimation,
                        child: const Icon(
                          Icons.local_drink_rounded,
                          size: 40,
                          color: AppColors.skyBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${waterProvider.glassesConsumed}',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          color: AppColors.skyBlue,
                          height: 1,
                        ),
                      ),
                      Text(
                        waterProvider.glassesConsumed == 1 ? 'glass' : 'glasses',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      Text(
                        'of ${waterProvider.goalGlasses}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Status message
            GlowCard(
              backgroundColor: waterProvider.goalMet
                  ? (Theme.of(context).brightness == Brightness.dark
                      ? AppColors.mint.withValues(alpha: 0.12)
                      : AppColors.mintLight)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? AppColors.skyBlue.withValues(alpha: 0.10)
                      : AppColors.skyBlueLight),
              child: Row(
                children: [
                  Text(
                    waterProvider.goalMet ? '🎉' : '💧',
                    style: const TextStyle(fontSize: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      waterProvider.goalMet
                          ? 'Amazing! You reached your daily water goal! Keep it up!'
                          : 'You need ${waterProvider.remainingGlasses} more ${waterProvider.remainingGlasses == 1 ? "glass" : "glasses"} to reach your goal today.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Add water section
            Text(
              'Tap a glass to log your water intake',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),

            // Water glass buttons grid
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: List.generate(waterProvider.goalGlasses.clamp(6, 12), (index) {
                final isFilled = index < waterProvider.glassesConsumed;
                return GestureDetector(
                  onTap: _addWater,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 64,
                    height: 80,
                    decoration: BoxDecoration(
                      color: isFilled
                          ? AppColors.skyBlue
                          : AppColors.skyBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isFilled
                            ? AppColors.skyBlue
                            : AppColors.skyBlue.withValues(alpha: 0.3),
                        width: 2,
                      ),
                      boxShadow: isFilled
                          ? [
                              BoxShadow(
                                color: AppColors.skyBlue.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isFilled
                              ? Icons.local_drink_rounded
                              : Icons.local_drink_outlined,
                          color: isFilled ? Colors.white : AppColors.skyBlue,
                          size: 28,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '1 Glass',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: isFilled ? Colors.white : AppColors.skyBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),

            // Action buttons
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
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _addWater,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Glass'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.skyBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Hydration tips
            GlowCard(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.peach.withValues(alpha: 0.08)
                  : AppColors.peachLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '💡 Hydration Tips',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _tipItem(context, 'Start your day with a warm glass of water'),
                  _tipItem(context, 'Keep a water bottle with you always'),
                  _tipItem(context, 'Set hourly reminders to drink'),
                  _tipItem(context, 'Add lemon or cucumber for flavor'),
                  _tipItem(context, 'Drink before you feel thirsty'),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _tipItem(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.peach, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the circular water progress indicator
class _WaterProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  _WaterProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const strokeWidth = 12.0;

    // Background arc
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -pi / 2,
        endAngle: 3 * pi / 2,
        colors: [color.withValues(alpha: 0.5), color],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * pi * progress.clamp(0, 1);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _WaterProgressPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
