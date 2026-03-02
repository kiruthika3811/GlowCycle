import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/shared_widgets.dart';

/// Settings screen with profile editing, notification toggles,
/// dark/light mode toggle, and app disclaimer.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _waterReminder = true;
  bool _healthTipNotification = true;
  bool _periodReminder = true;

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final profile = userProvider.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings ⚙️'),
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
            // Profile card
            if (profile != null)
              GlowCard(
                gradient: AppColors.sunsetGradient,
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          profile.name.isNotEmpty
                              ? profile.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Age: ${profile.age} • ${profile.height.toStringAsFixed(0)} cm • ${profile.weight.toStringAsFixed(1)} kg',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.cycleRegularity} cycle • ${profile.healthProblems.isNotEmpty ? profile.healthProblems.take(2).join(", ") : "No concerns"} • ${profile.dietPreference}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),

            // Edit profile button
            GlowCard(
              onTap: () => Navigator.pushNamed(context, '/profile-setup'),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.lavenderLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.edit_rounded,
                        color: AppColors.lavender, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Notifications section
            const SectionHeader(
              title: 'Notifications',
              icon: Icons.notifications_outlined,
            ),
            GlowCard(
              child: Column(
                children: [
                  _NotificationToggle(
                    title: 'Water Reminder',
                    subtitle: 'Get hourly reminders to drink water',
                    icon: Icons.water_drop_outlined,
                    color: AppColors.skyBlue,
                    value: _waterReminder,
                    onChanged: (v) => setState(() => _waterReminder = v),
                  ),
                  const Divider(height: 1),
                  _NotificationToggle(
                    title: 'Daily Health Tip',
                    subtitle: 'Receive a wellness tip each morning',
                    icon: Icons.lightbulb_outline_rounded,
                    color: AppColors.mint,
                    value: _healthTipNotification,
                    onChanged: (v) =>
                        setState(() => _healthTipNotification = v),
                  ),
                  const Divider(height: 1),
                  _NotificationToggle(
                    title: 'Period Reminder',
                    subtitle: 'Get notified before your predicted period',
                    icon: Icons.calendar_month_outlined,
                    color: AppColors.pink,
                    value: _periodReminder,
                    onChanged: (v) => setState(() => _periodReminder = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Appearance / Theme section
            const SectionHeader(
              title: 'Appearance',
              icon: Icons.palette_outlined,
            ),
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.peachLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.brightness_6_rounded,
                            color: AppColors.peach, size: 20),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Theme Mode',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Choose your preferred display style',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Consumer<ThemeProvider>(
                    builder: (context, themeProvider, _) =>
                        _ThemeModeSelector(themeProvider: themeProvider),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // About section
            const SectionHeader(
              title: 'About',
              icon: Icons.info_outline_rounded,
            ),

            // App info
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: AppColors.sunsetGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.appName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.tagline,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Disclaimer
            GlowCard(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.coral.withValues(alpha: 0.10)
                  : AppColors.coralLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppColors.coral, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Disclaimer',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.disclaimer,
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Reset app data button
            Center(
              child: TextButton.icon(
                onPressed: () => _showResetDialog(context),
                icon: const Icon(Icons.delete_forever_rounded,
                    color: AppColors.coral, size: 18),
                label: const Text(
                  'Reset All Data',
                  style: TextStyle(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showResetDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Reset All Data?',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'This will delete all your data including profile, water logs, '
          'period entries, and weight records. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await context.read<UserProvider>().resetProfile();
              if (context.mounted) {
                Navigator.pop(context);
                Navigator.pushNamedAndRemoveUntil(
                    context, '/onboarding', (route) => false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}

/// Reusable notification toggle widget
class _NotificationToggle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationToggle({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.lavender.withValues(alpha: 0.4),
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.lavender;
              }
              return null;
            }),
          ),
        ],
      ),
    );
  }
}

/// Widget showing three theme mode buttons: Light, System, Dark
class _ThemeModeSelector extends StatelessWidget {
  final ThemeProvider themeProvider;

  const _ThemeModeSelector({required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ThemeModeButton(
          label: 'Light',
          icon: Icons.light_mode_rounded,
          isSelected: themeProvider.themeMode == ThemeMode.light,
          selectedColor: const Color(0xFFFF9800),
          onTap: () => themeProvider.setThemeMode(ThemeMode.light),
        ),
        const SizedBox(width: 8),
        _ThemeModeButton(
          label: 'System',
          icon: Icons.brightness_auto_rounded,
          isSelected: themeProvider.themeMode == ThemeMode.system,
          selectedColor: AppColors.lavender,
          onTap: () => themeProvider.setThemeMode(ThemeMode.system),
        ),
        const SizedBox(width: 8),
        _ThemeModeButton(
          label: 'Dark',
          icon: Icons.dark_mode_rounded,
          isSelected: themeProvider.themeMode == ThemeMode.dark,
          selectedColor: const Color(0xFF5C35C9),
          onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
        ),
      ],
    );
  }
}

/// Individual mode selection button with icon + label
class _ThemeModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _ThemeModeButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unselectedColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? selectedColor.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? selectedColor : unselectedColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? selectedColor : unselectedColor,
                size: 22,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected ? selectedColor : unselectedColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
