/// Structured recovery plan produced by the AI Smart Recovery Coach.
class RecoveryPlan {
  final String id;
  final String missedActivity;
  final String? reason;
  final String reassuringMessage;
  final String practicalAlternative;
  final String smallerGoal;
  final String updatedRoutineTip;
  final bool needsMedicalCaution;
  final bool completed;
  final DateTime createdAt;

  const RecoveryPlan({
    required this.id,
    required this.missedActivity,
    this.reason,
    required this.reassuringMessage,
    required this.practicalAlternative,
    required this.smallerGoal,
    required this.updatedRoutineTip,
    this.needsMedicalCaution = false,
    this.completed = false,
    required this.createdAt,
  });

  RecoveryPlan copyWith({bool? completed}) => RecoveryPlan(
        id: id,
        missedActivity: missedActivity,
        reason: reason,
        reassuringMessage: reassuringMessage,
        practicalAlternative: practicalAlternative,
        smallerGoal: smallerGoal,
        updatedRoutineTip: updatedRoutineTip,
        needsMedicalCaution: needsMedicalCaution,
        completed: completed ?? this.completed,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'missedActivity': missedActivity,
        'reason': reason,
        'reassuringMessage': reassuringMessage,
        'practicalAlternative': practicalAlternative,
        'smallerGoal': smallerGoal,
        'updatedRoutineTip': updatedRoutineTip,
        'needsMedicalCaution': needsMedicalCaution,
        'completed': completed,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RecoveryPlan.fromJson(Map<String, dynamic> json) => RecoveryPlan(
        id: json['id'] ?? '',
        missedActivity: json['missedActivity'] ?? '',
        reason: json['reason'],
        reassuringMessage: json['reassuringMessage'] ?? '',
        practicalAlternative: json['practicalAlternative'] ?? '',
        smallerGoal: json['smallerGoal'] ?? '',
        updatedRoutineTip: json['updatedRoutineTip'] ?? '',
        needsMedicalCaution: json['needsMedicalCaution'] ?? false,
        completed: json['completed'] ?? false,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );
}

/// Guilt-free AI Daily Problem Solver & Smart Recovery Coach.
/// Never blames, shames, or suggests skipping meals / punishing workouts.
class RecoveryCoachService {
  static RecoveryPlan buildRecoveryPlan({
    required String userInput,
    String? reason,
    bool tamil = false,
  }) {
    final q = '${userInput.toLowerCase()} ${(reason ?? '').toLowerCase()}';
    final nowId = 'rec_${DateTime.now().millisecondsSinceEpoch}';

    // Situation 5: Period pain / cramps
    if (q.contains('period') ||
        q.contains('cramp') ||
        q.contains('pain') ||
        q.contains('வலி') ||
        q.contains('மாதவிடாய்')) {
      return RecoveryPlan(
        id: nowId,
        missedActivity: 'Workout / Daily Routine (Period Pain)',
        reason: reason,
        reassuringMessage: tamil
            ? 'தேவைப்பட்டால் முழுமையாக ஓய்வெடுங்கள். வலி இருக்கும்போது உடற்பயிற்சியை கட்டாயப்படுத்த வேண்டாம்.'
            : 'Take rest if needed. Don\'t force exercise when your body is asking for comfort.',
        practicalAlternative: tamil
            ? 'வெதுவெதுப்பான ஒத்தடம் (warm compress), வெதுவெதுப்பான நீர், மற்றும் வசதியாக இருந்தால் 5 நிமிட Butterfly/Child\'s pose மட்டும் செய்யலாம்.'
            : 'Use a warm compress on your lower belly, sip warm water or ginger tea, and rest. Only try gentle stretching if it feels comfortable.',
        smallerGoal: tamil
            ? 'இன்றைய சிறிய இலக்கு: 5 நிமிட ஆழ்ந்த சுவாசம் + ஓய்வு'
            : 'Smaller goal: 5 min deep breathing + warm compress rest',
        updatedRoutineTip: tamil
            ? 'மீதமுள்ள நடைப்பயிற்சி மற்றும் உடற்பயிற்சி இன்றைக்கு மென்மையான ஓய்வாக மாற்றப்பட்டுள்ளது.'
            : 'Remaining workouts today have been softened to rest & gentle comfort — without marking the missed workout as done.',
        needsMedicalCaution: true,
        createdAt: DateTime.now(),
      );
    }

    // Situation 2: Ate unhealthy / junk food
    if (q.contains('junk') ||
        q.contains('unhealthy') ||
        q.contains('pizza') ||
        q.contains('sweet') ||
        q.contains('fried') ||
        q.contains('overeate') ||
        q.contains('ate too much') ||
        q.contains('உணவு')) {
      return RecoveryPlan(
        id: nowId,
        missedActivity: 'Balanced Nutrition',
        reason: reason,
        reassuringMessage: tamil
            ? 'பரவாயில்லை! ஒரு வேளை உணவு உங்கள் முன்னேற்றத்தை கெடுக்காது. அடுத்த வேளை உணவைத் தவிர்க்கவோ அதிக உடற்பயிற்சியால் தண்டிக்கவோ வேண்டாம்.'
            : 'It\'s okay! One meal doesn\'t ruin your progress. Continue with your normal balanced meals — you never need to skip your next meal or punish yourself with extra exercise.',
        practicalAlternative: tamil
            ? 'சாதாரணமாக ஒரு குவளை தண்ணீர் குடித்து, அடுத்த வேளையில் வீட்டு உணவு (பருப்பு, காய்கறி, சாலட்) எடுத்துக்கொள்ளுங்கள்.'
            : 'Sip a glass of water, take a relaxed 10-minute walk if comfortable, and return to your normal balanced next meal.',
        smallerGoal: tamil
            ? 'இன்றைய சிறிய இலக்கு: அடுத்த வேளையில் 1 கிண்ணம் காய்கறி/சாலட் சேர்க்கவும்'
            : 'Smaller goal: Include 1 bowl of veggies or dal in your next normal meal',
        updatedRoutineTip: tamil
            ? 'இரவு உணவை லேசாகவும் சமநிலையாகவும் வைத்திருங்கள்.'
            : 'Evening plan updated with a light, fiber-rich home meal (no meal skipping).',
        createdAt: DateTime.now(),
      );
    }

    // Situation 3: Forgot / unable to drink enough water
    if (q.contains('water') ||
        q.contains('hydrat') ||
        q.contains('thirst') ||
        q.contains('தண்ணீர்')) {
      return RecoveryPlan(
        id: nowId,
        missedActivity: 'Daily Hydration',
        reason: reason,
        reassuringMessage: tamil
            ? 'அது பரவாயில்லை! ஒரே நேரத்தில் அதிக தண்ணீர் குடிக்காமல், இப்போது வசதியான அளவு தண்ணீர் குடிக்கத் தொடங்குங்கள்.'
            : 'That\'s okay! Start by drinking a comfortable amount of water now — no need to chug too much at once. Keep your bottle nearby tomorrow.',
        practicalAlternative: tamil
            ? 'இப்போது 1 குவளை (250 மி.லி) குடித்துவிட்டு, மாலைக்குள் மேலும் 1–2 குவளைகள் மெதுவாக குடிக்கலாம்.'
            : 'Drink 1 comfortable glass now and sip 1–2 more small glasses calmly before bedtime.',
        smallerGoal: tamil
            ? 'இன்றைய சிறிய இலக்கு: இப்போது 1 குவளை தண்ணீர் + நாளை மேசையில் பாட்டில் வைக்கவும்'
            : 'Smaller goal: 1 comfortable glass now + keep bottle beside you tomorrow',
        updatedRoutineTip: tamil
            ? 'தண்ணீர் நினைவூட்டல் மென்மையான இடைவெளியில் தொடரும்.'
            : 'Remaining hydration reminders adjusted calmly without pressure.',
        createdAt: DateTime.now(),
      );
    }

    // Situation 4: Poor / late sleep
    if (q.contains('sleep') ||
        q.contains('late') ||
        q.contains('insomnia') ||
        q.contains('tired') ||
        q.contains('தூக்கம்')) {
      return RecoveryPlan(
        id: nowId,
        missedActivity: 'Sleep Schedule',
        reason: reason,
        reassuringMessage: tamil
            ? 'நேற்று தாமதமாக தூங்கியதற்கு வருந்த வேண்டாம். இன்று இரவு சீரான நேரத்தில் தூங்க முயற்சி செய்யுங்கள்.'
            : 'It happens! Try maintaining a regular bedtime tonight. Avoid too much screen time before sleeping and give your body enough rest.',
        practicalAlternative: tamil
            ? 'இன்று மதியம் 2 மணிக்குப் பிறகு காபி/டீ தவிர்த்து, தூங்குவதற்கு 30 நிமிடம் முன் மொபைலை ஒதுக்கி வையுங்கள்.'
            : 'Skip afternoon caffeine, step outside for 10 min daylight, and dim screens 30 min before bedtime.',
        smallerGoal: tamil
            ? 'இன்றைய சிறிய இலக்கு: தூங்குவதற்கு 20 நிமிடம் முன் திரை தவிர்க்கவும்'
            : 'Smaller goal: 20-min screen-free wind-down before bed tonight',
        updatedRoutineTip: tamil
            ? 'இன்றைய நடை மற்றும் உடற்பயிற்சி மென்மையாக அமைக்கப்பட்டுள்ளது.'
            : 'Today\'s activity intensity is kept gentle to support recovery.',
        createdAt: DateTime.now(),
      );
    }

    // Situation 1 (and general missed exercise / routine)
    return RecoveryPlan(
      id: nowId,
      missedActivity: q.contains('walk') || q.contains('step')
          ? 'Daily Walking Goal'
          : 'Daily Exercise / Routine',
      reason: reason,
      reassuringMessage: tamil
          ? 'பிரச்சனை இல்லை! இன்று உடற்பயிற்சி செய்ய முடியாவிட்டால் கவலைப்பட வேண்டாம். வசதியாக இருந்தால் 5–10 நிமிட மென்மையான நடை அல்லது எளிய stretching செய்யுங்கள். நாளை புதிதாகத் தொடங்கலாம்!'
          : 'No problem! You can try a gentle 5–10 minute walk or simple stretching if you feel comfortable. Start fresh tomorrow — consistency beats perfection!',
      practicalAlternative: tamil
          ? '5–10 நிமிட வீட்டு நடை அல்லது தோள்பட்டை/முதுகு stretching மட்டும் செய்யுங்கள்.'
          : 'Try a gentle 5–10 minute indoor/outdoor walk or simple neck & shoulder stretches.',
      smallerGoal: tamil
          ? 'இன்றைய சிறிய இலக்கு: 5–10 நிமிட மென்மையான நடை அல்லது stretching'
          : 'Smaller goal: 5–10 min gentle walk or stretching',
      updatedRoutineTip: tamil
          ? 'தவறிய உடற்பயிற்சி தானாக முடிந்ததாக குறிக்கப்படாமல், எளிய மாற்று இலக்கு சேர்க்கப்பட்டுள்ளது.'
          : 'Added a realistic mini-goal to your remaining routine (missed task remains unchecked so your history stays honest).',
      createdAt: DateTime.now(),
    );
  }
}
