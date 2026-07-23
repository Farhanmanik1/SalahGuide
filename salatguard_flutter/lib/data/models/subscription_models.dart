import 'package:intl/intl.dart';

enum Plan {
  free,
  pro,
  family,
}

enum BillingPeriod {
  monthly,
  yearly,
}

class PlanDetails {
  final Plan plan;
  final String displayName;
  final String description;
  final double monthlyPrice;
  final double yearlyPrice;
  final List<String> features;
  final int maxAppsToBlock;
  final bool fullPhoneLock;
  final bool customDurations;
  final bool advancedScheduling;
  final bool streakTracking;
  final bool analytics;
  final bool noAds;
  final int maxFamilyMembers;

  /// Use this constant for "unlimited" app blocking on paid plans (#25)
  static const int kUnlimitedApps = 2147483647; // max 32-bit int

  PlanDetails({
    required this.plan,
    required this.displayName,
    required this.description,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.features,
    required this.maxAppsToBlock,
    required this.fullPhoneLock,
    required this.customDurations,
    required this.advancedScheduling,
    required this.streakTracking,
    required this.analytics,
    required this.noAds,
    required this.maxFamilyMembers,
  });

  /// Format price with INR currency symbol (#13)
  String get formattedMonthlyPrice => _formatPrice(monthlyPrice);
  String get formattedYearlyPrice => _formatPrice(yearlyPrice);

  /// Calculate yearly savings percentage (#14)
  int get yearlySavingsPercent {
    if (monthlyPrice <= 0) return 0;
    final yearlyFull = monthlyPrice * 12;
    return ((yearlyFull - yearlyPrice) / yearlyFull * 100).round();
  }

  static String _formatPrice(double price) {
    if (price <= 0) return 'Free';
    return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(price);
  }

  static PlanDetails free() => PlanDetails(
    plan: Plan.free,
    displayName: 'Free',
    description: 'Get started with basic discipline',
    monthlyPrice: 0,
    yearlyPrice: 0,
    features: [
      'Prayer times',
      'Unlimited app blocking',
      'Full phone lock mode',
      'Custom lock durations',
      'Advanced scheduling',
      'Prayer streak tracking',
      '100% Ad-Free experience',
      'Premium E-Book library',
      'Live Mecca/Medina streams',
      'Family dashboard',
    ],
    maxAppsToBlock: kUnlimitedApps,
    fullPhoneLock: true,
    customDurations: true,
    advancedScheduling: true,
    streakTracking: true,
    analytics: true,
    noAds: true,
    maxFamilyMembers: 4,
  );

  static PlanDetails pro() => PlanDetails(
    plan: Plan.pro,
    displayName: 'Pro',
    description: 'Full control & discipline',
    monthlyPrice: 199,
    yearlyPrice: 1199,
    features: [
      'Everything in Free',
      'Unlimited app blocking',
      'Full phone lock mode',
      'Custom lock durations',
      'Advanced scheduling',
      'Prayer streak tracking',
      '100% Ad-Free experience',
      'Premium E-Book library',
      'Live Mecca/Medina streams',
    ],
    maxAppsToBlock: kUnlimitedApps,
    fullPhoneLock: true,
    customDurations: true,
    advancedScheduling: true,
    streakTracking: true,
    analytics: true,
    noAds: true,
    maxFamilyMembers: 1,
  );

  static PlanDetails family() => PlanDetails(
    plan: Plan.family,
    displayName: 'Family',
    description: 'Shared discipline for your family',
    monthlyPrice: 499,
    yearlyPrice: 2999,
    features: [
      'Everything in Pro',
      'Up to 4 family members',
      'Shared subscription',
      'Family dashboard',
      'Ad-Free for everyone',
      'Premium content for everyone',
    ],
    maxAppsToBlock: kUnlimitedApps,
    fullPhoneLock: true,
    customDurations: true,
    advancedScheduling: true,
    streakTracking: true,
    analytics: true,
    noAds: true,
    maxFamilyMembers: 4,
  );

  /// Cached instances to avoid re-deriving on every call (#12)
  static final Map<Plan, PlanDetails> _cache = {};

  static PlanDetails fromPlan(Plan plan) {
    return _cache.putIfAbsent(plan, () {
      switch (plan) {
        case Plan.free:
          return free();
        case Plan.pro:
          return pro();
        case Plan.family:
          return family();
      }
    });
  }
}

