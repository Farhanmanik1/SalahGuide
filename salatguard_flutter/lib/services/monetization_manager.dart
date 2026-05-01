import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../domain/repositories/entitlements_repository.dart';
import '../core/theme.dart';
import 'ad_service.dart';

class MonetizationManager {
  final Ref ref;
  int _navigationCount = 0;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  MonetizationManager(this.ref);

  void onNavigate(BuildContext context) async {
    final entitlementsAsync = ref.read(entitlementsProvider);
    final entitlements = entitlementsAsync.value;

    if (entitlements == null || !entitlements.showAds()) return;

    _navigationCount++;

    if (_navigationCount % 5 == 0) {
      final rand = Random().nextBool();
      
      if (rand) {
        try {
          final adService = ref.read(adServiceProvider);
          await adService?.showInterstitialAd();
        } catch (e) {
          _showInternalPromo(context);
        }
      } else {
        _showInternalPromo(context);
      }
    }
  }

  void forceShowPromoOrPaywall(BuildContext context) {
    // If we want to block them right away, maybe just push to Paywall immediately
    // or try showing promo. Since it's a hard block, let's just push to paywall directly
    context.push('/paywall');
  }

  Future<void> _showInternalPromo(BuildContext context) async {
    try {
      final doc = await _firestore.collection('promotions').doc('active').get();
      if (!doc.exists) return; // No active promo
      
      final data = doc.data()!;
      final title = data['title'] ?? 'Flash Sale!';
      final message = data['message'] ?? 'Unlock the full potential of SalahGuide.';
      final buttonText = data['buttonText'] ?? 'Upgrade to Pro';
      final isBrandDeal = data['isBrandDeal'] ?? false;
      final brandLink = data['brandLink'];

      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            return AlertDialog(
              backgroundColor: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: Row(
                children: [
                  Icon(isBrandDeal ? Icons.campaign : Icons.stars_rounded, color: AppTheme.accentGold, size: 28),
                  const SizedBox(width: 8),
                  Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!isBrandDeal) ...[
                    _benefit('🚫 100% Ad-Free Experience'),
                    _benefit('📚 Premium E-Book Library'),
                    _benefit('🕋 Live Mecca/Medina Streams'),
                    _benefit('🔒 Unlimited App Blocking'),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (isBrandDeal && brandLink != null) {
                          // In a real app, open URL. Here just pop for now.
                        } else {
                          ctx.push('/paywall');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(buttonText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Maybe later', style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }
    } catch (e) {
      debugPrint('Failed to load promo: $e');
    }
  }

  Widget _benefit(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
    );
  }
}

final monetizationManagerProvider = Provider<MonetizationManager>((ref) => MonetizationManager(ref));
