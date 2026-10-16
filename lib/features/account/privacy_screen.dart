import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/providers.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/confirm_dialog.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _busy = false;
  String? _status;
  Object? _statusLoadError;
  String? _serverMessage;
  bool _requestedFallback = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final client = await ref.read(apiClientProvider.future);
      final result = await client.accountDeletionStatus();
      final status = result.data['status']?.toString() ?? 'none';
      if (mounted && status != 'none') {
        setState(() {
          _status = status.replaceAll('request-', '').replaceAll('-', ' ');
          _statusLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusLoadError = e);
      }
    }
  }

  Future<void> _request() async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.l10n.requestAccountDeletion2,
      message: context.l10n.privacyDeletionConfirmMessage,
      confirmLabel: context.l10n.requestDeletion,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final client = await ref.read(apiClientProvider.future);
      final result = await client.requestAccountDeletion();
      if (mounted) {
        final msg = result.data['message']?.toString();
        setState(() {
          _serverMessage = msg;
          _requestedFallback = msg == null;
          _statusLoadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusLoadError = null;
          _requestedFallback = false;
          _serverMessage = localizedErrorMessage(context, e);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _displayMessage(BuildContext context) {
    if (_serverMessage != null) return _serverMessage;
    if (_requestedFallback) return context.l10n.requestReceived;
    if (_status != null) return context.l10n.deletionRequestStatus(_status!);
    if (_statusLoadError != null) {
      return context.l10n.unableToLoadRequestStatus(
        localizedErrorMessage(context, _statusLoadError!),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final message = _displayMessage(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.privacyAndAccountDeletion)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            context
                .l10n
                .youCanRequestDeletionFromHereTheStoreProcessesRequestsThroughItsPrivacyToolsDeletingTheAppAloneDoesNotDeleteYourAccount,
          ),
          const SizedBox(height: 24),
          if (message != null) Text(message),
          FilledButton(
            onPressed: _busy ? null : _request,
            child: Text(
              _busy
                  ? context.l10n.sendingRequest
                  : context.l10n.requestAccountDeletion,
            ),
          ),
        ],
      ),
    );
  }
}
