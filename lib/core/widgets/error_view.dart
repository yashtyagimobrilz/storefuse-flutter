import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_exception.dart';
import '../ui/show_store_error.dart';

String _resolveErrorMessage(
  BuildContext context,
  StoreFuseApiException? apiException,
  String message,
) {
  return apiException != null
      ? localizedApiErrorMessage(context, apiException)
      : message;
}

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.isOffline = false,
    this.apiException,
  });

  factory ErrorView.fromException(
    StoreFuseApiException e, {
    VoidCallback? onRetry,
  }) {
    return ErrorView(
      message: e.message,
      onRetry: onRetry,
      isOffline: e.isOffline,
      apiException: e,
    );
  }

  final String message;
  final VoidCallback? onRetry;
  final bool isOffline;
  final StoreFuseApiException? apiException;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final displayMessage = _resolveErrorMessage(context, apiException, message);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isOffline ? Icons.cloud_off : Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(displayMessage, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: Text(l10n?.tryAgain ?? 'Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact inline banner for API or validation errors inside forms and scrollables.
class InlineErrorBanner extends StatelessWidget {
  const InlineErrorBanner({
    super.key,
    required this.message,
    this.isOffline = false,
    this.apiException,
  });

  factory InlineErrorBanner.fromException(StoreFuseApiException e) {
    return InlineErrorBanner(
      message: e.message,
      isOffline: e.isOffline,
      apiException: e,
    );
  }

  final String message;
  final bool isOffline;
  final StoreFuseApiException? apiException;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayMessage = _resolveErrorMessage(context, apiException, message);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isOffline ? Icons.cloud_off : Icons.error_outline,
            color: theme.colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              displayMessage,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
