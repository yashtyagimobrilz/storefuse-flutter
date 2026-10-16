import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final String? status;

  Color _color(BuildContext context) {
    switch (status) {
      case 'completed':
        return Colors.green.shade700;
      case 'processing':
      case 'on-hold':
        return Colors.orange.shade800;
      case 'cancelled':
      case 'failed':
        return Theme.of(context).colorScheme.error;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }

  String _localizedLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return status?.replaceAll('-', ' ') ?? 'unknown';
    return switch (status) {
      'pending' => l10n.statusPending,
      'processing' => l10n.statusProcessing,
      'on-hold' => l10n.statusOnHold,
      'completed' => l10n.statusCompleted,
      'cancelled' => l10n.statusCancelled,
      'refunded' => l10n.statusRefunded,
      'failed' => l10n.statusFailed,
      null || '' => l10n.statusUnknown,
      _ => status!.replaceAll('-', ' '),
    };
  }

  @override
  Widget build(BuildContext context) {
    final label = _localizedLabel(context);
    final color = _color(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
