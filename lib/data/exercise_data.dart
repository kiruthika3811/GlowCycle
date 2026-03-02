/// Exercise and yoga data for PCOD/PCOS management.
/// Beginner-friendly routines focusing on hormone balance,
/// stress relief, and period-safe workouts.
class ExerciseData {
  /// Yoga poses helpful for PCOD/PCOS
  static const List<ExerciseItem> yogaPoses = [
    ExerciseItem(
      name: 'Butterfly Pose (Baddha Konasana)',
      icon: '🦋',
      duration: '2-3 minutes',
      difficulty: 'Beginner',
      description:
          'Sit with feet together, knees out. Gently flap your knees like butterfly wings. '
          'This pose helps improve blood flow to the pelvic area and can ease period discomfort.',
      steps: [
        'Sit on the floor with your back straight',
        'Bring the soles of your feet together',
        'Hold your feet with both hands',
        'Gently move your knees up and down',
        'Breathe deeply and relax',
      ],
      benefits: [
        'Improves blood flow to pelvic region',
        'Eases menstrual discomfort',
        'Stretches inner thighs',
        'Calms the mind',
      ],
      isPeriodSafe: true,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=v7AYKMP6rOE',
    ),
    ExerciseItem(
      name: 'Cat-Cow Stretch',
      icon: '🐱',
      duration: '2-3 minutes',
      difficulty: 'Beginner',
      description:
          'On hands and knees, alternate between arching and rounding your back. '
          'Great for relieving lower back pain and improving spine flexibility.',
      steps: [
        'Get on all fours (hands and knees)',
        'Inhale: Drop belly, lift head (Cow)',
        'Exhale: Round back, tuck chin (Cat)',
        'Repeat slowly 10-15 times',
        'Sync movement with breathing',
      ],
      benefits: [
        'Relieves lower back pain',
        'Improves spine flexibility',
        'Gently massages internal organs',
        'Reduces stress',
      ],
      isPeriodSafe: true,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=kqnua4rHVVA',
    ),
    ExerciseItem(
      name: 'Child\'s Pose (Balasana)',
      icon: '🧘',
      duration: '2-5 minutes',
      difficulty: 'Beginner',
      description:
          'A resting pose that calms the mind and gently stretches the back. '
          'Perfect when you feel tired or stressed.',
      steps: [
        'Kneel on the floor',
        'Sit back on your heels',
        'Fold forward, arms extended ahead',
        'Rest your forehead on the floor',
        'Breathe deeply and relax',
      ],
      benefits: [
        'Deep relaxation and stress relief',
        'Stretches back and hips',
        'Helps with anxiety',
        'Safe during periods',
      ],
      isPeriodSafe: true,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=qZ_KaolqCOw',
    ),
    ExerciseItem(
      name: 'Legs Up The Wall',
      icon: '🦵',
      duration: '5-10 minutes',
      difficulty: 'Beginner',
      description:
          'Lie on your back with legs resting against a wall. '
          'This pose improves circulation and helps with bloating.',
      steps: [
        'Sit close to a wall',
        'Lie back and swing legs up the wall',
        'Rest arms by your sides',
        'Close your eyes and breathe',
        'Stay for 5-10 minutes',
      ],
      benefits: [
        'Reduces bloating',
        'Improves blood circulation',
        'Calms nervous system',
        'Helps with sleep',
      ],
      isPeriodSafe: true,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=FQ3gEH95GWc',
    ),
    ExerciseItem(
      name: 'Cobra Pose (Bhujangasana)',
      icon: '🐍',
      duration: '1-2 minutes',
      difficulty: 'Beginner',
      description:
          'Lie face down and gently lift your chest. '
          'Strengthens the back and can help regulate hormones.',
      steps: [
        'Lie face down, palms near shoulders',
        'Inhale and slowly lift your chest',
        'Keep elbows slightly bent',
        'Hold for 15-30 seconds',
        'Exhale and lower down gently',
      ],
      benefits: [
        'Strengthens back muscles',
        'Opens up the chest',
        'May help regulate hormones',
        'Improves posture',
      ],
      isPeriodSafe: false,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=JDcdhTuycOI',
    ),
    ExerciseItem(
      name: 'Bridge Pose (Setu Bandhasana)',
      icon: '🌉',
      duration: '1-2 minutes',
      difficulty: 'Beginner',
      description:
          'Lie on back, bend knees, and lift hips. '
          'Strengthens core and stimulates thyroid gland.',
      steps: [
        'Lie on your back, knees bent',
        'Feet hip-width apart on the floor',
        'Press feet down, lift hips up',
        'Hold for 20-30 seconds',
        'Lower down slowly',
      ],
      benefits: [
        'Strengthens core and glutes',
        'Stimulates thyroid gland',
        'Reduces anxiety',
        'Improves digestion',
      ],
      isPeriodSafe: false,
      category: 'yoga',
      videoUrl: 'https://www.youtube.com/watch?v=o_HWqw3DnKI',
    ),
  ];

