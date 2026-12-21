import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/store_colors.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_button.dart';
import 'auth_repository.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  bool _sent = false;
  bool _loading = false;
  StoreFuseApiException? _error;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_email.text.trim());
      if (!mounted) return;
      setState(() => _sent = true);
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openResetScreen() {
    final email = _email.text.trim();
    final uri = Uri(
      path: '/auth/reset-password',
      queryParameters: email.isNotEmpty ? {'login': email} : null,
    );
    context.push(uri.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: Text(context.l10n.forgotPassword)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            children: [
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: _sent
                        ? const Color(0xFFDCFCE7)
                        : novacellAppBarColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _sent ? Icons.mark_email_read_outlined : Icons.lock_reset,
                    size: 42,
                    color: _sent
                        ? const Color(0xFF16A34A)
                        : novacellAppBarColor,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _sent
                    ? context.l10n.checkYourEmail
                    : context.l10n.resetYourPassword,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _sent
                    ? context.l10n.passwordResetInstructionsSent(
                        _email.text.trim(),
                      )
                    : context.l10n.enterEmailForResetLink,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              if (_error != null && !_sent) ...[
                InlineErrorBanner.fromException(_error!),
                const SizedBox(height: 16),
              ],
              if (!_sent) ...[
                TextFormField(
                  controller: _email,
                  decoration: InputDecoration(
                    labelText: context.l10n.email,
                    hintText: 'you@example.com',
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  textDirection: TextDirection.ltr,
                  onFieldSubmitted: (_) => _submit(),
                  validator: (v) {
                    final t = v?.trim() ?? '';
                    if (t.isEmpty) return context.l10n.emailIsRequired;
                    if (!_emailRegex.hasMatch(t)) {
                      return context.l10n.enterAValidEmail;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                LoadingButton(
                  label: context.l10n.sendResetLink,
                  loading: _loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _openResetScreen,
                  child: Text(context.l10n.haveResetLinkOrCode),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.l10n.didntReceiveResetEmailHint,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.tonal(
                  onPressed: _openResetScreen,
                  child: Text(context.l10n.haveResetLinkOrCode),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _sent = false;
                    _error = null;
                  }),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(context.l10n.tryAnotherEmail),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.arrow_back,
                    size: 16,
                    color: novacellAppBarColor,
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/auth/login');
                      }
                    },
                    child: Text(
                      context.l10n.backToSignIn,
                      style: const TextStyle(
                        color: novacellAppBarColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
