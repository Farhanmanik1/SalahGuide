import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/subscription_models.dart';
import 'user_repository.dart';
import 'package:flutter/foundation.dart';

class FamilyMember {
  final String memberId;
  final String memberName;
  final String memberEmail;
  final bool isOwner;
  final DateTime joinedAt;
  final Map<String, dynamic>? settings;

  FamilyMember({
    required this.memberId,
    required this.memberName,
    required this.memberEmail,
    required this.isOwner,
    required this.joinedAt,
    this.settings,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      memberId: json['memberId'] ?? '',
      memberName: json['memberName'] ?? '',
      memberEmail: json['memberEmail'] ?? '',
      isOwner: json['isOwner'] ?? false,
      joinedAt: json['joinedAt'] != null
          ? DateTime.parse(json['joinedAt'])
          : DateTime.now(),
      settings: json['settings'],
    );
  }

  Map<String, dynamic> toJson() => {
    'memberId': memberId,
    'memberName': memberName,
    'memberEmail': memberEmail,
    'isOwner': isOwner,
    'joinedAt': joinedAt.toIso8601String(),
    'settings': settings,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FamilyMember &&
          runtimeType == other.runtimeType &&
          memberId == other.memberId;

  @override
  int get hashCode => memberId.hashCode;
}

class FamilyRepositoryImpl {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new family account
  Future<String> createFamily({
    required String ownerId,
    required String familyName,
  }) async {
    try {
      final familyId = const Uuid().v4();
      final now = DateTime.now();

      await _firestore.collection('families').doc(familyId).set({
        'familyId': familyId,
        'ownerId': ownerId,
        'familyName': familyName,
        'plan': Plan.family.name,
        'isActive': true,
        'createdAt': now.toIso8601String(),
        'members': [
          {
            'memberId': ownerId,
            'isOwner': true,
            'joinedAt': now.toIso8601String(),
          }
        ],
        'memberCount': 1,
      });

      // Link family to owner's user document
      await _firestore.collection('users').doc(ownerId).update({
        'familyId': familyId,
        'plan': Plan.family.name,
      });

      return familyId;
    } catch (e) {
      debugPrint('Error creating family: $e');
      rethrow;
    }
  }

  /// Get family details
  Future<Map<String, dynamic>?> getFamily(String familyId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('families').doc(familyId).get();
      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('Error getting family: $e');
      return null;
    }
  }

  /// Generate invite code for family
  Future<String> generateInviteCode(String familyId) async {
    try {
      final inviteCode = const Uuid().v4().substring(0, 8).toUpperCase();
      await _firestore.collection('families').doc(familyId).update({
        'inviteCode': inviteCode,
        'inviteCodeExpiry': DateTime.now().add(Duration(days: 7)).toIso8601String(),
      });
      return inviteCode;
    } catch (e) {
      debugPrint('Error generating invite code: $e');
      rethrow;
    }
  }

  /// Join family with invite code
  Future<bool> joinFamilyWithCode({
    required String userId,
    required String inviteCode,
    required String memberName,
  }) async {
    try {
      // Find family by invite code
      QuerySnapshot familyQuery = await _firestore
          .collection('families')
          .where('inviteCode', isEqualTo: inviteCode)
          .limit(1)
          .get();

      if (familyQuery.docs.isEmpty) {
        return false;
      }

      final familyDoc = familyQuery.docs.first;
      final familyId = familyDoc.id;
      final familyData = familyDoc.data() as Map<String, dynamic>;

      // Check if code is expired
      final expiryStr = familyData['inviteCodeExpiry'];
      if (expiryStr != null) {
        final expiry = DateTime.parse(expiryStr);
        if (DateTime.now().isAfter(expiry)) {
          return false;
        }
      }

      // Check member limit (max 4 for family plan)
      final memberCount = familyData['memberCount'] ?? 0;
      if (memberCount >= 4) {
        return false;
      }

      // Add member to family
      final members = List<Map<String, dynamic>>.from(familyData['members'] ?? []);
      members.add({
        'memberId': userId,
        'memberName': memberName,
        'isOwner': false,
        'joinedAt': DateTime.now().toIso8601String(),
      });

      await _firestore.collection('families').doc(familyId).update({
        'members': members,
        'memberCount': members.length,
      });

      // Update user's family link
      await _firestore.collection('users').doc(userId).update({
        'familyId': familyId,
        'plan': Plan.family.name,
      });

      return true;
    } catch (e) {
      debugPrint('Error joining family: $e');
      return false;
    }
  }

