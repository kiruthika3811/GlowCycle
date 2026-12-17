import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../providers/coach_provider.dart';
import '../providers/food_scan_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/mood_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/period_provider.dart';
import '../providers/step_provider.dart';
import '../providers/user_provider.dart';
import '../providers/water_provider.dart';
import '../providers/weight_provider.dart';
import '../providers/wellness_provider.dart';

/// Splash screen shown on app launch.
/// Binds user-scoped providers and redirects based on auth & onboarding state.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();

    Future.delayed(const Duration(seconds: 2), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    final userProvider = context.read<UserProvider>();
    if (userProvider.isLoading) {
      Future.delayed(const Duration(milliseconds: 300), _navigate);
      return;
    }

    if (userProvider.isLoggedIn) {
      final uid = userProvider.userId;
      final waterProv = context.read<WaterProvider>();
      final notifProv = context.read<NotificationProvider>();
      await Future.wait([
        context.read<LocaleProvider>().bindUser(uid),
        waterProv.bindUser(uid),
        context
            .read<PeriodProvider>()
            .bindUser(uid, profile: userProvider.profile),
        context.read<WeightProvider>().bindUser(uid),
        context.read<MoodProvider>().bindUser(uid),
        context.read<WellnessProvider>().bindUser(uid),
        context
            .read<StepProvider>()
            .bindUser(uid, profile: userProvider.profile),
        context.read<FoodScanProvider>().bindUser(uid),
        context.read<CoachProvider>().bindUser(uid),
        notifProv.bindUser(uid),
      ]);
      notifProv.attachWaterProvider(waterProv);
      if (!mounted) return;

      if (userProvider.isPinLocked) {
        Navigator.pushReplacementNamed(context, '/pin-lock');
      } else if (userProvider.hasProfile && userProvider.isOnboarded) {
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        Navigator.pushReplacementNamed(context, '/profile-setup');
      }
    } else {
      Navigator.pushReplacementNamed(context, '/onboarding');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF3E5F5),
              Color(0xFFFCE4EC),
              Color(0xFFE8F5E9),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 136,
                      height: 136,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.lavender.withValues(alpha: 0.32),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: 136,
                          height: 136,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Glow Cycle',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lavenderDark,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      AppStrings.tagline,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textMedium,
                      ),
                    ),
                    const SizedBox(height: 52),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.lavender.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
