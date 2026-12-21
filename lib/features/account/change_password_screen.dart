import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers/providers.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/loading_button.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  var _obscure = true;
  var _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final client = await ref.read(apiClientProvider.future);
      await client.bootstrapNonces();
      await client.changePassword({
        'current_password': _current.text,
        'new_password': _newPassword.text,
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.passwordUpdated)));
        Navigator.pop(context);
      }
    } on StoreFuseApiException catch (e) {
      if (mounted) showStoreError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.changePassword,
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _current,
              decoration: InputDecoration(
                labelText: context.l10n.currentPassword,
              ),
              obscureText: _obscure,
              validator: (v) =>
                  v == null || v.isEmpty ? context.l10n.required : null,
            ),
            TextFormField(
              controller: _newPassword,
              decoration: InputDecoration(labelText: context.l10n.newPassword),
              obscureText: _obscure,
              validator: (v) => v == null || v.length < 8
                  ? context.l10n.atLeast8Characters
                  : null,
            ),
            TextFormField(
              controller: _confirm,
              decoration: InputDecoration(
                labelText: context.l10n.confirmNewPassword,
              ),
              obscureText: _obscure,
              validator: (v) {
                if (v != _newPassword.text) {
                  return context.l10n.passwordsDoNotMatch;
                }
                return null;
              },
            ),
            SwitchListTile(
              title: Text(context.l10n.showPasswords),
              value: !_obscure,
              onChanged: (v) => setState(() => _obscure = !v),
            ),
            SizedBox(height: 16),
            LoadingButton(
              label: context.l10n.updatePassword,
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
