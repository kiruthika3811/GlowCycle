/// Tracks conversation context, stated concerns, limitations, pending follow-ups,
/// and previous AI responses to prevent repetition and unrelated advice.
class AiConversationMemory {
  final List<String> userMessages = [];
  final List<String> aiResponses = [];
  final Set<String> statedConcerns = {};
  final Set<String> mentionedSymptoms = {};
  final Set<String> exerciseLimitations = {};
  final Set<String> adviceTagsGiven = {};

  String? dietPreference;
  String? pendingFollowUpTopic;
  String? lastFollowUpQuestion;
  String? lastTopic;
  int sameTopicCount = 0;

  void recordUserMessage(String text) {
    userMessages.add(text.trim());
  }

  void recordAiResponse({
    required String response,
    required String topic,
    String? nextFollowUpTopic,
    String? followUpQuestion,
    Iterable<String> tags = const [],
  }) {
    aiResponses.add(response.trim());
    if (lastTopic == topic) {
      sameTopicCount++;
    } else {
      sameTopicCount = 1;
    }
    lastTopic = topic;
    pendingFollowUpTopic = nextFollowUpTopic;
    lastFollowUpQuestion = followUpQuestion;
    adviceTagsGiven.addAll(tags);
  }

  /// Checks whether [candidate] is identical or overly repetitive compared to recent AI replies.
  bool isRepetitive(String candidate) {
    final normCand = _normalize(candidate);
    if (normCand.isEmpty) return false;
    final candTokens = normCand.split(' ').where((w) => w.length > 2).toSet();

    for (final prev in aiResponses.reversed.take(4)) {
      final normPrev = _normalize(prev);
      if (normPrev == normCand) return true;
      final prevTokens = normPrev.split(' ').where((w) => w.length > 2).toSet();
      if (candTokens.isEmpty || prevTokens.isEmpty) continue;
      final intersection = candTokens.intersection(prevTokens).length;
      final union = candTokens.union(prevTokens).length;
      if (union > 0 && (intersection / union) >= 0.72) {
        return true;
      }
    }
    return false;
  }

  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s\u0B80-\u0BFF]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  void clear() {
    userMessages.clear();
    aiResponses.clear();
    statedConcerns.clear();
    mentionedSymptoms.clear();
    exerciseLimitations.clear();
    adviceTagsGiven.clear();
    pendingFollowUpTopic = null;
    lastFollowUpQuestion = null;
    lastTopic = null;
    sameTopicCount = 0;
  }
}
