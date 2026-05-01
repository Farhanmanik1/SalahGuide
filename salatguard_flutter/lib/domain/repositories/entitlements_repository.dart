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
    return currentCount < _planDetails.maxAppsToBlock;
  }

  bool canUseFullPhoneLock() {
    return _planDetails.fullPhoneLock;
  }

  bool canCustomizeLockDurations() {
    return _planDetails.customDurations;
  }

  bool canUseAdvancedScheduling() {
    return _planDetails.advancedScheduling;
  }

  bool hasStreakTracking() {
    return _planDetails.streakTracking;
  }

  bool hasAnalytics() {
    return _planDetails.analytics;
  }

  bool showAds() {
    return !_planDetails.noAds;
  }

  bool canCreateFamily() {
    return subscription.activePlan == Plan.family;
  }

  int getMaxFamilyMembers() {
    return _planDetails.maxFamilyMembers;
  }

  String getUpgradeMessage(String feature) {
    final currentPlan = subscription.activePlan;
    if (currentPlan == Plan.free) {
      return 'Upgrade to Pro to unlock $feature';
    } else if (currentPlan == Plan.pro) {
      return 'Upgrade to Family Plan to unlock $feature';
    }
    return '';
  }

  /// (#2) Fixed — accepts actual current count for app_blocking check
  bool shouldShowUpgradeFor(String feature, {int currentBlockedCount = 0}) {
    switch (feature) {
      case 'app_blocking':
        return !canBlockMoreApps(currentBlockedCount);
      case 'full_lock':
        return !canUseFullPhoneLock();
      case 'custom_durations':
        return !canCustomizeLockDurations();
      case 'advanced_scheduling':
        return !canUseAdvancedScheduling();
      case 'analytics':
        return !hasAnalytics();
      case 'family':
        return !canCreateFamily();
      default:
        return false;
    }
  }
}

final entitlementsProvider = FutureProvider<EntitlementsRepository>((ref) async {
  final subscription = await ref.watch(userSubscriptionProvider.future);
  return EntitlementsRepository(subscription);
});
