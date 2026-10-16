import 'dart:io';
import 'l10n/app_localizations.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/bootstrap/bootstrap_provider.dart';
import 'features/bootstrap/app_ui_config.dart';
import 'features/bootstrap/store_branding.dart';
import 'features/settings/settings_provider.dart';
import 'features/settings/language_provider.dart';
import 'routing/app_router.dart';

class StoreFuseApp extends ConsumerStatefulWidget {
  const StoreFuseApp({super.key});

  @override
  ConsumerState<StoreFuseApp> createState() => _StoreFuseAppState();
}

class _StoreFuseAppState extends ConsumerState<StoreFuseApp> {
  bool _offline = false;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      _checkConnectivity(results);
    });
    Connectivity().checkConnectivity().then((results) {
      _checkConnectivity(results);
    });
  }

  Future<void> _checkConnectivity([List<ConnectivityResult>? results]) async {
    final list = results ?? await Connectivity().checkConnectivity();
    final hasNoInterface = list.every((r) => r == ConnectivityResult.none);
    if (!hasNoInterface) {
      if (mounted && _offline) {
        setState(() => _offline = false);
      }
      return;
    }

    // On iOS simulator or specific network environments, connectivity_plus
    // can report `none` despite active internet. Verify with real DNS lookup.
    bool reallyOffline = true;
    try {
      final lookup = await InternetAddress.lookup(
        'apple.com',
      ).timeout(const Duration(seconds: 2));
      if (lookup.isNotEmpty && lookup[0].rawAddress.isNotEmpty) {
        reallyOffline = false;
      }
    } catch (_) {
      reallyOffline = true;
    }

    if (mounted && _offline != reallyOffline) {
      setState(() => _offline = reallyOffline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final storeName = ref.watch(storeNameProvider);
    final theme = ref.watch(storeThemeProvider);
    final appSettings = ref.watch(appSettingsProvider);
    final configuredThemeMode = ref.watch(appUiConfigProvider).theme.themeMode;
    final effectiveThemeMode = switch (configuredThemeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => appSettings.themeMode,
    };
    final darkTheme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: theme.colorScheme.primary,
        secondary: theme.colorScheme.secondary,
        brightness: Brightness.dark,
      ),
      appBarTheme: theme.appBarTheme,
      fontFamily: theme.textTheme.bodyMedium?.fontFamily,
      useMaterial3: true,
    );

    return MaterialApp.router(
      title: storeName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: ref.watch(languageProvider).interfaceLocale,
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: darkTheme,
      themeMode: effectiveThemeMode,
      routerConfig: router,
      builder: (context, child) {
        return Column(
          children: [
            if (_offline)
              SafeArea(
                bottom: false,
                child: MaterialBanner(
                  backgroundColor: const Color(0xFFFEE2E2),
                  content: Text(
                    AppLocalizations.of(context)!.offlineMessage,
                    style: const TextStyle(color: Color(0xFF991B1B)),
                  ),
                  leading: const Icon(
                    Icons.cloud_off,
                    color: Color(0xFF991B1B),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => _checkConnectivity(),
                      child: Text(AppLocalizations.of(context)!.retry),
                    ),
                  ],
                ),
              ),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
