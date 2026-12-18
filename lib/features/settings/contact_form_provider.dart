import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/providers.dart';
import 'contact_form_model.dart';

/// Fetches a contact form definition from `GET /contact-forms/<formId>`.
final contactFormProvider = FutureProvider.family<ContactFormModel, int>((
  ref,
  formId,
) async {
  final client = await ref.watch(apiClientProvider.future);
  final result = await client.getContactForm(formId);
  return ContactFormModel.fromJson(result.data);
});
