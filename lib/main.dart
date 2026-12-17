import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'providers/coach_provider.dart';
import 'providers/food_scan_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/mood_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/period_provider.dart';
import 'providers/step_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'providers/water_provider.dart';
import 'providers/weight_provider.dart';
import 'providers/wellness_provider.dart';
import 'screens/advisor/smart_advisor_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/coach/daily_coach_screen.dart';
import 'screens/coach/recovery_coach_screen.dart';
import 'screens/exercise/exercise_screen.dart';
import 'screens/food/food_guide_screen.dart';
import 'screens/food/food_scanner_screen.dart';
import 'screens/lifestyle/lifestyle_guide_screen.dart';
import 'screens/main_shell.dart';
import 'screens/mood/mood_tracker_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/period/period_tracker_screen.dart';
import 'screens/profile/profile_setup_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/walking/walking_tracker_screen.dart';
import 'screens/water/water_tracker_screen.dart';
import 'screens/weight/weight_tracker_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  runApp(const GlowCycleApp());
}

/// Root widget of the Glow Cycle application.
class GlowCycleApp extends StatelessWidget {
  const GlowCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => WaterProvider()),
        ChangeNotifierProvider(create: (_) => PeriodProvider()),
        ChangeNotifierProvider(create: (_) => WeightProvider()),
        ChangeNotifierProvider(create: (_) => MoodProvider()),
        ChangeNotifierProvider(create: (_) => WellnessProvider()),
        ChangeNotifierProxyProvider<LocaleProvider, StepProvider>(
          create: (_) => StepProvider(),
          update: (_, locale, steps) {
            final s = steps ?? StepProvider();
            s.setLanguageCode(locale.resolveAiLanguage());
            return s;
          },
        ),
        ChangeNotifierProvider(create: (_) => FoodScanProvider()),
        ChangeNotifierProvider(create: (_) => CoachProvider()),
        ChangeNotifierProxyProvider2<WaterProvider, LocaleProvider,
            NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, water, locale, notif) {
            final n = notif ?? NotificationProvider();
            n.attachWaterProvider(water);
            n.setLanguageCode(locale.resolveAiLanguage());
            return n;
          },
        ),
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) => MaterialApp(
          title: 'Glow Cycle',
          debugShowCheckedModeBanner: false,
          locale: localeProvider.locale,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeMode: themeProvider.themeMode,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/onboarding': (context) => const OnboardingScreen(),
            '/auth': (context) => const AuthScreen(),
            '/pin-lock': (context) => const PinUnlockScreen(),
            '/profile-setup': (context) => const ProfileSetupScreen(),
            '/home': (context) => const MainShell(),
            '/water-tracker': (context) => const WaterTrackerScreen(),
            '/walking-tracker': (context) => const WalkingTrackerScreen(),
            '/food-guide': (context) => const FoodGuideScreen(),
            '/food-scanner': (context) => const FoodScannerScreen(),
            '/daily-coach': (context) => const DailyCoachScreen(),
            '/recovery-coach': (context) => const RecoveryCoachScreen(),
            '/exercise': (context) => const ExerciseScreen(),
            '/period-tracker': (context) => const PeriodTrackerScreen(),
            '/weight-tracker': (context) => const WeightTrackerScreen(),
            '/settings': (context) => const SettingsScreen(),
            '/mood-tracker': (context) => const MoodTrackerScreen(),
            '/lifestyle-guide': (context) => const LifestyleGuideScreen(),
            '/smart-advisor': (context) => const SmartAdvisorScreen(),
          },
        ),
      ),
    );
  }

  ThemeData _buildLightTheme() {
    const Color primaryLavender = Color(0xFFB39DDB);
    const Color secondaryPink = Color(0xFFF48FB1);
    const Color tertiaryGreen = Color(0xFFA5D6A7);
    const Color surfaceColor = Color(0xFFFFF8FA);
    const Color backgroundColor = Color(0xFFFCF5FF);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryLavender,
      brightness: Brightness.light,
      primary: primaryLavender,
      onPrimary: Colors.white,
      secondary: secondaryPink,
      onSecondary: Colors.white,
      tertiary: tertiaryGreen,
      onTertiary: Colors.white,
      surface: surfaceColor,
      onSurface: const Color(0xFF2D2D3A),
      error: const Color(0xFFE57373),
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundColor,
      textTheme: GoogleFonts.poppinsTextTheme().apply(
        bodyColor: const Color(0xFF2D2D3A),
        displayColor: const Color(0xFF2D2D3A),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF2D2D3A),
        ),
        iconTheme: const IconThemeData(color: Color(0xFF2D2D3A)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        color: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLavender,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF7E57C2),
          side: const BorderSide(color: primaryLavender, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryLavender.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryLavender.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryLavender, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    const Color primaryLavender = Color(0xFF9575CD);
    const Color secondaryPink = Color(0xFFF06292);
    const Color tertiaryGreen = Color(0xFF81C784);
    const Color surfaceColor = Color(0xFF1E1B2E);
    const Color backgroundColor = Color(0xFF13111F);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryLavender,
      brightness: Brightness.dark,
      primary: primaryLavender,
      onPrimary: Colors.white,
      secondary: secondaryPink,
      onSecondary: Colors.white,
      tertiary: tertiaryGreen,
      onTertiary: Colors.white,
      surface: surfaceColor,
      onSurface: const Color(0xFFEDE7F6),
      error: const Color(0xFFEF9A9A),
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundColor,
      textTheme: GoogleFonts.poppinsTextTheme().apply(
        bodyColor: const Color(0xFFEDE7F6),
        displayColor: const Color(0xFFEDE7F6),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFEDE7F6),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFEDE7F6)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        color: surfaceColor,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLavender,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLavender,
          side: const BorderSide(color: primaryLavender, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryLavender.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primaryLavender.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryLavender, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
