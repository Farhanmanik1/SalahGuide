# 🚀 SalatGuard SaaS Implementation Guide

## Overview

SalatGuard is now a **complete freemium SaaS system** with three pricing tiers, feature gating, and high-conversion UI.

---

## 📊 Pricing Model

| Plan | Price | Billing | Core Value |
|------|-------|---------|-----------|
| **FREE** | ₹0 | - | Awareness + basic discipline |
| **PRO** | ₹199/mo or ₹1199/yr | Monthly/Yearly | Full control + analytics |
| **FAMILY** | ₹499/mo or ₹2999/yr | Monthly/Yearly | Shared discipline (4 members) |

### Conversion Strategy

- **Free** → Users experience app locking limits (max 2 apps)
- **Trigger-based** → When they hit limits, paywall shows
- **Non-aggressive** → Only when they try to use premium features
- **Psychological** → "Upgrade to unlock" not "upgrade or you can't use the app"

---

## 🏗️ Architecture

### Core Files Created

#### 1. **Subscription Models** (`lib/data/models/subscription_models.dart`)

```dart
enum Plan { free, pro, family }

class PlanDetails {
  // All feature flags per plan
  int maxAppsToBlock;      // FREE: 2, PRO/FAMILY: unlimited
  bool fullPhoneLock;      // FREE: false, PRO/FAMILY: true
  bool customDurations;    // FREE: false, PRO/FAMILY: true
  bool advancedScheduling; // FREE: false, PRO/FAMILY: true
  bool streakTracking;     // FREE: false, PRO/FAMILY: true
  bool analytics;          // FREE: false, PRO/FAMILY: true
  bool noAds;             // FREE: false, PRO/FAMILY: true
  int maxFamilyMembers;    // FREE: 1, PRO: 1, FAMILY: 4
}

class UserSubscription {
  Plan plan;              // Current plan
  DateTime startDate;     // When subscription started
  DateTime endDate;       // When subscription expires
  bool isActive;          // Is subscription valid?
}

class FamilyAccount {
  List<String> memberIds; // Max 4 members
  Plan currentPlan;       // All members share this plan
}
```

#### 2. **Entitlements System** (`lib/domain/repositories/entitlements_repository.dart`)

This is where ALL feature access is checked:

```dart
// In your code, ALWAYS check entitlements:

bool canAddMoreApps = ref.watch(entitlementsProvider).canBlockMoreApps(currentCount);
if (!canAddMoreApps) {
  // Show upgrade dialog
  UpgradeDialog.show(
    context: context,
    featureName: 'Unlimited App Blocking',
    description: 'Add more apps to lock during prayer',
    requiredPlan: Plan.pro,
    onUpgrade: () => showPaywall(),
  );
}
```

#### 3. **Paywall UI** (`lib/features/paywall/paywall_screen.dart`)

High-converting paywall with:
- ✅ Yearly vs Monthly toggle (49% savings badge)
- ✅ Pro vs Family plans visible
- ✅ Feature lists per plan
- ✅ CTA button
- ✅ Trust signals (free trial, cancel anytime)
- ✅ Privacy/Terms links

#### 4. **Upgrade Dialog** (`lib/features/paywall/upgrade_dialog.dart`)

Smart dialog that appears when users hit feature limits:
- Non-intrusive (not full screen)
- Clear value prop
- Direct to paywall
- "Maybe Later" option (builds trust)

---

## 🔐 Feature Gating Implementation

### Example: Blocking More Apps

**Current User State:**
```dart
User is FREE with 2 blocked apps
Tries to add a 3rd app → BLOCKED
```

**Implementation:**
```dart
// In your app blocking screen
final entitlements = ref.watch(entitlementsProvider);
final canAddMore = entitlements.canBlockMoreApps(currentAppCount);

if (!canAddMore) {
  UpgradeDialog.show(
    context: context,
    featureName: 'Unlimited App Blocking',
    description: 'Upgrade to PRO to block unlimited apps during prayer times.',
    requiredPlan: Plan.pro,
    onUpgrade: () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PaywallScreen()),
      );
    },
  );
  return; // Don't add the app
}

// If user is PRO/FAMILY, proceed
addAppToBlockList(app);
```

