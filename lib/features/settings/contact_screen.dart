import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../l10n/l10n_context.dart';
import '../bootstrap/bootstrap_provider.dart';

/// Bundled portrait of Dr. Pier Mario Biava from the novacell.com homepage.
const String drBiavaPhotoAsset = 'assets/branding/dr_pier_mario_biava.jpg';

/// Primary contact and free consultation email address for Novacell.
const String novacellContactEmail = 'info@novacell.com';

/// Displays Dr. Biava's free consultation info, direct email form, and Novacell contacts.
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key, this.onLaunchUri});

  /// Optional URI launcher override used in tests.
  final Future<bool> Function(Uri uri)? onLaunchUri;

  /// Builds a percent-encoded `mailto:` URI targeting [novacellContactEmail].
  static Uri buildContactMailtoUri({
    required String name,
    required String senderEmail,
    required String subject,
    required String message,
  }) {
    final trimmedName = name.trim();
    final trimmedEmail = senderEmail.trim();
    final trimmedSubject = subject.trim();
    final trimmedMessage = message.trim();

    final body = [
      if (trimmedName.isNotEmpty || trimmedEmail.isNotEmpty)
        '$trimmedName <$trimmedEmail>'.trim(),
      if (trimmedName.isNotEmpty || trimmedEmail.isNotEmpty) '',
      trimmedMessage,
    ].join('\n');

    final query = [
      'subject=${Uri.encodeComponent(trimmedSubject)}',
      'body=${Uri.encodeComponent(body)}',
    ].join('&');

    return Uri(
      scheme: 'mailto',
      path: novacellContactEmail,
      query: query,
    );
  }

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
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

  Future<void> _submitContactForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final subject = _subjectController.text.trim().isEmpty
        ? l10n.contactFormDefaultSubject
        : _subjectController.text.trim();

    final mailtoUri = ContactScreen.buildContactMailtoUri(
      name: _nameController.text,
      senderEmail: _emailController.text,
      subject: subject,
      message: _messageController.text,
    );

    final launched = await _launchExternal(mailtoUri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.contactFormOpenEmailError)),
      );
    }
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

    final app =
        asJsonMap(
          ref.watch(bootstrapProvider).valueOrNull?.settingsData?['app'],
        ) ??
        {};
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
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const ValueKey('contact_name_field'),
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.name} *',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.contactFormNameRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('contact_email_field'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: '${l10n.contactFormYourEmail} *',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final trimmed = value?.trim() ?? '';
                        if (trimmed.isEmpty) return l10n.emailIsRequired;
                        if (!trimmed.contains('@') || !trimmed.contains('.')) {
                          return l10n.enterAValidEmail;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('contact_subject_field'),
                      controller: _subjectController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.contactFormSubject,
                        hintText: l10n.contactFormSubjectHint,
                        prefixIcon: const Icon(Icons.subject_outlined),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('contact_message_field'),
                      controller: _messageController,
                      minLines: 4,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        labelText: '${l10n.contactFormMessage} *',
                        hintText: l10n.contactFormMessageHint,
                        alignLabelWithHint: true,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.contactFormMessageRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      key: const ValueKey('contact_send_button'),
                      onPressed: _submitContactForm,
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: Text(l10n.contactFormSendButton),
                    ),
                  ],
                ),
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
                value: l10n.contactAddressValue,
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
                l10n.contactDistributorsOtherNote,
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
