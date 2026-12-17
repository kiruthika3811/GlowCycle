import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/coach_provider.dart';
import '../../providers/locale_provider.dart';
import '../../services/recovery_coach_service.dart';
import '../../widgets/shared_widgets.dart';

/// AI Daily Problem Solver – Smart Recovery Coach.
/// Helps users recover from missed workouts, junk food, low water, poor sleep,
/// or period pain without guilt, blame, or unrealistic expectations.
class RecoveryCoachScreen extends StatefulWidget {
  const RecoveryCoachScreen({super.key});

  @override
  State<RecoveryCoachScreen> createState() => _RecoveryCoachScreenState();
}

class _RecoveryCoachScreenState extends State<RecoveryCoachScreen> {
  final _problemCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  RecoveryPlan? _latestPlan;

  static const List<Map<String, String>> _situations = [
    {
      'title': "Today I couldn't exercise.",
      'emoji': '🏃‍♀️',
    },
    {
      'title': 'Today I ate too much junk food.',
      'emoji': '🍕',
    },
    {
      'title': 'I forgot to drink water today.',
      'emoji': '💧',
    },
    {
      'title': 'I slept very late yesterday.',
      'emoji': '🌙',
    },
    {
      'title': 'I have period pain and cannot do my workout.',
      'emoji': '🌸',
    },
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && arg.isNotEmpty && _problemCtrl.text.isEmpty) {
      _problemCtrl.text = "I couldn't complete: $arg";
    }
  }

  @override
  void dispose() {
    _problemCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate([String? preset]) async {
    final text = (preset ?? _problemCtrl.text).trim();
    if (text.isEmpty) return;
    final localeProv = context.read<LocaleProvider>();
    final resolvedLang = localeProv.resolveAiLanguage(userMessage: text);
    final plan = await context.read<CoachProvider>().createRecoveryPlan(
          userInput: text,
          reason: _reasonCtrl.text.trim().isEmpty
              ? null
              : _reasonCtrl.text.trim(),
          languageCode: resolvedLang,
        );
    if (!mounted) return;
    setState(() {
      _latestPlan = plan;
      if (preset == null) _problemCtrl.clear();
      _reasonCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final coach = context.watch<CoachProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Recovery Coach 💜'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlowCard(
              gradient: AppColors.lavenderGradient,
              child: const Row(
                children: [
                  Text('🤗', style: TextStyle(fontSize: 30)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Missed a routine or had an off day? Tell me what happened — zero guilt, only practical, gentle next steps.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            const Text('Common Situations (tap one):',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _situations.map((s) {
                return ActionChip(
                  avatar: Text(s['emoji']!),
                  label:
                      Text(s['title']!, style: const TextStyle(fontSize: 12)),
                  onPressed: () => _generate(s['title']),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _problemCtrl,
                    decoration: const InputDecoration(
                      labelText: 'What did you struggle with today?',
                      hintText: 'e.g., I felt too tired to walk today',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reason (optional)',
                      hintText: 'e.g., busy classes, cramps, headache',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lavenderDark,
                      ),
                      onPressed: () => _generate(),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Create Gentle Recovery Plan'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_latestPlan != null) _buildPlanCard(context, _latestPlan!, coach),

            if (coach.recoveryPlans.isNotEmpty) ...[
              const SizedBox(height: 12),
              const SectionHeader(
                title: 'Today\'s Recovery Mini-Goals',
                icon: Icons.checklist_rounded,
              ),
              ...coach.recoveryPlans.map((p) => GlowCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: p.completed,
                      activeColor: AppColors.mintDark,
                      onChanged: (_) => coach.toggleRecoveryGoalDone(p.id),
                      title: Text(p.smallerGoal,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        '${p.missedActivity}${p.reason != null ? " (${p.reason})" : ""}',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(
      BuildContext context, RecoveryPlan plan, CoachProvider coach) {
    return GlowCard(
      backgroundColor: AppColors.pinkLight.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.14 : 0.75,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💜 Recovery Plan: ${plan.missedActivity}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(plan.reassuringMessage,
              style: const TextStyle(fontSize: 13, height: 1.45)),
          const SizedBox(height: 8),
          Text('✨ Practical Alternative: ${plan.practicalAlternative}',
              style: const TextStyle(fontSize: 12.5, height: 1.4)),
          const SizedBox(height: 6),
          Text('🎯 ${plan.smallerGoal}',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lavenderDark)),
          const SizedBox(height: 6),
          Text('📋 ${plan.updatedRoutineTip}',
              style: const TextStyle(fontSize: 12, height: 1.4)),
          if (plan.needsMedicalCaution) ...[
            const SizedBox(height: 8),
            const Text(
              '🩺 Seek medical advice if pain is severe, sudden, or unusual.',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.coral),
            ),
          ],
        ],
      ),
    );
  }
}