### All Feature Gates

```dart
// Feature: Full phone lock
entitlements.canUseFullPhoneLock()         // FREE: false → SHOW PAYWALL
                                           // PRO/FAMILY: true

// Feature: Custom lock durations
entitlements.canCustomizeLockDurations()   // FREE: false → SHOW PAYWALL
                                           // PRO/FAMILY: true

// Feature: Advanced scheduling
entitlements.canUseAdvancedScheduling()    // FREE: false → SHOW PAYWALL
                                           // PRO/FAMILY: true

// Feature: Prayer streaks
entitlements.hasStreakTracking()           // FREE: false → SHOW PAYWALL
                                           // PRO/FAMILY: true

// Feature: Analytics
entitlements.hasAnalytics()                // FREE: false → SHOW PAYWALL
                                           // PRO/FAMILY: true

// Feature: No ads
entitlements.showAds()                     // FREE: true (show ads)
                                           // PRO/FAMILY: false (no ads)

// Feature: Family plan
entitlements.canCreateFamily()             // FREE/PRO: false → SHOW PAYWALL
                                           // FAMILY: true
```

---

## 💳 Subscription Backend (Next Steps)

### Option 1: RevenueCat (Recommended)

RevenueCat handles Apple/Google subscriptions + analytics.

**Setup:**
```dart
// In pubspec.yaml
dependencies:
  purchases_flutter: ^7.0.0

// In Firebase Cloud Functions
// Sync RevenueCat entitlements to Firestore
// When user subscribes → update Firestore:
{
  "userId": "user123",
  "plan": "pro",
  "isActive": true,
  "startDate": "2026-04-28",
  "endDate": "2026-05-28"
}

// In your app, check Firestore:
final subscription = await firestore
  .collection('subscriptions')
  .doc(userId)
  .get();

ref.read(entitlementsProvider.notifier)
  .setSubscription(UserSubscription.fromJson(subscription.data()));
```

### Option 2: Google Play Billing (Alternative)

Direct integration with Google Play Billing Library.

**Simpler but more manual.**

---

## 📱 Integration Points

### 1. Update Home/Prayers Screen

```dart
// In prayers_screen.dart
Widget _buildPrayerCard(Prayer prayer) {
  return GestureDetector(
    onTap: () {
      // If user wants custom duration, check entitlements
      final canCustomize = ref.watch(entitlementsProvider)
        .canCustomizeLockDurations();
      
      if (!canCustomize) {
        UpgradeDialog.show(
          context: context,
          featureName: 'Custom Lock Durations',
          description: 'Set custom prayer lock times for each salah.',
          requiredPlan: Plan.pro,
          onUpgrade: () => showPaywall(),
        );
        return;
      }
      
      // Show duration editor
    },
    child: /* prayer card UI */
  );
}
```

### 2. Update App Blocking Logic

```dart
// In settings when adding apps to block
void addAppToBlockList(String packageName) async {
  final entitlements = ref.read(entitlementsProvider);
  final currentCount = blockedApps.length;
  
  if (!entitlements.canBlockMoreApps(currentCount)) {
    UpgradeDialog.show(
      context: context,
      featureName: 'Unlimited App Blocking',
      description: 'Upgrade to PRO to block unlimited apps.',
      requiredPlan: Plan.pro,
      onUpgrade: showPaywall,
    );
    return;
  }
  
  // Add the app
  blockedApps.add(packageName);
  await saveToPreferences();
}
```

### 3. Update Settings Screen

```dart
// In settings_screen.dart
// Show "Analytics" section only for PRO users
if (ref.watch(entitlementsProvider).hasAnalytics()) {
  _buildAnalyticsSection();
} else {
  _buildAnalyticsLockedSection(onUpgrade: showPaywall);
}

// Show "Streak Tracking" only for PRO users
if (ref.watch(entitlementsProvider).hasStreakTracking()) {
  _buildStreakSection();
}
```

### 4. Show Ads Only on Free Plan

```dart
// Anywhere in your app
if (ref.watch(entitlementsProvider).showAds()) {
  AdBanner(
    adUnitId: 'ca-app-pub-xxxxx',
  );
}
```

---

## 🎯 Paywall Show Triggers

