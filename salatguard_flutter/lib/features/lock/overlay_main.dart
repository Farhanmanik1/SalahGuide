import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

// This is the overlay entry point — Flutter renders this widget
// as a system overlay above all other apps during prayer time
@pragma("vm:entry-point")
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _PrayerLockOverlay());
}

class _PrayerLockOverlay extends StatefulWidget {
  const _PrayerLockOverlay();
  @override
  State<_PrayerLockOverlay> createState() => _PrayerLockOverlayState();
}

class _PrayerLockOverlayState extends State<_PrayerLockOverlay>
    with SingleTickerProviderStateMixin {
  String _prayerName = 'Prayer Time';
  bool _dismissed = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  
  // (#29) Stream subscription reference
  StreamSubscription? _overlaySub;

  // (#18) Validation variables
  double _dragProgress = 0.0;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // (#29) Store subscription and cancel it later
    _overlaySub = FlutterOverlayWindow.overlayListener.listen((data) {
      if (data is String && mounted) {
        setState(() => _prayerName = data);
      }
    });
  }

  @override
  void dispose() {
    // (#29) Cancel stream to prevent memory leak
    _overlaySub?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _dismiss() async {
    setState(() {
      _dismissed = true;
      _unlocked = true;
    });
    await FlutterOverlayWindow.closeOverlay();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xE6063829), Color(0xE6085C40)],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Pulsing mosque icon
                ScaleTransition(
                  scale: _pulseAnim,
                  child: const Text('🕌', style: TextStyle(fontSize: 80)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'صَلَاةٌ',
                  style: TextStyle(
                    color: Color(0xFFD4AF37),
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'It\'s time for $_prayerName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Put down your phone and pray',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 48),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    '"Indeed, prayer has been decreed upon the believers a decree of specified times."',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const Text(
                  '— Quran 4:103',
                  style: TextStyle(
                    color: Color(0xFFD4AF37),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                
                // (#18) "Slide to unlock" validation rather than an instant button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                  child: Stack(
                    children: [
                      Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(50),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0xFFD4AF37).withAlpha(127)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _unlocked ? 'Unlocked' : 'Slide to confirm prayer >>',
                          style: TextStyle(
                            color: const Color(0xFFD4AF37).withAlpha((255 * (1 - _dragProgress)).toInt()),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onHorizontalDragUpdate: (details) {
                            if (_unlocked) return;
                            setState(() {
                              _dragProgress += details.primaryDelta! / 200; // 200px drag length
                              _dragProgress = _dragProgress.clamp(0.0, 1.0);
                            });
                          },
                          onHorizontalDragEnd: (details) {
                            if (_unlocked) return;
                            if (_dragProgress > 0.8) {
                              setState(() => _dragProgress = 1.0);
                              _dismiss();
                            } else {
                              setState(() => _dragProgress = 0.0);
                            }
                          },
                          child: Container(
                            margin: EdgeInsets.only(left: _dragProgress * 200),
                            width: 60,
                            height: 60,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD4AF37),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check, color: Colors.black),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
