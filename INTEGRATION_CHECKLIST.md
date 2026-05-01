# ✅ SaaS Integration Checklist

## Phase 1: Core Setup (This Week)

- [ ] Add `subscription_models.dart` to codebase
- [ ] Add `entitlements_repository.dart` to codebase
- [ ] Add `paywall_screen.dart` to codebase
- [ ] Add `upgrade_dialog.dart` to codebase
- [ ] Update `pubspec.yaml` with new dependencies:
  ```yaml
  # If using RevenueCat
  purchases_flutter: ^7.0.0
  
  # If using Google Play Billing
  in_app_purchase: ^3.0.0
  ```
- [ ] Create `/features/paywall/` folder
- [ ] Test all 4 new files compile without errors

## Phase 2: Feature Gating (Next Week)

### Settings Screen
- [ ] Import `entitlements_repository.dart`
- [ ] Gate "Unlimited App Blocking" (show upgrade dialog if free user tries to add 3rd app)
- [ ] Gate "Custom Lock Durations" (show upgrade if free user tries to edit)
- [ ] Gate "Advanced Scheduling" (show upgrade if not PRO)
- [ ] Gate "Analytics Section" (hide if free tier)
- [ ] Hide ads if PRO/FAMILY user
- [ ] Test each gate locally

### Prayers Screen
- [ ] Gate custom duration editor
- [ ] Gate advanced scheduling options
- [ ] Test upgrade dialog appears correctly

### Home Screen
- [ ] Show current plan badge
- [ ] Add "Upgrade" button
- [ ] Add "View Pricing" button
- [ ] Test navigation to paywall

### App Locking Screen
- [ ] Gate full phone lock feature
- [ ] Show upgrade dialog when needed
- [ ] Test lock feature availability

## Phase 3: Subscription Backend (Week 3)

### Choose Payment Provider

#### If RevenueCat:
- [ ] Create RevenueCat account
- [ ] Create 3 products: `free`, `pro_monthly`, `pro_yearly`, `family_monthly`, `family_yearly`
- [ ] Setup entitlements: `pro`, `family`
- [ ] Configure iOS IAP
- [ ] Configure Google Play Billing
- [ ] Add RevenueCat SDK to app
- [ ] Sync subscription to Firestore on changes

#### If Google Play Billing:
- [ ] Create Google Play products
- [ ] Setup in Google Play Console
- [ ] Add in_app_purchase package
- [ ] Implement purchase flow
- [ ] Sync to Firestore

### Firebase Setup
- [ ] Create `subscriptions` collection
- [ ] Schema:
  ```json
  {
    "userId": "string",
    "plan": "free|pro|family",
    "isActive": boolean,
    "startDate": timestamp,
    "endDate": timestamp,
    "productId": "string",
    "billingPeriod": "monthly|yearly"
  }
  ```
- [ ] Create Cloud Function to sync subscriptions from RevenueCat/Play Billing
- [ ] Test subscription sync works

## Phase 4: Analytics (Week 4)

### Firebase Analytics Events
- [ ] Track feature_limit_hit
  - Parameters: feature, current_plan, trigger
- [ ] Track paywall_shown
  - Parameters: feature, plan
- [ ] Track paywall_dismissed
  - Parameters: feature, plan
- [ ] Track upgrade_started
  - Parameters: plan, billing_period
- [ ] Track upgrade_completed
  - Parameters: plan, billing_period, price
- [ ] Track upgrade_failed
  - Parameters: plan, error_code

### Dashboard Metrics
- [ ] Setup Firebase Analytics dashboard
- [ ] Monitor DAU (Daily Active Users)
- [ ] Monitor Free → Pro conversion
- [ ] Monitor churn rate
- [ ] Monitor ARPU (Average Revenue Per User)

## Phase 5: Testing (Week 5)

### Local Testing
- [ ] [ ] Manually test free plan limits
  - [ ] Add 2 apps → works
  - [ ] Try to add 3rd → shows dialog
- [ ] Test Pro plan
  - [ ] Can add unlimited apps
  - [ ] Can customize durations
  - [ ] Analytics visible
  - [ ] No ads show
- [ ] Test Family plan
  - [ ] Can create family account
  - [ ] Can add up to 4 members
  - [ ] All Pro features work

### Device Testing
- [ ] [ ] Test on Android device/emulator
- [ ] [ ] Test on iOS device/simulator
- [ ] [ ] Test with Android Q/R/S/T/U (latest versions)

