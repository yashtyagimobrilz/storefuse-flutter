import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_exception.dart';

/// Resolves localized client-generated messages for [StoreFuseApiException],
/// while passing through server-provided messages unchanged.
String localizedApiErrorMessage(
  BuildContext context,
  StoreFuseApiException error,
) {
  final l10n = AppLocalizations.of(context);
  if (l10n == null) return error.message;
  if (error.isOffline) {
    return l10n.youAppearToBeOfflineCheckYourConnectionAndTryAgain;
  }
  return switch (error.code) {
    'missing_wc_nonce' => l10n.cartSessionExpiredPullToRefresh,
    'missing_wp_nonce' => l10n.sessionExpiredPleaseSignInAgain,
    'auth_required' => l10n.signInRequiredForCartAndPurchase,
    'session_not_verified' => l10n.sessionCouldNotBeVerified,
    'language_changed' => l10n.storeLanguageChangedRetry,
    'empty_response' => l10n.emptyResponse,
    'unexpected_response' => l10n.unexpectedResponseShape,
    'session_restore_failed' => l10n.couldNotRestoreStoreSession,
    'unresolved_checkout' => l10n.unresolvedCheckoutError,
    'store_unavailable' => l10n.storeIsUnavailableRightNow,
    'connect_failed' => l10n.couldNotConnectToStore,
    'no_checkout_url' => l10n.noCheckoutUrlReturned,
    'cart_add_failed' => l10n.couldNotAddProductToCart,
    'generic_error' => l10n.somethingWentWrong2,
    'http_failed' =>
      l10n.requestFailed((error.status ?? l10n.statusUnknown).toString()),
    _ => error.message,
  };
}

String localizedErrorMessage(BuildContext context, Object error) {
  if (error is StoreFuseApiException) {
    return localizedApiErrorMessage(context, error);
  }
  return error.toString().replaceFirst('Exception: ', '');
}

/// Back-compat alias used across feature screens.
class SnackBarHelper {
  static void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static void showException(BuildContext context, StoreFuseApiException error) {
    showStoreError(context, error);
  }
}

/// Centralized user-facing errors for StoreFuse API failures.
void showStoreError(
  BuildContext context,
  Object error, {
  VoidCallback? onRetry,
}) {
  final message = localizedErrorMessage(context, error);
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      action: onRetry == null
          ? null
          : SnackBarAction(label: l10n?.retry ?? 'Retry', onPressed: onRetry),
    ),
  );
}

Future<void> showStoreErrorDialog(
  BuildContext context,
  Object error, {
  VoidCallback? onRetry,
}) async {
  final message = localizedErrorMessage(context, error);
  final l10n = AppLocalizations.of(context);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n?.somethingWentWrong ?? 'Something went wrong'),
      content: Text(message),
      actions: [
        if (onRetry != null)
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              onRetry();
            },
            child: Text(l10n?.retry ?? 'Retry'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n?.ok ?? 'OK'),
        ),
      ],
    ),
  );
}
