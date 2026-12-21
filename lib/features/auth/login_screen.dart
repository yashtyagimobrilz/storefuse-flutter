import '../../l10n/l10n_context.dart';
import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/widgets/storefuse_brand.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_button.dart';
import 'auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.redirectTo,
    this.requireAuthNotice = false,
  });

  final String? redirectTo;
  final bool requireAuthNotice;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;
  var _loading = false;
  StoreFuseApiException? _error;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _completeAuth() {
    final target = widget.redirectTo;
    if (target != null && target.isNotEmpty) {
      context.go(target);
    } else if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/home');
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
          .login(email: _email.text.trim(), password: _password.text);
      if (mounted) _completeAuth();
    } on StoreFuseApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRegister() async {
    final target = widget.redirectTo;
    final uri = Uri(
      path: '/auth/register',
      queryParameters: (target != null && target.isNotEmpty)
          ? {'redirect': target}
          : null,
    );
    final registered = await context.push<bool>(uri.toString());
    if (registered == true && mounted) {
      _completeAuth();
    }
  }

  void _openForgotPassword() {
    final email = _email.text.trim();
    final uri = Uri(
      path: '/auth/forgot-password',
      queryParameters: email.isNotEmpty ? {'email': email} : null,
    );
    context.push(uri.toString());
  }

  @override
  Widget build(BuildContext context) {
    final allowRegistration = asJsonMap(
          ref.watch(bootstrapProvider).valueOrNull?.statusData?['features'],
        )?['registration'] !=
        false;
    final showAuthNotice =
        widget.requireAuthNotice ||
        (widget.redirectTo != null && widget.redirectTo!.isNotEmpty);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: Text(context.l10n.signIn)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const NovacellMark(size: 48),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                context.l10n.welcomeBack,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.signInToAccessYourOrdersAndAccount,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF64748B),
                ),
              ),
              if (showAuthNotice) ...[
                const SizedBox(height: 18),
                Container(
                  key: const ValueKey('login_auth_required_notice'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: novacellAppBarColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: novacellAppBarColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: novacellAppBarColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          context.l10n.signInRequiredForCartAndPurchase,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF0F172A),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (_error != null) ...[
                InlineErrorBanner.fromException(_error!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _email,
                decoration: InputDecoration(
                  labelText: context.l10n.email,
                  hintText: 'you@example.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                textDirection: TextDirection.ltr,
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return context.l10n.emailIsRequired;
                  if (!_emailRegex.hasMatch(t)) {
                    return context.l10n.enterAValidEmail;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: context.l10n.password,
                  hintText: context.l10n.enterYourPassword,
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
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => (v == null || v.isEmpty)
                    ? context.l10n.passwordIsRequired
                    : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _openForgotPassword,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    context.l10n.forgotPassword2,
                    style: const TextStyle(
                      color: novacellAppBarColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LoadingButton(
                label: context.l10n.signIn,
                loading: _loading,
                onPressed: _submit,
              ),
              const SizedBox(height: 24),
              if (allowRegistration) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${context.l10n.dontHaveAnAccount} ',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    GestureDetector(
                      onTap: _openRegister,
                      child: Text(
                        context.l10n.createAccount,
                        style: const TextStyle(
                          color: novacellAppBarColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