### Payment Flow Testing
- [ ] Test free trial signup
- [ ] Test monthly subscription
- [ ] Test yearly subscription
- [ ] Test subscription cancellation
- [ ] Test subscription renewal

## Phase 6: Play Store Submission (Week 6)

### Google Play Billing
- [ ] Configure products in Play Console
- [ ] Setup subscription descriptions
- [ ] Upload app with subscription code
- [ ] Request access to Google Play Billing

### App Listing
- [ ] Update description mentioning subscription
- [ ] Add pricing tiers in listing
- [ ] Update screenshots showing paywall
- [ ] Add app permissions explanation
- [ ] Test app in internal test track

### Compliance
- [ ] Add privacy policy covering subscriptions
- [ ] Add terms of service with cancellation info
- [ ] Add subscription management info
- [ ] Ensure Free Trial, if offered, clearly shown

## Phase 7: Launch (Week 7)

- [ ] [ ] Push to beta track on Play Store
- [ ] [ ] Get 100 beta testers
- [ ] [ ] Monitor feedback for 1 week
- [ ] [ ] Fix any critical bugs
- [ ] [ ] Push to production

## Phase 8: Post-Launch (Ongoing)

### Weekly
- [ ] Monitor conversion rate (target: 2-3%)
- [ ] Monitor churn rate (target: <5%/month)
- [ ] Monitor DAU growth
- [ ] Read user reviews/feedback

### Monthly
- [ ] Analyze subscription metrics
- [ ] Test A/B variations (paywall design, pricing)
- [ ] Update pricing if needed
- [ ] Release feature updates
- [ ] Monitor revenue growth

### Quarterly
- [ ] Review YTD revenue
- [ ] Forecast next quarter
- [ ] Plan new features
- [ ] Optimize based on cohort analysis

---

## Files Created (Reference)

✅ Created:
- `lib/data/models/subscription_models.dart` - 180 lines
- `lib/domain/repositories/entitlements_repository.dart` - 120 lines
- `lib/features/paywall/paywall_screen.dart` - 280 lines
- `lib/features/paywall/upgrade_dialog.dart` - 150 lines
- `SAAS_IMPLEMENTATION.md` - Complete guide
- `SAAS_QUICK_START.md` - Quick reference

### To Integrate:

1. **Copy files to codebase**
   ```bash
   # Copy models
   cp lib/data/models/subscription_models.dart salatguard_flutter/lib/data/models/
   
   # Copy repositories
   cp lib/domain/repositories/entitlements_repository.dart salatguard_flutter/lib/domain/repositories/
   
   # Copy paywall features
   cp lib/features/paywall/* salatguard_flutter/lib/features/paywall/
   ```

2. **Update existing files** (See SAAS_QUICK_START.md for exact code)

3. **Add dependencies** to pubspec.yaml

4. **Test locally** before deploying

---

## Estimated Timeline

- **Phase 1 (Core Setup):** 3-5 days
- **Phase 2 (Feature Gating):** 3-5 days
- **Phase 3 (Backend):** 5-7 days
- **Phase 4 (Analytics):** 2-3 days
- **Phase 5 (Testing):** 5-7 days
- **Phase 6 (Play Store):** 2-3 days
- **Phase 7 (Launch):** 1-2 days
- **Phase 8 (Ongoing):** Continuous

**Total to Launch:** ~4-5 weeks

---

## Success Metrics

### Launch Targets
- [ ] Free plan: 1,000+ users by end of month 1
- [ ] Pro conversions: 2-3% of free users
- [ ] Monthly revenue: ₹5,000-10,000 by end of month 2
- [ ] DAU retention: >40% at day 7

### Growth Targets
- [ ] Year 1: 50,000 free users
- [ ] Year 1: 1,000+ paying users
- [ ] Year 1: ₹10-15 lakhs revenue

### Quality Targets
- [ ] App rating: >4.5 stars
- [ ] Crash rate: <0.1%
- [ ] Churn rate: <5% per month

---

## Notes

- **Disk Space:** Free up space before building APK
- **Testing:** Test thoroughly before launch
- **Pricing:** ₹199/mo for Pro, ₹499/mo for Family (adjustable)
- **Revenue:** Stripe reports freemium converts 2-5% at ₹200/mo
- **Support:** Have email for subscription issues (support@salatguard.com)

---

## Questions?

Refer to:
1. `SAAS_IMPLEMENTATION.md` - Architecture & why
2. `SAAS_QUICK_START.md` - How to integrate
3. `check.md` - Strategy & business model

---

**Ready to ship a production SaaS! 🚀**
