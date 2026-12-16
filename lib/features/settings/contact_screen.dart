import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../l10n/l10n_context.dart';
import '../bootstrap/bootstrap_provider.dart';

/// Displays Novacell Biotech headquarters, consultation hours, phones, emails, and distributors.
class ContactScreen extends ConsumerWidget {
  const ContactScreen({super.key});

  Future<void> _launchExternal(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mutedColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF64748B);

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
      (address: 'info@novacell.com', label: l10n.contactEmailGeneral),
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
            icon: Icons.support_agent_outlined,
            title: l10n.contactConsultationTitle,
            children: [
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
                    onPressed: () =>
                        _launchExternal(Uri(scheme: 'tel', path: '+390247750809')),
                    icon: const Icon(Icons.phone_outlined, size: 18),
                    label: const Text('+39 02 4775 0809'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _launchExternal(
                      Uri(scheme: 'mailto', path: 'info@novacell.com'),
                    ),
                    icon: const Icon(Icons.email_outlined, size: 18),
                    label: const Text('info@novacell.com'),
                  ),
                ],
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
