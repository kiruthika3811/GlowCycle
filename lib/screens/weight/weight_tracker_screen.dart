import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../providers/weight_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Weight tracker screen with weekly weight input and line graph.
/// Uses motivational, supportive messaging — no pressure tone.
class WeightTrackerScreen extends StatefulWidget {
  const WeightTrackerScreen({super.key});

  @override
  State<WeightTrackerScreen> createState() => _WeightTrackerScreenState();
}

class _WeightTrackerScreenState extends State<WeightTrackerScreen> {
  final _weightController = TextEditingController();

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  void _addWeight() {
    final weight = double.tryParse(_weightController.text);
    if (weight == null || weight < 25 || weight > 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid weight (25–200 kg)'),
          backgroundColor: AppColors.coral,
        ),
      );
      return;
    }
    context.read<WeightProvider>().addEntry(weight);
    _weightController.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Weight logged! Keep going 💪'),
        backgroundColor: AppColors.lavender,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weightProvider = context.watch<WeightProvider>();
    final recentEntries = weightProvider.getRecentEntries(12);
    final dateFormat = DateFormat('MMM dd');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weight Tracker ⚖️'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Motivational message card
            GlowCard(
              gradient: AppColors.sunsetGradient,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.emoji_emotions_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      weightProvider.motivationalMessage,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Current weight display
            if (weightProvider.currentWeight != null)
              Row(
                children: [
                  Expanded(
                    child: GlowCard(
                      backgroundColor: AppColors.lavenderLight.withValues(alpha: 0.5),
                      child: Column(
                        children: [
                          const Text(
                            'Current',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMedium,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${weightProvider.currentWeight!.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: AppColors.lavenderDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (weightProvider.weeklyChange != null)
                    Expanded(
                      child: GlowCard(
                        backgroundColor: weightProvider.weeklyChange! <= 0
                            ? AppColors.mintLight
                            : AppColors.peachLight,
                        child: Column(
                          children: [
                            const Text(
                              'This Week',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMedium,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  weightProvider.weeklyChange! <= 0
                                      ? Icons.trending_down_rounded
                                      : Icons.trending_up_rounded,
                                  color: weightProvider.weeklyChange! <= 0
                                      ? AppColors.mint
                                      : AppColors.peach,
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${weightProvider.weeklyChange! > 0 ? '+' : ''}${weightProvider.weeklyChange!.toStringAsFixed(1)} kg',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: weightProvider.weeklyChange! <= 0
                                        ? AppColors.mintDark
                                        : AppColors.peach,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 24),

            // Weight chart
            if (recentEntries.length >= 2) ...[
              const SectionHeader(
                title: 'Progress Chart',
                icon: Icons.show_chart_rounded,
              ),
              GlowCard(
                child: SizedBox(
                  height: 220,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 2,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: AppColors.lavender.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                '${value.toInt()}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textLight,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index >= 0 && index < recentEntries.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    dateFormat.format(recentEntries[index].date),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: AppColors.textLight,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: recentEntries
                              .asMap()
                              .entries
                              .map((e) => FlSpot(
                                  e.key.toDouble(), e.value.weight))
                              .toList(),
                          isCurved: true,
                          color: AppColors.lavender,
                          barWidth: 3,
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) =>
                                FlDotCirclePainter(
                              radius: 4,
                              color: AppColors.lavender,
                              strokeWidth: 2,
                              strokeColor: Colors.white,
                            ),
                          ),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                AppColors.lavender.withValues(alpha: 0.2),
                                AppColors.lavender.withValues(alpha: 0.02),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipItems: (spots) {
                            return spots.map((spot) {
                              return LineTooltipItem(
                                '${spot.y.toStringAsFixed(1)} kg',
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Add weight section
            const SectionHeader(
              title: 'Log Your Weight',
              icon: Icons.add_circle_outline_rounded,
            ),
            GlowCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: 'Enter weight in kg',
                            prefixIcon: const Icon(
                              Icons.monitor_weight_outlined,
                              color: AppColors.lavender,
                            ),
                            suffixText: 'kg',
                            suffixStyle: TextStyle(color: AppColors.textLight),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: _addWeight,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16),
                        ),
                        child: const Text('Log'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Weight history list
            if (weightProvider.entries.isNotEmpty) ...[
              const SectionHeader(
                title: 'History',
                icon: Icons.history_rounded,
              ),
              ...weightProvider.entries.reversed.take(10).toList().asMap().entries.map((entry) {
                final w = entry.value;
                final realIndex = weightProvider.entries.length - 1 - entry.key;
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.lavenderLight.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.monitor_weight_rounded,
                          color: AppColors.lavender,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${w.weight.toStringAsFixed(1)} kg',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              dateFormat.format(w.date),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => weightProvider.removeEntry(realIndex),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.textLight,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 24),

            // Supportive message
            GlowCard(
              backgroundColor: AppColors.peachLight,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '💕 Remember',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Weight is just one number and doesn\'t define your worth. '
                    'Focus on how you feel, not just the scale. Small, consistent '
                    'changes lead to lasting results. You\'re doing great! 🌟',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textMedium,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
