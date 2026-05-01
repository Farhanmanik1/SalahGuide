import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../data/models/subscription_models.dart';
import '../../core/theme.dart';

/// Professional prayer lock screen shown during prayer times
/// Only shown for Pro+ users or when apps are blocked for Free users
class PrayerLockOverlay extends StatefulWidget {
  final String prayerName;
  final DateTime endTime;
  final Plan userPlan;
  final VoidCallback? onUnlock;
  final bool canUnlock;

  const PrayerLockOverlay({
    Key? key,
    required this.prayerName,
    required this.endTime,
    required this.userPlan,
    this.onUnlock,
    this.canUnlock = false,
  }) : super(key: key);

  @override
  State<PrayerLockOverlay> createState() => _PrayerLockOverlayState();
}

class _PrayerLockOverlayState extends State<PrayerLockOverlay> {
  // (#19) Dynamic countdown timer
  late Timer _timer;
  Duration _remainingTime = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateTime());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateTime() {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      if (widget.endTime.isAfter(now)) {
        _remainingTime = widget.endTime.difference(now);
      } else {
        _remainingTime = Duration.zero;
        // Optionally auto-unlock if time is up and we have a callback
        if (widget.canUnlock && widget.onUnlock != null) {
          widget.onUnlock!();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remainingTime.inMinutes;
    final seconds = _remainingTime.inSeconds % 60;

    return Material(
      color: Colors.black87,
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Prayer name
            Text(
              widget.prayerName,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),

            // Kaaba icon/prayer indicator
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppTheme.accent.withAlpha(76), blurRadius: 20, spreadRadius: 4),
                ],
              ),
              child: const Icon(
                Icons.mosque,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(height: 32),

            // (#28) Removed unregistered Courier font, used tabular figures instead
            Text(
              '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}',
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Time remaining',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withAlpha(153),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),

            // Message
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                widget.userPlan == Plan.pro || widget.userPlan == Plan.family
                    ? 'Full phone locked during prayer'
                    : 'Distracting apps are blocked during prayer',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withAlpha(200),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 48),

            // Unlock button
            if (widget.canUnlock)
              ElevatedButton.icon(
                onPressed: widget.onUnlock,
                icon: const Icon(Icons.lock_open, size: 18),
                label: const Text('Unlock'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),

            // Prayer intention prompt
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withAlpha(25),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accent.withAlpha(50)),
                ),
                child: const Text(
                  'Take this time to focus on your prayer and connect with Allah.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
