import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/health_data.dart';
import '../../providers/mood_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Mood & Symptom Tracker — a supportive daily mood diary
/// with emoji selection, energy level slider, symptom tags,
/// and an optional journal note.
class MoodTrackerScreen extends StatefulWidget {
  const MoodTrackerScreen({super.key});

  @override
  State<MoodTrackerScreen> createState() => _MoodTrackerScreenState();
}

class _MoodTrackerScreenState extends State<MoodTrackerScreen> {
  @override
  void initState() {
    super.initState();
    // Load mood data on first open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MoodProvider>().loadEntries();
    });
  }

  @override
  Widget build(BuildContext context) {
    final moodProvider = context.watch<MoodProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mood Diary 💜'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMoodLogger(context),
        backgroundColor: AppColors.lavender,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          moodProvider.hasLoggedToday ? 'Update Mood' : 'Log Mood',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Support message card
            GlowCard(
              gradient: AppColors.lavenderGradient,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(child: Text('💕', style: TextStyle(fontSize: 24))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      moodProvider.supportMessage,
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

            // Mood insights
            if (moodProvider.entries.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: _InsightCard(
                      title: 'Common Mood',
                      value: moodProvider.mostCommonMood ?? '—',
                      icon: Icons.mood_rounded,
                      color: AppColors.lavender,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InsightCard(
                      title: 'Avg Energy',
                      value: '${moodProvider.averageEnergy.toStringAsFixed(1)} / 5',
                      icon: Icons.bolt_rounded,
                      color: AppColors.peach,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Top symptoms
              if (moodProvider.topSymptoms.isNotEmpty) ...[
                GlowCard(
                  backgroundColor: AppColors.pinkLight.withValues(alpha: 0.5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📊 Common Symptoms',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: moodProvider.topSymptoms.map((s) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.pink.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s,
                            style: const TextStyle(fontSize: 12, color: AppColors.pink, fontWeight: FontWeight.w500),
                          ),
                        )).toList(),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
            ],

            // Mood history
            const SectionHeader(
              title: 'Recent Entries',
              icon: Icons.history_rounded,
            ),

            if (moodProvider.entries.isEmpty)
              GlowCard(
                backgroundColor: AppColors.lavenderLight,
                child: Column(
                  children: [
                    const Icon(Icons.mood_rounded, color: AppColors.lavender, size: 48),
                    const SizedBox(height: 12),
                    const Text(
                      'No moods logged yet',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap "Log Mood" to start tracking how you feel. It helps you understand patterns!',
                      style: TextStyle(fontSize: 13, color: AppColors.textMedium),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...moodProvider.getRecentEntries(10).map((entry) => _MoodHistoryCard(
                entry: entry,
                onDelete: () {
                  final index = moodProvider.entries.indexOf(entry);
                  if (index >= 0) moodProvider.removeEntry(index);
                },
              )),

            const SizedBox(height: 80), // FAB space
          ],
        ),
      ),
    );
  }

  void _showMoodLogger(BuildContext context) {
    final moodProvider = context.read<MoodProvider>();
    String selectedMood = moodProvider.todayEntry?.mood ?? '';
    int energyLevel = moodProvider.todayEntry?.energyLevel ?? 3;
    Set<String> selectedSymptoms = Set.from(moodProvider.todayEntry?.symptoms ?? []);
    final noteController = TextEditingController(text: moodProvider.todayEntry?.note ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'How are you feeling? 💜',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Mood selection
                        const Text(
                          'Mood',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: MoodOptions.moods.map((mood) => GlowChip(
                            label: mood,
                            color: AppColors.lavender,
                            isSelected: selectedMood == mood,
                            onTap: () => setModalState(() => selectedMood = selectedMood == mood ? '' : mood),
                          )).toList(),
                        ),
                        const SizedBox(height: 24),

                        // Energy level
                        const Text(
                          'Energy Level',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Text('😴', style: TextStyle(fontSize: 20)),
                            Expanded(
                              child: Slider(
                                value: energyLevel.toDouble(),
                                min: 1,
                                max: 5,
                                divisions: 4,
                                activeColor: AppColors.lavender,
                                label: _energyLabel(energyLevel),
                                onChanged: (v) => setModalState(() => energyLevel = v.round()),
                              ),
                            ),
                            const Text('⚡', style: TextStyle(fontSize: 20)),
                          ],
                        ),
                        Center(
                          child: Text(
                            _energyLabel(energyLevel),
                            style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Symptoms
                        const Text(
                          'Symptoms (select any)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: MoodOptions.symptoms.map((symptom) {
                            final isSelected = selectedSymptoms.contains(symptom);
                            return GlowChip(
                              label: symptom,
                              color: AppColors.pink,
                              isSelected: isSelected,
                              onTap: () {
                                setModalState(() {
                                  if (isSelected) {
                                    selectedSymptoms.remove(symptom);
                                  } else {
                                    selectedSymptoms.add(symptom);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 24),

                        // Note
                        const Text(
                          'Journal Note (optional)',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: noteController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: 'How was your day? Any thoughts to share...',
                            hintStyle: TextStyle(color: AppColors.textLight),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppColors.lavender.withValues(alpha: 0.3)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Save button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: selectedMood.isEmpty
                                ? null
                                : () {
                                    final entry = MoodEntry(
                                      date: DateTime.now(),
                                      mood: selectedMood,
                                      energyLevel: energyLevel,
                                      symptoms: selectedSymptoms.toList(),
                                      note: noteController.text.isNotEmpty ? noteController.text : null,
                                    );
                                    context.read<MoodProvider>().logMood(entry);
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Mood logged! 💜'),
                                        backgroundColor: AppColors.lavender,
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.lavender,
                              disabledBackgroundColor: AppColors.lavender.withValues(alpha: 0.3),
                            ),
                            child: const Text('Save Mood 💜', style: TextStyle(fontSize: 16)),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _energyLabel(int level) {
    switch (level) {
      case 1: return 'Very Low';
      case 2: return 'Low';
      case 3: return 'Moderate';
      case 4: return 'High';
      case 5: return 'Super High!';
      default: return 'Moderate';
    }
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InsightCard({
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
          Text(title, style: TextStyle(fontSize: 12, color: AppColors.textMedium, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _MoodHistoryCard extends StatelessWidget {
  final MoodEntry entry;
  final VoidCallback onDelete;

  const _MoodHistoryCard({required this.entry, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    return GlowCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.lavender.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                MoodOptions.moodEmoji(entry.mood),
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      entry.mood,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                    const Spacer(),
                    Text(
                      dateFormat.format(entry.date),
                      style: TextStyle(fontSize: 11, color: AppColors.textLight),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Energy: ${'⚡' * entry.energyLevel}${'・' * (5 - entry.energyLevel)}',
                  style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                ),
                if (entry.symptoms.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      entry.symptoms.join(', '),
                      style: TextStyle(fontSize: 11, color: AppColors.textLight),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                if (entry.note != null && entry.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '📝 ${entry.note}',
                      style: TextStyle(fontSize: 11, color: AppColors.textLight, fontStyle: FontStyle.italic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textLight, size: 18),
          ),
        ],
      ),
    );
  }
}