class UserSubscription {
  final String userId;
  final Plan plan;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
  final String? productId;
  final BillingPeriod? billingPeriod;  // (#4) Now persisted and checked

  UserSubscription({
    required this.userId,
    required this.plan,
    this.startDate,
    this.endDate,
    required this.isActive,
    this.productId,
    this.billingPeriod,
  });

  /// (#15) Check expiry — if expired, activePlan returns Free
  bool get isExpired => endDate != null && DateTime.now().isAfter(endDate!);

  Plan get activePlan => isActive && !isExpired ? plan : Plan.free;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSubscription &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          plan == other.plan &&
          startDate == other.startDate &&
          endDate == other.endDate &&
          isActive == other.isActive &&
          productId == other.productId &&
          billingPeriod == other.billingPeriod;

  @override
  int get hashCode =>
      userId.hashCode ^
      plan.hashCode ^
      startDate.hashCode ^
      endDate.hashCode ^
      isActive.hashCode ^
      productId.hashCode ^
      billingPeriod.hashCode;

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    return UserSubscription(
      userId: json['userId'] ?? '',
      plan: Plan.values.byName(json['plan'] ?? 'free'),
      startDate: json['startDate'] != null ? DateTime.tryParse(json['startDate'].toString()) : null,
      endDate: json['endDate'] != null ? DateTime.tryParse(json['endDate'].toString()) : null,
      isActive: json['isActive'] ?? false,
      productId: json['productId'],
      billingPeriod: json['billingPeriod'] != null
        ? BillingPeriod.values.byName(json['billingPeriod'])
        : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'plan': plan.name,
    'startDate': startDate?.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'isActive': isActive,
    'productId': productId,
    'billingPeriod': billingPeriod?.name,
  };
}

class FamilyAccount {
  final String familyId;
  final String ownerId;
  final List<String> memberIds;
  final DateTime createdAt;
  final Plan currentPlan;
  final bool isActive;

  FamilyAccount({
    required this.familyId,
    required this.ownerId,
    required this.memberIds,
    required this.createdAt,
    required this.currentPlan,
    required this.isActive,
  });

  int get memberCount => memberIds.length;
  bool get canAddMembers => memberCount < 4;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyAccount &&
          runtimeType == other.runtimeType &&
          familyId == other.familyId &&
          ownerId == other.ownerId &&
          memberIds == other.memberIds &&
          createdAt == other.createdAt &&
          currentPlan == other.currentPlan &&
          isActive == other.isActive;

  @override
  int get hashCode =>
      familyId.hashCode ^
      ownerId.hashCode ^
      memberIds.hashCode ^
      createdAt.hashCode ^
      currentPlan.hashCode ^
      isActive.hashCode;

  /// (#11) Null-safe fromJson — handles missing/null members field
  factory FamilyAccount.fromJson(Map<String, dynamic> json) {
    return FamilyAccount(
      familyId: json['familyId'] ?? '',
      ownerId: json['ownerId'] ?? '',
      memberIds: (json['memberIds'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ?? <String>[],
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      currentPlan: Plan.values.byName(json['currentPlan'] ?? 'free'),
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'familyId': familyId,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'createdAt': createdAt.toIso8601String(),
    'currentPlan': currentPlan.name,
    'isActive': isActive,
  };
}

class FamilyCredential {
  final String? docId;
  final String email;
  final String familyId;
  final String? claimedByUid;
  final String? claimedDeviceId;
  final DateTime createdAt;

  FamilyCredential({
    this.docId,
    required this.email,
    required this.familyId,
    this.claimedByUid,
    this.claimedDeviceId,
    required this.createdAt,
  });

  factory FamilyCredential.fromJson(Map<String, dynamic> json, {String? docId}) {
    return FamilyCredential(
      docId: docId,
      email: json['email'] ?? '',
      familyId: json['familyId'] ?? '',
      claimedByUid: json['claimedByUid'],
      claimedDeviceId: json['claimedDeviceId'],
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] is String 
              ? DateTime.parse(json['createdAt'])
              : DateTime.fromMillisecondsSinceEpoch((json['createdAt'].millisecondsSinceEpoch)))
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'email': email,
    'familyId': familyId,
    'claimedByUid': claimedByUid,
    'claimedDeviceId': claimedDeviceId,
    'createdAt': createdAt,
  };
}
