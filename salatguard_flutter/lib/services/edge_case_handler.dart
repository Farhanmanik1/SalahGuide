import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/subscription_models.dart';
import '../data/repositories/user_repository.dart';
import '../data/repositories/family_repository.dart';
import '../data/repositories/app_blocking_repository.dart';
import 'package:flutter/foundation.dart';

class EdgeCaseHandler {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final UserRepository _userRepo;
  final FamilyRepositoryImpl _familyRepo;
  final AppBlockingRepository _appBlockingRepo;

  EdgeCaseHandler({
    required UserRepository userRepository,
    required FamilyRepositoryImpl familyRepository,
    required AppBlockingRepository appBlockingRepository,
  })  : _userRepo = userRepository,
        _familyRepo = familyRepository,
        _appBlockingRepo = appBlockingRepository;

  /// Handle subscription upgrade
  /// Edge case: App limit enforcement when upgrading
  Future<bool> handleUpgrade({
    required String userId,
    required Plan newPlan,
  }) async {
    try {
      // Update user's subscription
      await _firestore.collection('users').doc(userId).update({
        'plan': newPlan.name,
        'isActive': true,
        'upgradedAt': FieldValue.serverTimestamp(),
      });

      // Track upgrade
      await _userRepo.trackActivity(userId, 'subscription_upgraded', data: {
        'newPlan': newPlan.name,
      });

      return true;
    } catch (e) {
      debugPrint('Error handling upgrade: $e');
      return false;
    }
  }

