import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_exception.dart';
import '../ui/show_store_error.dart';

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
    final displayMessage = apiException != null
        ? localizedApiErrorMessage(context, apiException!)
        : message;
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
