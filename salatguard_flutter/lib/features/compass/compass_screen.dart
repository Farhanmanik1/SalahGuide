import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import '../../core/theme.dart';

class CompassScreen extends StatefulWidget {
  const CompassScreen({Key? key}) : super(key: key);

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  double _heading = 0;
  double _qiblaAngle = 0;
  Position? _position;
  bool _isLoading = true;
  String? _error; // (#83) Show error to user instead of swallowing
  StreamSubscription<CompassEvent>? _compassSubscription; // (#84) Store subscription

  @override
  void initState() {
    super.initState();
    _initCompass();
  }

  @override
  void dispose() {
    // (#84) Cancel subscription on dispose — prevents memory leak
    _compassSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initCompass() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) { 
        setState(() { _error = 'Location services disabled. Please enable GPS.'; _isLoading = false; }); 
        return; 
      }
      
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) { 
        setState(() { _error = 'Location permission is required for the Qibla Compass.'; _isLoading = false; }); 
        return; 
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high, // (#39) Use high accuracy
      );
      if (!mounted) return;
      setState(() => _position = position);
      _calculateQibla();

      final compassEvents = FlutterCompass.events;
      if (compassEvents != null) {
        // (#84) Store subscription reference so we can cancel it
        _compassSubscription = compassEvents.listen((event) {
          if (mounted) {
            setState(() => _heading = event.heading ?? 0);
          }
        });
      } else {
        setState(() => _error = 'Compass not available on this device');
      }

      setState(() => _isLoading = false);
    } catch (e) {
      // (#83) Show error in UI instead of swallowing with print
      if (mounted) {
        setState(() {
          _error = 'Could not initialize compass: ${e.toString().split(':').last.trim()}';
          _isLoading = false;
        });
      }
    }
  }

  void _calculateQibla() {
    if (_position == null) return;

    const meccaLat = 21.4225;
    const meccaLng = 39.8262;

    final lat1 = _position!.latitude * math.pi / 180;
    final lon1 = _position!.longitude * math.pi / 180;
    final lat2 = meccaLat * math.pi / 180;
    final lon2 = meccaLng * math.pi / 180;

    final dLon = lon2 - lon1;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
              math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    var bearing = math.atan2(y, x) * 180 / math.pi;
    bearing = (bearing + 360) % 360;

    setState(() => _qiblaAngle = bearing);
  }

  void _recalibrate() {
    _compassSubscription?.cancel();
    _initCompass();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Unified with app theme — use accent green instead of standalone teal
    final bgColor = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final cardBg = isDark ? AppTheme.cardDark : AppTheme.surfaceLight;
    final textColor = isDark ? AppTheme.textDark : AppTheme.textLight;
    final subColor = isDark ? AppTheme.textSubDark : AppTheme.textSubLight;
    final borderColor = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: AppTheme.accent))
            : _error != null
                ? _buildErrorState(textColor, subColor)
                : _buildCompass(isDark, cardBg, textColor, subColor, borderColor),
      ),
    );
  }

  Widget _buildErrorState(Color textColor, Color subColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: AppTheme.error),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: textColor, fontSize: 15)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _recalibrate,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompass(bool isDark, Color cardBg, Color textColor, Color subColor, Color borderColor) {
    final angleDiff = (_qiblaAngle - _heading + 360) % 360;
    final diffNormalized = angleDiff > 180 ? angleDiff - 360 : angleDiff;
    final isFacingQibla = diffNormalized.abs() < 10;
    
    final activeColor = isFacingQibla ? Colors.green.shade500 : AppTheme.accent;

    return Column(
      children: [
        // Header — matches app design
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Text(
                'QIBLA',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _recalibrate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withAlpha(20),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.accent.withAlpha(50)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh, size: 14, color: AppTheme.accent),
                      const SizedBox(width: 6),
                      Text(
                        'Tap to recalibrate',
                        style: TextStyle(fontSize: 12, color: AppTheme.accent, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // (#85) Degree Display — high contrast: white on dark, dark on light
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: isFacingQibla ? activeColor.withAlpha(20) : cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isFacingQibla ? activeColor.withAlpha(100) : borderColor),
          ),
          child: Column(
            children: [
              Text(
                '${_qiblaAngle.toStringAsFixed(0)}°',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w800,
                  color: activeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isFacingQibla 
                    ? 'You are facing Qibla!' 
                    : 'Turn ${diffNormalized > 0 ? "right" : "left"} ${(diffNormalized.abs()).toStringAsFixed(0)}°',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isFacingQibla ? activeColor : subColor,
                ),
              ),
            ],
          ),
        ),

        // Compass Circle
        Expanded(
          child: Center(
            child: Transform.rotate(
              angle: -_heading * math.pi / 180,
              child: SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Compass circle — unified with app design
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cardBg,
                        border: Border.all(color: isFacingQibla ? activeColor.withAlpha(150) : borderColor, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: activeColor.withAlpha(isFacingQibla ? 60 : 20),
                            blurRadius: isFacingQibla ? 30 : 20,
                            spreadRadius: isFacingQibla ? 6 : 2,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Cardinal directions
                          Positioned(
                            top: 20,
                            child: Text('N', style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                          Positioned(
                            right: 20,
                            child: Text('E', style: TextStyle(color: subColor, fontSize: 16, fontWeight: FontWeight.w600)),
                          ),
                          Positioned(
                            bottom: 20,
                            child: Text('S', style: TextStyle(color: subColor, fontSize: 16, fontWeight: FontWeight.w600)),
                          ),
                          Positioned(
                            left: 20,
                            child: Text('W', style: TextStyle(color: subColor, fontSize: 16, fontWeight: FontWeight.w600)),
                          ),

                          // Qibla indicator needle and Kaaba
                          Transform.rotate(
                            angle: _qiblaAngle * math.pi / 180,
                            child: SizedBox(
                              width: 280,
                              height: 280,
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  // The needle
                                  Positioned(
                                    top: 55,
                                    bottom: 140,
                                    child: Container(
                                      width: 4,
                                      decoration: BoxDecoration(
                                        color: activeColor,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                  // The Kaaba icon at the tip
                                  Positioned(
                                    top: 25,
                                    child: Container(
                                      width: 32,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.black,
                                        borderRadius: BorderRadius.circular(4),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withAlpha(80),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: Stack(
                                        children: [
                                          // Gold band
                                          Positioned(
                                            top: 8,
                                            left: 0,
                                            right: 0,
                                            child: Container(
                                              height: 5,
                                              color: Colors.amber.shade400,
                                            ),
                                          ),
                                          // Gold door
                                          Positioned(
                                            bottom: 0,
                                            right: 6,
                                            child: Container(
                                              width: 8,
                                              height: 12,
                                              decoration: BoxDecoration(
                                                color: Colors.amber.shade400,
                                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Center dot
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: cardBg,
                              border: Border.all(color: activeColor, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: activeColor.withAlpha(100),
                                  blurRadius: 8,
                                ),
                              ],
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
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
