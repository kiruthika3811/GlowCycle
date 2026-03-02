import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'providers/water_provider.dart';
import 'providers/period_provider.dart';
import 'providers/weight_provider.dart';
import 'providers/mood_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/profile/profile_setup_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/water/water_tracker_screen.dart';
import 'screens/food/food_guide_screen.dart';
import 'screens/exercise/exercise_screen.dart';
import 'screens/period/period_tracker_screen.dart';
import 'screens/weight/weight_tracker_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/mood/mood_tracker_screen.dart';
import 'screens/lifestyle/lifestyle_guide_screen.dart';
import 'screens/advisor/smart_advisor_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GlowCycleApp());
}

/// Root widget of the GlowCycle application.
/// Sets up multi-provider state management and Material 3 theming.
class GlowCycleApp extends StatelessWidget {
  const GlowCycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => WaterProvider()),
        ChangeNotifierProvider(create: (_) => PeriodProvider()),
        ChangeNotifierProvider(create: (_) => WeightProvider()),
        ChangeNotifierProvider(create: (_) => MoodProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) => MaterialApp(
          title: 'GlowCycle',
          debugShowCheckedModeBanner: false,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          themeMode: themeProvider.themeMode,
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/onboarding': (context) => const OnboardingScreen(),
            '/profile-setup': (context) => const ProfileSetupScreen(),
            '/home': (context) => const HomeScreen(),
            '/water-tracker': (context) => const WaterTrackerScreen(),
            '/food-guide': (context) => const FoodGuideScreen(),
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

  /// Builds the light Material 3 theme with soft pastel colors:
  /// lavender, pink, and light green — calming and suitable for women's health.
  ThemeData _buildLightTheme() {
    // Custom color scheme with soft pastel tones
    const Color primaryLavender = Color(0xFFB39DDB); // Soft lavender
    const Color secondaryPink = Color(0xFFF48FB1);   // Soft pink
    const Color tertiaryGreen = Color(0xFFA5D6A7);   // Light green
    const Color surfaceColor = Color(0xFFFFF8FA);     // Very light pink-white
    const Color backgroundColor = Color(0xFFFCF5FF);  // Very light lavender bg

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
          fontSize: 20,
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
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLavender,
          side: const BorderSide(color: primaryLavender, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: GoogleFonts.poppins(color: const Color(0xFF7E7E8F)),
        hintStyle: GoogleFonts.poppins(color: const Color(0xFFB0B0BE)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryLavender,
        unselectedItemColor: const Color(0xFFB0B0BE),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 12),
      ),
    );
  }

  /// Builds the dark Material 3 theme with deep purple/pink tones.
  ThemeData _buildDarkTheme() {
    const Color primaryLavender = Color(0xFF9575CD); // Deep lavender
    const Color secondaryPink = Color(0xFFF06292);   // Deep pink
    const Color tertiaryGreen = Color(0xFF81C784);   // Medium green
    const Color surfaceColor = Color(0xFF1E1B2E);    // Dark purple surface
    const Color backgroundColor = Color(0xFF13111F); // Very dark background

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
          fontSize: 20,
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
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLavender,
          side: const BorderSide(color: primaryLavender, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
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
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: GoogleFonts.poppins(color: const Color(0xFF9E9EAF)),
        hintStyle: GoogleFonts.poppins(color: const Color(0xFF6E6E7F)),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surfaceColor,
        selectedItemColor: primaryLavender,
        unselectedItemColor: const Color(0xFF6E6E7F),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        selectedLabelStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 12),
      ),
    );
  }
}
