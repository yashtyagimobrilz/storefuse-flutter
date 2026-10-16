import 'package:flutter/widgets.dart';
import '../../core/models/json_helpers.dart';

class StoreLanguage {
  const StoreLanguage({
    required this.code,
    required this.locale,
    required this.name,
    required this.rtl,
  });
  final String code;
  final String locale;
  final String name;
  final bool rtl;
  String get base => locale.replaceAll('_', '-').split('-').first.toLowerCase();

  static const supportedInterfaceCodes = {'en', 'it', 'de', 'ar'};

  static const List<StoreLanguage> appInterfaceLanguages = [
    StoreLanguage(code: 'en', locale: 'en', name: 'English', rtl: false),
    StoreLanguage(code: 'it', locale: 'it', name: 'Italiano', rtl: false),
    StoreLanguage(code: 'de', locale: 'de', name: 'Deutsch', rtl: false),
  ];

  static Locale localeForCode(String? code) {
    final normalized = (code ?? '').replaceAll('_', '-').split('-').first.toLowerCase();
    return Locale(supportedInterfaceCodes.contains(normalized) ? normalized : 'en');
  }

  Locale get interfaceLocale => localeForCode(base);
}

class StoreLanguages {
  const StoreLanguages({
    this.enabled = false,
    this.defaultCode,
    this.items = const [],
    this.routes = const {},
  });
  final bool enabled;
  final String? defaultCode;
  final List<StoreLanguage> items;
  final Set<String> routes;

  factory StoreLanguages.fromStatus(JsonMap status) {
    final data = asJsonMap(status['languages']);
    if (data == null || data['ready'] != true) return const StoreLanguages();
    final items = <StoreLanguage>[];
    for (final row in asJsonList(data['items'])) {
      final code = row['code']?.toString() ?? '';
      if (!RegExp(r'^[a-zA-Z0-9_-]{1,32}$').hasMatch(code) ||
          code == 'all' ||
          items.any((item) => item.code == code)) {
        continue;
      }
      items.add(
        StoreLanguage(
          code: code,
          locale: row['locale']?.toString() ?? code,
          name: row['native_name']?.toString() ?? code,
          rtl: row['direction'] == 'rtl',
        ),
      );
    }
    final defaultCode = data['default']?.toString();
    if (!items.any((item) => item.code == defaultCode)) {
      return const StoreLanguages();
    }
    return StoreLanguages(
      enabled: status['catalog_multilingual'] == true && items.length > 1,
      defaultCode: defaultCode,
      items: items,
      routes: (data['routes'] as List? ?? const []).whereType<String>().toSet(),
    );
  }

  StoreLanguage? find(String? code) {
    for (final item in items) {
      if (item.code == code) return item;
    }
    return null;
  }

  String? choose({String? saved, List<Locale> deviceLocales = const []}) {
    if (!enabled) return defaultCode;
    if (find(saved) != null) return saved;
    for (final locale in deviceLocales) {
      final tag = locale.toLanguageTag().toLowerCase();
      for (final item in items) {
        if (item.locale.replaceAll('_', '-').toLowerCase() == tag) {
          return item.code;
        }
      }
      final matches = items
          .where((item) => item.base == locale.languageCode.toLowerCase())
          .toList();
      if (matches.length == 1) return matches.single.code;
      if (matches.any((item) => item.code == defaultCode)) return defaultCode;
    }
    return defaultCode;
  }
}
