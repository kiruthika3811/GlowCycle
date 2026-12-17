/// Supported communication modes for Glow AI.
enum GlowLanguageMode {
  english,
  tamil,
  tanglish,
  mixed,
}

/// Intelligent language detector and clarification detector.
/// Understands Tamil, Tanglish, English, and Mixed Tamil+English without
/// interrupting normal conversations or judging typing style.
class LanguageAdaptationService {
  static final RegExp _tamilScriptRegex = RegExp(r'[\u0B80-\u0BFF]');
  static final RegExp _latinWordRegex = RegExp(r'[a-zA-Z]{2,}');

  static const Set<String> _tanglishWords = {
    'enaku', 'ennaku', 'enakku', 'enna', 'epdi', 'eppadi', 'eppdi',
    'innaiku', 'innaikki', 'inniku', 'naalaiku', 'iruku', 'irukku',
    'iruka', 'irukka', 'illa', 'illai', 'panna', 'pannalam', 'pannanum',
    'panren', 'pannuren', 'sapadu', 'saapadu', 'sapten', 'saapten',
    'sapdalam', 'thanni', 'tanni', 'thookam', 'thukkam', 'vali', 'valikuthu',
    'romba', 'konjam', 'sollunga', 'sollu', 'venum', 'vendam', 'mudiyala',
    'mudiyaala', 'aagala', 'theriyala', 'puriyala', 'puriyaala', 'vanakkam',
    'nanri', 'nandri', 'udambu', 'madavidai', 'kudikanum', 'nadakanum',
    'nadakken', 'kashtam', 'sari', 'seri', 'la', 'nu', 'thaan', 'dhaan',
    'mattum', 'kooda', 'aana', 'ana', 'illaati', 'ippo', 'eppome',
    'thalaivali', 'vayiru', 'sornthu', 'sorvu', 'tired ah', 'pain ah',
  };

  /// Detect language used in the user's message.
  static GlowLanguageMode detectMessageLanguage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return GlowLanguageMode.english;

    final hasTamil = _tamilScriptRegex.hasMatch(trimmed);
    final latinWords = _latinWordRegex
        .allMatches(trimmed.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();

    if (hasTamil) {
      // If Tamil script is mixed with meaningful English words (beyond 1-2 acronyms like PCOS/BMI)
      final nonAcronymEnglish = latinWords
          .where((w) => !{'pcos', 'pcod', 'bmi', 'ai', 'ok', 'ml', 'km', 'kcal'}.contains(w))
          .length;
      if (nonAcronymEnglish >= 2) {
        return GlowLanguageMode.mixed;
      }
      return GlowLanguageMode.tamil;
    }

    int tanglishHits = 0;
    final lower = trimmed.toLowerCase();
    for (final w in latinWords) {
      if (_tanglishWords.contains(w)) {
        tanglishHits++;
      }
    }
    // Check common Tanglish multi-word endings/suffix patterns
    if (lower.contains(' ah ') ||
        lower.endsWith(' ah') ||
        lower.contains(' la ') ||
        lower.contains('pannalam') ||
        lower.contains('sollunga') ||
        lower.contains('puriyala')) {
      tanglishHits++;
    }

    if (tanglishHits >= 1) {
      return GlowLanguageMode.tanglish;
    }
    return GlowLanguageMode.english;
  }

  /// Detect if the user didn't understand, asks for clarification, or wants simpler explanation.
  static bool needsClarificationPrompt(String text) {
    final q = text.toLowerCase().trim();
    const triggers = [
      "don't understand",
      'do not understand',
      "didn't understand",
      'did not understand',
      'not understanding',
      'not clear',
      'unclear',
      'confusing',
      'confused',
      'explain simply',
      'simpler words',
      'simple words',
      'simpler',
      'can you clarify',
      'clarify',
      'what do you mean',
      'what does that mean',
      'change language',
      'other language',
      'different language',
      'puriyala',
      'puriyaala',
      'puriyavillai',
      'puriyathu',
      'meaning enna',
      'simple ah sollunga',
      'easy ah sollunga',
      'puriyura maari',
      'language mathanum',
      'புரியவில்லை',
      'புரியல',
      'புரியாத',
      'எளிமையாக',
      'சாதாரணமா',
      'விளக்கவும்',
      'விளக்குங்கள்',
      'மொழி மாற்ற',
    ];
    return triggers.any((t) => q.contains(t));
  }

  /// Detect if the user explicitly chose one of: 'ta', 'tanglish', or 'en'.
  static String? detectExplicitLanguageSelection(String text) {
    final q = text.toLowerCase().trim();

    if (q == 'tanglish' ||
        q.contains('in tanglish') ||
        q.contains('tanglish la') ||
        q.contains('tanglish please') ||
        q.contains('tanglish')) {
      return 'tanglish';
    }
    if (q == 'tamil' ||
        q == 'தமிழ்' ||
        q.contains('in tamil') ||
        q.contains('tamil la') ||
        q.contains('tamil please') ||
        q.contains('தமிழில்')) {
      return 'ta';
    }
    if (q == 'english' ||
        q.contains('in english') ||
        q.contains('english please') ||
        q.contains('english la')) {
      return 'en';
    }
    return null;
  }

  /// Convert GlowLanguageMode into canonical code ('en', 'ta', 'tanglish', 'mixed').
  static String modeCode(GlowLanguageMode mode) {
    switch (mode) {
      case GlowLanguageMode.tamil:
        return 'ta';
      case GlowLanguageMode.tanglish:
        return 'tanglish';
      case GlowLanguageMode.mixed:
        return 'mixed';
      case GlowLanguageMode.english:
        return 'en';
    }
  }
}
