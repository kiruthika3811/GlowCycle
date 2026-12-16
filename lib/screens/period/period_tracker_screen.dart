import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/health_data.dart';
import '../../providers/locale_provider.dart';
import '../../providers/period_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Period & Menstrual Cycle Tracker with interactive calendar,
/// start & end dates, symptoms (cramps, mood changes, acne, bloating),
/// irregular cycle handling, and uncertain fertile/ovulation estimation.
class PeriodTrackerScreen extends StatefulWidget {
  final bool embeddedInTab;

  const PeriodTrackerScreen({super.key, this.embeddedInTab = false});

  @override
  State<PeriodTrackerScreen> createState() => _PeriodTrackerScreenState();
}

class _PeriodTrackerScreenState extends State<PeriodTrackerScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final periodProvider = context.watch<PeriodProvider>();
    final dateFormat = DateFormat('MMM dd, yyyy');
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('cycle_tracker')} 🌸'),
        automaticallyImplyLeading: !widget.embeddedInTab,
        leading: widget.embeddedInTab
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPeriodDialog(context),
        backgroundColor: AppColors.pink,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          l10n.t('log_period'),
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            GlowCard(
              gradient: AppColors.pinkGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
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
                              periodProvider.isIrregular
                                  ? 'Cycle Status (Irregular Pattern)'
                                  : 'Cycle Status',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              periodProvider.currentCycleDay != null
                                  ? 'Day ${periodProvider.currentCycleDay}'
                                  : 'Not logged yet',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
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
            const SizedBox(height: 16),

            // Irregular cycle warning OR fertile window card
            if (periodProvider.isIrregular && periodProvider.entries.isNotEmpty)
              GlowCard(
                backgroundColor: AppColors.peachLight.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.14
                        : 1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: Colors.deepOrange, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.t('irregular_notice'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurface.withValues(alpha: 0.8),
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (periodProvider.estimatedFertileWindow != null) ...[
              GlowCard(
                backgroundColor: AppColors.lavenderLight.withValues(
                    alpha: Theme.of(context).brightness == Brightness.dark
                        ? 0.14
                        : 0.65),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.spa_rounded,
                            color: AppColors.lavenderDark, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          l10n.t('fertile_window'),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${DateFormat('MMM d').format(periodProvider.estimatedFertileWindow![0])} – ${DateFormat('MMM d').format(periodProvider.estimatedFertileWindow![1])} '
                      '(Ovulation ~${DateFormat('MMM d').format(periodProvider.estimatedOvulationDate!)})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.lavenderDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.t('fertile_disclaimer'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Monthly Calendar View
            SectionHeader(
              title: l10n.t('period_calendar'),
              icon: Icons.calendar_today_rounded,
            ),
            _buildCalendarCard(context, periodProvider),
            const SizedBox(height: 18),

            // Summary Tiles
            if (periodProvider.entries.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: _InfoTile(
                      title: 'Avg Cycle',
                      value: '${periodProvider.averageCycleLength} days',
                      icon: Icons.loop_rounded,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _InfoTile(
                      title: periodProvider.isIrregular
                          ? 'Est. Range'
                          : 'Next Period',
                      value: periodProvider.isIrregular &&
                              periodProvider.predictedPeriodWindow != null
                          ? '${DateFormat('MMM d').format(periodProvider.predictedPeriodWindow![0])}–${DateFormat('d').format(periodProvider.predictedPeriodWindow![1])}'
                          : (periodProvider.predictedNextPeriod != null
                              ? DateFormat('MMM dd')
                                  .format(periodProvider.predictedNextPeriod!)
                              : '-'),
                      icon: Icons.event_rounded,
                      color: AppColors.pink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],

            // History list
            const SectionHeader(
              title: 'Period History',
              icon: Icons.history_rounded,
            ),
            if (periodProvider.entries.isEmpty)
              GlowCard(
                child: Column(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: AppColors.pink, size: 42),
                    const SizedBox(height: 10),
                    const Text(
                      'No periods logged yet',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap "Log Period" to record start/end dates and symptoms.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: cs.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...periodProvider.entries.asMap().entries.map((mapEntry) {
                final idx = mapEntry.key;
                final e = mapEntry.value;
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.pink.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.water_drop_rounded,
                                color: AppColors.pink, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${dateFormat.format(e.startDate)} → ${DateFormat('MMM dd').format(e.effectiveEndDate)}',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${e.periodDurationDays} days • Flow: ${[
                                    'Light',
                                    'Medium',
                                    'Heavy'
                                  ][(e.flowIntensity - 1).clamp(0, 2)]}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: AppColors.coral, size: 20),
                            onPressed: () => periodProvider.removeEntry(idx),
                          ),
                        ],
                      ),
                      if (e.symptomTags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: e.symptomTags
                              .map((s) => Chip(
                                    label: Text(s,
                                        style: const TextStyle(fontSize: 11)),
                                    visualDensity: VisualDensity.compact,
                                    backgroundColor:
                                        AppColors.pink.withValues(alpha: 0.1),
                                    side: BorderSide.none,
                                  ))
                              .toList(),
                        ),
                      ],
                      if (e.mood != null || (e.symptoms ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (e.mood != null) 'Mood: ${e.mood}',
                            if ((e.symptoms ?? '').isNotEmpty)
                              'Notes: ${e.symptoms}',
                          ].join(' • '),
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarCard(
      BuildContext context, PeriodProvider periodProvider) {
    final firstDayOfMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final startWeekday = firstDayOfMonth.weekday % 7; // Sun=0..Sat=6
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();

    return GlowCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => setState(() {
                  _focusedMonth =
                      DateTime(_focusedMonth.year, _focusedMonth.month - 1);
                }),
              ),
              Text(
                DateFormat('MMMM yyyy').format(_focusedMonth),
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => setState(() {
                  _focusedMonth =
                      DateTime(_focusedMonth.year, _focusedMonth.month + 1);
                }),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                .map((d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: startWeekday + daysInMonth,
            itemBuilder: (context, index) {
              if (index < startWeekday) return const SizedBox.shrink();
              final dayNum = index - startWeekday + 1;
              final date =
                  DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
              final isPeriod = periodProvider.isPeriodDay(date);
              final isPredicted =
                  !isPeriod && periodProvider.isPredictedPeriodDay(date);
              final isFertile = !isPeriod &&
                  !isPredicted &&
                  periodProvider.isFertileWindowDay(date);
              final isToday = DateUtils.isSameDay(date, today);

              Color? bg;
              Color textColor = cs.onSurface;
              BoxBorder? border;

              if (isPeriod) {
                bg = AppColors.pink;
                textColor = Colors.white;
              } else if (isPredicted) {
                bg = AppColors.pink.withValues(alpha: 0.16);
                border = Border.all(color: AppColors.pink, width: 1.2);
              } else if (isFertile) {
                bg = AppColors.lavender.withValues(alpha: 0.22);
              }

              if (isToday && border == null) {
                border = Border.all(color: AppColors.lavenderDark, width: 1.8);
              }

              return GestureDetector(
                onTap: () => _showAddPeriodDialog(context, initialStart: date),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    border: border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isPeriod || isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _LegendDot(color: AppColors.pink, label: 'Logged Period'),
              _LegendDot(
                  color: AppColors.pink.withValues(alpha: 0.25),
                  label: periodProvider.isIrregular
                      ? 'Approx. Next'
                      : 'Predicted'),
              if (!periodProvider.isIrregular)
                _LegendDot(
                    color: AppColors.lavender.withValues(alpha: 0.45),
                    label: 'Est. Fertile'),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddPeriodDialog(BuildContext context, {DateTime? initialStart}) {
    DateTime startDate = initialStart ?? DateTime.now();
    DateTime? endDate = startDate.add(const Duration(days: 4));
    int flow = 2;
    final selectedSymptoms = <String>{};
    String? selectedMood;
    final notesController = TextEditingController();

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
                const Text(
                  'Log Menstrual Period 🌸',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: ctx,
                            initialDate: startDate,
                            firstDate: DateTime.now()
                                .subtract(const Duration(days: 365)),
                            lastDate: DateTime.now(),
                          );
                          if (p != null) {
                            setModalState(() {
                              startDate = p;
                              if (endDate != null && endDate!.isBefore(p)) {
                                endDate = p.add(const Duration(days: 4));
                              }
                            });
                          }
                        },
                        icon: const Icon(Icons.date_range_rounded, size: 16),
                        label: Text(
                            'Start: ${DateFormat('MMM d').format(startDate)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final p = await showDatePicker(
                            context: ctx,
                            initialDate: endDate ?? startDate,
                            firstDate: startDate,
                            lastDate:
                                startDate.add(const Duration(days: 15)),
                          );
                          if (p != null) setModalState(() => endDate = p);
                        },
                        icon: const Icon(Icons.event_available_rounded,
                            size: 16),
                        label: Text(endDate != null
                            ? 'End: ${DateFormat('MMM d').format(endDate!)}'
                            : 'End Date'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Flow Intensity',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('Light')),
                    ButtonSegment(value: 2, label: Text('Medium')),
                    ButtonSegment(value: 3, label: Text('Heavy')),
                  ],
                  selected: {flow},
                  onSelectionChanged: (s) =>
                      setModalState(() => flow = s.first),
                ),
                const SizedBox(height: 14),
                const Text('Symptoms',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: MoodOptions.periodSymptoms.map((s) {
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
                const Text('Mood',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: MoodOptions.moods.take(5).map((m) {
                    return ChoiceChip(
                      label: Text(m, style: const TextStyle(fontSize: 12)),
                      selected: selectedMood == m,
                      selectedColor: AppColors.lavenderLight,
                      onSelected: (v) =>
                          setModalState(() => selectedMood = v ? m : null),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Any extra details...',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.pink),
                    onPressed: () async {
                      final prov = context.read<PeriodProvider>();
                      await prov.addEntry(PeriodEntry(
                        startDate: startDate,
                        endDate: endDate,
                        cycleLength: prov.averageCycleLength,
                        flowIntensity: flow,
                        symptomTags: selectedSymptoms.toList(),
                        mood: selectedMood,
                        symptoms: notesController.text.trim().isEmpty
                            ? null
                            : notesController.text.trim(),
                      ));
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Period Log'),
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

class _InfoTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55))),
                Text(value,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
