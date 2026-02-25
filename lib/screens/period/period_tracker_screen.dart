import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/health_data.dart';
import '../../providers/period_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Period tracker screen for logging menstrual cycles,
/// predicting next periods, and adding symptom notes.
class PeriodTrackerScreen extends StatelessWidget {
  const PeriodTrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final periodProvider = context.watch<PeriodProvider>();
    final dateFormat = DateFormat('MMM dd, yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Period Tracker 🌸'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPeriodDialog(context),
        backgroundColor: AppColors.pink,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Log Period',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status card
            GlowCard(
              gradient: AppColors.pinkGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.calendar_month_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cycle Status',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              periodProvider.daysUntilNext != null
                                  ? '${periodProvider.daysUntilNext! > 0 ? periodProvider.daysUntilNext : 0} days'
                                  : 'Not set',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            if (periodProvider.daysUntilNext != null)
                              const Text(
                                'until next period',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Friendly message
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Text('💬', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            periodProvider.statusMessage,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Cycle info cards
            if (periodProvider.entries.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      title: 'Avg Cycle',
                      value: '${periodProvider.averageCycleLength} days',
                      icon: Icons.loop_rounded,
                      color: AppColors.lavender,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoCard(
                      title: 'Next Period',
                      value: periodProvider.predictedNextPeriod != null
                          ? dateFormat.format(periodProvider.predictedNextPeriod!)
                          : '-',
                      icon: Icons.event_rounded,
                      color: AppColors.pink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      title: 'Last Period',
                      value: dateFormat.format(periodProvider.latestEntry!.startDate),
                      icon: Icons.history_rounded,
                      color: AppColors.mint,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoCard(
                      title: 'Total Logs',
                      value: '${periodProvider.entries.length}',
                      icon: Icons.format_list_numbered_rounded,
                      color: AppColors.peach,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],

            // Period history
            const SectionHeader(
              title: 'Period History',
              icon: Icons.history_rounded,
            ),

            if (periodProvider.entries.isEmpty)
              GlowCard(
                backgroundColor: AppColors.pinkLight,
                child: Column(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: AppColors.pink,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No periods logged yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap the "Log Period" button to add your last period date.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMedium,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...periodProvider.entries.asMap().entries.map((entry) {
                final period = entry.value;
                final index = entry.key;
                return _PeriodHistoryCard(
                  entry: period,
                  dateFormat: dateFormat,
                  onDelete: () => periodProvider.removeEntry(index),
                );
              }),

            const SizedBox(height: 80), // Space for FAB
          ],
        ),
      ),
    );
  }

  void _showAddPeriodDialog(BuildContext context) {
    DateTime selectedDate = DateTime.now();
    int cycleLength = 28;
    String symptoms = '';
    String mood = '';

    final moods = ['😊 Happy', '😐 Normal', '😢 Sad', '😤 Irritable', '😴 Tired', '🤢 Nauseous'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.75,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textLight.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Log Period 🌸',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Date picker
                  const Text(
                    'Period Start Date',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GlowCard(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: Theme.of(context).colorScheme.copyWith(
                                primary: AppColors.pink,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (date != null) {
                        setModalState(() => selectedDate = date);
                      }
                    },
                    backgroundColor: AppColors.pinkLight,
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            color: AppColors.pink, size: 22),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('MMMM dd, yyyy').format(selectedDate),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.edit_rounded,
                            color: AppColors.pink, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Cycle length
                  const Text(
                    'Usual Cycle Length (days)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (cycleLength > 20) {
                            setModalState(() => cycleLength--);
                          }
                        },
                        icon: const Icon(Icons.remove_circle_outline_rounded,
                            color: AppColors.lavender),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$cycleLength days',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (cycleLength < 45) {
                            setModalState(() => cycleLength++);
                          }
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            color: AppColors.lavender),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Mood
                  const Text(
                    'How are you feeling? (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: moods.map((m) => GlowChip(
                          label: m,
                          color: AppColors.lavender,
                          isSelected: mood == m,
                          onTap: () => setModalState(() => mood = mood == m ? '' : m),
                        )).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Symptoms note
                  const Text(
                    'Symptoms / Notes (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    maxLines: 3,
                    onChanged: (value) => symptoms = value,
                    decoration: InputDecoration(
                      hintText: 'e.g., cramps, headache, bloating...',
                      hintStyle: TextStyle(color: AppColors.textLight),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                            color: AppColors.lavender.withValues(alpha: 0.3)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        final entry = PeriodEntry(
                          startDate: selectedDate,
                          cycleLength: cycleLength,
                          symptoms: symptoms.isNotEmpty ? symptoms : null,
                          mood: mood.isNotEmpty ? mood : null,
                        );
                        context.read<PeriodProvider>().addEntry(entry);
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Period logged! 🌸'),
                            backgroundColor: AppColors.pink,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.pink,
                      ),
                      child: const Text('Save Entry 🌸',
                          style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Info card widget for cycle statistics
class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      backgroundColor: color.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textMedium,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Card widget for period history entries
class _PeriodHistoryCard extends StatelessWidget {
  final PeriodEntry entry;
  final DateFormat dateFormat;
  final VoidCallback onDelete;

  const _PeriodHistoryCard({
    required this.entry,
    required this.dateFormat,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.pinkLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              color: AppColors.pink,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateFormat.format(entry.startDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cycle: ${entry.cycleLength} days',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                  ),
                ),
                if (entry.mood != null && entry.mood!.isNotEmpty)
                  Text(
                    entry.mood!,
                    style: TextStyle(fontSize: 12, color: AppColors.textLight),
                  ),
                if (entry.symptoms != null && entry.symptoms!.isNotEmpty)
                  Text(
                    entry.symptoms!,
                    style: TextStyle(fontSize: 12, color: AppColors.textLight),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.textLight, size: 20),
          ),
        ],
      ),
    );
  }
}
