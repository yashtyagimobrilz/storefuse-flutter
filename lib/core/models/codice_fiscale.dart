import 'package:flutter/widgets.dart';

import '../../l10n/l10n_context.dart';
import 'json_helpers.dart';

/// Known backend field keys that carry an Italian Codice Fiscale.
const Set<String> codiceFiscaleFieldNames = {
  'codice_fiscale',
  'billing_codice_fiscale',
  'cf',
  'billing_cf',
  'fiscal_code',
};

final _italianIndividualCfRegex = RegExp(
  r'^[A-Z]{6}[0-9LMNPQRSTUV]{2}[ABCDEHLMPRST][0-9LMNPQRSTUV]{2}[A-Z][0-9LMNPQRSTUV]{3}[A-Z]$',
);
final _italianEntityCfRegex = RegExp(r'^[0-9]{11}$');

bool isItalyCountry(String? country) =>
    (country ?? '').trim().toUpperCase() == 'IT';

/// Returns the first non-empty Codice Fiscale value present in [source].
String? extractCodiceFiscale(JsonMap? source) {
  if (source == null) return null;
  for (final key in codiceFiscaleFieldNames) {
    final val = source[key]?.toString().trim() ?? '';
    if (val.isNotEmpty) return val.toUpperCase();
  }
  return null;
}

/// Validates an Italian Codice Fiscale (16-character individual or 11-digit
/// entity/VAT numeric code). Mandatory when [country] is `'IT'`.
bool isValidItalianCodiceFiscale(String value) {
  final normalized = value.trim().toUpperCase();
  return _italianIndividualCfRegex.hasMatch(normalized) ||
      _italianEntityCfRegex.hasMatch(normalized);
}

String? validateCodiceFiscale(
  BuildContext context, {
  required String? value,
  required String? country,
  bool forceRequired = false,
}) {
  final normalized = value?.trim().toUpperCase() ?? '';
  final isItaly = isItalyCountry(country);
  if (normalized.isEmpty) {
    return (isItaly || forceRequired)
        ? context.l10n.codiceFiscaleRequired
        : null;
  }
  if (isItaly && !isValidItalianCodiceFiscale(normalized)) {
    return context.l10n.invalidCodiceFiscale;
  }
  return null;
}