  /// Light exercises suitable for daily routine
  static const List<ExerciseItem> lightExercises = [
    ExerciseItem(
      name: 'Brisk Walking',
      icon: '🚶‍♀️',
      duration: '15-20 minutes',
      difficulty: 'Beginner',
      description:
          'A gentle walk at a moderate pace. The easiest and most effective exercise '
          'for PCOD/PCOS management.',
      steps: [
        'Wear comfortable shoes',
        'Start with a slow warm-up walk (2 min)',
        'Increase to a brisk pace',
        'Swing arms naturally',
        'Cool down with a slow walk (2 min)',
      ],
      benefits: [
        'Helps with weight management',
        'Improves insulin sensitivity',
        'Boosts mood and energy',
        'Easy on joints',
      ],
      isPeriodSafe: true,
      category: 'cardio',
      videoUrl: 'https://www.youtube.com/watch?v=njeZ29umqVE',
    ),
    ExerciseItem(
      name: 'Gentle Stretching',
      icon: '🤸‍♀️',
      duration: '10-15 minutes',
      difficulty: 'Beginner',
      description:
          'Simple full-body stretches to improve flexibility and reduce stiffness.',
      steps: [
        'Neck rolls (10 each side)',
        'Shoulder shrugs (10 times)',
        'Side bends (10 each side)',
        'Seated forward bend (30 sec)',
        'Standing quad stretch (30 sec each)',
      ],
      benefits: [
        'Reduces muscle tension',
        'Improves flexibility',
        'Safe during periods',
        'Can be done anywhere',
      ],
      isPeriodSafe: true,
      category: 'stretching',
      videoUrl: 'https://www.youtube.com/watch?v=g_tea8ZNk5A',
    ),
    ExerciseItem(
      name: 'Deep Breathing Exercise',
      icon: '🌬️',
      duration: '5-10 minutes',
      difficulty: 'Beginner',
      description:
          'Focused breathing exercises to reduce stress and balance cortisol levels.',
      steps: [
        'Sit comfortably with back straight',
        'Inhale deeply through nose (4 counts)',
        'Hold your breath (4 counts)',
        'Exhale slowly through mouth (6 counts)',
        'Repeat 10-15 times',
      ],
      benefits: [
        'Reduces cortisol (stress hormone)',
        'Calms the nervous system',
        'Improves focus',
        'Can help with anxiety',
      ],
      isPeriodSafe: true,
      category: 'breathing',
      videoUrl: 'https://www.youtube.com/watch?v=tybOi4hjZFQ',
    ),
    ExerciseItem(
      name: 'Spot Jogging',
      icon: '🏃‍♀️',
      duration: '10-15 minutes',
      difficulty: 'Beginner',
      description:
          'Jog in place at a comfortable pace. Great for burning calories at home.',
      steps: [
        'Stand in place with feet hip-width apart',
        'Start jogging gently in place',
        'Lift knees to a comfortable height',
        'Swing arms naturally',
        'Take breaks as needed',
      ],
      benefits: [
        'Burns calories effectively',
        'Improves cardiovascular health',
        'No equipment needed',
        'Can be done at home',
      ],
      isPeriodSafe: false,
      category: 'cardio',
      videoUrl: 'https://www.youtube.com/watch?v=d5EtTFqWprA',
    ),
    ExerciseItem(
      name: 'Swimming / Water Walking',
      icon: '🏊‍♀️',
      duration: '20 minutes',
      difficulty: 'Beginner',
      description:
          'Low-impact water exercise that\'s gentle on joints and great for overall fitness.',
      steps: [
        'Start with water walking',
        'Gradually add swimming strokes',
        'Keep a comfortable pace',
        'Rest as needed',
        'Cool down with gentle floating',
      ],
      benefits: [
        'Very gentle on joints',
        'Full body workout',
        'Reduces inflammation',
        'Improves mood',
      ],
      isPeriodSafe: true,
      category: 'cardio',
      videoUrl: 'https://www.youtube.com/watch?v=7P5HxMFVkSw',
    ),
  ];

