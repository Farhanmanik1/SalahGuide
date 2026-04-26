import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<_OnboardingData> _pages = [
    const _OnboardingData(
      title: 'Digital Wellbeing',
      description: 'SalahGuard helps you stay focused during prayer times by locking distracting apps automatically.',
      image: 'onboarding_wellbeing',
    ),
    const _OnboardingData(
      title: 'Islamic Library',
      description: 'Access the complete Al-Quran and over 22,000 authentic Hadiths anytime, anywhere.',
      image: 'onboarding_library',
    ),
    const _OnboardingData(
      title: 'Cloud Sync',
      description: 'Your bookmarks and progress are securely synced to the cloud, accessible across all your devices.',
      image: 'onboarding_sync',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (ctx, i) => _OnboardingPage(data: _pages[i]),
              ),
            ),
            
            // Indicator and Buttons
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (idx) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _currentPage == idx ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == idx ? AppTheme.accent : (isDark ? AppTheme.borderDark : AppTheme.borderLight),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                        } else {
                          _finishOnboarding(context);
                        }
                      },
                      child: Text(_currentPage == _pages.length - 1 ? 'Get Started' : 'Next'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_currentPage < _pages.length - 1)
                    TextButton(
                      onPressed: () => _finishOnboarding(context),
                      child: Text('Skip', style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _finishOnboarding(BuildContext context) {
    ref.read(appPreferencesProvider).setOnboardingDone();
    context.go('/');
  }
}

class _OnboardingData {
  final String title, description, image;
  const _OnboardingData({required this.title, required this.description, required this.image});
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingData data;
  const _OnboardingPage({required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/${data.image}.png',
            height: 300,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 48),
          Text(
            data.title,
            style: GoogleFonts.inter(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: isDark ? AppTheme.textDark : AppTheme.textLight,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            data.description,
            style: TextStyle(
              fontSize: 16,
              height: 1.6,
              color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
