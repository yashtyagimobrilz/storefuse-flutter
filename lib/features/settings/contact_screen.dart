import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/json_helpers.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_context.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'contact_form_model.dart';
import 'contact_form_provider.dart';

/// Bundled portrait of Dr. Pier Mario Biava from the novacell.com homepage.
const String drBiavaPhotoAsset = 'assets/branding/dr_pier_mario_biava.jpg';

/// Primary contact and free consultation email address for Novacell.
const String novacellContactEmail = 'info@novacell.com';

/// Date when Novacell's Milan office address switches to Piazza San Sepolcro 2.
final DateTime novacellAddressChangeDate = DateTime(2027, 1, 1);

/// Displays Dr. Biava's free consultation info, API-driven contact form, and Novacell contacts.
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({
    super.key,
    this.onLaunchUri,
    this.formId = defaultContactFormId,
    this.currentDate,
  });

  /// Optional URI launcher override used in tests.
  final Future<bool> Function(Uri uri)? onLaunchUri;

  /// Contact form ID fetched from `GET /contact-forms/<formId>`.
  final int formId;

  /// Optional date override used in tests for scheduled address transitions.
  final DateTime? currentDate;

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _serverFieldErrors = {};
  bool _submitting = false;
  String? _submitBannerMessage;
  bool _submitBannerSuccess = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
    super.dispose();
  }

  void _syncControllers(ContactFormModel form) {
    for (final field in form.inputFields) {
      _controllers.putIfAbsent(
        field.name,
        () => TextEditingController(text: field.defaultValue),
      );
    }
  }

  Future<bool> _launchExternal(Uri uri) async {
    final customLauncher = widget.onLaunchUri;
    if (customLauncher != null) {
      return customLauncher(uri);
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  Future<void> _submitContactForm(ContactFormModel form) async {
    if (_submitting) return;
    setState(() {
      _serverFieldErrors.clear();
      _submitBannerMessage = null;
      _submitBannerSuccess = false;
    });

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final payload = <String, dynamic>{};
    for (final field in form.inputFields) {
      payload[field.name] = _controllers[field.name]?.text.trim() ?? '';
    }
    for (final field in form.fields) {
      if (field.basetype == 'acceptance' && field.name.isNotEmpty) {
        payload[field.name] = '1';
      }
    }
    // Acceptance consent is always sent statically as "1".
    payload['your-consent'] = '1';

    if (kDebugMode) {
      debugPrint(
        '[ContactScreen] Submitting form ${form.id} (${form.submitEndpoint}) '
        'with keys=${payload.keys.toList()}',
      );
    }

    setState(() => _submitting = true);
    try {
      final client = await ref.read(apiClientProvider.future);
      final envelope = await client.submitContactForm(
        formId: form.id,
        submitEndpoint: form.submitEndpoint,
        body: payload,
      );
      final result = ContactFormSubmissionResult.fromJson(envelope.data);

      if (!mounted) return;
      if (result.submitted) {
        for (final controller in _controllers.values) {
          controller.clear();
        }
        final okMessage = result.message.isNotEmpty
            ? result.message
            : (form.messages['mail_sent_ok'] ?? '');
        setState(() {
          _submitBannerSuccess = true;
          _submitBannerMessage = okMessage;
        });
        if (okMessage.isNotEmpty) {
          SnackBarHelper.showMessage(context, okMessage);
        }
      } else {
        final failMessage = result.message.isNotEmpty
            ? result.message
            : (form.messages['validation_error'] ??
                  form.messages['mail_sent_ng'] ??
                  '');
        setState(() {
          _serverFieldErrors
            ..clear()
            ..addAll(result.invalidFields);
          _submitBannerSuccess = false;
          _submitBannerMessage = failMessage;
        });
        _formKey.currentState?.validate();
        if (failMessage.isNotEmpty) {
          SnackBarHelper.showMessage(context, failMessage);
        }
      }
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      final errorText = localizedApiErrorMessage(context, e);
      setState(() {
        _submitBannerSuccess = false;
        _submitBannerMessage = errorText;
      });
      showStoreError(context, e);
    } catch (e) {
      if (!mounted) return;
      final errorText = localizedErrorMessage(context, e);
      setState(() {
        _submitBannerSuccess = false;
        _submitBannerMessage = errorText;
      });
      showStoreError(context, e);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  static String _humanizeFieldName(String name) {
    final cleaned = name
        .replaceFirst(RegExp(r'^your-'), '')
        .replaceAll(RegExp(r'[-_]+'), ' ')
        .trim();
    if (cleaned.isEmpty) return name;
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  Widget _buildDynamicField({
    required ContactFormFieldModel field,
    required ContactFormModel form,
    required AppLocalizations l10n,
    required bool isLastInput,
  }) {
    final controller = _controllers.putIfAbsent(
      field.name,
      () => TextEditingController(text: field.defaultValue),
    );
    final isMultiline = field.basetype == 'textarea';
    final isEmail = field.basetype == 'email' || field.name == 'your-email';
    final isPhone =
        field.basetype == 'tel' ||
        field.name == 'your-phone' ||
        field.name == 'your-tel';

    final String baseLabel;
    String? hintText = field.placeholder.isNotEmpty ? field.placeholder : null;
    IconData? prefixIcon;
    TextInputType keyboardType;

    switch (field.name) {
      case 'your-name':
        baseLabel = l10n.name;
        prefixIcon = Icons.person_outline;
        keyboardType = TextInputType.name;
      case 'your-email':
        baseLabel = l10n.contactFormYourEmail;
        prefixIcon = Icons.email_outlined;
        keyboardType = TextInputType.emailAddress;
      case 'your-subject':
        baseLabel = l10n.contactFormSubject;
        hintText ??= l10n.contactFormSubjectHint;
        prefixIcon = Icons.subject_outlined;
        keyboardType = TextInputType.text;
      case 'your-phone':
      case 'your-tel':
        baseLabel = l10n.phone;
        prefixIcon = Icons.phone_outlined;
        keyboardType = TextInputType.phone;
      case 'your-message':
        baseLabel = l10n.contactFormMessage;
        hintText ??= l10n.contactFormMessageHint;
        keyboardType = TextInputType.multiline;
      default:
        baseLabel = field.labels.isNotEmpty
            ? field.labels.first
            : _humanizeFieldName(field.name);
        if (isEmail) {
          prefixIcon = Icons.email_outlined;
          keyboardType = TextInputType.emailAddress;
        } else if (isPhone) {
          prefixIcon = Icons.phone_outlined;
          keyboardType = TextInputType.phone;
        } else if (isMultiline) {
          keyboardType = TextInputType.multiline;
        } else if (field.basetype == 'number') {
          prefixIcon = Icons.numbers_outlined;
          keyboardType = TextInputType.number;
        } else if (field.basetype == 'url') {
          prefixIcon = Icons.link_outlined;
          keyboardType = TextInputType.url;
        } else {
          prefixIcon = Icons.edit_outlined;
          keyboardType = TextInputType.text;
        }
    }

    final labelText = field.required ? '$baseLabel *' : baseLabel;

    return TextFormField(
      key: ValueKey('contact_field_${field.name}'),
      controller: controller,
      enabled: !_submitting,
      minLines: isMultiline ? 4 : 1,
      maxLines: isMultiline ? 6 : 1,
      keyboardType: keyboardType,
      textInputAction: isMultiline
          ? TextInputAction.newline
          : (isLastInput ? TextInputAction.done : TextInputAction.next),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        alignLabelWithHint: isMultiline,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) {
        if (_serverFieldErrors.containsKey(field.name)) {
          setState(() => _serverFieldErrors.remove(field.name));
        }
      },
      validator: (value) {
        final serverError = _serverFieldErrors[field.name];
        if (serverError != null && serverError.isNotEmpty) {
          return serverError;
        }
        final trimmed = value?.trim() ?? '';
        if (field.required && trimmed.isEmpty) {
          if (field.name == 'your-name') return l10n.contactFormNameRequired;
          if (isEmail) return l10n.emailIsRequired;
          if (field.name == 'your-message') {
            return l10n.contactFormMessageRequired;
          }
          final apiRequired = form.messages['invalid_required'];
          return (apiRequired != null && apiRequired.isNotEmpty)
              ? apiRequired
              : l10n.required;
        }
        if (isEmail && trimmed.isNotEmpty) {
          if (!trimmed.contains('@') || !trimmed.contains('.')) {
            return l10n.enterAValidEmail;
          }
        }
        return null;
      },
    );
  }

  Widget _buildContactFormBody({
    required BuildContext context,
    required AsyncValue<ContactFormModel> formAsync,
    required Color accent,
    required AppLocalizations l10n,
  }) {
    final theme = Theme.of(context);
    return formAsync.when(
      loading: () => const Padding(
        key: ValueKey('contact_form_loading'),
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Column(
        key: const ValueKey('contact_form_error'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              localizedErrorMessage(context, error),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('contact_form_retry_button'),
            onPressed: () => ref.invalidate(contactFormProvider(widget.formId)),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(l10n.retry),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () async {
              final opened = await _launchExternal(
                Uri(scheme: 'mailto', path: novacellContactEmail),
              );
              if (!opened && context.mounted) {
                SnackBarHelper.showMessage(
                  context,
                  l10n.contactFormOpenEmailError,
                );
              }
            },
            icon: const Icon(Icons.email_outlined, size: 18),
            label: Text(l10n.emailViaMailApp),
          ),
        ],
      ),
      data: (form) {
        _syncControllers(form);
        final inputFields = form.inputFields;
        final submitLabel = form.submitButtonLabel ?? l10n.submit;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_submitBannerMessage != null &&
                _submitBannerMessage!.isNotEmpty) ...[
              Container(
                key: const ValueKey('contact_form_status_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _submitBannerSuccess
                      ? Colors.green.withValues(alpha: 0.12)
                      : theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _submitBannerSuccess
                        ? Colors.green.withValues(alpha: 0.4)
                        : theme.colorScheme.error.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _submitBannerSuccess
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: 18,
                      color: _submitBannerSuccess
                          ? Colors.green.shade700
                          : theme.colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitBannerMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _submitBannerSuccess
                              ? Colors.green.shade900
                              : theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < inputFields.length; i++) ...[
                    _buildDynamicField(
                      field: inputFields[i],
                      form: form,
                      l10n: l10n,
                      isLastInput: i == inputFields.length - 1,
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 2),
                  FilledButton.icon(
                    key: const ValueKey('contact_send_button'),
                    onPressed: _submitting
                        ? null
                        : () => _submitContactForm(form),
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.send_outlined, size: 18),
                    label: Text(submitLabel),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mutedColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF64748B);
    final accent = isDark ? theme.colorScheme.primary : novacellAppBarColor;
    final formAsync = ref.watch(contactFormProvider(widget.formId));

    final app =
        asJsonMap(
          ref.watch(bootstrapProvider).valueOrNull?.settingsData?['app'],
        ) ??
        {};
    final now = widget.currentDate ?? DateTime.now();
    final useNewAddress = !now.isBefore(novacellAddressChangeDate);
    final officeAddress = useNewAddress
        ? l10n.contactAddressValueJan2027
        : l10n.contactAddressValue;
    final otherDistributorsNote = useNewAddress
        ? l10n.contactDistributorsOtherNoteJan2027
        : l10n.contactDistributorsOtherNote;
    final supportUrl = Uri.tryParse(app['support_url']?.toString() ?? '');
    final hasSupportUrl =
        supportUrl != null &&
        (supportUrl.scheme == 'https' || supportUrl.scheme == 'http');

    final phones = [
      (
        label: l10n.contactDeptInfo,
        display: '+39 02 4775 0809',
        tel: '+390247750809',
      ),
      (
        label: l10n.contactDeptRegulatory,
        display: '+39 02 4775 1196',
        tel: '+390247751196',
      ),
      (
        label: l10n.contactDeptRnD,
        display: '+39 02 4947 9426',
        tel: '+390249479426',
      ),
      (
        label: l10n.contactDeptProduction,
        display: '+39 02 4948 1486',
        tel: '+390249481486',
      ),
    ];

    final emails = [
      (address: novacellContactEmail, label: l10n.contactEmailGeneral),
      (address: 'biava@novacell.com', label: l10n.contactEmailScientific),
      (address: 'ordini@novacell.com', label: l10n.contactEmailOrders),
      (address: 'regulatory@novacell.com', label: l10n.contactDeptRegulatory),
      (address: 'production@novacell.com', label: l10n.contactDeptProduction),
      (address: 'quality@novacell.com', label: l10n.contactEmailQuality),
      (address: 'recruit@novacell.com', label: l10n.contactEmailRecruit),
    ];

    return AppScaffold(
      title: l10n.contact,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ConsultationHeroCard(
            accent: accent,
            mutedColor: mutedColor,
            onCallTap: () =>
                _launchExternal(Uri(scheme: 'tel', path: '+390247750809')),
            onEmailTap: () => _launchExternal(
              Uri(scheme: 'mailto', path: novacellContactEmail),
            ),
          ),
          const SizedBox(height: 12),
          _ContactSectionCard(
            icon: Icons.mail_outline,
            title: l10n.contactFormTitle,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.alternate_email, size: 16, color: accent),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.contactFormRecipientLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildContactFormBody(
                context: context,
                formAsync: formAsync,
                accent: accent,
                l10n: l10n,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ContactSectionCard(
            icon: Icons.location_on_outlined,
            title: l10n.contactOfficeTitle,
            children: [
              Text(
                l10n.novacellCompanyName,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _KeyValueLine(
                label: l10n.contactAddressLabel,
                value: officeAddress,
              ),
              const SizedBox(height: 6),
              _KeyValueLine(
                label: l10n.contactOfficeHoursLabel,
                value: l10n.contactOfficeHoursValue,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? theme.colorScheme.surfaceContainerLow
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.contactOnlineOnlyNotice,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: mutedColor,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ContactSectionCard(
            icon: Icons.call_outlined,
            title: l10n.contactPhonesTitle,
            children: [
              for (var i = 0; i < phones.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(phones[i].label),
                  subtitle: Text(phones[i].display),
                  trailing: const Icon(Icons.phone_forwarded_outlined, size: 18),
                  onTap: () => _launchExternal(
                    Uri(scheme: 'tel', path: phones[i].tel),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          _ContactSectionCard(
            icon: Icons.alternate_email,
            title: l10n.contactEmailsTitle,
            children: [
              for (var i = 0; i < emails.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(emails[i].address),
                  subtitle: Text(emails[i].label),
                  trailing: const Icon(Icons.mail_outline, size: 18),
                  onTap: () => _launchExternal(
                    Uri(scheme: 'mailto', path: emails[i].address),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          _ContactSectionCard(
            icon: Icons.local_shipping_outlined,
            title: l10n.contactDistributorsTitle,
            children: [
              Text(
                l10n.contactDistributorsItalyNote,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
              const SizedBox(height: 10),
              Text(
                otherDistributorsNote,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ],
          ),
          if (hasSupportUrl) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(l10n.contactSupport),
                onTap: () => _launchExternal(supportUrl),
              ),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ConsultationHeroCard extends StatelessWidget {
  const _ConsultationHeroCard({
    required this.accent,
    required this.mutedColor,
    required this.onCallTap,
    required this.onEmailTap,
  });

  final Color accent;
  final Color mutedColor;
  final VoidCallback onCallTap;
  final VoidCallback onEmailTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SizedBox(
              width: double.infinity,
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.asset(
                  drBiavaPhotoAsset,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.45),
                  semanticLabel: l10n.drPierMarioBiavaName,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.drPierMarioBiavaName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.drPierMarioBiavaRole,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.support_agent_outlined, size: 20, color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.contactConsultationTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.contactConsultationBody,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: onCallTap,
                      icon: const Icon(Icons.phone_outlined, size: 18),
                      label: const Text('+39 02 4775 0809'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onEmailTap,
                      icon: const Icon(Icons.email_outlined, size: 18),
                      label: const Text(novacellContactEmail),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactSectionCard extends StatelessWidget {
  const _ContactSectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.brightness == Brightness.dark
        ? theme.colorScheme.primary
        : novacellAppBarColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _KeyValueLine extends StatelessWidget {
  const _KeyValueLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
