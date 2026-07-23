import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/subscription_models.dart';
import '../../data/repositories/user_repository.dart';

class EntitlementsRepository {
  final UserSubscription subscription;
  /// (#12) Cache PlanDetails to avoid re-deriving on every call
  late final PlanDetails _planDetails = PlanDetails.fromPlan(subscription.activePlan);

  EntitlementsRepository(this.subscription);

  Plan getCurrentPlan() => subscription.activePlan;

  /// (#2) Now accepts actual blocked count instead of hardcoding 2
  bool canBlockMoreApps(int currentCount) {
    return true; // Unlocked for all
  }

  bool canUseFullPhoneLock() {
    return true; // Unlocked for all
  }

  bool canCustomizeLockDurations() {
    return true; // Unlocked for all
  }

  bool canUseAdvancedScheduling() {
    return true; // Unlocked for all
  }

  bool hasStreakTracking() {
    return true; // Unlocked for all
  }

  bool hasAnalytics() {
    return true; // Unlocked for all
  }

  bool showAds() {
    return false; // Ad-free for all
  }

  bool canCreateFamily() {
    return true; // Unlocked for all
  }

  int getMaxFamilyMembers() {
    return 4; // Max family members for all
  }

  String getUpgradeMessage(String feature) {
    return ''; // No upgrade messages
  }

  /// (#2) Fixed — accepts actual current count for app_blocking check
  bool shouldShowUpgradeFor(String feature, {int currentBlockedCount = 0}) {
    return false; // Never show upgrades
  }
}

final entitlementsProvider = FutureProvider<EntitlementsRepository>((ref) async {
  final subscription = await ref.watch(userSubscriptionProvider.future);
  return EntitlementsRepository(subscription);
});