  /// Get family members
  Future<List<FamilyMember>> getFamilyMembers(String familyId) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('families').doc(familyId).get();
      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) return [];

      final members = List<Map<String, dynamic>>.from(data['members'] ?? []);
      return members
          .map((m) => FamilyMember.fromJson(m))
          .toList();
    } catch (e) {
      debugPrint('Error getting family members: $e');
      return [];
    }
  }

  /// Remove member from family
  Future<bool> removeMember({
    required String familyId,
    required String memberId,
    required String requestorId,
  }) async {
    try {
      final familyDoc = await _firestore.collection('families').doc(familyId).get();
      final familyData = familyDoc.data() as Map<String, dynamic>;

      // Only owner can remove members
      if (familyData['ownerId'] != requestorId) {
        return false;
      }

      // Can't remove owner
      if (familyData['ownerId'] == memberId) {
        return false;
      }

      final members = List<Map<String, dynamic>>.from(familyData['members'] ?? []);
      members.removeWhere((m) => m['memberId'] == memberId);

      await _firestore.collection('families').doc(familyId).update({
        'members': members,
        'memberCount': members.length,
      });

      // Remove family link from user
      await _firestore.collection('users').doc(memberId).update({
        'familyId': FieldValue.delete(),
        'plan': Plan.free.name,
      });

      return true;
    } catch (e) {
      debugPrint('Error removing member: $e');
      return false;
    }
  }

  /// Leave family
  Future<bool> leaveFamily({
    required String familyId,
    required String userId,
  }) async {
    try {
      final familyDoc = await _firestore.collection('families').doc(familyId).get();
      final familyData = familyDoc.data() as Map<String, dynamic>;

      // Owner cannot leave (must transfer ownership first)
      if (familyData['ownerId'] == userId) {
        return false;
      }

      final members = List<Map<String, dynamic>>.from(familyData['members'] ?? []);
      members.removeWhere((m) => m['memberId'] == userId);

      await _firestore.collection('families').doc(familyId).update({
        'members': members,
        'memberCount': members.length,
      });

      // Remove family link
      await _firestore.collection('users').doc(userId).update({
        'familyId': FieldValue.delete(),
        'plan': Plan.free.name,
      });

      return true;
    } catch (e) {
      debugPrint('Error leaving family: $e');
      return false;
    }
  }

  /// Get family for user
  Future<Map<String, dynamic>?> getUserFamily(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final familyId = userData?['familyId'];

      if (familyId == null) return null;

      return getFamily(familyId);
    } catch (e) {
      debugPrint('Error getting user family: $e');
      return null;
    }
  }
}

final familyRepositoryProvider = Provider<FamilyRepositoryImpl>((ref) {
  return FamilyRepositoryImpl();
});

final familyProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, familyId) async {
    final repo = ref.watch(familyRepositoryProvider);
    return repo.getFamily(familyId);
  },
);

final familyMembersProvider = FutureProvider.family<List<FamilyMember>, String>(
  (ref, familyId) async {
    final repo = ref.watch(familyRepositoryProvider);
    return repo.getFamilyMembers(familyId);
  },
);

final userFamilyProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, userId) async {
    final repo = ref.watch(familyRepositoryProvider);
    return repo.getUserFamily(userId);
  },
);
