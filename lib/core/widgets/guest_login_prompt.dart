import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/json_helpers.dart';
import '../../features/auth/auth_session_provider.dart';
import '../../features/bootstrap/bootstrap_provider.dart';

class GuestLoginPromptBanner extends ConsumerWidget {
  const GuestLoginPromptBanner({
    super.key,
    this.title,
    this.message,
    this.buttonLabel,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  final String? title;
  final String? message;
  final String? buttonLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(isLoggedInProvider);
    if (loggedIn) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: padding,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withAlpha(50),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.primary.withAlpha(60),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.account_circle_outlined,
              color: colorScheme.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title ?? context.l10n.alreadyHaveAnAccount,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message ?? context.l10n.signInForFasterCheckoutSavedAddressesAndOrderTracking,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: colorScheme.primary,
                textStyle: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () => context.push('/auth/login'),
              child: Text(buttonLabel ?? context.l10n.signIn),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen / tab gate shown when authentication is required for cart,
/// checkout, or account actions.
class MandatoryAuthGate extends ConsumerWidget {
  const MandatoryAuthGate({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.redirectTo,
    this.showSettingsLink = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? redirectTo;
  final bool showSettingsLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final allowRegistration = asJsonMap(
          ref.watch(bootstrapProvider).valueOrNull?.statusData?['features'],
        )?['registration'] !=
        false;

    final loginUri = Uri(
      path: '/auth/login',
      queryParameters: {
        'require_auth': '1',
        if (redirectTo != null && redirectTo!.isNotEmpty)
          'redirect': redirectTo!,
      },
    ).toString();

    final registerUri = Uri(
      path: '/auth/register',
      queryParameters: (redirectTo != null && redirectTo!.isNotEmpty)
          ? {'redirect': redirectTo!}
          : null,
    ).toString();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 36,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => context.push(loginUri),
                child: Text(context.l10n.signIn),
              ),
              if (allowRegistration) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => context.push(registerUri),
                  child: Text(context.l10n.createAccount),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.push('/auth/forgot-password'),
                child: Text(context.l10n.forgotPassword2),
              ),
              if (showSettingsLink)
                TextButton.icon(
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings_outlined),
                  label: Text(context.l10n.settings),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
