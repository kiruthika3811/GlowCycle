import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/food_scan_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/mood_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/step_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/weight_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../services/report_service.dart';
import '../../widgets/shared_widgets.dart';

/// Tab 5: Profile & Settings — Edit Profile, Smart Notification System
/// with custom timings & personal reminders, Tamil/English language toggle,
/// Dark/Light mode, Privacy PIN lock, Health Report export, Logout & Deletion.
class SettingsScreen extends StatelessWidget {
  final bool embeddedInTab;

  const SettingsScreen({super.key, this.embeddedInTab = false});

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final userProv = context.watch<UserProvider>();
    final notifProv = context.watch<NotificationProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final profile = userProv.profile;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('profile_settings')} ⚙️'),
        automaticallyImplyLeading: !embeddedInTab,
        leading: embeddedInTab
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Summary Card
            if (profile != null)
              GlowCard(
                gradient: AppColors.sunsetGradient,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      child: Text(
                        profile.name.isNotEmpty
                            ? profile.name[0].toUpperCase()
                            : 'G',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Age ${profile.age} • ${profile.normalizedDiet} • ${profile.activityLevel} activity',
                            style: const TextStyle(
                                fontSize: 12.5, color: Colors.white70),
                          ),
                          if (profile.height != null && profile.weight != null)
                            Text(
                              '${profile.height!.toStringAsFixed(0)} cm • ${profile.weight!.toStringAsFixed(1)} kg (BMI ${profile.bmi!.toStringAsFixed(1)})',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.white70),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),

            // Edit Profile & Download Report row
            Row(
              children: [
                Expanded(
                  child: GlowCard(
                    onTap: () => Navigator.pushNamed(context, '/profile-setup'),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Icon(Icons.edit_rounded,
                            color: AppColors.lavenderDark),
                        const SizedBox(height: 6),
                        Text(
                          l10n.t('edit_profile'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlowCard(
                    onTap: () => _exportReport(context),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Icon(Icons.download_rounded,
                            color: AppColors.mintDark),
                        const SizedBox(height: 6),
                        Text(
                          l10n.t('export_report'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Smart Notification System
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: SectionHeader(
                    title: l10n.t('smart_notifications'),
                    icon: Icons.notifications_active_outlined,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await notifProv.sendTestNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test notification sent! 🔔'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Test'),
                ),
              ],
            ),
            GlowCard(
              child: Column(
                children: [
                  // Water interval notification
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Text('💧', style: TextStyle(fontSize: 22)),
                    title: const Text('Water Intake Reminders',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        'Every ${notifProv.waterIntervalHours} hour(s)'),
                    trailing: Switch(
                      value: notifProv.waterEnabled,
                      onChanged: (v) =>
                          notifProv.setWaterReminder(enabled: v),
                    ),
                  ),
                  if (notifProv.waterEnabled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 8,
                        children: [1, 2, 3, 4].map((h) {
                          return ChoiceChip(
                            label: Text('${h}h'),
                            selected: notifProv.waterIntervalHours == h,
                            onSelected: (_) =>
                                notifProv.setWaterReminder(intervalHours: h),
                          );
                        }).toList(),
                      ),
                    ),
                  const Divider(height: 1),
                  ...notifProv.reminders.map((r) => Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Text(r.emoji,
                                style: const TextStyle(fontSize: 20)),
                            title: Text(r.title,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600)),
                            subtitle: InkWell(
                              onTap: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: r.time,
                                );
                                if (picked != null) {
                                  await notifProv.updateReminder(r.key,
                                      time: picked);
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.access_time_rounded,
                                      size: 13, color: AppColors.lavenderDark),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${r.time.format(context)} (tap to change)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.lavenderDark,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: Switch(
                              value: r.enabled,
                              onChanged: (v) =>
                                  notifProv.updateReminder(r.key, enabled: v),
                            ),
                          ),
                          const Divider(height: 1),
                        ],
                      )),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Personal Reminders
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: SectionHeader(
                    title: l10n.t('personal_reminders'),
                    icon: Icons.alarm_add_rounded,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _showAddPersonalReminder(context, notifProv),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            GlowCard(
              child: notifProv.personalReminders.isEmpty
                  ? const Text(
                      'Add your own custom reminders (e.g., iron supplement, evening walk, journal).',
                      style:
                          TextStyle(fontSize: 12.5, color: AppColors.textLight),
                    )
                  : Column(
                      children: notifProv.personalReminders
                          .asMap()
                          .entries
                          .map((entry) {
                        final i = entry.key;
                        final r = entry.value;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.alarm_rounded,
                              color: AppColors.pink),
                          title: Text(r.title,
                              style: const TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w600)),
                          subtitle: Text(r.time.format(context)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: r.enabled,
                                onChanged: (v) =>
                                    notifProv.togglePersonalReminder(i, v),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppColors.coral, size: 18),
                                onPressed: () =>
                                    notifProv.removePersonalReminder(i),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: 18),

            // Language (English & Tamil)
            SectionHeader(
              title: l10n.t('language'),
              icon: Icons.translate_rounded,
            ),
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'App Interface Language',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('English')),
                          selected: !l10n.isTamil,
                          selectedColor: AppColors.lavenderLight,
                          onSelected: (_) => l10n.setLanguage('en'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('தமிழ் (Tamil)')),
                          selected: l10n.isTamil,
                          selectedColor: AppColors.pinkLight,
                          onSelected: (_) => l10n.setLanguage('ta'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'AI Assistant & Guidance Language',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Auto matches how you write; or pick a preferred language anytime.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: const [
                      ('auto', 'Auto (Match Me)'),
                      ('en', 'English'),
                      ('ta', 'தமிழ் (Tamil)'),
                      ('tanglish', 'Tanglish'),
                    ].map((opt) {
                      return ChoiceChip(
                        label: Text(opt.$2, style: const TextStyle(fontSize: 12)),
                        selected: l10n.aiPreferredLanguage == opt.$1,
                        selectedColor: AppColors.lavenderLight,
                        onSelected: (_) =>
                            l10n.setAiPreferredLanguage(opt.$1),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Appearance (Light / System / Dark)
            SectionHeader(
              title: l10n.t('appearance'),
              icon: Icons.palette_outlined,
            ),
            GlowCard(
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded),
                      label: Text('Light')),
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded),
                      label: Text('System')),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded),
                      label: Text('Dark')),
                ],
                selected: {themeProv.themeMode},
                onSelectionChanged: (s) => themeProv.setThemeMode(s.first),
              ),
            ),
            const SizedBox(height: 18),

            // Privacy & Security
            SectionHeader(
              title: l10n.t('privacy_security'),
              icon: Icons.security_rounded,
            ),
            GlowCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pin_outlined,
                        color: AppColors.lavenderDark),
                    title: Text(userProv.hasAppPin
                        ? 'App Privacy PIN is Enabled'
                        : 'Set 4-Digit App Lock PIN'),
                    subtitle: const Text(
                        'Protect sensitive cycle & health records when opening the app'),
                    trailing: TextButton(
                      onPressed: () => _showPinDialog(context, userProv),
                      child: Text(userProv.hasAppPin ? 'Change / Off' : 'Set PIN'),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout_rounded,
                        color: AppColors.lavenderDark),
                    title: Text(l10n.t('logout')),
                    subtitle: Text(
                      'Signed in as ${userProv.account?.identifier ?? "local user"}',
                      style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.6)),
                    ),
                    onTap: () async {
                      await userProv.logout();
                      if (context.mounted) {
                        Navigator.pushNamedAndRemoveUntil(
                            context, '/auth', (_) => false);
                      }
                    },
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.delete_forever_rounded,
                        color: AppColors.coral),
                    title: Text(
                      l10n.t('delete_account'),
                      style: const TextStyle(
                          color: AppColors.coral, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                        'Permanently delete your account and all device records'),
                    onTap: () => _showDeleteDialog(context, userProv),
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

  Future<void> _exportReport(BuildContext context) async {
    final profile = context.read<UserProvider>().profile;
    if (profile == null) return;

    final reportText = ReportService.buildHealthReport(
      profile: profile,
      water: context.read<WaterProvider>(),
      period: context.read<PeriodProvider>(),
      mood: context.read<MoodProvider>(),
      weight: context.read<WeightProvider>(),
      wellness: context.read<WellnessProvider>(),
      steps: context.read<StepProvider>(),
      foodScans: context.read<FoodScanProvider>(),
    );

    final path = await ReportService.saveReportToFile(reportText);
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Health Report Ready 📄'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (path != null) ...[
                Text(
                  'Saved to:\n$path',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mintDark),
                ),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  reportText,
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: reportText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report copied to clipboard!')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showAddPersonalReminder(
      BuildContext context, NotificationProvider notifProv) {
    final titleCtrl = TextEditingController();
    TimeOfDay selectedTime = const TimeOfDay(hour: 16, minute: 0);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('New Personal Reminder ⏰'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reminder title',
                  hintText: 'e.g., Spearmint tea or Vitamin D',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await showTimePicker(
                      context: ctx, initialTime: selectedTime);
                  if (p != null) setModalState(() => selectedTime = p);
                },
                icon: const Icon(Icons.access_time_rounded),
                label: Text('Time: ${selectedTime.format(ctx)}'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                await notifProv.addPersonalReminder(
                  title: titleCtrl.text.trim(),
                  time: selectedTime,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPinDialog(BuildContext context, UserProvider userProv) {
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(userProv.hasAppPin ? 'Manage App PIN' : 'Set 4-Digit PIN'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Enter 4 digits',
          ),
        ),
        actions: [
          if (userProv.hasAppPin)
            TextButton(
              onPressed: () async {
                await userProv.setAppPin(null);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Disable PIN',
                  style: TextStyle(color: AppColors.coral)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final p = pinCtrl.text.trim();
              if (p.length != 4 || int.tryParse(p) == null) return;
              await userProv.setAppPin(p);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, UserProvider userProv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Account & Data?'),
        content: const Text(
          'This permanently deletes your Glow Cycle account, cycle logs, mood diary, water, sleep, and workout records.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.coral),
            onPressed: () async {
              await userProv.resetProfile();
              if (context.mounted) {
                Navigator.pop(ctx);
                Navigator.pushNamedAndRemoveUntil(
                    context, '/auth', (_) => false);
              }
            },
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }
}
