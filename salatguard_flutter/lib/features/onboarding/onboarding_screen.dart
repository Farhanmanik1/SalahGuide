import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:installed_apps/app_info.dart';
import '../../core/theme.dart';
import '../../data/local/preferences.dart';
import '../../data/repositories/installed_apps_repository.dart';
import '../../data/repositories/app_blocking_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../../data/models/subscription_models.dart';
import '../paywall/upgrade_dialog.dart';
import 'onboarding_app_blocking_step.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _currentStep = 0;
  Set<String> _completedSteps = {};
  bool _showingProModal = false;

  // Interactive onboarding steps
  final _steps = const [
    _OnboardingStep(
      title: 'Welcome to SalahGuard',
      description: 'Your personal companion for Islamic learning and prayer discipline',
      icon: Icons.mosque_rounded,
      action: 'Let\'s get started!',
    ),
    _OnboardingStep(
      title: '📖 Learn the Quran',
      description: 'Read, study, and understand the Quran\n\nTap the button below to explore',
      icon: Icons.menu_book_rounded,
      action: 'Open Quran',
      route: '/quran',
    ),
    _OnboardingStep(
      title: '📜 Explore Hadith',
      description: 'Browse 22,000+ authentic hadith narrations\n\nTap to discover Islamic wisdom',
      icon: Icons.auto_stories,
      action: 'Open Hadith',
      route: '/hadith',
    ),
    _OnboardingStep(
      title: '⏰ Check Prayer Times',
      description: 'Never miss a prayer with accurate times\n\nTap to see your schedule',
      icon: Icons.schedule,
      action: 'View Prayer Times',
      isHome: true,
    ),

    _OnboardingStep(
      title: '🧭 Qibla Compass',
      description: 'Find the direction to Mecca from anywhere\n\nTap to explore',
      icon: Icons.explore,
      action: 'Open Compass',
      route: '/qibla',
    ),
    _OnboardingStep(
      title: '📿 Tasbih Counter',
      description: 'Track your dhikr and prayers\n\nTap to use the counter',
      icon: Icons.circle_outlined,
      action: 'Open Tasbih',
      route: '/tasbih',
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Show welcome, then auto-advance after 2 seconds
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _nextStep();
    });
  }

  void _nextStep() async {
    final nextStep = _currentStep + 1;

    // On first step, create the Firestore document explicitly
    if (_currentStep == 0) {
      debugPrint('[Onboarding] First step - creating Firestore document');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Setting up your account...'), duration: Duration(seconds: 2)),
        );
      }

      try {
        final userId = await ref.read(userIdProvider.future);
        debugPrint('[Onboarding] User ID: $userId, document will be created on next step');
      } catch (e) {
        debugPrint('[Onboarding] Error getting user ID: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error setting up account: $e'), backgroundColor: AppTheme.error),
          );
        }
        return;
      }
    }

    if (nextStep < _steps.length) {
      debugPrint('[Onboarding] Advancing from step $_currentStep to $nextStep');
      if (mounted) setState(() => _currentStep = nextStep);
    } else {
      debugPrint('[Onboarding] All steps completed, showing app blocking step');
      _showAppBlockingStep();
    }
  }

  void _showAppBlockingStep() async {
    try {
      final userId = await ref.read(userIdProvider.future);
      final subscription = await ref.read(userSubscriptionProvider.future);

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => OnboardingAppBlockingStep(
              userId: userId,
              currentPlan: subscription.activePlan,
              onComplete: () {
                // Pop the app blocking screen then finish onboarding
                if (mounted) Navigator.pop(context);
                _finishOnboarding();
              },
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error in _showAppBlockingStep: $e');
      if (mounted) _finishOnboarding();
    }
  }

  void _handleStepAction() async {
    final step = _steps[_currentStep];
    debugPrint('[Onboarding] Step $_currentStep action: ${step.action}, route: ${step.route}');

    // For steps with routes, navigate and wait for return
    if (step.route != null && step.route!.isNotEmpty && step.route != '/') {
      debugPrint('[Onboarding] Pushing route: ${step.route}');
      try {
        final result = await context.push(step.route!);
        debugPrint('[Onboarding] Returned from route: ${step.route}, mounted: $mounted');
        // After returning from navigation, advance to next step
        if (mounted) {
          Future.delayed(const Duration(milliseconds: 100), () {
            debugPrint('[Onboarding] After delay, calling _nextStep()');
            if (mounted) _nextStep();
          });
        }
      } catch (e) {
        debugPrint('[Onboarding] Navigation error: $e');
        // Still advance even if navigation fails
        if (mounted) _nextStep();
      }
    } else {
      debugPrint('[Onboarding] No route for this step, just advancing');
      _nextStep();
    }
  }

  void _showProModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).brightness == Brightness.dark
            ? AppTheme.cardDark
            : AppTheme.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.workspace_premium, color: AppTheme.accent, size: 40),
              ),
              const SizedBox(height: 20),
              const Text(
                'Unlock Full Potential',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Upgrade to Pro for:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 12),
              _proBenefit('🔓 Unlimited App Blocking'),
              _proBenefit('🔒 Full Phone Lock'),
              _proBenefit('👨‍👩‍👧‍👦 Family Mode'),
              _proBenefit('⏳ Ad-free Experience'),
              _proBenefit('🚀 Priority Support'),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/paywall');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Upgrade to Pro', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _finishOnboarding();
                  },
                  child: Text(
                    'Continue as Free',
                    style: TextStyle(color: Theme.of(ctx).brightness == Brightness.dark
                        ? AppTheme.textSubDark
                        : AppTheme.textSubLight),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _proBenefit(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(text, style: const TextStyle(fontSize: 13, height: 1.5)),
    );
  }

  Future<void> _finishOnboarding() async {
    final prefs = ref.read(appPreferencesProvider);
    await prefs.setOnboardingDone();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final step = _steps[_currentStep];
    final progress = (_currentStep + 1) / _steps.length;

    return Scaffold(
      body: SafeArea(
        child: Container(
          color: isDark ? AppTheme.bgDark : AppTheme.bgLight,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: isDark ? AppTheme.borderDark : AppTheme.borderLight,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accent),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Step ${_currentStep + 1} of ${_steps.length}',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: Icon(step.icon, size: 60, color: AppTheme.accent),
              ),
              const SizedBox(height: 36),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      Text(
                        step.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textDark : AppTheme.textLight,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        step.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _handleStepAction,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: Text(
                          step.action,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_currentStep > 0)
                      TextButton(
                        onPressed: () => setState(() => _currentStep--),
                        child: Text(
                          'Back',
                          style: TextStyle(
                            color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingStep {
  final String title;
  final String description;
  final IconData icon;
  final String action;
  final String? route;
  final bool isHome;

  const _OnboardingStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.action,
    this.route,
    this.isHome = false,
  });
}
