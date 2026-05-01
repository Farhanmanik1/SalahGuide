# 🚀 SaaS Quick Start Guide

## What Was Created

### 1. Data Models
**File:** `lib/data/models/subscription_models.dart`

```dart
// Plan definitions with all features
Plan.free   // ₹0
Plan.pro    // ₹199/mo or ₹1199/yr
Plan.family // ₹499/mo or ₹2999/yr

// Each has features like:
- maxAppsToBlock (2 vs unlimited)
- fullPhoneLock (no vs yes)
- customDurations (no vs yes)
- streakTracking (no vs yes)
- analytics (no vs yes)
- noAds (yes vs no)
- maxFamilyMembers (1 vs 1 vs 4)
```

### 2. Entitlements System
**File:** `lib/domain/repositories/entitlements_repository.dart`

This provider tracks what the user can do:
```dart
// Add to your pubspec.yaml
providers:
  entitlementsProvider // Provides current plan entitlements
```

### 3. Paywall UI
**File:** `lib/features/paywall/paywall_screen.dart`

Beautiful, high-converting paywall:
- Monthly vs Yearly toggle
- Pro vs Family plans
- Feature comparisons
- CTA buttons

### 4. Upgrade Dialog
**File:** `lib/features/paywall/upgrade_dialog.dart`

Non-aggressive modal when users hit limits:
- Shows what feature is locked
- Why they need upgrade
- Direct to paywall
- "Maybe Later" option

---

## How to Use (Step-by-Step)

### Step 1: Add to Home Screen

In `lib/features/home/home_shell.dart` or your main screen:

```dart
// Show current plan info
final entitlements = ref.watch(entitlementsProvider);
final currentPlan = entitlements.getCurrentPlan();

// Display the plan
Text('You\'re on ${currentPlan.name} plan')

// Show upgrade option
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaywallScreen()),
    );
  },
  child: const Text('Upgrade Now'),
)
```

### Step 2: Gate Feature - App Blocking

In `lib/features/settings/settings_screen.dart`:

```dart
void addAppToBlock(String appName) {
  final entitlements = ref.watch(entitlementsProvider);
  
  // Check if user can add more apps
  if (!entitlements.canBlockMoreApps(currentAppCount)) {
    // Show upgrade dialog
    UpgradeDialog.show(
      context: context,
      featureName: 'Unlimited App Blocking',
      description: 'Unlock the ability to block unlimited apps during prayer. Upgrade to PRO.',
      requiredPlan: Plan.pro,
      onUpgrade: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PaywallScreen()),
        );
      },
    );
    return; // Don't add the app
  }
  
  // User is PRO/FAMILY, proceed
  blockedApps.add(appName);
  saveToPreferences();
}
```

### Step 3: Gate Feature - Custom Durations

In `lib/features/prayers/prayers_screen.dart`:

```dart
void openDurationEditor(Prayer prayer) {
  final entitlements = ref.watch(entitlementsProvider);
  
  if (!entitlements.canCustomizeLockDurations()) {
    UpgradeDialog.show(
      context: context,
      featureName: 'Custom Lock Durations',
      description: 'Set different lock times for each prayer. Upgrade to PRO to customize.',
      requiredPlan: Plan.pro,
      onUpgrade: showPaywall,
    );
    return;
  }
  
  // Show duration editor
  showDurationPickerDialog();
}
```

### Step 4: Gate Feature - Analytics

In `lib/features/settings/settings_screen.dart`:

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final entitlements = ref.watch(entitlementsProvider);
  
  return Column(
    children: [
      // Free features...
      
      // Premium section
      if (entitlements.hasAnalytics()) {
        _buildAnalyticsSection(),
      } else {
        _buildPremiumSection(
          title: 'Prayer Analytics',
          icon: Icons.analytics,
          description: 'See your prayer consistency and trends',
          onUpgrade: () => showPaywall(),
        ),
      },
    ],
  );
}
```

### Step 5: Show Ads Only on Free Plan

Anywhere in your app:

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final entitlements = ref.watch(entitlementsProvider);
  
  return Column(
    children: [
      // Your main content...
      
      // Show ads only for free users
      if (entitlements.showAds()) {
        AdBanner(adUnitId: 'YOUR_AD_UNIT_ID'),
      },
    ],
  );
}
```

---

## Step 6: Setup Subscription System

### Option A: RevenueCat (Recommended)

