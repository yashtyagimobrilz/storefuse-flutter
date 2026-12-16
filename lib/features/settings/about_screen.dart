import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/storefuse_brand.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../../core/models/json_helpers.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app =
        asJsonMap(
          ref.watch(bootstrapProvider).valueOrNull?.settingsData?['app'],
        ) ??
        {};
    final social =
        asJsonMap(
          ref
              .watch(bootstrapProvider)
              .valueOrNull
              ?.settingsData?['social_links'],
        ) ??
        {};
    final links = <MapEntry<String, dynamic>>[
      MapEntry(context.l10n.privacyPolicy, app['privacy_url']),
      MapEntry(context.l10n.termsAndConditions, app['terms_url']),
      MapEntry(context.l10n.contactSupport, app['support_url']),
      MapEntry(
        context.l10n.accountDeletion,
        app['deletion_url'] ?? app['account_deletion_url'],
      ),
      MapEntry('Instagram', social['instagram']),
      MapEntry('Facebook', social['facebook']),
      MapEntry('X / Twitter', social['twitter']),
      MapEntry('YouTube', social['youtube']),
      MapEntry('Pinterest', social['pinterest']),
      MapEntry('WhatsApp', social['whatsapp']),
    ];
    return AppScaffold(
      title: context.l10n.aboutAndSupport,
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          StoreFuseBrandLockup(
            name: ref.watch(storeNameProvider),
            markSize: 48,
          ),
          SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.biotech_outlined),
            title: Text(context.l10n.aboutUs),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/about-us'),
          ),
          ListTile(
            leading: const Icon(Icons.contact_phone_outlined),
            title: Text(context.l10n.contact),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/contact'),
          ),
          const Divider(height: 16),
          for (final entry in links)
            if (Uri.tryParse(entry.value?.toString() ?? '') case final Uri url
                when url.scheme == 'https' || url.scheme == 'http')
              ListTile(
                title: Text(entry.key),
                trailing: Icon(Icons.open_in_new),
                onTap: () =>
                    launchUrl(url, mode: LaunchMode.externalApplication),
              ),
        ],
      ),
    );
  }
}
