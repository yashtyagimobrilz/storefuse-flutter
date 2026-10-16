import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/error_view.dart';
import '../auth/auth_repository.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'privacy_screen.dart';
import '../auth/auth_session_provider.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  static const _appVersion = '1.1.0+2';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final session = ref.watch(authSessionProvider);
    final loggedIn = ref.watch(isLoggedInProvider);

    return AppScaffold(
      title: context.l10n.account,
      body: session.when(
        loading: () => Center(child: CircularProgressIndicator()),
        error: (e, _) {
          if (e is AuthSessionUnavailableException) {
            return ErrorView(
              message: e.localizedMessage(context),
              isOffline: e.isOffline,
              onRetry: () => ref.invalidate(authSessionProvider),
            );
          }
          return ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(authSessionProvider),
          );
        },
        data: (me) {
          if (!loggedIn) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.l10n.signInToManageYourAccount),
                  SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.push('/auth/login'),
                    child: Text(context.l10n.signIn),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => context.push('/settings'),
                    icon: const Icon(Icons.settings_outlined),
                    label: Text(context.l10n.settings),
                  ),
                ],
              ),
            );
          }
          return ListView(
            children: [
              ListTile(
                title: Text(
                  me?['display_name']?.toString() ?? context.l10n.account,
                ),
                subtitle: Text(me?['email']?.toString() ?? ''),
              ),
              if (modules['orders'] != false)
                ListTile(
                  leading: Icon(Icons.receipt_long_outlined),
                  title: Text(context.l10n.orders),
                  onTap: () => context.push('/orders'),
                ),
              if (modules['account'] != false)
                ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text(context.l10n.editProfile),
                  onTap: () => context.push('/account/edit-profile'),
                ),
              if (modules['account'] != false)
                ListTile(
                  leading: Icon(Icons.lock_outline),
                  title: Text(context.l10n.changePassword),
                  onTap: () => context.push('/account/change-password'),
                ),
              if (modules['addresses'] != false)
                ListTile(
                  leading: Icon(Icons.location_on_outlined),
                  title: Text(context.l10n.addresses),
                  onTap: () => context.push('/account/addresses'),
                ),
              if (modules['wishlist'] != false)
                ListTile(
                  leading: Icon(Icons.favorite_border),
                  title: Text(context.l10n.wishlist),
                  onTap: () => context.push('/account/wishlist'),
                ),
              if (modules['downloads'] != false)
                ListTile(
                  leading: Icon(Icons.download_outlined),
                  title: Text(context.l10n.downloads),
                  onTap: () => context.push('/account/downloads'),
                ),
              ListTile(
                leading: Icon(Icons.settings_outlined),
                title: Text(context.l10n.settings),
                onTap: () => context.push('/settings'),
              ),
              ListTile(
                leading: Icon(Icons.logout),
                title: Text(context.l10n.signOut),
                onTap: () async {
                  final ok = await showConfirmDialog(
                    context,
                    title: context.l10n.signOut2,
                    message: context
                        .l10n
                        .youWillNeedToSignInAgainToAccessYourAccount,
                    confirmLabel: context.l10n.signOut,
                  );
                  if (!ok) return;
                  await ref.read(authRepositoryProvider).logout();
                  ref.invalidate(authSessionProvider);
                },
              ),
              if (modules['account'] != false)
                ListTile(
                  leading: Icon(Icons.privacy_tip_outlined),
                  title: Text(context.l10n.privacyAndAccountDeletion),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => PrivacyScreen()),
                  ),
                ),
              Divider(),
              ListTile(
                title: Text(
                  context.l10n.appVersionValue(_appVersion),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
