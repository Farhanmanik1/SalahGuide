import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../domain/repositories/entitlements_repository.dart';

/// Service to handle AdMob initialization and ad instances
class AdService {
  final EntitlementsRepository _entitlements;

  AdService(this._entitlements);

  /// Returns true if the user should see ads
  bool get shouldShowAds => _entitlements.showAds();

  // Test Ad Unit IDs (Replace with real ones in production)
  String get bannerAdUnitId {
    if (Platform.isAndroid) return 'ca-app-pub-3940256099942544/6300978111';
    if (Platform.isIOS) return 'ca-app-pub-3940256099942544/2934735716';
    return '';
  }

  String get interstitialAdUnitId {
    if (Platform.isAndroid) return 'ca-app-pub-3940256099942544/1033173712';
    if (Platform.isIOS) return 'ca-app-pub-3940256099942544/4411468910';
    return '';
  }

  Future<void> initialize() async {
    // Only initialize SDK if needed, but Google recommends doing it at startup
    await MobileAds.instance.initialize();
  }

  /// Load an Interstitial Ad and show it
  Future<void> showInterstitialAd() async {
    if (!shouldShowAds) return;

    await InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) => ad.dispose(),
            onAdFailedToShowFullScreenContent: (ad, error) => ad.dispose(),
          );
          ad.show();
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }
}

final adServiceProvider = Provider<AdService?>((ref) {
  final entitlements = ref.watch(entitlementsProvider).value;
  if (entitlements == null) return null;
  return AdService(entitlements);
});

/// A generic Banner Ad Widget
class BannerAdWidget extends ConsumerStatefulWidget {
  const BannerAdWidget({super.key});

  @override
  ConsumerState<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends ConsumerState<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    Future.microtask(() {
      final entitlements = ref.read(entitlementsProvider).value;
      if (entitlements != null && entitlements.showAds()) {
        final adService = ref.read(adServiceProvider);
        if (adService == null) return;
        _bannerAd = BannerAd(
          adUnitId: adService.bannerAdUnitId,
          size: AdSize.banner,
          request: const AdRequest(),
          listener: BannerAdListener(
            onAdLoaded: (_) => setState(() => _isLoaded = true),
            onAdFailedToLoad: (ad, error) {
              ad.dispose();
              debugPrint('BannerAd failed to load: $error');
            },
          ),
        )..load();
      }
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entitlements = ref.watch(entitlementsProvider).value;
    if (entitlements == null || !entitlements.showAds()) {
      return const SizedBox.shrink();
    }

    if (_bannerAd != null && _isLoaded) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    
    return const SizedBox.shrink();
  }
}
