import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/language_adaptation_service.dart';

/// Supported UI languages ('en', 'ta') plus remembered AI adaptive language
/// ('auto', 'en', 'ta', 'tanglish').
class LocaleProvider extends ChangeNotifier {
  String _userId = 'guest';
  String _langCode = 'en';
  String _aiPreferredLanguage = 'auto'; // 'auto', 'en', 'ta', 'tanglish'

  String get langCode => _langCode;
  bool get isTamil => _langCode == 'ta';
  Locale get locale => Locale(_langCode);

  String get aiPreferredLanguage => _aiPreferredLanguage;
  bool get hasExplicitAiPreference => _aiPreferredLanguage != 'auto';

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> bindUser(String uid) async {
    _userId = uid;
    await _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('app_language');
      if (saved == 'en' || saved == 'ta') {
        _langCode = saved!;
      }
      final aiSaved = prefs.getString(
          AuthService.scopedKey(_userId, 'ai_preferred_language'));
      if (aiSaved == 'auto' ||
          aiSaved == 'en' ||
          aiSaved == 'ta' ||
          aiSaved == 'tanglish') {
        _aiPreferredLanguage = aiSaved!;
      } else {
        _aiPreferredLanguage = 'auto';
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading language: $e');
    }
  }

  Future<void> setLanguage(String code) async {
    if (code != 'en' && code != 'ta') return;
    _langCode = code;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', code);
    } catch (e) {
      debugPrint('Error saving language: $e');
    }
  }

  /// Remember the user's chosen explanation language ('en', 'ta', 'tanglish', or 'auto').
  Future<void> setAiPreferredLanguage(String code) async {
    if (code != 'auto' && code != 'en' && code != 'ta' && code != 'tanglish') {
      return;
    }
    _aiPreferredLanguage = code;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AuthService.scopedKey(_userId, 'ai_preferred_language'),
        code,
      );
    } catch (e) {
      debugPrint('Error saving AI language preference: $e');
    }
  }

  /// Resolve the language code to use for AI explanations, food tips, exercise,
  /// notifications, and wellness suggestions.
  String resolveAiLanguage({String? userMessage}) {
    if (_aiPreferredLanguage != 'auto') {
      return _aiPreferredLanguage;
    }
    if (userMessage != null && userMessage.trim().isNotEmpty) {
      return LanguageAdaptationService.modeCode(
        LanguageAdaptationService.detectMessageLanguage(userMessage),
      );
    }
    return _langCode; // fallback to UI language ('en' or 'ta')
  }

  /// Translate key using the current language.
  String t(String key) => AppStringsL10n.get(key, _langCode);
}