  /// Quick workout routines (10-20 minute combos)
  static const List<WorkoutRoutine> quickRoutines = [
    WorkoutRoutine(
      name: '10-Min Morning Glow ☀️',
      duration: '10 minutes',
      description: 'Start your day with gentle movement',
      isPeriodSafe: true,
      exercises: [
        'Deep Breathing (2 min)',
        'Neck & Shoulder Rolls (2 min)',
        'Cat-Cow Stretch (2 min)',
        'Butterfly Pose (2 min)',
        'Child\'s Pose (2 min)',
      ],
      videoUrl: 'https://www.youtube.com/watch?v=6UoODCHMZpI',
    ),
    WorkoutRoutine(
      name: '15-Min Stress Buster 🧘',
      duration: '15 minutes',
      description: 'Release tension and feel calm',
      isPeriodSafe: true,
      exercises: [
        'Deep Breathing (3 min)',
        'Gentle Stretching (4 min)',
        'Child\'s Pose (3 min)',
        'Legs Up The Wall (3 min)',
        'Final Relaxation (2 min)',
      ],
      videoUrl: 'https://www.youtube.com/watch?v=COp7BR_Dvps',
    ),
    WorkoutRoutine(
      name: '20-Min Active Flow 💪',
      duration: '20 minutes',
      description: 'Build strength gently',
      isPeriodSafe: false,
      exercises: [
        'Brisk Walking in Place (5 min)',
        'Cat-Cow Stretch (3 min)',
        'Cobra Pose (2 min)',
        'Bridge Pose (3 min)',
        'Butterfly Pose (3 min)',
        'Cool Down Stretches (4 min)',
      ],
      videoUrl: 'https://www.youtube.com/watch?v=UItWltVZZmE',
    ),
    WorkoutRoutine(
      name: '15-Min Period Comfort 🌸',
      duration: '15 minutes',
      description: 'Gentle exercises safe during periods',
      isPeriodSafe: true,
      exercises: [
        'Deep Breathing (3 min)',
        'Cat-Cow Stretch (3 min)',
        'Butterfly Pose (3 min)',
        'Child\'s Pose (3 min)',
        'Legs Up The Wall (3 min)',
      ],
      videoUrl: 'https://www.youtube.com/watch?v=hH4PzYHveok',
    ),
  ];
}

/// Represents a single exercise or yoga pose
class ExerciseItem {
  final String name;
  final String icon;
  final String duration;
  final String difficulty;
  final String description;
  final List<String> steps;
  final List<String> benefits;
  final bool isPeriodSafe;
  final String category;
  final String videoUrl;

  const ExerciseItem({
    required this.name,
    required this.icon,
    required this.duration,
    required this.difficulty,
    required this.description,
    required this.steps,
    required this.benefits,
    required this.isPeriodSafe,
    required this.category,
    required this.videoUrl,
  });
}

/// Represents a quick workout routine combining multiple exercises
class WorkoutRoutine {
  final String name;
  final String duration;
  final String description;
  final bool isPeriodSafe;
  final List<String> exercises;
  final String videoUrl;

  const WorkoutRoutine({
    required this.name,
    required this.duration,
    required this.description,
    required this.isPeriodSafe,
    required this.exercises,
    required this.videoUrl,
  });
}
