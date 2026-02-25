import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../constants/app_constants.dart';
import '../../models/user_profile.dart';
import '../../providers/user_provider.dart';
import '../../providers/water_provider.dart';
import '../../providers/period_provider.dart';
import '../../models/health_data.dart';
import '../../widgets/shared_widgets.dart';

/// Multi-step profile setup screen that captures:
/// Step 1: Basic details (name, age, height, weight)
/// Step 2: Health problems (multi-select)
/// Step 3: Period details (regularity, last date, cycle length)
/// Step 4: Lifestyle preferences (diet, activity level)
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final PageController _pageController = PageController();
  int _currentStep = 0;
  static const int _totalSteps = 4;

  // Step 1: Basic details
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  // Step 2: Health problems (multi-select)
  final Set<String> _selectedProblems = {};

  // Step 3: Period details
  String _cycleRegularity = 'Regular';
  DateTime? _lastPeriodDate;
  int _averageCycleLength = 28;

  // Step 4: Lifestyle
  String _dietPreference = 'Veg';
  String _activityLevel = 'Low';

  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill if editing existing profile
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = context.read<UserProvider>().profile;
      if (profile != null) {
        _isEditMode = true;
        _nameController.text = profile.name;
        _ageController.text = profile.age.toString();
        _heightController.text = profile.height.toStringAsFixed(0);
        _weightController.text = profile.weight.toStringAsFixed(1);
        _selectedProblems.addAll(profile.healthProblems);
        _cycleRegularity = profile.cycleRegularity;
        _lastPeriodDate = profile.lastPeriodDate;
        _averageCycleLength = profile.averageCycleLength;
        _dietPreference = profile.dietPreference;
        _activityLevel = profile.activityLevel;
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
        duration: const Duration(milliseconds: 350),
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
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _validateBasicDetails() {
    if (_nameController.text.trim().isEmpty) {
      _showSnack('Please enter your name 😊');
      return false;
    }
    final age = int.tryParse(_ageController.text);
    if (age == null || age < 10 || age > 70) {
      _showSnack('Please enter a valid age (10-70)');
      return false;
    }
    final height = double.tryParse(_heightController.text);
    if (height == null || height < 100 || height > 250) {
      _showSnack('Please enter a valid height (100-250 cm)');
      return false;
    }
    final weight = double.tryParse(_weightController.text);
    if (weight == null || weight < 25 || weight > 200) {
      _showSnack('Please enter a valid weight (25-200 kg)');
      return false;
    }
    return true;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.coral,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _saveProfile() async {
    final profile = UserProfile(
      name: _nameController.text.trim(),
      age: int.parse(_ageController.text),
      height: double.parse(_heightController.text),
      weight: double.parse(_weightController.text),
      healthProblems: _selectedProblems.toList(),
      cycleRegularity: _cycleRegularity,
      lastPeriodDate: _lastPeriodDate,
      averageCycleLength: _averageCycleLength,
      dietPreference: _dietPreference,
      activityLevel: _activityLevel,
    );

    final userProvider = context.read<UserProvider>();
    await userProvider.saveProfile(profile);

    // Update water goal based on weight
    final waterProvider = context.read<WaterProvider>();
    waterProvider.updateGoalFromWeight(profile.weight);

    // If last period date was set, add it to period tracker
    if (_lastPeriodDate != null) {
      final periodProvider = context.read<PeriodProvider>();
      if (periodProvider.entries.isEmpty) {
        periodProvider.addEntry(PeriodEntry(
          startDate: _lastPeriodDate!,
          cycleLength: _averageCycleLength,
        ));
      }
    }

    if (mounted) {
      if (_isEditMode) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile updated! 🎉'),
            backgroundColor: AppColors.lavender,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        Navigator.pushReplacementNamed(context, '/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Profile 📝' : 'Let\'s Know You 🌸'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () {
            if (_currentStep > 0) {
              _prevStep();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          if (_isEditMode)
            TextButton(
              onPressed: _saveProfile,
              child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          _buildProgressBar(),
          const SizedBox(height: 8),

          // Step content
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStep1BasicDetails(),
                _buildStep2HealthProblems(),
                _buildStep3PeriodDetails(),
                _buildStep4Lifestyle(),
              ],
            ),
          ),

          // Bottom navigation buttons
          _buildBottomButtons(),
        ],
      ),
    );
  }

  // --- Progress Bar ---
  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        children: [
          Row(
            children: List.generate(_totalSteps, (index) {
              final isActive = index <= _currentStep;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 6,
                  margin: EdgeInsets.only(right: index < _totalSteps - 1 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.lavender : AppColors.lavender.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _stepTitle(_currentStep),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMedium,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Step ${_currentStep + 1} of $_totalSteps',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _stepTitle(int step) {
    switch (step) {
      case 0: return '👤 Basic Details';
      case 1: return '🩺 Health Concerns';
      case 2: return '🌸 Period Details';
      case 3: return '🥗 Lifestyle';
      default: return '';
    }
  }

  // --- Step 1: Basic Details ---
  Widget _buildStep1BasicDetails() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tell us about yourself 💕',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This helps us personalize your health journey.',
              style: TextStyle(fontSize: 14, color: AppColors.textMedium),
            ),
            const SizedBox(height: 28),

            _buildInputField(
              controller: _nameController,
              label: 'Your Name',
              hint: 'e.g., Priya',
              icon: Icons.person_rounded,
              inputType: TextInputType.name,
            ),
            const SizedBox(height: 16),

            _buildInputField(
              controller: _ageController,
              label: 'Age',
              hint: 'e.g., 25',
              icon: Icons.cake_rounded,
              inputType: TextInputType.number,
              suffix: 'years',
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: _buildInputField(
                    controller: _heightController,
                    label: 'Height',
                    hint: 'e.g., 160',
                    icon: Icons.height_rounded,
                    inputType: TextInputType.number,
                    suffix: 'cm',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInputField(
                    controller: _weightController,
                    label: 'Weight',
                    hint: 'e.g., 65',
                    icon: Icons.monitor_weight_outlined,
                    inputType: TextInputType.number,
                    suffix: 'kg',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // BMI Preview (shows when weight and height are entered)
            if (_heightController.text.isNotEmpty && _weightController.text.isNotEmpty)
              _buildBmiPreview(),
          ],
        ),
      ),
    );
  }

  Widget _buildBmiPreview() {
    final height = double.tryParse(_heightController.text);
    final weight = double.tryParse(_weightController.text);
    if (height == null || weight == null || height < 100 || weight < 25) {
      return const SizedBox.shrink();
    }
    final bmi = weight / ((height / 100) * (height / 100));
    String category;
    Color color;
    if (bmi < 18.5) {
      category = 'Underweight'; color = AppColors.skyBlue;
    } else if (bmi < 25) {
      category = 'Normal'; color = AppColors.mint;
    } else if (bmi < 30) {
      category = 'Overweight'; color = AppColors.peach;
    } else {
      category = 'Obese'; color = AppColors.coral;
    }

    return GlowCard(
      backgroundColor: color.withValues(alpha: 0.1),
      child: Row(
        children: [
          Icon(Icons.monitor_heart_rounded, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BMI: ${bmi.toStringAsFixed(1)} — $category',
                  style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: color,
                  ),
                ),
                Text(
                  'Water goal: ~${(weight * 30 / 1000).toStringAsFixed(1)}L/day',
                  style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
    String? suffix,
  }) {
    return TextField(
      controller: controller,
      keyboardType: inputType,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.lavender),
        suffixText: suffix,
        suffixStyle: TextStyle(color: AppColors.textLight, fontSize: 14),
      ),
    );
  }

  // --- Step 2: Health Problems ---
  Widget _buildStep2HealthProblems() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'What concerns you? 💜',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select all that apply. This helps us give you the right guidance.\n'
            'You can change this anytime.',
            style: TextStyle(fontSize: 14, color: AppColors.textMedium, height: 1.5),
          ),
          const SizedBox(height: 24),

          // Health problems grid
          ...HealthProblems.all.map((problem) => _buildHealthProblemTile(problem)),

          const SizedBox(height: 16),
          // Supportive note
          GlowCard(
            backgroundColor: AppColors.lavenderLight,
            child: const Row(
              children: [
                Text('🤗', style: TextStyle(fontSize: 22)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Don\'t worry if you\'re not sure. We\'ll still provide '
                    'general wellness guidance that everyone can benefit from!',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textDark,
                      height: 1.5,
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

  Widget _buildHealthProblemTile(String problem) {
    final isSelected = _selectedProblems.contains(problem);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedProblems.remove(problem);
              } else {
                _selectedProblems.add(problem);
              }
            });
          },
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.lavender.withValues(alpha: 0.12)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected
                    ? AppColors.lavender
                    : AppColors.lavender.withValues(alpha: 0.15),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.lavender.withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Text(
                  HealthProblems.emoji(problem),
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    problem,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? AppColors.lavenderDark : AppColors.textDark,
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.lavender : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.lavender
                          : AppColors.textLight,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Step 3: Period Details ---
  Widget _buildStep3PeriodDetails() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Period Details 🌸',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This helps us predict your cycle and give timely support.',
            style: TextStyle(fontSize: 14, color: AppColors.textMedium),
          ),
          const SizedBox(height: 28),

          // Cycle regularity
          const Text(
            'Are your periods regular?',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: ['Regular', 'Irregular', 'Not sure'].map((option) {
              return GlowChip(
                label: option,
                color: AppColors.pink,
                isSelected: _cycleRegularity == option,
                onTap: () => setState(() => _cycleRegularity = option),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),

          // Last period date
          const Text(
            'When did your last period start?',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          GlowCard(
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _lastPeriodDate ?? DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 90)),
                lastDate: DateTime.now(),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: Theme.of(context).colorScheme.copyWith(
                        primary: AppColors.pink,
                      ),
                    ),
                    child: child!,
                  );
                },
              );
              if (date != null) setState(() => _lastPeriodDate = date);
            },
            backgroundColor: AppColors.pinkLight,
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded, color: AppColors.pink, size: 22),
                const SizedBox(width: 12),
                Text(
                  _lastPeriodDate != null
                      ? DateFormat('MMMM dd, yyyy').format(_lastPeriodDate!)
                      : 'Tap to select date',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _lastPeriodDate != null ? AppColors.textDark : AppColors.textLight,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.edit_rounded,
                  color: AppColors.pink.withValues(alpha: 0.5),
                  size: 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Optional — this helps us predict your next cycle',
            style: TextStyle(fontSize: 12, color: AppColors.textLight),
          ),
          const SizedBox(height: 28),

          // Average cycle length
          const Text(
            'Average cycle length',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Most women have cycles between 21-35 days',
            style: TextStyle(fontSize: 12, color: AppColors.textLight),
          ),
          const SizedBox(height: 16),
          GlowCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _averageCycleLength > 20
                      ? () => setState(() => _averageCycleLength--)
                      : null,
                  icon: Icon(
                    Icons.remove_circle_rounded,
                    color: _averageCycleLength > 20
                        ? AppColors.lavender
                        : AppColors.textLight.withValues(alpha: 0.3),
                    size: 32,
                  ),
                ),
                const SizedBox(width: 24),
                Column(
                  children: [
                    Text(
                      '$_averageCycleLength',
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lavenderDark,
                      ),
                    ),
                    const Text(
                      'days',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                IconButton(
                  onPressed: _averageCycleLength < 45
                      ? () => setState(() => _averageCycleLength++)
                      : null,
                  icon: Icon(
                    Icons.add_circle_rounded,
                    color: _averageCycleLength < 45
                        ? AppColors.lavender
                        : AppColors.textLight.withValues(alpha: 0.3),
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Step 4: Lifestyle ---
  Widget _buildStep4Lifestyle() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Lifestyle 🥗',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This helps us suggest the right diet and exercise for you.',
            style: TextStyle(fontSize: 14, color: AppColors.textMedium),
          ),
          const SizedBox(height: 28),

          // Diet preference
          const Text(
            'Diet Preference',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildOptionCard(
                  title: 'Vegetarian',
                  emoji: '🥗',
                  isSelected: _dietPreference == 'Veg',
                  onTap: () => setState(() => _dietPreference = 'Veg'),
                  color: AppColors.mint,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildOptionCard(
                  title: 'Non-Veg',
                  emoji: '🍗',
                  isSelected: _dietPreference == 'Non-veg',
                  onTap: () => setState(() => _dietPreference = 'Non-veg'),
                  color: AppColors.peach,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Activity level
          const Text(
            'Daily Activity Level',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _buildActivityOption('Low', '🛋️', 'Mostly sitting, light daily tasks'),
          _buildActivityOption('Medium', '🚶‍♀️', 'Some walking, moderate activity'),
          _buildActivityOption('High', '🏃‍♀️', 'Active job, regular exercise'),
          const SizedBox(height: 28),

          // Almost done card
          GlowCard(
            gradient: AppColors.sunsetGradient,
            child: Column(
              children: [
                const Text(
                  '🎉 Almost Done!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap "Start My Journey" to begin your personalized wellness experience.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          // Disclaimer
          const SizedBox(height: 16),
          GlowCard(
            backgroundColor: AppColors.coralLight,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.coral, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.disclaimer,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMedium,
                      height: 1.4,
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

  Widget _buildOptionCard({
    required String title,
    required String emoji,
    required bool isSelected,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.15) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppColors.lavender.withValues(alpha: 0.15),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isSelected ? color : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityOption(String level, String emoji, String desc) {
    final isSelected = _activityLevel == level;
    return GestureDetector(
      onTap: () => setState(() => _activityLevel = level),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.lavender.withValues(alpha: 0.1)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.lavender
                : AppColors.lavender.withValues(alpha: 0.15),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    level,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? AppColors.lavenderDark : AppColors.textDark,
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(fontSize: 12, color: AppColors.textMedium),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: AppColors.lavender, size: 22),
          ],
        ),
      ),
    );
  }

  // --- Bottom Buttons ---
  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.lavender.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _prevStep,
                  child: const Text('Back'),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _nextStep,
                child: Text(
                  _currentStep == _totalSteps - 1
                      ? (_isEditMode ? 'Save Changes ✨' : 'Start My Journey 🌟')
                      : 'Next',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
