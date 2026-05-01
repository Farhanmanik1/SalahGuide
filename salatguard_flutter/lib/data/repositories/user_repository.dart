import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/subscription_models.dart';
import '../local/preferences.dart';
import 'package:flutter/foundation.dart';

class UserRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SharedPreferences _prefs;

  UserRepository(this._prefs);

  Future<void> init() async {
    // No-op, already initialized via constructor
  }

  /// Returns true if the given string looks like a locally-generated UUID v4
  /// (has hyphens) rather than a Firebase UID (alphanumeric, no hyphens).
  bool _isLocalUuid(String id) => id.contains('-');

  /// Get or create a Firebase anonymous user ID.
  /// ALWAYS tries Firebase first. UUID is only used when Firebase is
  /// completely unreachable (no network at all).
  Future<String> getOrCreateUserId() async {
    await init();

    // ── Step 1: Prefer an already-active Firebase session ──────────────────
    final existing = _auth.currentUser;
    if (existing != null) {
      final uid = existing.uid;
      final cached = _prefs.getString('user_id');
      if (cached != uid) {
        debugPrint('[UserRepo] Migrating cached ID ($cached) → Firebase UID ($uid)');
        await _prefs.setString('user_id', uid);
      } else {
        debugPrint('[UserRepo] Firebase session active, uid=$uid');
      }
      return uid;
    }

    // ── Step 2: Check for a stale UUID and clear it ─────────────────────────
    final cached = _prefs.getString('user_id');
    if (cached != null && _isLocalUuid(cached)) {
      debugPrint('[UserRepo] Stale local UUID detected ($cached) — clearing before re-auth');
      await _prefs.remove('user_id');
    }

    // ── Step 3: Firebase anonymous sign-in with retries ─────────────────────
    debugPrint('[UserRepo] No active Firebase session. Attempting signInAnonymously...');
    Exception? lastError;

    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final credential = await _auth.signInAnonymously().timeout(
          const Duration(seconds: 15),
          onTimeout: () => throw TimeoutException('signInAnonymously timed out (attempt $attempt)'),
        );
        final uid = credential.user!.uid;
        debugPrint('[UserRepo] ✓ signInAnonymously succeeded (attempt $attempt): uid=$uid');

        await _prefs.setString('user_id', uid);

        // Create Firestore document for new users
        try {
          await _createUserDocument(uid).timeout(const Duration(seconds: 10));
          debugPrint('[UserRepo] Firestore user doc created/verified for uid=$uid');
        } catch (e) {
          debugPrint('[UserRepo] Warning: Could not create Firestore doc: $e');
          // Non-fatal — auth succeeded, Firestore may succeed later
        }

        try {
          await _syncDeviceId(uid).timeout(const Duration(seconds: 10));
        } catch (e) {
          debugPrint('[UserRepo] Warning: Device sync failed: $e');
        }

        return uid;
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        debugPrint('[UserRepo] ✗ signInAnonymously failed (attempt $attempt): $e');
        if (attempt < 3) await Future.delayed(const Duration(seconds: 2));
      }
    }

    // ── Step 4: True offline fallback — Firebase completely unreachable ──────
    debugPrint('[UserRepo] All Firebase auth attempts failed: $lastError');
    debugPrint('[UserRepo] IMPORTANT: This user CANNOT write to Firestore until auth succeeds.');
    // Return existing cached ID (may be a real Firebase UID from older session) or generate UUID
    final fallback = _prefs.getString('user_id');
    if (fallback != null && fallback.isNotEmpty) {
      debugPrint('[UserRepo] Returning cached fallback: $fallback');
      return fallback;
    }
    final uuid = const Uuid().v4();
    await _prefs.setString('user_id', uuid);
    debugPrint('[UserRepo] Generated offline UUID (Firestore writes will fail until reconnected): $uuid');
    return uuid;
  }

  /// Sync device ID to Firestore for ad targeting
  Future<void> _syncDeviceId(String userId) async {
    try {
      String deviceId = await getDeviceId();
      await _firestore.collection('users').doc(userId).update({
        'deviceId': deviceId,
        'lastSyncedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Error syncing device ID: $e');
    }
  }

  /// Create user document in Firestore - only account data, NOT app preferences
  Future<void> _createUserDocument(String userId) async {
    try {
      String deviceId = await getDeviceId();
      await _firestore.collection('users').doc(userId).set({
        'userId': userId,
        'deviceId': deviceId,
        'createdAt': FieldValue.serverTimestamp(),
        'plan': Plan.free.name,
        'isActive': true,
        'lastActiveAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
      debugPrint('[UserRepo] Document created: userId=$userId');
    } catch (e) {
      debugPrint('[UserRepo] Error creating user document: $e');
      rethrow;
    }
  }

  /// Get user data from Firestore
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(userId).get().timeout(const Duration(seconds: 10));
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('Error getting user data: $e');
      return null;
    }
  }

  /// Track user activity for analytics
  Future<void> trackActivity(String userId, String activityType, {Map<String, dynamic>? data}) async {
    try {
      await _firestore.collection('users').doc(userId).collection('activities').add({
        'type': activityType,
        'timestamp': FieldValue.serverTimestamp(),
        'data': data ?? {},
      });

      await _firestore.collection('users').doc(userId).update({
        'lastActiveAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error tracking activity: $e');
    }
  }

  /// Get or create device identifier
  Future<String> getDeviceId() async {
    await init();
    String? deviceId = _prefs.getString('device_id');
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = const Uuid().v4();
      await _prefs.setString('device_id', deviceId);
    }
    return deviceId;
  }

  /// Get installation timestamp
  Future<DateTime> getInstallationDate() async {
    await init();
    String? installDateStr = _prefs.getString('installation_date');
    if (installDateStr == null || installDateStr.isEmpty) {
      DateTime now = DateTime.now();
      await _prefs.setString('installation_date', now.toIso8601String());
      return now;
    }
    return DateTime.parse(installDateStr);
  }

  /// Check if user is on free plan
  Future<bool> isFreemium(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(userId).get();
      String plan = doc.get('plan') ?? Plan.free.name;
      return plan == Plan.free.name;
    } catch (e) {
      return true;
    }
  }

  /// Get user's subscription (if any)
  Future<UserSubscription?> getUserSubscription(String userId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;

      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      Plan plan = Plan.values.byName(data['plan'] ?? 'free');
      
      // Verification for Family Plan members
      if (plan == Plan.family && data['familyId'] != null && data['familyId'] != userId) {
        // Child user: double check their credential still exists and is claimed by them
        final credSnapshot = await _firestore.collection('family_credentials')
           .where('claimedByUid', isEqualTo: userId)
           .limit(1).get();
           
        if (credSnapshot.docs.isEmpty) {
           plan = Plan.free; // Downgrade instantly
           // Auto-correct Firestore in the background
           _firestore.collection('users').doc(userId).update({'plan': Plan.free.name, 'familyId': null});
        }
      }

      return UserSubscription(
        userId: userId,
        plan: plan,
        isActive: data['isActive'] ?? true, // Default true if missing
        startDate: data['startDate'] != null ? DateTime.tryParse(data['startDate'].toString()) : null,
        endDate: data['endDate'] != null ? DateTime.tryParse(data['endDate'].toString()) : null,
      );
    } catch (e) {
      debugPrint('Error getting subscription: $e');
      return null;
    }
  }

  // ── Family Plan Credential Logic ──

  String _hashCredential(String email, String password) {
    final bytes = utf8.encode('${email.trim().toLowerCase()}:$password');
    return sha256.convert(bytes).toString();
  }

  /// Head creates a credential for a family member
  Future<bool> createFamilyCredential(String headUserId, String email, String password) async {
    try {
      final hash = _hashCredential(email, password);
      await _firestore.collection('family_credentials').doc(hash).set({
        'email': email.trim().toLowerCase(),
        'familyId': headUserId,
        'claimedByUid': null,
        'claimedDeviceId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('Error creating family credential: $e');
      return false;
    }
  }

  /// Head fetches all credentials they created
  Future<List<FamilyCredential>> getFamilyCredentials(String headUserId) async {
    try {
      final snapshot = await _firestore
          .collection('family_credentials')
          .where('familyId', isEqualTo: headUserId)
          .get();
      return snapshot.docs.map((doc) => FamilyCredential.fromJson(doc.data(), docId: doc.id)).toList();
    } catch (e) {
      debugPrint('Error getting family credentials: $e');
      return [];
    }
  }

  /// Head deletes a credential entirely
  Future<bool> deleteFamilyCredential(String email, String password) async {
    try {
      final hash = _hashCredential(email, password);
      await _firestore.collection('family_credentials').doc(hash).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting family credential: $e');
      return false;
    }
  }

  /// Head resets a device lock for a credential (requires knowing the password hash)
  /// Note: The Head's UI might not know the password to generate the hash easily if not stored.
  /// Wait, if Head queries `getFamilyCredentials`, they get documents but don't know the doc ID (hash)
  /// unless we store it. Since they can't get the ID without the password, and they don't store passwords,
  /// how can they reset it? 
  /// Ah! The Head can query by `familyId` and then they can just delete/update by finding the matching email.
  /// Wait, the Head *does* get the DocumentReference from the query snapshot!
  /// Let's change `getFamilyCredentials` to also return the docId so we can reset it without the password.
  Future<bool> resetFamilyDeviceLock(String docId) async {
    try {
      await _firestore.collection('family_credentials').doc(docId).update({
        'claimedByUid': null,
        'claimedDeviceId': null,
      });
      return true;
    } catch (e) {
      debugPrint('Error resetting device lock: $e');
      return false;
    }
  }

  Future<bool> deleteFamilyCredentialById(String docId) async {
    try {
      await _firestore.collection('family_credentials').doc(docId).delete();
      return true;
    } catch (e) {
      debugPrint('Error deleting family credential: $e');
      return false;
    }
  }

  /// Family member claims a credential
  Future<String> loginAsFamilyMember(String userId, String email, String password) async {
    try {
      final hash = _hashCredential(email, password);
      final docRef = _firestore.collection('family_credentials').doc(hash);
      final doc = await docRef.get();

      if (!doc.exists) {
        return 'Invalid email or password.';
      }

      final data = doc.data() as Map<String, dynamic>;
      final claimedDeviceId = data['claimedDeviceId'] as String?;
      final currentDeviceId = await getDeviceId();

      if (claimedDeviceId != null && claimedDeviceId != currentDeviceId) {
        return 'This account is already active on another device.';
      }

      // Claim it
      await docRef.update({
        'claimedByUid': userId,
        'claimedDeviceId': currentDeviceId,
      });

      // Update local user's plan to family and store familyId
      await _firestore.collection('users').doc(userId).update({
        'plan': Plan.family.name,
        'familyId': data['familyId'],
      });

      return 'success';
    } catch (e) {
      debugPrint('Error logging in as family member: $e');
      return 'An error occurred. Please try again.';
    }
  }
}


final userRepositoryProvider = Provider<UserRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return UserRepository(prefs);
});

final userIdProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getOrCreateUserId();
});

final userSubscriptionProvider = FutureProvider<UserSubscription>((ref) async {
  final userId = await ref.watch(userIdProvider.future);
  final repo = ref.watch(userRepositoryProvider);
  final subscription = await repo.getUserSubscription(userId);
  return subscription ?? UserSubscription(
    userId: userId,
    plan: Plan.free,
    isActive: true,
  );
});

final isFreemiumProvider = FutureProvider<bool>((ref) async {
  final userId = await ref.watch(userIdProvider.future);
  final repo = ref.watch(userRepositoryProvider);
  return repo.isFreemium(userId);
});

final deviceIdProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getDeviceId();
});
