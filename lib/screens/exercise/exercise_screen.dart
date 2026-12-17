import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_constants.dart';
import '../../data/exercise_data.dart';
import '../../providers/locale_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Exercise & Yoga Planner: adapts to user's activity level, health concerns,
/// and current menstrual status, with workout completion & walking reminders.
class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({super.key});

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<UserProvider>().profile;
    final period = context.watch<PeriodProvider>();
    final wellness = context.watch<WellnessProvider>();
    final notif = context.watch<NotificationProvider>();
    final lang = context.watch<LocaleProvider>().resolveAiLanguage();
    final onPeriod = period.isCurrentlyOnPeriod;
    final walkReminder = notif.reminders.firstWhere(
      (r) => r.key == 'walk',
      orElse: () => notif.reminders.first,
    );
    final walkDone = wellness.isWorkoutDoneToday('20-Min Daily Walk');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercise & Yoga 🧘'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.lavenderDark,
          unselectedLabelColor: AppColors.textLight,
          indicatorColor: AppColors.lavenderDark,
          tabs: const [
            Tab(text: 'Routines'),
            Tab(text: 'Yoga'),
            Tab(text: 'Exercises'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Adaptive status & walking check-in header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              children: [
                if (onPeriod)
                  GlowCard(
                    backgroundColor: AppColors.pinkLight.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.14
                          : 1,
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Text('🌸', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            lang == 'ta'
                                ? 'மாதவிடாய் மென்மையான முறை: ஓய்வு, எளிய யோகா மற்றும் மெதுவான நடைக்கு முன்னுரிமை.'
                                : (lang == 'tanglish'
                                    ? 'Period-Safe Mode: Relaxing yoga, stretching, and slow walk pannunga — force panna vendam.'
                                    : 'Period-Safe Gentle Mode: Prioritizing relaxing yoga, stretches, and light walking during menstruation.'),
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  GlowCard(
                    backgroundColor: AppColors.lavenderLight.withValues(
                      alpha: Theme.of(context).brightness == Brightness.dark
                          ? 0.14
                          : 0.6,
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Text('💪', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            lang == 'ta'
                                ? '${profile?.activityLevel ?? "Low"} செயல்பாடு • இன்று ${wellness.todayWorkouts.length} உடற்பயிற்சி முடிந்தது'
                                : (lang == 'tanglish'
                                    ? 'Unga ${profile?.activityLevel ?? "Low"} activity ku suited • Innaiku ${wellness.todayWorkouts.length} workout mudinjathu'
                                    : 'Adapted for ${profile?.activityLevel ?? "Low"} activity • ${wellness.todayWorkouts.length} completed today (${wellness.weeklyWorkoutCount} this week)'),
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                GlowCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      const Text('🚶‍♀️', style: TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Daily Walk & Reminder',
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              walkReminder.enabled
                                  ? 'Reminder on at ${walkReminder.time.format(context)}'
                                  : 'Enable walking reminder',
                              style: const TextStyle(
                                  fontSize: 11.5, color: AppColors.textLight),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: walkReminder.enabled,
                        onChanged: (v) =>
                            notif.updateReminder('walk', enabled: v),
                      ),
                      IconButton(
                        icon: Icon(
                          walkDone
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: walkDone
                              ? AppColors.mintDark
                              : AppColors.lavenderDark,
                        ),
                        tooltip: 'Mark 20-min walk done',
                        onPressed: () => wellness.toggleWorkout(
                          title: '20-Min Daily Walk',
                          category: 'walk',
                          durationMinutes: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRoutinesTab(context, onPeriod, wellness),
                _buildItemsTab(context, ExerciseData.yogaPoses, 'yoga',
                    onPeriod, wellness),
                _buildItemsTab(context, ExerciseData.lightExercises, 'exercise',
                    onPeriod, wellness),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutinesTab(
      BuildContext context, bool onPeriod, WellnessProvider wellness) {
    final routines = List<WorkoutRoutine>.from(ExerciseData.quickRoutines);
    if (onPeriod) {
      routines.sort((a, b) =>
          (b.isPeriodSafe ? 1 : 0).compareTo(a.isPeriodSafe ? 1 : 0));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: routines.length,
      itemBuilder: (context, index) {
        final routine = routines[index];
        final done = wellness.isWorkoutDoneToday(routine.name);
        return GlowCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppColors.lavenderGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.play_arrow_rounded,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(routine.name,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        Text(
                          '${routine.duration}${routine.isPeriodSafe ? " • Period-Safe 🌸" : ""}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textLight),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      done
                          ? Icons.check_circle_rounded
                          : Icons.check_circle_outline_rounded,
                      color: done ? AppColors.mintDark : AppColors.textLight,
                      size: 28,
                    ),
                    onPressed: () => wellness.toggleWorkout(
                      title: routine.name,
                      category: 'routine',
                      durationMinutes: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(routine.description,
                  style: const TextStyle(fontSize: 12.5, height: 1.4)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _launchVideo(context, routine.videoUrl),
                      icon: const Icon(Icons.ondemand_video_rounded, size: 18),
                      label: const Text('Watch Guide'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: done
                            ? AppColors.mintDark
                            : AppColors.lavenderDark,
                      ),
                      onPressed: () => wellness.toggleWorkout(
                        title: routine.name,
                        category: 'routine',
                        durationMinutes: 15,
                      ),
                      icon: Icon(
                          done ? Icons.done_all_rounded : Icons.check_rounded,
                          size: 18),
                      label: Text(done ? 'Completed' : 'Mark Done'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItemsTab(
    BuildContext context,
    List<ExerciseItem> source,
    String category,
    bool onPeriod,
    WellnessProvider wellness,
  ) {
    final items = List<ExerciseItem>.from(source);
    if (onPeriod) {
      items.sort((a, b) =>
          (b.isPeriodSafe ? 1 : 0).compareTo(a.isPeriodSafe ? 1 : 0));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final done = wellness.isWorkoutDoneToday(item.name);
        return GlowCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: Text(item.icon, style: const TextStyle(fontSize: 26)),
            title: Text(item.name,
                style: const TextStyle(
                    fontSize: 14.5, fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${item.duration} • ${item.difficulty}${item.isPeriodSafe ? " • Period-Safe 🌸" : ""}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: IconButton(
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                color: done ? AppColors.mintDark : AppColors.textLight,
              ),
              onPressed: () => wellness.toggleWorkout(
                title: item.name,
                category: category,
                durationMinutes: 10,
              ),
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.description,
                        style: const TextStyle(fontSize: 12.5, height: 1.45)),
                    const SizedBox(height: 8),
                    ...item.steps.asMap().entries.map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('${s.key + 1}. ${s.value}',
                              style: const TextStyle(fontSize: 12)),
                        )),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => _launchVideo(context, item.videoUrl),
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: const Text('Video Guide'),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: done
                                ? AppColors.mintDark
                                : AppColors.lavenderDark,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                          ),
                          onPressed: () => wellness.toggleWorkout(
                            title: item.name,
                            category: category,
                            durationMinutes: 10,
                          ),
                          child: Text(done ? 'Completed ✓' : 'Complete'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _launchVideo(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open video link.')),
      );
    }
  }
}
