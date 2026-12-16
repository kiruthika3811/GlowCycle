import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/health_data.dart';
import '../../providers/mood_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Mood & Symptom Tracker with daily logging plus Weekly & Monthly history views.
class MoodTrackerScreen extends StatefulWidget {
  const MoodTrackerScreen({super.key});

  @override
  State<MoodTrackerScreen> createState() => _MoodTrackerScreenState();
}

class _MoodTrackerScreenState extends State<MoodTrackerScreen> {
  bool _showMonthly = false;

  @override
  Widget build(BuildContext context) {
    final moodProvider = context.watch<MoodProvider>();
    final cs = Theme.of(context).colorScheme;
    final days = _showMonthly ? 30 : 7;
    final periodEntries = moodProvider.getEntriesInDays(days);
    final moodFreq = moodProvider.getMoodFrequency(days);
    final symptomFreq = moodProvider.getSymptomFrequency(days);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mood & Symptom Tracker 💜'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMoodLogger(context),
        backgroundColor: AppColors.lavenderDark,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          moodProvider.hasLoggedToday ? 'Update Today' : 'Log Mood',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Support Banner
            GlowCard(
              gradient: AppColors.lavenderGradient,
              child: Row(
                children: [
                  const Text('💕', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      moodProvider.supportMessage,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Colors.white,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Weekly / Monthly Toggle
            Text(
              _showMonthly ? 'Monthly History (30d)' : 'Weekly History (7d)',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Weekly')),
                  ButtonSegment(value: true, label: Text('Monthly')),
                ],
                selected: {_showMonthly},
                onSelectionChanged: (s) =>
                    setState(() => _showMonthly = s.first),
              ),
            ),
            const SizedBox(height: 12),

            // Mood & Symptom Breakdown Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Logs in last $days days: ${periodEntries.length}',
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        'Avg Energy: ${moodProvider.averageEnergy.toStringAsFixed(1)}/5',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.lavenderDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (moodFreq.isNotEmpty) ...[
                    const Text('Mood Frequency',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: moodFreq.entries
                          .map((e) => Chip(
                                label: Text('${e.key} (${e.value})',
                                    style: const TextStyle(fontSize: 11.5)),
                                backgroundColor:
                                    AppColors.lavender.withValues(alpha: 0.14),
                                side: BorderSide.none,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (symptomFreq.isNotEmpty) ...[
                    const Text('Symptom Frequency',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    ...symptomFreq.entries.take(6).map((e) {
                      final ratio = (e.value /
                              (periodEntries.isEmpty
                                  ? 1
                                  : periodEntries.length))
                          .clamp(0.0, 1.0);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 115,
                              child: Text(e.key,
                                  style: const TextStyle(fontSize: 12)),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 7,
                                  backgroundColor:
                                      AppColors.pink.withValues(alpha: 0.14),
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                      AppColors.pink),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('${e.value}d',
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      );
                    }),
                  ] else
                    Text(
                      'No moods or symptoms recorded in the last $days days yet.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            const SectionHeader(
              title: 'Recent Entries',
              icon: Icons.history_rounded,
            ),
            if (periodEntries.isEmpty)
              GlowCard(
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Tap "Log Mood" below to add your first entry!'),
                  ),
                ),
              )
            else
              ...periodEntries.map((entry) {
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Text(MoodOptions.moodEmoji(entry.mood),
                          style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.mood,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700)),
                                Text(
                                  DateFormat('MMM dd').format(entry.date),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withValues(alpha: 0.5),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Energy: ${entry.energyLevel}/5${entry.symptoms.isNotEmpty ? " • ${entry.symptoms.join(", ")}" : ""}',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                            if ((entry.note ?? '').isNotEmpty)
                              Text(
                                '📝 ${entry.note}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontStyle: FontStyle.italic,
                                  color: cs.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.coral, size: 18),
                        onPressed: () {
                          final idx = moodProvider.entries.indexOf(entry);
                          if (idx >= 0) moodProvider.removeEntry(idx);
                        },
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

  void _showMoodLogger(BuildContext context) {
    final moodProvider = context.read<MoodProvider>();
    String selectedMood = moodProvider.todayEntry?.mood ?? MoodOptions.moods.first;
    int energyLevel = moodProvider.todayEntry?.energyLevel ?? 3;
    final selectedSymptoms =
        Set<String>.from(moodProvider.todayEntry?.symptoms ?? []);
    final noteController =
        TextEditingController(text: moodProvider.todayEntry?.note ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log Mood & Symptoms 💜',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                const Text('How are you feeling?',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MoodOptions.moods.map((m) {
                    return ChoiceChip(
                      label: Text(m, style: const TextStyle(fontSize: 12.5)),
                      selected: selectedMood == m,
                      selectedColor: AppColors.lavenderLight,
                      onSelected: (_) => setModalState(() => selectedMood = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Energy Level',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('$energyLevel / 5',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.lavenderDark)),
                  ],
                ),
                Slider(
                  value: energyLevel.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  activeColor: AppColors.lavenderDark,
                  onChanged: (v) =>
                      setModalState(() => energyLevel = v.round()),
                ),
                const SizedBox(height: 8),
                const Text('Symptoms',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: MoodOptions.symptoms.map((s) {
                    final sel = selectedSymptoms.contains(s);
                    return FilterChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      selected: sel,
                      selectedColor: AppColors.pinkLight,
                      onSelected: (v) => setModalState(() {
                        if (v) {
                          selectedSymptoms.add(s);
                        } else {
                          selectedSymptoms.remove(s);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Journal note (optional)',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      await context.read<MoodProvider>().logMood(MoodEntry(
                            date: DateTime.now(),
                            mood: selectedMood,
                            energyLevel: energyLevel,
                            symptoms: selectedSymptoms.toList(),
                            note: noteController.text.trim().isEmpty
                                ? null
                                : noteController.text.trim(),
                          ));
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Mood Entry'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