  /// Handle subscription downgrade
  /// Edge cases:
  /// - User has more than 2 apps blocked (must remove extras)
  /// - User is in family (must leave family first)
  /// - User has full phone lock enabled (must disable)
  Future<Map<String, dynamic>> handleDowngrade({
    required String userId,
    required Plan newPlan,
  }) async {
    try {
      final userFamily = await _familyRepo.getUserFamily(userId);

      // Edge case 1: User is family owner - cannot downgrade
      if (userFamily != null && userFamily['ownerId'] == userId) {
        return {
          'success': false,
          'error': 'Family owners cannot downgrade. Transfer ownership first.',
        };
      }

      // Edge case 2: User is in family - remove them first
      if (userFamily != null && userFamily['ownerId'] != userId) {
        final success = await _familyRepo.leaveFamily(
          familyId: userFamily['familyId'],
          userId: userId,
        );
        if (!success) {
          return {'success': false, 'error': 'Failed to leave family'};
        }
      }

      // Edge case 3: User has more than 2 blocked apps
      if (newPlan == Plan.free) {
        final blockedApps = await _appBlockingRepo.getBlockedApps(userId);
        if (blockedApps.length > 2) {
          // Remove extra apps (keep first 2)
          for (int i = 2; i < blockedApps.length; i++) {
            await _appBlockingRepo.removeBlockedApp(
              userId: userId,
              packageName: blockedApps[i].packageName,
            );
          }
        }
      }

      // Edge case 4: Disable full phone lock for free users
      if (newPlan == Plan.free) {
        await _appBlockingRepo.setFullPhoneLock(
          userId: userId,
          enabled: false,
          currentPlan: Plan.free,
        );
      }

      // Update subscription
      await _firestore.collection('users').doc(userId).update({
        'plan': newPlan.name,
        'isActive': true,
        'downgradedAt': FieldValue.serverTimestamp(),
      });

      // Track downgrade
      await _userRepo.trackActivity(userId, 'subscription_downgraded', data: {
        'newPlan': newPlan.name,
      });

      return {
        'success': true,
        'removedApps': newPlan == Plan.free ? 'Extra apps removed' : null,
      };
    } catch (e) {
      debugPrint('Error handling downgrade: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Handle subscription expiration
  /// Edge case: Subscription renews or expires
  Future<bool> handleSubscriptionExpiry({
    required String userId,
    required bool isRenewed,
  }) async {
    try {
      if (isRenewed) {
        // Auto-renew or new subscription
        await _firestore.collection('users').doc(userId).update({
          'isActive': true,
          'renewedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Subscription expired - downgrade to free
        return await handleDowngrade(userId: userId, newPlan: Plan.free)
            .then((result) => result['success'] ?? false);
      }

      return true;
    } catch (e) {
      debugPrint('Error handling expiry: $e');
      return false;
    }
  }

  /// Handle family member leaving
  /// Edge cases:
  /// - Member loses PRO benefits
  /// - Their blocked apps list should still work (revert to free limit)
  Future<bool> handleMemberLeaves({
    required String userId,
    required String familyId,
  }) async {
    try {
      // Leave family
      final success = await _familyRepo.leaveFamily(
        familyId: familyId,
        userId: userId,
      );

      if (!success) return false;

      // Revert to free plan limits
      final blockedApps = await _appBlockingRepo.getBlockedApps(userId);

      // Remove extra apps (keep only 2 for free)
      if (blockedApps.length > 2) {
        for (int i = 2; i < blockedApps.length; i++) {
          await _appBlockingRepo.removeBlockedApp(
            userId: userId,
            packageName: blockedApps[i].packageName,
          );
        }
      }

      // Disable full phone lock
      await _appBlockingRepo.setFullPhoneLock(
        userId: userId,
        enabled: false,
        currentPlan: Plan.free,
      );

      // Track activity
      await _userRepo.trackActivity(userId, 'left_family', data: {
        'familyId': familyId,
      });

      return true;
    } catch (e) {
      debugPrint('Error handling member leave: $e');
      return false;
    }
  }

  /// Handle family owner removal of member
  /// Edge case: Remove member from family
  Future<bool> handleMemberRemoved({
    required String memberId,
    required String familyId,
    required String ownerId,
  }) async {
    try {
      // Remove from family
      final success = await _familyRepo.removeMember(
        familyId: familyId,
        memberId: memberId,
        requestorId: ownerId,
      );

      if (!success) return false;

      // Revert member to free plan limits
      final blockedApps = await _appBlockingRepo.getBlockedApps(memberId);

      if (blockedApps.length > 2) {
        for (int i = 2; i < blockedApps.length; i++) {
          await _appBlockingRepo.removeBlockedApp(
            userId: memberId,
            packageName: blockedApps[i].packageName,
          );
        }
      }

      // Disable full phone lock
      await _appBlockingRepo.setFullPhoneLock(
        userId: memberId,
        enabled: false,
        currentPlan: Plan.free,
      );

      // Track activity
      await _userRepo.trackActivity(memberId, 'removed_from_family', data: {
        'familyId': familyId,
        'removedBy': ownerId,
      });

      return true;
    } catch (e) {
      debugPrint('Error handling member removal: $e');
      return false;
    }
  }

  /// Handle family dissolution
  /// Edge case: Family owner deletes family or last member leaves
  Future<bool> handleFamilyDissolution({
    required String familyId,
  }) async {
    try {
      // Get all family members
      final members = await _familyRepo.getFamilyMembers(familyId);

      // Revert all members to free plan
      for (final member in members) {
        final blockedApps = await _appBlockingRepo.getBlockedApps(member.memberId);

        // Keep only 2 apps
        if (blockedApps.length > 2) {
          for (int i = 2; i < blockedApps.length; i++) {
            await _appBlockingRepo.removeBlockedApp(
              userId: member.memberId,
              packageName: blockedApps[i].packageName,
            );
          }
        }

        // Disable full phone lock
        await _appBlockingRepo.setFullPhoneLock(
          userId: member.memberId,
          enabled: false,
          currentPlan: Plan.free,
        );

        // Remove family link
        await _firestore.collection('users').doc(member.memberId).update({
          'familyId': FieldValue.delete(),
          'plan': Plan.free.name,
        });
      }

      // Delete family
      await _firestore.collection('families').doc(familyId).delete();

      return true;
    } catch (e) {
      debugPrint('Error handling family dissolution: $e');
      return false;
    }
  }

  /// Handle app uninstall
  /// Edge case: User uninstalls an app - remove from blocked list
  Future<bool> handleAppUninstalled({
    required String userId,
    required String packageName,
  }) async {
    try {
      // Remove from blocked list
      return await _appBlockingRepo.removeBlockedApp(
        userId: userId,
        packageName: packageName,
      );
    } catch (e) {
      debugPrint('Error handling app uninstall: $e');
      return false;
    }
  }

  /// Validate user state
  /// Ensure user's data is consistent across all systems
  Future<Map<String, dynamic>> validateUserState(String userId) async {
    try {
      final userData = await _userRepo.getUserData(userId);
      if (userData == null) {
        return {'valid': false, 'error': 'User data not found'};
      }

      final currentPlan = Plan.values.byName(userData['plan'] ?? 'free');
      final blockedApps = await _appBlockingRepo.getBlockedApps(userId);
      final maxAllowed = _appBlockingRepo.getMaxAppsAllowed(currentPlan);

      final issues = <String>[];

      // Check if user has too many apps for their plan
      if (blockedApps.length > maxAllowed) {
        issues.add('User has ${blockedApps.length} apps but limit is $maxAllowed');
      }

      // Check if free user has full phone lock
      if (currentPlan == Plan.free) {
        final hasFullLock = await _appBlockingRepo.isFullPhoneLockEnabled(userId);
        if (hasFullLock) {
          issues.add('Free user has full phone lock enabled');
        }
      }

      // Check family consistency
      final family = await _familyRepo.getUserFamily(userId);
      if (family != null && currentPlan != Plan.family) {
        issues.add('User in family but not on family plan');
      }

      if (issues.isEmpty) {
        return {'valid': true};
      }

      return {
        'valid': false,
        'issues': issues,
      };
    } catch (e) {
      return {'valid': false, 'error': e.toString()};
    }
  }

  /// Auto-fix user state inconsistencies
  Future<Map<String, dynamic>> autoFixUserState(String userId) async {
    try {
      final issues = <String>[];

      final currentPlan =
          await _firestore.collection('users').doc(userId).get().then((doc) {
        return Plan.values.byName(doc['plan'] ?? 'free');
      });

      final blockedApps = await _appBlockingRepo.getBlockedApps(userId);
      final maxAllowed = _appBlockingRepo.getMaxAppsAllowed(currentPlan);

      // Fix 1: Remove extra apps
      if (blockedApps.length > maxAllowed) {
        for (int i = maxAllowed; i < blockedApps.length; i++) {
          await _appBlockingRepo.removeBlockedApp(
            userId: userId,
            packageName: blockedApps[i].packageName,
          );
        }
        issues.add('Removed ${blockedApps.length - maxAllowed} extra apps');
      }

      // Fix 2: Disable full phone lock for free users
      if (currentPlan == Plan.free) {
        final hasFullLock =
            await _appBlockingRepo.isFullPhoneLockEnabled(userId);
        if (hasFullLock) {
          await _appBlockingRepo.setFullPhoneLock(
            userId: userId,
            enabled: false,
            currentPlan: Plan.free,
          );
          issues.add('Disabled full phone lock for free user');
        }
      }

      return {
        'fixed': issues.isNotEmpty,
        'issuesFixed': issues,
      };
    } catch (e) {
      return {'fixed': false, 'error': e.toString()};
    }
  }
}

/// (#5) Wire EdgeCaseHandler into Riverpod so it can be used in subscription flows
final edgeCaseHandlerProvider = Provider<EdgeCaseHandler>((ref) {
  return EdgeCaseHandler(
    userRepository: ref.watch(userRepositoryProvider),
    familyRepository: ref.watch(familyRepositoryProvider),
    appBlockingRepository: ref.watch(appBlockingRepositoryProvider),
  );
});
