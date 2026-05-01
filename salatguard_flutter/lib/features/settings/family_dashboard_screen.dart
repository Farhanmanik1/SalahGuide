import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme.dart';
import '../../data/models/subscription_models.dart';
import 'package:salatguard_flutter/data/repositories/user_repository.dart';

final familyCredentialsProvider = FutureProvider.autoDispose<List<FamilyCredential>>((ref) async {
  final userId = await ref.watch(userIdProvider.future);
  final repo = ref.watch(userRepositoryProvider);
  return repo.getFamilyCredentials(userId);
});

class FamilyDashboardScreen extends ConsumerStatefulWidget {
  const FamilyDashboardScreen({super.key});

  @override
  ConsumerState<FamilyDashboardScreen> createState() => _FamilyDashboardScreenState();
}

class _FamilyDashboardScreenState extends ConsumerState<FamilyDashboardScreen> {
  final int maxMembers = 4;

  void _showAddMemberDialog() {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          
          return AlertDialog(
            backgroundColor: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
            title: Text('Add Family Member', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Family Member Email',
                    hintText: 'e.g., wife@family.com',
                    errorText: error,
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Create a Password',
                    hintText: 'Minimum 6 characters',
                  ),
                  obscureText: false,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Share these credentials with your family member so they can login from the Settings screen.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        final email = emailController.text.trim();
                        final pass = passwordController.text.trim();

                        if (email.isEmpty || !email.contains('@')) {
                          setState(() => error = 'Enter a valid email');
                          return;
                        }
                        if (pass.length < 6) {
                          setState(() => error = 'Password must be at least 6 characters');
                          return;
                        }

                        setState(() {
                          isLoading = true;
                          error = null;
                        });

                        final userId = await ref.read(userIdProvider.future);
                        final repo = ref.read(userRepositoryProvider);
                        final success = await repo.createFamilyCredential(userId, email, pass);

                        if (success) {
                          ref.invalidate(familyCredentialsProvider);
                          if (mounted) Navigator.pop(context);
                        } else {
                          setState(() {
                            isLoading = false;
                            error = 'Failed to create credential. Try again.';
                          });
                        }
                      },
                child: isLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Create Login'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _resetDevice(FamilyCredential cred) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Device Lock?'),
        content: Text('This will allow ${cred.email} to log in on a new device. They will be logged out of their old device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            child: const Text('Reset', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirm == true && cred.docId != null) {
      final repo = ref.read(userRepositoryProvider);
      await repo.resetFamilyDeviceLock(cred.docId!);
      ref.invalidate(familyCredentialsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Device lock reset successfully.')),
        );
      }
    }
  }

  void _deleteMember(FamilyCredential cred) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Member?'),
        content: Text('Are you sure you want to completely revoke access for ${cred.email}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            child: const Text('Remove', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirm == true && cred.docId != null) {
      final repo = ref.read(userRepositoryProvider);
      await repo.deleteFamilyCredentialById(cred.docId!);
      ref.invalidate(familyCredentialsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Member removed.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final credentialsAsync = ref.watch(familyCredentialsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Dashboard'),
        backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
        elevation: 0,
      ),
      backgroundColor: isDark ? AppTheme.bgDark : AppTheme.bgLight,
      body: credentialsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (credentials) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Manage Family Access',
                style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'You can create up to 4 custom logins for your family members. They can use these credentials in the Settings screen to unlock Pro features.',
                style: TextStyle(color: isDark ? AppTheme.textSubDark : AppTheme.textSubLight),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Members (${credentials.length}/$maxMembers)',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  if (credentials.length < maxMembers)
                    FilledButton.icon(
                      onPressed: _showAddMemberDialog,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Member'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (credentials.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderDark.withOpacity(0.1)),
                  ),
                  child: const Center(
                    child: Text('No family members added yet.', textAlign: TextAlign.center),
                  ),
                )
              else
                ...credentials.map((cred) {
                  final isClaimed = cred.claimedDeviceId != null;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.accent.withOpacity(0.2),
                        child: Icon(Icons.person, color: AppTheme.accent),
                      ),
                      title: Text(cred.email, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(isClaimed ? 'Active on device' : 'Pending login', 
                        style: TextStyle(color: isClaimed ? Colors.green : Colors.orange)),
                      trailing: PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'reset') _resetDevice(cred);
                          if (val == 'delete') _deleteMember(cred);
                        },
                        itemBuilder: (ctx) => [
                          if (isClaimed)
                            const PopupMenuItem(
                              value: 'reset',
                              child: Text('Reset Device Lock'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Remove Member', style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
