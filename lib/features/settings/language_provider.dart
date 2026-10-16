import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/storefuse_client.dart';
import '../../core/models/json_helpers.dart';
import 'store_language.dart';

class LanguageState {
  const LanguageState({
    this.available = const StoreLanguages(),
    this.code,
    this.appLocaleCode,
    this.revision = 0,
  });
  final StoreLanguages available;
  final String? code;
  final String? appLocaleCode;
  final int revision;

  static const Set<String> _selectableAppCodes = {'en', 'it', 'de'};

  static String _deviceDefaultAppCode() {
    for (final locale in WidgetsBinding.instance.platformDispatcher.locales) {
      final lang = locale.languageCode.toLowerCase();
      if (_selectableAppCodes.contains(lang)) {
        return lang;
      }
    }
    return 'en';
  }

  String get effectiveAppLocaleCode {
    if (appLocaleCode != null && _selectableAppCodes.contains(appLocaleCode)) {
      return appLocaleCode!;
    }
    if (available.enabled) {
      final base = available.find(code)?.base;
      if (base != null && _selectableAppCodes.contains(base)) {
        return base;
      }
    }
    return _deviceDefaultAppCode();
  }

  Locale get interfaceLocale {
    if (appLocaleCode != null) {
      return StoreLanguage.localeForCode(appLocaleCode);
    }
    if (available.enabled) {
      return available.find(code)?.interfaceLocale ?? const Locale('en');
    }
    return StoreLanguage.localeForCode(_deviceDefaultAppCode());
  }

  bool get contentRtl => available.find(code)?.rtl ?? false;
}

class LanguageController extends Notifier<LanguageState> {
  static const _appLocaleStorageKey = 'storefuse.app_locale';
  static const Set<String> _selectableAppCodes = {'en', 'it', 'de'};

  StoreFuseApiClient? _client;
  String? _store;
  bool _appLocaleChanged = false;

  @override
  LanguageState build() {
    _restoreAppLocale();
    return const LanguageState();
  }

  Future<void> _restoreAppLocale() async {
    try {
      final saved = await const FlutterSecureStorage().read(
        key: _appLocaleStorageKey,
      );
      if (!_appLocaleChanged &&
          saved != null &&
          _selectableAppCodes.contains(saved) &&
          !state.available.enabled) {
        state = LanguageState(
          available: state.available,
          code: state.code,
          appLocaleCode: saved,
          revision: state.revision + (state.appLocaleCode != saved ? 1 : 0),
        );
      }
    } catch (_) {
      /* Default/device locale remains usable. */
    }
  }

  static String preferenceKey(String url) {
    final uri = Uri.parse(url);
    final normalized = Uri(
      scheme: uri.scheme.toLowerCase(),
      host: uri.host.toLowerCase(),
      port: uri.hasPort ? uri.port : null,
      path: uri.path.replaceFirst(RegExp(r'/+$'), ''),
    ).toString();
    return 'storefuse.language.$normalized';
  }

  Future<void> configure(JsonMap status, StoreFuseApiClient client) async {
    final store = preferenceKey(client.env.apiBaseUrl);
    final languages = StoreLanguages.fromStatus(status);
    var saved = _store == store ? state.code : null;
    if (saved == null && languages.enabled) {
      try {
        saved = await const FlutterSecureStorage().read(key: store);
      } catch (_) {
        /* Device/default remains usable. */
      }
    }
    String? appLocale = state.appLocaleCode;
    if (!_appLocaleChanged && appLocale == null) {
      try {
        final storedAppLocale = await const FlutterSecureStorage().read(
          key: _appLocaleStorageKey,
        );
        if (storedAppLocale != null &&
            _selectableAppCodes.contains(storedAppLocale)) {
          appLocale = storedAppLocale;
        }
      } catch (_) {
        /* Keep device/default app locale. */
      }
    }
    final code = languages.choose(
      saved: saved,
      deviceLocales: WidgetsBinding.instance.platformDispatcher.locales,
    );
    _store = store;
    _client = client;
    client.setContentLanguage(
      languages.enabled ? code : null,
      languages.routes,
    );
    state = LanguageState(
      available: languages,
      code: code,
      appLocaleCode: appLocale,
      revision: state.revision + (state.code != code ? 1 : 0),
    );
  }

  Future<void> select(String code) async {
    if (!state.available.enabled) {
      await selectAppLocale(code);
      return;
    }
    final selected = state.available.find(code);
    if (selected == null || code == state.code) {
      return;
    }
    _client?.setContentLanguage(code, state.available.routes);
    final clearOverride =
        StoreLanguage.supportedInterfaceCodes.contains(selected.base);
    state = LanguageState(
      available: state.available,
      code: code,
      appLocaleCode: clearOverride ? null : state.appLocaleCode,
      revision: state.revision + 1,
    );
    if (clearOverride) {
      _appLocaleChanged = false;
      try {
        await const FlutterSecureStorage().delete(key: _appLocaleStorageKey);
      } catch (_) {}
    }
    if (_store != null) {
      try {
        await const FlutterSecureStorage().write(key: _store!, value: code);
      } catch (_) {
        /* Keep the choice for this session. */
      }
    }
  }

  Future<void> selectAppLocale(String? code) async {
    if (code != null && !_selectableAppCodes.contains(code)) return;
    _appLocaleChanged = true;
    if (state.appLocaleCode == code) return;
    state = LanguageState(
      available: state.available,
      code: state.code,
      appLocaleCode: code,
      revision: state.revision + 1,
    );
    try {
      if (code == null) {
        await const FlutterSecureStorage().delete(key: _appLocaleStorageKey);
      } else {
        await const FlutterSecureStorage().write(
          key: _appLocaleStorageKey,
          value: code,
        );
      }
    } catch (_) {
      /* Keep the choice for this session. */
    }
  }
}

final languageProvider = NotifierProvider<LanguageController, LanguageState>(
  LanguageController.new,
);
