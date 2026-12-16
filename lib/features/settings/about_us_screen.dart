import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/store_colors.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/storefuse_brand.dart';
import '../../l10n/l10n_context.dart';

/// Displays information about who Novacell Biotech Company Srl is and its research.
class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitleColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF64748B);

    final sections = [
      (
        icon: Icons.biotech_outlined,
        title: l10n.aboutUsWhoWeAreTitle,
        body: l10n.aboutUsWhoWeAreBody,
      ),
      (
        icon: Icons.science_outlined,
        title: l10n.aboutUsResearchTitle,
        body: l10n.aboutUsResearchBody,
      ),
      (
        icon: Icons.hub_outlined,
        title: l10n.aboutUsScienceTitle,
        body: l10n.aboutUsScienceBody,
      ),
    ];

    return AppScaffold(
      title: l10n.aboutUs,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const NovacellMark(size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.novacellCompanyName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: subtitleColor,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                l10n.novacellLocation,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: subtitleColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final section in sections) ...[
            _AboutSectionCard(
              icon: section.icon,
              title: section.title,
              body: section.body,
            ),
            const SizedBox(height: 12),
          ],
          Card(
            color: isDark
                ? theme.colorScheme.surfaceContainerLow
                : const Color(0xFFF8FAFC),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: subtitleColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.aboutUsDisclaimerTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.aboutUsDisclaimerBody,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: subtitleColor,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => context.push('/settings/contact'),
                icon: const Icon(Icons.contact_mail_outlined),
                label: Text(l10n.contact),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/home'),
                icon: const Icon(Icons.storefront_outlined),
                label: Text(l10n.shopProducts),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _AboutSectionCard extends StatelessWidget {
  const _AboutSectionCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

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
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
