import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme.dart';

class ForceUpdateScreen extends StatelessWidget {
  const ForceUpdateScreen({super.key});

  Future<void> _launchStore() async {
    const androidAppId = 'com.faaris.app';
    const iosAppId = ''; // Set your iOS App ID when published to App Store

    if (Platform.isAndroid) {
      final Uri playStoreUrl = Uri.parse('market://details?id=$androidAppId');
      final Uri playStoreWebUrl = Uri.parse('https://play.google.com/store/apps/details?id=$androidAppId');
      
      try {
        if (await canLaunchUrl(playStoreUrl)) {
          await launchUrl(playStoreUrl, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(playStoreWebUrl, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        debugPrint('Could not launch Play Store: $e');
      }
    } else if (Platform.isIOS && iosAppId.isNotEmpty) {
      final Uri appStoreUrl = Uri.parse('itms-apps://itunes.apple.com/app/id$iosAppId');
      final Uri appStoreWebUrl = Uri.parse('https://apps.apple.com/app/id$iosAppId');
      
      try {
        if (await canLaunchUrl(appStoreUrl)) {
          await launchUrl(appStoreUrl, mode: LaunchMode.externalApplication);
        } else {
          await launchUrl(appStoreWebUrl, mode: LaunchMode.externalApplication);
        }
      } catch (e) {
        debugPrint('Could not launch App Store: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // A full screen modal that prevents the user from going back
    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: AppTheme.primaryColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Icon(
                  Icons.system_update_rounded,
                  size: 100,
                  color: AppTheme.accentColor,
                ),
                const SizedBox(height: 32),
                const Text(
                  'Update Required',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'A new version of Faaris is available! Please update to continue using the app and enjoy the latest features.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.8),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _launchStore,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Update Now',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
