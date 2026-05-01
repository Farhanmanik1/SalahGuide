import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../data/repositories/family_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../../data/models/subscription_models.dart';
import '../../domain/repositories/entitlements_repository.dart';
import '../paywall/upgrade_dialog.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userIdAsync = ref.watch(userIdProvider);
    final familyRepo = ref.watch(familyRepositoryProvider);
    final entitlementsAsync = ref.watch(entitlementsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Family')),
      body: userIdAsync.when(
        data: (userId) => entitlementsAsync.when(
          data: (entitlements) {
            return _FamilyScreenContent(
              userId: userId,
              familyRepo: familyRepo,
              entitlements: entitlements,
              ref: ref,
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
          error: (err, _) => Center(child: Text('Error: $err')),
        ),
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accent)),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _FamilyScreenContent extends ConsumerStatefulWidget {
  final String userId;
  final FamilyRepositoryImpl familyRepo;
  final EntitlementsRepository entitlements;
  final WidgetRef ref;

  const _FamilyScreenContent({
    required this.userId,
    required this.familyRepo,
    required this.entitlements,
    required this.ref,
  });

  @override
  ConsumerState<_FamilyScreenContent> createState() => _FamilyScreenContentState();
}

class _FamilyScreenContentState extends ConsumerState<_FamilyScreenContent> {
  final _joinCodeController = TextEditingController();
  // (#91) Loading states for async operations
  bool _isLoading = false;
  bool _isCreating = false;

  @override
  void dispose() {
    _joinCodeController.dispose();
    super.dispose();
  }

  void _showLoading(String message) {
    setState(() => _isLoading = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
        duration: const Duration(days: 1), // Don't auto-dismiss, we will hide it manually
      ),
    );
  }

  void _hideLoading() {
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  }

  Future<void> _createFamily() async {
    if (!widget.entitlements.canCreateFamily()) {
      UpgradeDialog.show(
        context: context,
        featureName: 'Family Plan',
        description: 'Upgrade to the Family Plan to create and manage a family account.',
        requiredPlan: Plan.family,
      );
      return;
    }

    setState(() => _isCreating = true);
    try {
      await widget.familyRepo.createFamily(
        ownerId: widget.userId,
        familyName: 'My Family',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to create family: $e')));
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _joinFamily() async {
    final code = _joinCodeController.text.trim();
    if (code.isEmpty) return;

    _showLoading('Joining family...');
    try {
      // (#90) Pass actual user name or device id
      final name = widget.userId.substring(0, min(8, widget.userId.length));
      final success = await widget.familyRepo.joinFamilyWithCode(
        userId: widget.userId,
        inviteCode: code,
        memberName: 'User $name',
      );
      if (!success) throw Exception('Invalid or expired invite code.');
      _joinCodeController.clear();
      _hideLoading();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully joined family!'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      _hideLoading();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.error));
      }
    }
  }

  int min(int a, int b) => a < b ? a : b;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<Map<String, dynamic>?>(
      future: widget.familyRepo.getUserFamily(widget.userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
        }

        final familyData = snapshot.data;
        if (familyData == null) {
          return _buildNoFamilyView(isDark);
        }

        final family = familyData['family'] as FamilyAccount;
        final inviteCode = familyData['inviteCode'] as String?;
        final isOwner = family.ownerId == widget.userId;

        return _buildFamilyView(family, inviteCode, isOwner, isDark);
      },
    );
  }

  Widget _buildNoFamilyView(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.family_restroom, size: 80, color: AppTheme.accent.withAlpha(127)),
          const SizedBox(height: 24),
          const Text(
            'Family Protection',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'Create a family to share your protection settings and help your loved ones stay focused on their Salah.',
            textAlign: TextAlign.center,
            style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
          ),
          const SizedBox(height: 48),

          // Join existing family
          Card(
            elevation: 0,
            color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Have an invite code?', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _joinCodeController,
                          decoration: const InputDecoration(
                            hintText: 'Enter 6-digit code',
                            prefixIcon: Icon(Icons.pin),
                          ),
                          textCapitalization: TextCapitalization.characters,
                          onChanged: (v) {
                            if (v.length > 6) {
                              _joinCodeController.text = v.substring(0, 6);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _joinFamily,
                        child: const Text('Join'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Create new family
          ElevatedButton.icon(
            onPressed: _isCreating ? null : _createFamily,
            icon: _isCreating 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Icon(Icons.add),
            label: Text(_isCreating ? 'Creating...' : 'Create New Family'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppTheme.accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFamilyView(FamilyAccount family, String? inviteCode, bool isOwner, bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Invite Code Section
        if (isOwner)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.accent.withAlpha(200), AppTheme.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text('Family Invite Code', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      inviteCode ?? '------',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.copy, color: Colors.white),
                      onPressed: () {
                        if (inviteCode != null) {
                          Clipboard.setData(ClipboardData(text: inviteCode));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invite code copied to clipboard')),
                          );
                        }
                      },
                    ),
                  ],
                ),
                if (inviteCode != null) ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _generateNewCode(family.familyId),
                    icon: const Icon(Icons.refresh, size: 16, color: AppTheme.accent),
                    label: const Text('Generate New Code', style: TextStyle(color: AppTheme.accent)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
                  ),
                ],
              ],
            ),
          ),
        
        const SizedBox(height: 32),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Family Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('${family.memberIds.length}/${family.currentPlan == Plan.free ? 1 : 4}', 
              style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Members list
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: family.memberIds.length,
          itemBuilder: (context, index) {
            final memberId = family.memberIds[index];
            final isSelf = memberId == widget.userId;
            final isMemberOwner = memberId == family.ownerId;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: isDark ? AppTheme.borderDark : AppTheme.borderLight),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isMemberOwner ? AppTheme.accent.withAlpha(50) : (isDark ? AppTheme.borderDark : AppTheme.borderLight),
                  child: Icon(
                    isMemberOwner ? Icons.star : Icons.person,
                    color: isMemberOwner ? AppTheme.accent : (isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
                  ),
                ),
                title: Text(isSelf ? 'You' : 'Family Member'), // Ideally fetch member profiles
                subtitle: Text(isMemberOwner ? 'Owner' : 'Member', style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight)),
                trailing: (isOwner && !isSelf) 
                  ? IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: AppTheme.error),
                      onPressed: () => _removeMember(family.familyId, memberId),
                    )
                  : null,
              ),
            );
          },
        ),

        if (!isOwner) ...[
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: _leaveFamily,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.error,
              side: const BorderSide(color: AppTheme.error),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text('Leave Family'),
          ),
        ],
      ],
    );
  }

  Future<void> _generateNewCode(String familyId) async {
    _showLoading('Generating code...');
    try {
      await widget.familyRepo.generateInviteCode(familyId);
    } finally {
      _hideLoading();
    }
  }

  Future<void> _removeMember(String familyId, String memberId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member?'),
        content: const Text('Are you sure you want to remove this member? They will lose access to family features.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _showLoading('Removing member...');
      try {
        await widget.familyRepo.removeMember(
          familyId: familyId,
          memberId: memberId,
          requestorId: widget.userId,
        );
      } finally {
        _hideLoading();
      }
    }
  }

  Future<void> _leaveFamily() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Family?'),
        content: const Text('Are you sure you want to leave this family? You will lose access to shared features.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _showLoading('Leaving family...');
      try {
        final familyData = await widget.familyRepo.getUserFamily(widget.userId);
        final familyId = (familyData?['family'] as FamilyAccount?)?.familyId ?? '';
        if (familyId.isNotEmpty) {
          await widget.familyRepo.leaveFamily(familyId: familyId, userId: widget.userId);
        }
      } finally {
        _hideLoading();
      }
    }
  }
}
