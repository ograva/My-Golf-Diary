import 'package:flutter/material.dart';

import '../services/account_auth_controller.dart';
import '../services/local_database_service.dart';
import '../widgets/account_login_sheet.dart';
import '../widgets/golfer_avatar_circle.dart';

class AccountProfileScreen extends StatefulWidget {
  const AccountProfileScreen({super.key});

  @override
  State<AccountProfileScreen> createState() => _AccountProfileScreenState();
}

class _AccountProfileScreenState extends State<AccountProfileScreen> {
  @override
  void initState() {
    super.initState();
    AccountAuthController.instance.addListener(_rebuild);
  }

  @override
  void dispose() {
    AccountAuthController.instance.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your diary stays on this device. Sign in again to sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('account-profile-sign-out'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AccountAuthController.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String confirmLabel,
    required Key confirmKey,
    required Key cancelKey,
    String cancelLabel = 'Cancel',
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            key: cancelKey,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            key: confirmKey,
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// SYNC-009: delete the account and its cloud diary, then optionally erase
  /// this device in a separate confirm.
  Future<void> _deleteAccount() async {
    final deleteIt = await _confirm(
      title: 'Delete account?',
      body: 'This deletes your account and the diary saved in the cloud. '
          'It cannot be undone. The diary on this device stays unless you '
          'erase it next.',
      confirmLabel: 'Delete account',
      confirmKey: const Key('account-profile-delete-confirm'),
      cancelKey: const Key('account-profile-delete-cancel'),
    );
    if (!deleteIt || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = await AccountAuthController.instance.deleteAccount();
    if (!mounted) return;
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final erase = await _confirm(
      title: 'Erase diary on this device?',
      body: 'Your account is deleted. Rounds, range sessions, clubs and diary '
          'notes on this device are still here. Erase them too?',
      confirmLabel: 'Erase diary on this device',
      cancelLabel: 'Keep on this device',
      confirmKey: const Key('account-profile-erase-local'),
      cancelKey: const Key('account-profile-keep-local'),
    );
    if (erase) await LocalDatabaseService.instance.eraseDeviceDiary();
    messenger.showSnackBar(SnackBar(
      content: Text(erase
          ? 'Account deleted and this device erased.'
          : 'Account deleted. Your diary is still on this device.'),
    ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = AccountAuthController.instance.session;
    return Scaffold(
      appBar: AppBar(title: const Text('Account profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!session.isDurableAccount) ...[
            Center(
              child: GolferAvatarCircle(session: session, radius: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your diary is saved on this device only until you sign in.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => showAccountLoginSheet(context),
              child: const Text('Sign in'),
            ),
          ] else ...[
            Center(
              child: GolferAvatarCircle(session: session, radius: 36),
            ),
            const SizedBox(height: 16),
            Text(
              session.displayName ?? session.email ?? 'Account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (session.email != null) Text(session.email!),
            const SizedBox(height: 8),
            Text('Provider: ${session.providerLabel}'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _signOut,
              child: const Text('Sign out'),
            ),
            const SizedBox(height: 32),
            TextButton(
              key: const Key('account-profile-delete'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: _deleteAccount,
              child: const Text('Delete account'),
            ),
          ],
        ],
      ),
    );
  }
}