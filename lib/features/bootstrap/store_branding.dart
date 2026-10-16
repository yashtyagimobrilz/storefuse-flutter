import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import 'app_ui_config.dart';
import 'bootstrap_provider.dart';

final appEnvFlavorProvider = Provider<AppEnv>(
  (ref) => AppEnv.fromDartDefines(),
);

final storeLogoUrlProvider = Provider<String?>((ref) {
  final settings = ref.watch(bootstrapProvider).valueOrNull?.settingsData;
  final site = asJsonMap(settings?['site']);
  final url = site?['logo_url'] as String?;
  if (url == null || url.isEmpty) return null;
  return url;
});

final storeTaglineProvider = Provider<String?>((ref) {
  final settings = ref.watch(bootstrapProvider).valueOrNull?.settingsData;
  final site = asJsonMap(settings?['site']);
  final tagline = site?['tagline'] as String?;
  if (tagline == null || tagline.isEmpty) return null;
  return tagline;
});

final storeThemeSeedProvider = Provider<Color>((ref) {
  final settings = ref.watch(bootstrapProvider).valueOrNull?.settingsData;
  final app = asJsonMap(settings?['app']);
  return parseStoreSeedColor(app?['primary_color'] as String?);
});

final storeThemeProvider = Provider<ThemeData>((ref) {
  final seed = ref.watch(storeThemeSeedProvider);
  final themeUi = ref.watch(appUiConfigProvider).theme;
  final secondary = themeUi.secondaryColor != null
      ? parseStoreSeedColor(themeUi.secondaryColor)
      : null;

  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      primary: novacellAppBarColor,
      secondary: secondary,
    ),
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    appBarTheme: const AppBarTheme(
      backgroundColor: novacellAppBarColor,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      iconTheme: IconThemeData(color: Colors.white),
      actionsIconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: novacellAppBarColor,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: novacellAppBarColor,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: novacellAppBarColor,
        foregroundColor: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: novacellAppBarColor,
        side: const BorderSide(color: novacellAppBarColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: novacellAppBarColor,
      ),
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shadowColor: Colors.black12,
      indicatorColor: novacellAppBarColor.withValues(alpha: 0.15),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: novacellAppBarColor);
        }
        return const IconThemeData(color: Color(0xFF64748B));
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: novacellAppBarColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          );
        }
        return const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        );
      }),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFF1F5F9)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
      floatingLabelStyle: const TextStyle(
        color: novacellAppBarColor,
        fontWeight: FontWeight.w600,
      ),
      prefixIconColor: const Color(0xFF94A3B8),
      suffixIconColor: const Color(0xFF94A3B8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: novacellAppBarColor, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade600, width: 1.8),
      ),
    ),
    fontFamily: themeUi.fontFamily != 'Default' && themeUi.fontFamily.isNotEmpty
        ? themeUi.fontFamily
        : null,
    useMaterial3: true,
  );
});

final showDevStoreInfoProvider = Provider<bool>((ref) {
  return !ref.watch(appEnvFlavorProvider).isProd;
});
