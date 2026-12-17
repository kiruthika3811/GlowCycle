import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../models/food_scan_entry.dart';
import '../../providers/food_scan_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/wellness_provider.dart';
import '../../services/food_scanner_service.dart';
import '../../services/media_picker_service.dart';
import '../../widgets/shared_widgets.dart';

/// AI Food Photo Scanner & Nutrition Analyzer screen.
class FoodScannerScreen extends StatefulWidget {
  const FoodScannerScreen({super.key});

  @override
  State<FoodScannerScreen> createState() => _FoodScannerScreenState();
}

class _FoodScannerScreenState extends State<FoodScannerScreen> {
  String _selectedSlot = 'Breakfast';
  String? _pendingImagePath;
  final _hintController = TextEditingController();
  bool _analyzing = false;
  FoodScanEntry? _latestResult;

  static const List<String> _slots = [
    'Breakfast',
    'Morning Snack',
    'Lunch',
    'Evening Snack',
    'Dinner',
  ];

  @override
  void dispose() {
    _hintController.dispose();
    super.dispose();
  }

  Future<void> _pickAndScan(String source) async {
    try {
      final path = await MediaPickerService.pickFoodImage(source: source);
      if (path == null) return;
      setState(() => _pendingImagePath = path);
      await _runAnalysis();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not access $source: $e'),
          backgroundColor: AppColors.coral,
        ),
      );
    }
  }

  Future<void> _runAnalysis() async {
    if (_pendingImagePath == null && _hintController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload/take a food photo or enter a meal name first.'),
        ),
      );
      return;
    }

    setState(() => _analyzing = true);
    final profile = context.read<UserProvider>().profile;
    final lang = context
        .read<LocaleProvider>()
        .resolveAiLanguage(userMessage: _hintController.text.trim());
    final entry = await FoodScannerService.analyzeFoodPhoto(
      imagePath: _pendingImagePath,
      mealSlot: _selectedSlot,
      userHint: _hintController.text.trim(),
      profile: profile,
      languageCode: lang,
    );
    if (!mounted) return;
    await context.read<FoodScanProvider>().addScan(entry);
    final wellness = context.read<WellnessProvider>();
    if (!wellness.todayMealsDone.contains(_selectedSlot)) {
      await wellness.toggleMeal(_selectedSlot);
    }
    if (!mounted) return;
    setState(() {
      _analyzing = false;
      _latestResult = entry;
      _hintController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scanProv = context.watch<FoodScanProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Food Scanner 📸'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Daily Nutrition Summary Card
            GlowCard(
              gradient: AppColors.sunsetGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Today\'s Estimated Nutrition',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${scanProv.todayCalories} kcal (estimated)',
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MacroPill('Protein',
                          '${scanProv.todayProtein.toStringAsFixed(0)}g'),
                      _MacroPill(
                          'Carbs', '${scanProv.todayCarbs.toStringAsFixed(0)}g'),
                      _MacroPill(
                          'Fat', '${scanProv.todayFat.toStringAsFixed(0)}g'),
                      _MacroPill(
                          'Fiber', '${scanProv.todayFiber.toStringAsFixed(0)}g'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Meal Slot & Photo Upload Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('1. Choose Meal Slot',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _slots.map((s) {
                      return ChoiceChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        selected: _selectedSlot == s,
                        selectedColor: AppColors.pinkLight,
                        onSelected: (_) => setState(() => _selectedSlot = s),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _hintController,
                    decoration: const InputDecoration(
                      labelText: 'Food name / portion note (optional)',
                      hintText: 'e.g., 2 Idli + Sambar, Poha, Chapati + Dal',
                      prefixIcon: Icon(Icons.restaurant_menu_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_pendingImagePath != null &&
                      File(_pendingImagePath!).existsSync())
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(_pendingImagePath!),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _analyzing ? null : () => _pickAndScan('camera'),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Camera'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _analyzing ? null : () => _pickAndScan('gallery'),
                          icon:
                              const Icon(Icons.photo_library_rounded, size: 18),
                          label: const Text('Upload Photo'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lavenderDark,
                      ),
                      onPressed: _analyzing ? null : _runAnalysis,
                      icon: _analyzing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: Text(
                          _analyzing ? 'Analyzing Meal...' : 'Analyze Meal'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Latest Result Card (PLUS, MINUS, Suggestions, Edit)
            if (_latestResult != null) ...[
              _buildAnalysisCard(context, _latestResult!, scanProv),
              const SizedBox(height: 16),
            ],

            // Visual Estimate Disclaimer
            GlowCard(
              backgroundColor: AppColors.coralLight.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark ? 0.1 : 1,
              ),
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.coral, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Food image analysis provides visual estimates only — not exact calories or nutrients. Tap "Edit Food / Portion" on any scan to refine details.',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Meal History
            const SectionHeader(
              title: 'Scanned Meal History',
              icon: Icons.history_rounded,
            ),
            if (scanProv.entries.isEmpty)
              const GlowCard(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'No meals scanned yet. Take a food photo or enter a dish above!',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              ...scanProv.entries.map((e) => GlowCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => setState(() => _latestResult = e),
                    child: Row(
                      children: [
                        if (e.imagePath != null && File(e.imagePath!).existsSync())
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(e.imagePath!),
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.mint.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                                child: Text('🍽️',
                                    style: TextStyle(fontSize: 22))),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.foodName,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)),
                              Text(
                                '${e.mealSlot} • ~${e.caloriesKcal} kcal • P:${e.proteinGrams.toStringAsFixed(0)}g C:${e.carbsGrams.toStringAsFixed(0)}g F:${e.fatGrams.toStringAsFixed(0)}g',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                              Text(
                                DateFormat('MMM d, h:mm a').format(e.timestamp),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: cs.onSurface.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () =>
                              _showCorrectionDialog(context, e, scanProv),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisCard(
      BuildContext context, FoodScanEntry item, FoodScanProvider scanProv) {
    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.mealSlot}: ${item.foodName}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Portion: ${item.portionSize} • ~${item.caloriesKcal} kcal (est.)',
                      style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.lavenderDark,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () =>
                    _showCorrectionDialog(context, item, scanProv),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const Text('Edit'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _BadgeChip('Protein: ${item.proteinGrams}g', AppColors.mintDark),
              _BadgeChip('Carbs: ${item.carbsGrams}g', AppColors.skyBlue),
              _BadgeChip('Fat: ${item.fatGrams}g', AppColors.peach),
              _BadgeChip('Fiber: ${item.fiberGrams}g', AppColors.lavenderDark),
            ],
          ),
          if (item.keyNutrients.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Key Nutrients: ${item.keyNutrients.join(', ')}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
          const Divider(height: 20),

          // PLUS
          const Text('✅ Food Benefits (PLUS)',
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mintDark)),
          const SizedBox(height: 4),
          ...item.plusBenefits.map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• $b', style: const TextStyle(fontSize: 12.5)),
              )),
          const SizedBox(height: 10),

          // MINUS
          const Text('⚠️ Food Limitations (MINUS)',
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.deepOrange)),
          const SizedBox(height: 4),
          ...item.minusLimitations.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• $m', style: const TextStyle(fontSize: 12.5)),
              )),
          const SizedBox(height: 10),

          // AI Suggestions
          const Text('💡 AI Food Suggestions',
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lavenderDark)),
          const SizedBox(height: 4),
          ...item.suggestions.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• $s', style: const TextStyle(fontSize: 12.5)),
              )),
          if (item.nextMealSuggestion.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('🍽️ ${item.nextMealSuggestion}',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Explain in:',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
              for (final opt in const [
                ('ta', 'Tamil'),
                ('tanglish', 'Tanglish'),
                ('en', 'English'),
              ])
                ActionChip(
                  label: Text(opt.$2, style: const TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    final localeProv = context.read<LocaleProvider>();
                    final profile = context.read<UserProvider>().profile;
                    await localeProv.setAiPreferredLanguage(opt.$1);
                    final updated = FoodScannerService.analyzeFromFoodName(
                      foodQuery: item.foodName,
                      mealSlot: item.mealSlot,
                      imagePath: item.imagePath,
                      profile: profile,
                      portionMultiplier: item.portionMultiplier,
                      customPortion: item.portionSize,
                      languageCode: opt.$1,
                    );
                    if (mounted) setState(() => _latestResult = updated);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showCorrectionDialog(
    BuildContext context,
    FoodScanEntry item,
    FoodScanProvider scanProv,
  ) {
    final nameCtrl = TextEditingController(text: item.foodName);
    double multiplier = item.portionMultiplier;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Correct Food & Portion'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Food name'),
              ),
              const SizedBox(height: 12),
              const Text('Portion Size:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [0.5, 1.0, 1.5, 2.0].map((m) {
                  return ChoiceChip(
                    label: Text('${m}x'),
                    selected: multiplier == m,
                    onSelected: (_) => setModalState(() => multiplier = m),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final profile = context.read<UserProvider>().profile;
                await scanProv.updateScanCorrection(
                  id: item.id,
                  correctedFoodName: nameCtrl.text.trim().isEmpty
                      ? item.foodName
                      : nameCtrl.text.trim(),
                  portionMultiplier: multiplier,
                  portionLabel: '${multiplier}x serving',
                  profile: profile,
                );
                if (!mounted) return;
                final updated = scanProv.entries.firstWhere(
                  (e) => e.id == item.id,
                  orElse: () => item,
                );
                setState(() => _latestResult = updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  final String label;
  final String value;

  const _MacroPill(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          Text(label,
              style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String text;
  final Color color;

  const _BadgeChip(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
            fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