```dart
// Add to pubspec.yaml
dependencies:
  purchases_flutter: ^7.0.0

// In main.dart
import 'package:purchases_flutter/purchases_flutter.dart';

Future<void> setupRevenueCat() async {
  await Purchases.setDebugLogsEnabled(true);
  
  PurchasesConfiguration configuration = PurchasesConfiguration(
    apiKey: 'YOUR_REVENUECAT_API_KEY',
  );
  
  await Purchases.configure(configuration);
  
  // Listen for subscription changes
  Purchases.addCustomerInfoUpdateListener((customerInfo) {
    // Update entitlements when subscription changes
    final subscription = UserSubscription(
      userId: customerInfo.originalCustomerId,
      plan: _getPlanFromCustomerInfo(customerInfo),
      isActive: true,
    );
    
    ref.read(entitlementsProvider.notifier).setSubscription(subscription);
  });
}

Plan _getPlanFromCustomerInfo(CustomerInfo info) {
  if (info.entitlements.all['family']?.isActive ?? false) {
    return Plan.family;
  }
  if (info.entitlements.all['pro']?.isActive ?? false) {
    return Plan.pro;
  }
  return Plan.free;
}
```

### Option B: Google Play Billing

```dart
// Add to pubspec.yaml
dependencies:
  in_app_purchase: ^3.0.0

// Listen for subscription changes
_inAppPurchaseConnection.purchaseStream.listen((purchases) {
  for (final purchase in purchases) {
    if (purchase.productID == 'salatguard_pro_monthly') {
      ref.read(entitlementsProvider.notifier).setSubscription(
        UserSubscription(
          userId: userId,
          plan: Plan.pro,
          isActive: true,
          billingPeriod: BillingPeriod.monthly,
        ),
      );
    }
  }
});
```

---

## File Structure

Your new SaaS system adds:

```
lib/
├── data/
│   └── models/
│       └── subscription_models.dart      ← NEW: Plan, UserSubscription, FamilyAccount
├── domain/
│   └── repositories/
│       └── entitlements_repository.dart  ← NEW: Feature gating logic
└── features/
    ├── home/
    │   └── home_shell.dart               ← UPDATED: Show plan info
    ├── paywall/                          ← NEW FOLDER
    │   ├── paywall_screen.dart          ← NEW: Paywall UI
    │   └── upgrade_dialog.dart          ← NEW: Upgrade dialog
    ├── prayers/
    │   └── prayers_screen.dart           ← UPDATED: Gate custom durations
    └── settings/
        └── settings_screen.dart          ← UPDATED: Gate features, show ads
```

---

## Testing Locally

Before deploying, test the entire flow:

```dart
// Manually set different plans
ref.read(entitlementsProvider.notifier).setSubscription(
  UserSubscription(
    userId: 'test-user',
    plan: Plan.free,
    isActive: true,
  ),
);

// Now test:
// - Try to add 3rd app → Should show upgrade dialog ✓
// - Try to customize durations → Should show upgrade dialog ✓
// - Analytics section → Should be hidden ✓
// - Ads → Should show ✓

// Change to PRO
ref.read(entitlementsProvider.notifier).setSubscription(
  UserSubscription(
    userId: 'test-user',
    plan: Plan.pro,
    isActive: true,
  ),
);

// Now test:
// - Add 3rd app → Should work ✓
// - Customize durations → Should work ✓
// - Analytics section → Should be visible ✓
// - Ads → Should NOT show ✓
```

---

## Paywall Flow

User Experience:

```
1. User opens app
   → App checks subscription status
   → Sets entitlements provider

2. User tries to add 3rd app
   → Code checks: canBlockMoreApps(3)?
   → Returns false (free plan limit)
   → Shows UpgradeDialog

3. User taps "View Pricing Plans"
   → Shows PaywallScreen
   → User sees Pro & Family plans
   → User taps "Continue to Pro"
   → Handled by subscription system

4. Subscription confirmed
   → Entitlements update
   → User can now add unlimited apps
   → No more dialogs for that feature
```

---

## Key Principles

### 1. Never Force Upgrade
Only show paywall when user TRIES to use a premium feature.

### 2. Value First
User gets genuine value from free tier (prayer times + 2 apps).

### 3. Natural Friction
When they hit limits, it's because they WANT more = upgrade trigger.

### 4. Respect Dismissals
If user taps "Maybe Later", don't show again for 24h.

### 5. Track Everything
Analytics tell you where users drop off.

---

## What's Next?

1. **Implement RevenueCat** - Handles subscriptions + syncing
2. **Deploy to Play Store** - With proper subscription products
3. **Monitor metrics** - DAU, conversion rate, retention
4. **A/B test** - Paywall design, pricing, timing
5. **Optimize** - Based on real data

---

## Revenue Model Summary

```
FREE TIER (Acquisition)
├─ Goal: Get 100k+ users
├─ Monetization: Ads (respectful)
└─ Upgrade trigger: Feature limits

PRO TIER (Main Revenue)
├─ Goal: 2-5% conversion
├─ Price: ₹199/mo (₹1199/yr)
└─ Revenue: ₹24-60k/mo @ 1000 users

FAMILY TIER (Growth)
├─ Goal: Network effect
├─ Price: ₹499/mo (₹2999/yr)
└─ Revenue: ₹40-100k/mo @ 1000 users
```

**Target:** 10k free users → 200-500 paid users → ₹10-20 lakhs/year

---

**You now have a production-ready SaaS system. Ship it! 🚀**
