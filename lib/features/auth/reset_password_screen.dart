import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_button.dart';
import 'auth_repository.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({
    super.key,
    required this.keyParam,
    required this.login,
  });

  final String keyParam;
  final String login;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _loginController;
  late final TextEditingController _keyController;
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  var _obscure = true;
  var _obscureConfirm = true;
  var _loading = false;
  StoreFuseApiException? _error;

  bool get _hasPresetParams =>
      widget.keyParam.trim().isNotEmpty && widget.login.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _loginController = TextEditingController(text: widget.login.trim());
    _keyController = TextEditingController(text: widget.keyParam.trim());
  }

  @override
  void dispose() {
    _loginController.dispose();
    _keyController.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _maybeExtractFromUrl(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.contains('://') && !trimmed.contains('key=')) return;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return;
    final extractedKey = uri.queryParameters['key']?.trim();
    final extractedLogin = uri.queryParameters['login']?.trim();
    if (extractedKey != null && extractedKey.isNotEmpty) {
      _keyController.value = TextEditingValue(
        text: extractedKey,
        selection: TextSelection.collapsed(offset: extractedKey.length),
      );
    }
    if (extractedLogin != null && extractedLogin.isNotEmpty) {
      _loginController.text = extractedLogin;
    }
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            key: _keyController.text.trim(),
            login: _loginController.text.trim(),
            password: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.passwordUpdatedSuccessfully)),
      );
      context.go('/auth/login');
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: Text(context.l10n.resetPassword)),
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
                    color: const Color(0xFF5D9E51).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_reset_outlined,
                    size: 42,
                    color: Color(0xFF5D9E51),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                context.l10n.setNewPassword,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              if (_hasPresetParams)
                Text(
                  context.l10n.accountValue(widget.login),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                )
              else
                Text(
                  context.l10n.pasteResetLinkHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                InlineErrorBanner.fromException(_error!),
                const SizedBox(height: 16),
              ],
              if (!_hasPresetParams) ...[
                TextFormField(
                  controller: _loginController,
                  decoration: InputDecoration(
                    labelText: context.l10n.usernameOrEmail,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  textInputAction: TextInputAction.next,
                  textDirection: TextDirection.ltr,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? context.l10n.usernameOrEmailRequired
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _keyController,
                  decoration: InputDecoration(
                    labelText: context.l10n.resetLinkOrCode,
                    hintText: context.l10n.pasteResetLinkHint,
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                  ),
                  textInputAction: TextInputAction.next,
                  textDirection: TextDirection.ltr,
                  onChanged: _maybeExtractFromUrl,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? context.l10n.resetKeyRequired
                      : null,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: context.l10n.newPassword,
                  hintText: context.l10n.atLeast8Characters,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return context.l10n.passwordIsRequired;
                  }
                  if (v.length < 8) {
                    return context.l10n.passwordMustBeAtLeast8Characters;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                decoration: InputDecoration(
                  labelText: context.l10n.confirmNewPassword,
                  hintText: context.l10n.reEnterYourPassword,
                  prefixIcon: const Icon(Icons.lock_clock_outlined),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                ),
                obscureText: _obscureConfirm,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => v != _password.text
                    ? context.l10n.passwordsDoNotMatch
                    : null,
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: context.l10n.updatePassword,
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
