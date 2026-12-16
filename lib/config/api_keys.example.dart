/// EXAMPLE file — copy this to api_keys.dart and fill in your real keys.
/// api_keys.dart is gitignored, so your real keys are never pushed to GitHub.
///
/// Get a FREE Gemini API key at: https://aistudio.google.com/app/apikey
class ApiKeys {
  static const String gemini = 'YOUR_GEMINI_API_KEY_HERE';

  /// Optional secure backend AI proxy URL (recommended for production).
  /// Leave empty to use local AI + direct Gemini fallback when a key is set.
  static const String backendBaseUrl = '';
}