### When to Show Paywall

1. **Explicit** - User taps "Upgrade" button in Settings
2. **Trigger-based** - User hits feature limit (tries to add 3rd app)
3. **Strategic** - After they use app for 3 days (optional)
4. **Bottom Sheet** - Show after completing their first prayer lock

### Implementation

```dart
// Always follow this pattern:

// 1. Check entitlements
final canUseFeature = ref.watch(entitlementsProvider).featureCheck();

// 2. If false, show dialog (not aggressive)
if (!canUseFeature) {
  UpgradeDialog.show(...);
  return; // Don't proceed
}

// 3. If true, proceed normally
doFeature();
```

---

## 📊 Metrics to Track

Add Firebase Analytics events:

```dart
// When user hits a feature limit
analytics.logEvent(
  name: 'feature_limit_hit',
  parameters: {
    'feature': 'app_blocking',
    'current_plan': 'free',
    'trigger': 'tried_to_add_3rd_app',
  },
);

// When paywall is shown
analytics.logEvent(
  name: 'paywall_shown',
  parameters: {
    'feature': 'unlimited_app_blocking',
    'plan': 'free',
  },
);

// When user subscribes
analytics.logEvent(
  name: 'subscription_started',
  parameters: {
    'plan': 'pro',
    'billing_period': 'monthly',
    'price': 199,
  },
);
```

Monitor these in Firebase Console:
- **Conversion Rate** - Free → Paid
- **DAU** - Daily active users
- **Retention** - Day 1, 7, 30
- **ARPU** - Average revenue per user
- **Churn** - Users who cancel

---

## 🔄 User Journey

### Day 1: Install
```
User: Free plan
Can: 2 apps, basic notifications
Cannot: Full lock, custom durations, analytics
```

### Day 3: Hits Limit
```
User: Tries to add 3rd app
Action: Show upgrade dialog
Result: Some upgrade, some dismiss
```

### Day 7: Deeper Engagement
```
User (if still active): Wants customization
Action: Show paywall naturally
Result: Higher conversion (they've used it 7 days)
```

### After Subscription
```
User: All features unlocked
Experience: Smooth, no more dialogs
Retention: Higher (sunk cost + value received)
```

---

## 🎨 UI/UX Best Practices

✅ **Do:**
- Show paywall only when user WANTS a feature
- Make paywall beautiful and clear
- Offer yearly (cheaper) as option
- Include "Cancel anytime" copy
- Show what they get per plan

❌ **Don't:**
- Force login on free users
- Show aggressive pop-ups
- Hide paywall pricing
- Make it hard to dismiss dialogs
- Change features after purchase

---

## 🚀 Deployment Checklist

- [ ] Add subscription models
- [ ] Implement entitlements provider
- [ ] Create paywall UI
- [ ] Create upgrade dialog
- [ ] Gate all premium features
- [ ] Add analytics events
- [ ] Setup RevenueCat/Google Play Billing
- [ ] Test free → paid flow
- [ ] A/B test pricing
- [ ] Monitor metrics
- [ ] Optimize based on data

---

## 💡 Revenue Projections

Assuming:
- **10,000 MAU** (monthly active users)
- **2% conversion** (free → paid)
- **200 paying users**
- **60% stay on PRO (₹199/mo)** = 120 users × ₹199 = ₹23,880
- **40% upgrade to FAMILY (₹499/mo)** = 80 users × ₹499 = ₹39,920

**Monthly Revenue: ~₹63,800**

**Annual Revenue: ~₹7.7 lakhs**

With 1% monthly churn and 5% new signups:
- Year 2: **₹12+ lakhs**
- Year 3: **₹20+ lakhs**

**Key:** Freemium is volume game. Optimize for DAU, then conversion.

---

## 📞 Next Steps

1. **Implement RevenueCat** - Handle subscriptions
2. **Add Firebase Auth** - Optional login for PRO/FAMILY
3. **Gate all premium features** - Use entitlements everywhere
4. **Track metrics** - Firebase Analytics
5. **A/B test** - Price, paywall design, timing
6. **Optimize retention** - Most important metric

---

**Built with SaaS best practices from Stripe, Microsoft, & Independent Management Consultants.**

Good luck! 🚀
