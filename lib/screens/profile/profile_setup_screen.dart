import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/health_data.dart';
import '../../models/user_profile.dart';
import '../../providers/locale_provider.dart';
import '../../providers/period_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';

/// Multi-step profile setup screen:
/// Step 1: Name, Age, Height & Weight (optional)
/// Step 2: Lifestyle (Food preference: Veg/Non-Veg/Vegan, Activity level, Sleep duration)
/// Step 3: Health Concerns (optional, skippable)
/// Step 4: Menstrual Cycle Info (optional, skippable)
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  static const int _totalSteps = 4;

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  String _dietPreference = 'Vegetarian';
  String _activityLevel = 'Low';
  double _averageSleepHours = 7.5;

  final Set<String> _selectedProblems = {};
  bool _skippedSensitive = false;

  String _cycleRegularity = 'Regular';
  DateTime? _lastPeriodDate;
  int _averageCycleLength = 28;

  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userProv = context.read<UserProvider>();
      final profile = userProv.profile;
      if (profile != null) {
        _isEditMode = true;
        _nameController.text = profile.name;
        _ageController.text = profile.age.toString();
        if (profile.height != null) {
          _heightController.text = profile.height!.toStringAsFixed(0);
        }
        if (profile.weight != null) {
          _weightController.text = profile.weight!.toStringAsFixed(1);
        }
        _dietPreference = profile.normalizedDiet;
        _activityLevel = profile.activityLevel;
        _averageSleepHours = profile.averageSleepHours;
        _selectedProblems.addAll(profile.healthProblems);
        _skippedSensitive = profile.skippedSensitiveQuestions;
        _cycleRegularity = profile.cycleRegularity;
        _lastPeriodDate = profile.lastPeriodDate;
        _averageCycleLength = profile.averageCycleLength;
        setState(() {});
      } else if (userProv.account != null) {
        _nameController.text = userProv.account!.displayName;
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0 && !_validateBasicDetails()) return;
    if (_currentStep < _totalSteps - 1) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _saveProfile();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _validateBasicDetails() {
    if (_nameController.text.trim().length < 2) {
      _showSnack('Please enter your name (at least 2 characters)');
      return false;
    }
    final age = int.tryParse(_ageController.text.trim());
    if (age == null || age < 10 || age > 80) {
      _showSnack('Please enter a valid age (10–80)');
      return false;
    }
    if (_heightController.text.trim().isNotEmpty) {
      final h = double.tryParse(_heightController.text.trim());
      if (h == null || h < 90 || h > 240) {
        _showSnack('Height should be between 90 and 240 cm (or leave blank)');
        return false;
      }
    }
    if (_weightController.text.trim().isNotEmpty) {
      final w = double.tryParse(_weightController.text.trim());
      if (w == null || w < 25 || w > 220) {
        _showSnack('Weight should be between 25 and 220 kg (or leave blank)');
        return false;
      }
    }
    return true;
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.coral,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveProfile({bool skipSensitive = false}) async {
    if (!_validateBasicDetails()) {
      setState(() => _currentStep = 0);
      _pageController.jumpToPage(0);
      return;
    }

    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());

    final profile = UserProfile(
      name: _nameController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      height: height,
      weight: weight,
      dietPreference: _dietPreference,
      activityLevel: _activityLevel,
      averageSleepHours: _averageSleepHours,
      healthProblems: skipSensitive ? [] : _selectedProblems.toList(),
      cycleRegularity: skipSensitive ? 'Prefer not to say' : _cycleRegularity,
      lastPeriodDate: skipSensitive ? null : _lastPeriodDate,
      averageCycleLength: _averageCycleLength,
      skippedSensitiveQuestions: skipSensitive || _skippedSensitive,
    );

    final userProv = context.read<UserProvider>();
    await userProv.saveProfile(profile);

    if (!mounted) return;
    await context.read<WaterProvider>().updateGoalFromWeight(
          weight,
          activityLevel: _activityLevel,
        );
    if (!mounted) return;
    final periodProv = context.read<PeriodProvider>();
    periodProv.syncProfile(profile);

    if (!_isEditMode && !skipSensitive && _lastPeriodDate != null) {
      await periodProv.addEntry(PeriodEntry(
        startDate: _lastPeriodDate!,
        cycleLength: _averageCycleLength,
      ));
    }

    if (!mounted) return;
    if (_isEditMode) {
      Navigator.pop(context);
    } else {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? l10n.t('edit_profile') : 'Personalize Glow Cycle'),
        leading: _isEditMode
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_rounded),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        actions: [
          if (_currentStep >= 2)
            TextButton(
              onPressed: () => _saveProfile(skipSensitive: true),
              child: Text(l10n.t('skip_sensitive')),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Column(
              children: [
                Row(
                  children: List.generate(_totalSteps, (idx) {
                    final active = idx <= _currentStep;
                    return Expanded(
                      child: Container(
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          gradient: active ? AppColors.sunsetGradient : null,
                          color: active
                              ? null
                              : AppColors.lavender.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Text(
                  'Step ${_currentStep + 1} of $_totalSteps',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1Basic(),
                _buildStep2Lifestyle(),
                _buildStep3HealthConcerns(),
                _buildStep4CycleInfo(),
              ],
            ),
          ),

          // Bottom navigation buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Row(
              children: [
                if (_currentStep > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _prevStep,
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _nextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lavenderDark,
                    ),
                    child: Text(
                      _currentStep == _totalSteps - 1
                          ? (_isEditMode ? 'Save Changes' : 'Start Glow Cycle ✨')
                          : 'Continue',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Basic() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About You 🌸',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Height & weight are completely optional — share only what feels comfortable.',
            style: TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name *',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Age (years) *',
              hintText: 'e.g., 22',
              prefixIcon: Icon(Icons.cake_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Height cm (optional)',
                    hintText: 'e.g., 160',
                    prefixIcon: Icon(Icons.height_rounded),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Weight kg (optional)',
                    hintText: 'e.g., 56',
                    prefixIcon: Icon(Icons.monitor_weight_outlined),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep2Lifestyle() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lifestyle & Sleep 🌿',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 18),
          const Text('Food Preference',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final opt in [
                ('Vegetarian', '🥗'),
                ('Non-Vegetarian', '🍗'),
                ('Vegan', '🌱'),
              ])
                ChoiceChip(
                  label: Text('${opt.$2} ${opt.$1}'),
                  selected: _dietPreference == opt.$1,
                  selectedColor: AppColors.mintLight,
                  onSelected: (_) => setState(() => _dietPreference = opt.$1),
                ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Daily Activity Level',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final opt in [
                ('Low', '🪑 Mostly seated / light chores'),
                ('Medium', '🚶‍♀️ Walks or light workouts'),
                ('High', '🏃‍♀️ Active sports / regular training'),
              ])
                ChoiceChip(
                  label: Text('${opt.$1} — ${opt.$2}'),
                  selected: _activityLevel == opt.$1,
                  selectedColor: AppColors.lavenderLight,
                  onSelected: (_) => setState(() => _activityLevel = opt.$1),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Average Sleep Duration',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              Text(
                '${_averageSleepHours.toStringAsFixed(1)} hrs / night',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lavenderDark,
                ),
              ),
            ],
          ),
          Slider(
            value: _averageSleepHours,
            min: 4.0,
            max: 11.0,
            divisions: 14,
            activeColor: AppColors.lavenderDark,
            label: '${_averageSleepHours.toStringAsFixed(1)}h',
            onChanged: (v) => setState(() => _averageSleepHours = v),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3HealthConcerns() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Health Focus (Optional) 💜',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Select any areas you want personalized tips for, or skip this step anytime.',
            style: TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: HealthProblems.all.map((concern) {
              final selected = _selectedProblems.contains(concern);
              return FilterChip(
                label: Text('${HealthProblems.emoji(concern)} $concern'),
                selected: selected,
                selectedColor: AppColors.pinkLight,
                checkmarkColor: AppColors.pinkDark,
                onSelected: (v) {
                  setState(() {
                    _skippedSensitive = false;
                    if (v) {
                      _selectedProblems.add(concern);
                    } else {
                      _selectedProblems.remove(concern);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _selectedProblems.clear();
                _skippedSensitive = true;
              });
              _nextStep();
            },
            icon: const Icon(Icons.visibility_off_outlined, size: 18),
            label: const Text('Skip sensitive health questions'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4CycleInfo() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Menstrual Cycle (Optional) 🌷',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Helps customize your Cycle Tracker. You can skip or update this anytime.',
            style: TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
          const SizedBox(height: 18),
          const Text('Cycle Pattern',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              'Regular',
              'Irregular',
              'Not sure',
              'Prefer not to say',
            ].map((opt) {
              return ChoiceChip(
                label: Text(opt),
                selected: _cycleRegularity == opt,
                selectedColor: AppColors.pinkLight,
                onSelected: (_) => setState(() => _cycleRegularity = opt),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          if (_cycleRegularity != 'Prefer not to say') ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_rounded,
                  color: AppColors.pink),
              title: const Text('Last Period Start Date (Optional)'),
              subtitle: Text(_lastPeriodDate != null
                  ? DateFormat('MMM dd, yyyy').format(_lastPeriodDate!)
                  : 'Tap to choose date'),
              trailing: TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _lastPeriodDate ?? DateTime.now(),
                    firstDate:
                        DateTime.now().subtract(const Duration(days: 120)),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() => _lastPeriodDate = picked);
                  }
                },
                child: Text(_lastPeriodDate == null ? 'Select' : 'Change'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Typical Cycle Length',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  '$_averageCycleLength days',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.pinkDark,
                  ),
                ),
              ],
            ),
            Slider(
              value: _averageCycleLength.toDouble(),
              min: 21,
              max: 45,
              divisions: 24,
              activeColor: AppColors.pink,
              onChanged: (v) => setState(() => _averageCycleLength = v.round()),
            ),
          ],
        ],
      ),
    );
  }
}
