import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';
import '../../data/models/subscription_models.dart';
import '../../services/subscription_service.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  bool _isYearly = true;
  Plan _selectedPlan = Plan.pro;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Listen for purchase success and auto-pop + show confirmation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.listen<PurchaseState>(purchaseStateProvider, (prev, state) {
        if (state == PurchaseState.success && mounted) {
          // Show confirmation SnackBar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('You\'re now on Pro! 🎉'),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              duration: const Duration(seconds: 3),
            ),
          );
          // Auto-pop the paywall
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) context.pop();
          });
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // (#6) Use theme colors instead of hardcoded white
    final bgColor = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.surfaceLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;
    final textColor = isDark ? AppTheme.textDark : AppTheme.textLight;
    final subColor = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;

    final proDetails = PlanDetails.pro();
    final familyDetails = PlanDetails.family();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        title: const Text('Upgrade'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Center(
              child: Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.workspace_premium, color: AppTheme.accent, size: 32),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Unlock Full Discipline',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: textColor),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose the plan that works for you',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: subColor),
            ),
            const SizedBox(height: 24),

            // Billing toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: Row(children: [
                Expanded(child: _periodButton('Monthly', !_isYearly, () => setState(() => _isYearly = false), cardBg, textColor)),
                Expanded(child: _periodButton(
                  'Yearly',
                  _isYearly,
                  () => setState(() => _isYearly = true),
                  cardBg,
                  textColor,
                  // (#14) Calculate savings dynamically
                  badge: 'Save ${proDetails.yearlySavingsPercent}%',
                )),
              ]),
            ),
            const SizedBox(height: 20),

            // Plan cards
            _planCard(
              plan: Plan.pro,
              details: proDetails,
              selected: _selectedPlan == Plan.pro,
              isYearly: _isYearly,
              onTap: () => setState(() => _selectedPlan = Plan.pro),
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              subColor: subColor,
            ),
            const SizedBox(height: 12),
            _planCard(
              plan: Plan.family,
              details: familyDetails,
              selected: _selectedPlan == Plan.family,
              isYearly: _isYearly,
              onTap: () => setState(() => _selectedPlan = Plan.family),
              cardBg: cardBg,
              borderColor: borderColor,
              textColor: textColor,
              subColor: subColor,
            ),
            const SizedBox(height: 24),

            // (#1) Subscribe button — real Google Play Billing
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSubscribe,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(
                        'Subscribe to ${_selectedPlan == Plan.pro ? "Pro" : "Family"}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
              ),
            ),
            const SizedBox(height: 12),

            // (#7) Restore purchases button
            Center(
              child: TextButton(
                onPressed: _isLoading ? null : _restorePurchases,
                child: Text(
                  'Restore Purchases',
                  style: TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // (#9) Privacy & Terms — real URL launcher
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _openUrl('https://salahguide.app/terms'),
                  child: Text('Terms of Service', style: TextStyle(fontSize: 11, color: subColor)),
                ),
                Text(' • ', style: TextStyle(color: subColor)),
                TextButton(
                  onPressed: () => _openUrl('https://salahguide.app/privacy'),
                  child: Text('Privacy Policy', style: TextStyle(fontSize: 11, color: subColor)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _periodButton(String label, bool selected, VoidCallback onTap, Color cardBg, Color textColor, {String? badge}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? Colors.white : textColor,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: selected ? Colors.white.withAlpha(50) : AppTheme.accent.withAlpha(25),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(badge, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: selected ? Colors.white : AppTheme.accent)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _planCard({
    required Plan plan,
    required PlanDetails details,
    required bool selected,
    required bool isYearly,
    required VoidCallback onTap,
    required Color cardBg,
    required Color borderColor,
    required Color textColor,
    required Color subColor,
  }) {
    final price = isYearly ? details.formattedYearlyPrice : details.formattedMonthlyPrice;
    final period = isYearly ? '/year' : '/month';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.accent : borderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withAlpha(25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    plan == Plan.pro ? Icons.bolt : Icons.people,
                    color: AppTheme.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(details.displayName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textColor)),
                      Text(details.description, style: TextStyle(fontSize: 12, color: subColor)),
                    ],
                  ),
                ),
                if (selected) const Icon(Icons.check_circle, color: AppTheme.accent, size: 24),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$price$period',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textColor),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: details.features.take(4).map((f) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check, color: AppTheme.accent, size: 14),
                  const SizedBox(width: 4),
                  Text(f, style: TextStyle(fontSize: 12, color: subColor)),
                ],
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  /// (#1) Real Google Play Billing purchase
  Future<void> _handleSubscribe() async {
    setState(() => _isLoading = true);
    try {
      final service = ref.read(subscriptionServiceProvider);
      String productId;
      if (_selectedPlan == Plan.pro) {
        productId = _isYearly ? SubscriptionService.proYearlyId : SubscriptionService.proMonthlyId;
      } else {
        productId = _isYearly ? SubscriptionService.familyYearlyId : SubscriptionService.familyMonthlyId;
      }

      final product = service.getProduct(productId);
      if (product != null) {
        await ref.read(purchaseStateProvider.notifier).purchaseProduct(product);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Product not available. Please try again later.'),
              backgroundColor: AppTheme.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Purchase failed: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// (#7) Restore purchases
  Future<void> _restorePurchases() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(subscriptionServiceProvider).restorePurchases();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Purchases restored successfully'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error restoring purchases: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to restore purchases'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
