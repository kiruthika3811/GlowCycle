import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/user_provider.dart';

/// Onboarding screen with swipeable pages that introduce the app,
/// PCOD/PCOS awareness, and prompt the user to create a profile.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = [
    _OnboardingPage(
      icon: Icons.favorite_rounded,
      iconColor: AppColors.pink,
      title: 'Welcome to GlowCycle 🌸',
      description:
          'Your personal wellness companion designed with care for you. '
          'Track your health, stay hydrated, eat right, and feel your best!',
      gradient: [Color(0xFFFCE4EC), Color(0xFFF8BBD0)],
    ),
    _OnboardingPage(
      icon: Icons.health_and_safety_rounded,
      iconColor: AppColors.lavender,
      title: 'Understanding PCOD & PCOS',
      description:
          'PCOD (Polycystic Ovarian Disease) and PCOS (Polycystic Ovary Syndrome) '
          'are common conditions that affect many women. Small lifestyle changes like '
          'healthy eating, regular exercise, and staying hydrated can make a big difference! 💜',
      gradient: [Color(0xFFF3E5F5), Color(0xFFE1BEE7)],
    ),
    _OnboardingPage(
      icon: Icons.spa_rounded,
      iconColor: AppColors.mint,
      title: 'Your Wellness Journey',
      description:
          'We\'ll help you track your periods, water intake, weight, and suggest '
          'foods & exercises that may help. Remember — you are not alone in this! '
          'Let\'s take small, consistent steps together 🌿',
      gradient: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
    ),
    _OnboardingPage(
      icon: Icons.person_rounded,
      iconColor: AppColors.peach,
      title: 'Let\'s Get Started!',
      description:
          'Create your profile so we can personalize your experience. '
          'All your data stays safely on your device — your privacy matters to us! 🔒',
      gradient: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _completeOnboarding() async {
    if (mounted) {
      final userProv = context.read<UserProvider>();
      if (userProv.isLoggedIn) {
        await userProv.completeOnboarding();
        if (mounted) {
          Navigator.pushReplacementNamed(context, '/profile-setup');
        }
      } else {
        Navigator.pushReplacementNamed(context, '/auth');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: _completeOnboarding,
                  child: Text(
                    _currentPage < _pages.length - 1 ? 'Skip' : '',
                    style: const TextStyle(
                      color: AppColors.textLight,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (page) => setState(() => _currentPage = page),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Illustration container
                        Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: page.gradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(40),
                            boxShadow: [
                              BoxShadow(
                                color: page.iconColor.withValues(alpha: 0.2),
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Icon(
                            page.icon,
                            size: 80,
                            color: page.iconColor,
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Title
                        Text(
                          page.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                            height: 1.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),

                        // Description
                        Text(
                          page.description,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textMedium,
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Page indicator dots
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: _currentPage == index ? 28 : 8,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? AppColors.lavender
                          : AppColors.lavender.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),

            // Next / Get Started button
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lavender,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _currentPage == _pages.length - 1
                        ? 'Create My Profile ✨'
                        : 'Next',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data class for onboarding page content
class _OnboardingPage {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final List<Color> gradient;

  const _OnboardingPage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.gradient,
  });
}
