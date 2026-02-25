import 'package:flutter/material.dart';

/// App-wide color constants using soft pastel palette
class AppColors {
  // Primary pastel colors
  static const Color lavender = Color(0xFFB39DDB);
  static const Color lavenderLight = Color(0xFFE1D5F0);
  static const Color lavenderDark = Color(0xFF7E57C2);

  static const Color pink = Color(0xFFF48FB1);
  static const Color pinkLight = Color(0xFFFCE4EC);
  static const Color pinkDark = Color(0xFFEC407A);

  static const Color mint = Color(0xFFA5D6A7);
  static const Color mintLight = Color(0xFFE8F5E9);
  static const Color mintDark = Color(0xFF66BB6A);

  static const Color peach = Color(0xFFFFCC80);
  static const Color peachLight = Color(0xFFFFF3E0);

  static const Color coral = Color(0xFFEF9A9A);
  static const Color coralLight = Color(0xFFFFEBEE);

  static const Color skyBlue = Color(0xFF81D4FA);
  static const Color skyBlueLight = Color(0xFFE1F5FE);

  // Background colors
  static const Color background = Color(0xFFFCF5FF);
  static const Color surface = Color(0xFFFFF8FA);
  static const Color cardBg = Colors.white;

  // Text colors
  static const Color textDark = Color(0xFF2D2D3A);
  static const Color textMedium = Color(0xFF5E5E6F);
  static const Color textLight = Color(0xFF9E9EAF);

  // Gradient combinations
  static const LinearGradient lavenderGradient = LinearGradient(
    colors: [Color(0xFFB39DDB), Color(0xFF9575CD)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient pinkGradient = LinearGradient(
    colors: [Color(0xFFF48FB1), Color(0xFFEC407A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient mintGradient = LinearGradient(
    colors: [Color(0xFFA5D6A7), Color(0xFF66BB6A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    colors: [Color(0xFFB39DDB), Color(0xFFF48FB1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// App-wide text strings
class AppStrings {
  static const String appName = 'GlowCycle';
  static const String tagline = 'Your wellness companion 🌸';

  // Greeting messages (rotated daily)
  static const List<String> greetings = [
    'Hi beautiful, take care today 💗',
    'You\'re doing amazing, queen! 🌟',
    'Remember, you are strong & worthy 💜',
    'Today is your day to glow! ✨',
    'Be gentle with yourself today 🌸',
    'You deserve rest and care 💕',
    'Sending you good vibes today 🌈',
  ];

  // Health tips (rotated daily)
  static const List<String> healthTips = [
    'Drink warm water first thing in the morning — it helps improve digestion and supports hormone balance.',
    'Try to include a handful of nuts daily — almonds and walnuts are great for PCOD management.',
    'A 20-minute walk after dinner can help regulate blood sugar and improve sleep quality.',
    'Avoid sugary drinks and processed snacks — they can worsen hormonal imbalances.',
    'Practice deep breathing for 5 minutes — it helps reduce cortisol (stress hormone) levels.',
    'Add flaxseeds or chia seeds to your meals — they are rich in omega-3 and help with hormone balance.',
    'Get 7-8 hours of sleep — poor sleep can affect your menstrual cycle and hormone levels.',
    'Include leafy greens like spinach in your diet — they are rich in iron and magnesium.',
    'Reduce caffeine intake — too much coffee can affect estrogen levels.',
    'Try yoga or light stretching daily — it helps manage PCOS symptoms naturally.',
    'Stay consistent with your meals — skipping meals can cause blood sugar spikes.',
    'Include protein in every meal — it helps you feel full longer and stabilizes blood sugar.',
    'Spend 10 minutes in sunlight daily — vitamin D is important for hormonal health.',
    'Drink green tea or spearmint tea — they may help reduce excess androgen levels.',
  ];

  // Disclaimer
  static const String disclaimer =
      'GlowCycle is a wellness companion app and NOT a medical application. '
      'The information provided is for educational purposes only and should not '
      'replace professional medical advice. Always consult your healthcare '
      'provider for medical concerns.';
}

/// App-wide dimension constants
class AppDimensions {
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;

  static const double radiusSmall = 12.0;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = 24.0;
  static const double radiusXLarge = 32.0;

  static const double iconSmall = 20.0;
  static const double iconMedium = 28.0;
  static const double iconLarge = 36.0;
}
