import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'settings_provider.dart';
import 'store_language.dart';
import '../bootstrap/app_ui_config.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../../l10n/app_localizations.dart';
import 'language_provider.dart';

import '../../core/providers/providers.dart';
import '../../core/widgets/app_scaffold.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _changingLanguage = false;

  Future<void> _changeLanguage(String? code) async {
    final previous = ref.read(languageProvider).code;
    if (code == null || code == previous || _changingLanguage) return;
    setState(() => _changingLanguage = true);
    try {
      await ref.read(languageProvider.notifier).select(code);
      await ref.read(bootstrapProvider.notifier).refreshLocalizedSettings();
    } catch (_) {
      if (previous != null) {
        await ref.read(languageProvider.notifier).select(previous);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.languageChangeFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _changingLanguage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final language = ref.watch(languageProvider);
    const version = '1.0.0+1';
    final settings = ref.watch(appSettingsProvider);
    final configuredThemeMode = ref.watch(appUiConfigProvider).theme.themeMode;
    final themeIsManagedByStore =
        configuredThemeMode == 'light' || configuredThemeMode == 'dark';
    final env = ref.watch(appEnvProvider);
    final backendBases = language.available.items.map((e) => e.base).toSet();
    final backendCoversAllAppLocales =
        backendBases.containsAll(const {'en', 'it', 'de'});

    return PopScope(
      canPop: !_changingLanguage,
      child: AppScaffold(
        title: l10n.settings,
        body: ListView(
          children: [
            if (language.available.enabled) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('store_lang_${language.code}'),
                  initialValue: language.code,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.language,
                    helperText: l10n.languageDescription,
                    helperMaxLines: 3,
                    suffixIcon: _changingLanguage
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                  ),
                  items: [
                    for (final item in language.available.items)
                      DropdownMenuItem(
                        value: item.code,
                        child: Text(item.name),
                      ),
                  ],
                  onChanged: _changingLanguage ? null : _changeLanguage,
                ),
              ),
              if (!backendCoversAllAppLocales)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('app_lang_${language.appLocaleCode}'),
                    initialValue: language.appLocaleCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.appInterfaceLanguage,
                      helperText: l10n.appLanguageDescription,
                      helperMaxLines: 3,
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Text(l10n.followStoreLanguage),
                      ),
                      for (final item in StoreLanguage.appInterfaceLanguages)
                        DropdownMenuItem<String?>(
                          value: item.code,
                          child: Text(item.name),
                        ),
                    ],
                    onChanged: (code) =>
                        ref.read(languageProvider.notifier).selectAppLocale(code),
                  ),
                ),
            ] else
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('app_lang_${language.effectiveAppLocaleCode}'),
                  initialValue: language.effectiveAppLocaleCode,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.language,
                    helperText: l10n.appLanguageDescription,
                    helperMaxLines: 3,
                  ),
                  items: [
                    for (final item in StoreLanguage.appInterfaceLanguages)
                      DropdownMenuItem(
                        value: item.code,
                        child: Text(item.name),
                      ),
                  ],
                  onChanged: (code) {
                    if (code != null) {
                      ref.read(languageProvider.notifier).selectAppLocale(code);
                    }
                  },
                ),
              ),
            ListTile(
              title: Text(l10n.appVersion),
              subtitle: const Text(version),
            ),
            ListTile(
              title: Text(l10n.connectedStore),
              subtitle: Text('${env.apiBaseUrl}\n(flavor: ${env.flavor})'),
              isThreeLine: true,
            ),
            if (themeIsManagedByStore)
              ListTile(
                title: Text(l10n.appearance),
                subtitle: Text(
                  configuredThemeMode == 'dark'
                      ? l10n.storeDarkTheme
                      : l10n.storeLightTheme,
                ),
              )
            else
              SwitchListTile(
                title: Text(l10n.darkMode),
                subtitle: Text(l10n.darkModeDescription),
                value: settings.themeMode == ThemeMode.dark,
                onChanged: (on) {
                  ref
                      .read(appSettingsProvider.notifier)
                      .setThemeMode(on ? ThemeMode.dark : ThemeMode.light);
                },
              ),
          ],
        ),
      ),
    );
  }
}
