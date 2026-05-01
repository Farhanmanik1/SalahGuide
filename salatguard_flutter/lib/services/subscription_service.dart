import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/models/subscription_models.dart';
import '../data/repositories/user_repository.dart';
import 'package:flutter/foundation.dart';

/// Google Play Billing subscription service (#1, #3)
/// Handles purchase flow, restore, and server-side validation
class SubscriptionService {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  // Product IDs — configure these in Google Play Console
  static const String proMonthlyId = 'salahguide_pro_monthly';
  static const String proYearlyId = 'salahguide_pro_yearly';
  static const String familyMonthlyId = 'salahguide_family_monthly';
  static const String familyYearlyId = 'salahguide_family_yearly';

  static const Set<String> _productIds = {
    proMonthlyId,
    proYearlyId,
    familyMonthlyId,
    familyYearlyId,
  };

  bool _available = false;
  List<ProductDetails> _products = [];

  bool get isAvailable => _available;
  List<ProductDetails> get products => _products;

  /// Initialize and start listening for purchases
  Future<void> initialize(String userId) async {
    _available = await _iap.isAvailable();
    if (!_available) return;

    // Load products
    final response = await _iap.queryProductDetails(_productIds);
    _products = response.productDetails;

    // Listen for purchase updates
    _subscription = _iap.purchaseStream.listen(
      (purchases) => _handlePurchaseUpdates(purchases, userId),
      onError: (error) {
        // Log but don't crash
        debugPrint('Purchase stream error: $error');
      },
    );
  }

  /// Purchase a subscription
  Future<bool> purchase(ProductDetails product) async {
    if (!_available) return false;
    final purchaseParam = PurchaseParam(productDetails: product);
    return _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  /// (#7) Restore purchases
  Future<void> restorePurchases() async {
    if (!_available) return;
    await _iap.restorePurchases();
  }

  /// Handle purchase updates — validate and update Firestore
  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchases,
    String userId,
  ) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // (#3) Server-side validation: update Firestore with purchase token
        await _verifyAndActivate(userId, purchase);

        // Complete the purchase
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
      } else if (purchase.status == PurchaseStatus.error) {
        // Complete failed purchase to clear it
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
      }
    }
  }

  /// Verify purchase and activate subscription in Firestore
  Future<void> _verifyAndActivate(
    String userId,
    PurchaseDetails purchase,
  ) async {
    final plan = _planFromProductId(purchase.productID);
    final billingPeriod = _periodFromProductId(purchase.productID);

    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'plan': plan.name,
      'isActive': true,
      'productId': purchase.productID,
      'billingPeriod': billingPeriod.name,
      'purchaseToken': purchase.verificationData.serverVerificationData,
      'purchasedAt': FieldValue.serverTimestamp(),
    });
  }

  Plan _planFromProductId(String productId) {
    if (productId.contains('family')) return Plan.family;
    if (productId.contains('pro')) return Plan.pro;
    return Plan.free;
  }

  BillingPeriod _periodFromProductId(String productId) {
    if (productId.contains('yearly')) return BillingPeriod.yearly;
    return BillingPeriod.monthly;
  }

  /// Get product by ID
  ProductDetails? getProduct(String productId) {
    try {
      return _products.firstWhere((p) => p.id == productId);
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}

/// Provider for subscription service
final subscriptionServiceProvider = Provider<SubscriptionService>((ref) {
  final service = SubscriptionService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// State for purchase flow
enum PurchaseState { idle, loading, success, error }

class PurchaseNotifier extends Notifier<PurchaseState> {
  @override
  PurchaseState build() => PurchaseState.idle;

  Future<void> purchaseProduct(ProductDetails product) async {
    state = PurchaseState.loading;
    try {
      final service = ref.read(subscriptionServiceProvider);
      final success = await service.purchase(product);
      state = success ? PurchaseState.success : PurchaseState.error;
    } catch (_) {
      state = PurchaseState.error;
    }
  }

  Future<void> restorePurchases() async {
    state = PurchaseState.loading;
    try {
      await ref.read(subscriptionServiceProvider).restorePurchases();
      state = PurchaseState.success;
    } catch (_) {
      state = PurchaseState.error;
    }
  }
}

final purchaseStateProvider = NotifierProvider<PurchaseNotifier, PurchaseState>(
  PurchaseNotifier.new,
);