/// Bilingual dictionary (English & Tamil) covering navigation,
/// dashboard, cycle tracker, wellness, AI assistant, and profile.
class AppStringsL10n {
  static String get(String key, String lang) {
    final map = lang == 'ta' ? _ta : _en;
    return map[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = {
    'app_name': 'Glow Cycle',
    'tagline': 'Your AI Women Wellness Companion',
    // Bottom Navigation
    'nav_home': 'Home',
    'nav_cycle': 'Cycle',
    'nav_ai': 'AI Assistant',
    'nav_wellness': 'Wellness',
    'nav_profile': 'Profile',
    // Greetings
    'good_morning': 'Good Morning',
    'good_afternoon': 'Good Afternoon',
    'good_evening': 'Good Evening',
    // Dashboard
    'daily_progress': 'Today\'s Progress',
    'water_intake': 'Water Intake',
    'exercise_done': 'Exercise',
    'sleep_duration': 'Sleep',
    'diet_tracking': 'Diet Meals',
    'daily_checklist': 'Daily Wellness Checklist',
    'weekly_monthly_reports': 'Weekly & Monthly Progress',
    'mood_history': 'Mood & Symptoms',
    'cycle_overview': 'Cycle Status',
    'log_sleep': 'Log Sleep',
    'add_water': '+1 Glass',
    'weekly': 'Weekly',
    'monthly': 'Monthly',
    // Auth
    'welcome_back': 'Welcome Back',
    'create_account': 'Create Account',
    'login': 'Log In',
    'register': 'Register',
    'email_or_username': 'Email or Username',
    'password': 'Password',
    'confirm_password': 'Confirm Password',
    'full_name': 'Full Name',
    'skip_sensitive': 'Skip Sensitive Questions',
    // Cycle
    'cycle_tracker': 'Cycle Tracker',
    'log_period': 'Log Period',
    'period_calendar': 'Cycle Calendar',
    'fertile_window': 'Estimated Fertile Window',
    'ovulation_est': 'Estimated Ovulation',
    'irregular_notice': 'Your cycle is marked irregular — predictions show an approximate range only and should not be used for medical or contraceptive decisions.',
    'fertile_disclaimer': 'Estimates are approximate based on past logs and are for awareness only, not contraception or diagnosis.',
    // AI Assistant
    'ai_assistant': 'AI Health Assistant',
    'ai_subtitle': 'Safe, personalized wellness guidance',
    'ai_disclaimer': 'Wellness guidance only — does not diagnose diseases or prescribe medicines. Consult a qualified doctor for medical care.',
    'ask_placeholder': 'Describe how you feel (e.g., period pain, PCOS, tiredness)...',
    // Wellness
    'wellness_hub': 'Wellness Hub',
    'water_reminder': 'Water Reminder',
    'exercise_yoga': 'Exercise & Yoga',
    'diet_planner': 'Diet Planner',
    'mood_tracker': 'Mood & Symptoms',
    'weight_tracker': 'Weight Tracker',
    'walking_tracker': 'Smart Step Counter',
    'food_scanner': 'AI Food Scanner',
    'daily_coach': 'AI Daily Coach',
    'recovery_coach': 'Recovery Coach',
    'nutrition_summary': 'Food Nutrition',
    'self_care_challenges': 'Self-Care Challenges',
    'skin_hair_tips': 'Skin & Hair Care',
    'lifestyle_articles': 'Wellness Articles',
    // Profile & Settings
    'profile_settings': 'Profile & Settings',
    'edit_profile': 'Edit Profile & Preferences',
    'smart_notifications': 'Smart Notifications',
    'personal_reminders': 'Personal Reminders',
    'language': 'Language',
    'appearance': 'Appearance',
    'privacy_security': 'Privacy & Security',
    'export_report': 'Download Health Report',
    'logout': 'Log Out',
    'delete_account': 'Delete Account & Data',
  };

  static const Map<String, String> _ta = {
    'app_name': 'குளோ சைக்கிள்',
    'tagline': 'பெண்களுக்கான AI நல்வாழ்வு துணை',
    // Bottom Navigation
    'nav_home': 'முகப்பு',
    'nav_cycle': 'சுழற்சி',
    'nav_ai': 'AI உதவி',
    'nav_wellness': 'நல்வாழ்வு',
    'nav_profile': 'சுயவிவரம்',
    // Greetings
    'good_morning': 'காலை வணக்கம்',
    'good_afternoon': 'மதிய வணக்கம்',
    'good_evening': 'மாலை வணக்கம்',
    // Dashboard
    'daily_progress': 'இன்றைய முன்னேற்றம்',
    'water_intake': 'தண்ணீர் அளவு',
    'exercise_done': 'உடற்பயிற்சி',
    'sleep_duration': 'தூக்கம்',
    'diet_tracking': 'உணவு அட்டவணை',
    'daily_checklist': 'தினசரி நல்வாழ்வு பட்டியல்',
    'weekly_monthly_reports': 'வார & மாத அறிக்கை',
    'mood_history': 'மனநிலை & அறிகுறிகள்',
    'cycle_overview': 'மாதவிடாய் நிலை',
    'log_sleep': 'தூக்கம் பதிவு',
    'add_water': '+1 குவளை',
    'weekly': 'வாரம்',
    'monthly': 'மாதம்',
    // Auth
    'welcome_back': 'மீண்டும் வருக',
    'create_account': 'புதிய கணக்கு தொடங்குக',
    'login': 'உள்நுழைக',
    'register': 'பதிவு செய்க',
    'email_or_username': 'மின்னஞ்சல் அல்லது பயனர்பெயர்',
    'password': 'கடவுச்சொல்',
    'confirm_password': 'கடவுச்சொல்லை உறுதி செய்க',
    'full_name': 'முழு பெயர்',
    'skip_sensitive': 'தனிப்பட்ட கேள்விகளை தவிர்க்கவும்',
    // Cycle
    'cycle_tracker': 'மாதவிடாய் சுழற்சி',
    'log_period': 'தேதி பதிவு',
    'period_calendar': 'சுழற்சி நாட்காட்டி',
    'fertile_window': 'கருவுறும் வாய்ப்பு நாட்கள் (தோராயம்)',
    'ovulation_est': 'கருமுட்டை வெளியாகும் நாள் (தோராயம்)',
    'irregular_notice': 'உங்கள் சுழற்சி ஒழுங்கற்றதாக உள்ளதால், துல்லியமான கணிப்பு வழங்கப்படாது. மருத்துவ ஆலோசனைக்கு மருத்துவரை அணுகவும்.',
    'fertile_disclaimer': 'இது பொதுவான விழிப்புணர்வுக்கான தோராயக் கணிப்பு மட்டுமே; மருத்துவம் அல்லது கருத்தடை முடிவுக்குப் பயன்படுத்தக் கூடாது.',
    // AI Assistant
    'ai_assistant': 'AI நல உதவியாளர்',
    'ai_subtitle': 'பாதுகாப்பான தனிப்பயன் ஆலோசனை',
    'ai_disclaimer': 'இது பொது நல்வாழ்வு வழிகாட்டுதல் மட்டுமே — நோய் கண்டறிதல் அல்லது மருந்து பரிந்துரை அல்ல.',
    'ask_placeholder': 'உங்கள் நல பிரச்சினையை தமிழில் அல்லது ஆங்கிலத்தில் கேளுங்கள்...',
    // Wellness
    'wellness_hub': 'நல்வாழ்வு மையம்',
    'water_reminder': 'தண்ணீர் நினைவூட்டல்',
    'exercise_yoga': 'உடற்பயிற்சி & யோகா',
    'diet_planner': 'உணவு திட்டம்',
    'mood_tracker': 'மனநிலை & அறிகுறிகள்',
    'weight_tracker': 'எடை கண்காணிப்பு',
    'walking_tracker': 'நடை & அடிகள் எண்ணிக்கை',
    'food_scanner': 'AI உணவு ஸ்கேனர்',
    'daily_coach': 'AI தினசரி வழிகாட்டி',
    'recovery_coach': 'மீட்பு வழிகாட்டி',
    'nutrition_summary': 'உணவு ஊட்டச்சத்து',
    'self_care_challenges': 'சுய பராமரிப்பு சவால்கள்',
    'skin_hair_tips': 'சருமம் & முடி பராமரிப்பு',
    'lifestyle_articles': 'நல கட்டுரைகள்',
    // Profile & Settings
    'profile_settings': 'சுயவிவரம் & அமைப்புகள்',
    'edit_profile': 'சுயவிவரத்தைத் திருத்து',
    'smart_notifications': 'அறிவிப்பு அமைப்புகள்',
    'personal_reminders': 'தனிப்பட்ட நினைவூட்டல்கள்',
    'language': 'மொழி (Language)',
    'appearance': 'தோற்றம் (Theme)',
    'privacy_security': 'தனியுரிமை & பாதுகாப்பு',
    'export_report': 'நல அறிக்கையைப் பதிவிறக்கு',
    'logout': 'வெளியேறு',
    'delete_account': 'கணக்கு & தரவை நீக்கு',
  };
}
