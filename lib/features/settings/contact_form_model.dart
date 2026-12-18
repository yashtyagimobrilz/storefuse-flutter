import '../../core/models/json_helpers.dart';

/// Default Contact Form 7 ID exposed by the StoreFuse Bridge API.
const int defaultContactFormId = 2055;

/// Parsed definition from `GET /contact-forms/<id>`.
class ContactFormModel {
  const ContactFormModel({
    required this.id,
    required this.slug,
    required this.title,
    required this.locale,
    required this.subscribersOnly,
    required this.submitEndpoint,
    required this.fields,
    required this.messages,
  });

  final int id;
  final String slug;
  final String title;
  final String locale;
  final bool subscribersOnly;
  final String submitEndpoint;
  final List<ContactFormFieldModel> fields;
  final Map<String, String> messages;

  /// Fields rendered as interactive text/textarea inputs (excludes `submit`
  /// and `acceptance`, since `your-consent` is always sent statically as `"1"`).
  List<ContactFormFieldModel> get inputFields => fields
      .where(
        (field) =>
            field.name.isNotEmpty &&
            field.basetype != 'submit' &&
            field.basetype != 'acceptance',
      )
      .toList(growable: false);

  /// Optional submit button label provided by the form's `submit` field.
  String? get submitButtonLabel {
    for (final field in fields) {
      if (field.basetype == 'submit') {
        if (field.labels.isNotEmpty && field.labels.first.trim().isNotEmpty) {
          return field.labels.first.trim();
        }
        if (field.values.isNotEmpty && field.values.first.trim().isNotEmpty) {
          return field.values.first.trim();
        }
        if (field.defaultValue.trim().isNotEmpty) {
          return field.defaultValue.trim();
        }
      }
    }
    return null;
  }

  factory ContactFormModel.fromJson(JsonMap json) {
    final rawFields = asJsonList(json['fields']);
    final rawMessages = asJsonMap(json['messages']) ?? {};
    final messages = <String, String>{};
    for (final entry in rawMessages.entries) {
      final value = entry.value?.toString();
      if (value != null) {
        messages[entry.key] = value;
      }
    }

    return ContactFormModel(
      id: parseInt(json['id'], fallback: defaultContactFormId),
      slug: json['slug']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      locale: json['locale']?.toString() ?? '',
      subscribersOnly: json['subscribers_only'] == true,
      submitEndpoint: json['submit_endpoint']?.toString() ?? '',
      fields: rawFields
          .map(ContactFormFieldModel.fromJson)
          .toList(growable: false),
      messages: messages,
    );
  }
}

/// Single field descriptor inside a [ContactFormModel].
class ContactFormFieldModel {
  const ContactFormFieldModel({
    required this.type,
    required this.basetype,
    required this.name,
    required this.required,
    required this.placeholder,
    required this.defaultValue,
    required this.values,
    required this.rawValues,
    required this.labels,
    required this.options,
  });

  final String type;
  final String basetype;
  final String name;
  final bool required;
  final String placeholder;
  final String defaultValue;
  final List<String> values;
  final List<String> rawValues;
  final List<String> labels;
  final List<String> options;

  factory ContactFormFieldModel.fromJson(JsonMap json) {
    List<String> stringList(dynamic value) {
      if (value is! List) return const [];
      return value
          .map((item) => item?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
    }

    final type = json['type']?.toString() ?? 'text';
    final rawBasetype = json['basetype']?.toString() ?? '';
    final basetype = rawBasetype.isNotEmpty
        ? rawBasetype
        : type.replaceAll('*', '');

    return ContactFormFieldModel(
      type: type,
      basetype: basetype,
      name: json['name']?.toString() ?? '',
      required: json['required'] == true || type.endsWith('*'),
      placeholder: json['placeholder']?.toString() ?? '',
      defaultValue: json['default_value']?.toString() ?? '',
      values: stringList(json['values']),
      rawValues: stringList(json['raw_values']),
      labels: stringList(json['labels']),
      options: stringList(json['options']),
    );
  }
}

/// Parsed response from `POST /contact-forms/<id>/submit`.
class ContactFormSubmissionResult {
  const ContactFormSubmissionResult({
    required this.contactFormId,
    required this.status,
    required this.submitted,
    required this.message,
    required this.invalidFields,
    required this.demoMode,
  });

  final int contactFormId;
  final String status;
  final bool submitted;
  final String message;
  final Map<String, String> invalidFields;
  final bool demoMode;

  factory ContactFormSubmissionResult.fromJson(JsonMap json) {
    final invalid = <String, String>{};
    final rawInvalid = json['invalid_fields'];
    if (rawInvalid is List) {
      for (final item in rawInvalid) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final fieldName =
              (map['field'] ?? map['idref'] ?? map['name'] ?? '')
                  .toString()
                  .trim();
          final errorMsg = (map['message'] ?? '').toString().trim();
          if (fieldName.isNotEmpty && errorMsg.isNotEmpty) {
            invalid[fieldName] = errorMsg;
          }
        }
      }
    }

    final status = json['status']?.toString() ?? '';
    return ContactFormSubmissionResult(
      contactFormId: parseInt(json['contact_form_id']),
      status: status,
      submitted: json['submitted'] == true || status == 'mail_sent',
      message: json['message']?.toString() ?? '',
      invalidFields: invalid,
      demoMode: json['demo_mode'] == true,
    );
  }
}
