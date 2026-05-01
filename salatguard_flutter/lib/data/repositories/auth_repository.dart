import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../local/database.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> signUpWithEmail(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    // (#71) Send email verification after sign-up
    await credential.user?.sendEmailVerification();
    return credential;
  }

  Future<UserCredential?> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    return await _auth.signInWithCredential(credential);
  }

  /// (#73) Clear user-specific cached data on sign out, but preserve app preferences
  Future<void> signOut() async {
    // Clear SharedPreferences — but preserve app-level settings
    final prefs = await SharedPreferences.getInstance();

    // App-level preferences to preserve
    final onboardingDone = prefs.getBool('onboarding_done') ?? false;
    final darkMode = prefs.getBool('dark_mode') ?? true;
    final calculationMethod = prefs.getInt('calculation_method') ?? 1;
    final prayerReminders = prefs.getBool('prayer_reminders') ?? true;
    final vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
    final lockEnabled = prefs.getBool('lock_enabled') ?? true;

    // Clear all data
    await prefs.clear();

    // Restore app-level settings
    await Future.wait([
      prefs.setBool('onboarding_done', onboardingDone),
      prefs.setBool('dark_mode', darkMode),
      prefs.setInt('calculation_method', calculationMethod),
      prefs.setBool('prayer_reminders', prayerReminders),
      prefs.setBool('vibration_enabled', vibrationEnabled),
      prefs.setBool('lock_enabled', lockEnabled),
    ]);

    // Clear local database
    try {
      final db = AppDatabase();
      await db.clearAllData();
    } catch (e) {
      debugPrint('Error signing out of Google: $e');
    }
    // Sign out from Firebase and Google
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// (#66) Validate email format
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) return 'Email is required';
    final regex = RegExp(r'^[\w\.\-\+]+@[\w\.\-]+\.\w{2,}$');
    if (!regex.hasMatch(email)) return 'Please enter a valid email';
    return null;
  }

  /// (#67) Validate password strength
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) return 'Password is required';
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (!password.contains(RegExp(r'[A-Z]'))) return 'Must contain at least 1 uppercase letter';
    if (!password.contains(RegExp(r'[0-9]'))) return 'Must contain at least 1 number';
    return null;
  }

  /// (#72) Map Firebase error codes to user-friendly messages
  static String getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No account found with this email';
        case 'wrong-password':
          return 'Incorrect password';
        case 'email-already-in-use':
          return 'An account already exists with this email';
        case 'weak-password':
          return 'Password is too weak';
        case 'invalid-email':
          return 'Invalid email address';
        case 'user-disabled':
          return 'This account has been disabled';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later';
        case 'network-request-failed':
          return 'Network error. Check your connection';
        default:
          return error.message ?? 'Authentication failed';
      }
    }
    return error.toString().replaceAll(RegExp(r'\[.*?\]'), '').trim();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});
