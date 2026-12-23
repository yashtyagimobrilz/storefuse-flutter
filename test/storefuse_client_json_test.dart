import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storefuse_app/config/env.dart';
import 'package:storefuse_app/core/api/storefuse_client.dart';
import 'package:storefuse_app/core/cache/memory_cache.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
import 'package:storefuse_app/features/settings/contact_form_model.dart';

class FakeTransport implements HttpClientAdapter {
  FakeTransport(this.reply);
  final ResponseBody Function(RequestOptions) reply;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      reply(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  test('GET tolerates PHP noise before JSON envelope', () async {
    const envelope = {
      'schema': 'storefuse.status.v1',
      'api_version': '1.1.0',
      'data': {'status': 'ok', 'version': '1.1.0'},
    };
    final dio = Dio()
      ..httpClientAdapter = FakeTransport(
        (_) => ResponseBody.fromString(
          '\n\nNotice: foo\n${jsonEncode(envelope)}',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        ),
      );
    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );
    final status = await client.getStatus();
    expect(status.data['status'], 'ok');
  });

  test('getContactForm and submitContactForm hit expected endpoints and parse responses', () async {
    final recordedRequests = <({String method, String path, dynamic data})>[];
    final dio = Dio()
      ..httpClientAdapter = FakeTransport((options) {
        recordedRequests.add((
          method: options.method,
          path: options.uri.path,
          data: options.data,
        ));
        if (options.method == 'GET' &&
            options.uri.path.endsWith('/contact-forms/2055')) {
          return ResponseBody.fromString(
            jsonEncode({
              'schema': 'storefuse.contact_form.v1',
              'api_version': '1.1.0',
              'data': {
                'id': 2055,
                'slug': 'contact-form-italiano',
                'title': 'Contact form Italiano',
                'locale': 'it_IT',
                'subscribers_only': false,
                'submit_endpoint': '/storefuse/v1/contact-forms/2055/submit',
                'fields': [
                  {
                    'type': 'text*',
                    'basetype': 'text',
                    'name': 'your-name',
                    'required': true,
                  },
                  {
                    'type': 'email*',
                    'basetype': 'email',
                    'name': 'your-email',
                    'required': true,
                  },
                  {
                    'type': 'acceptance',
                    'basetype': 'acceptance',
                    'name': 'your-consent',
                    'required': false,
                  },
                  {
                    'type': 'submit',
                    'basetype': 'submit',
                    'name': '',
                    'default_value': 'Invia',
                    'values': ['Invia'],
                    'labels': ['Invia'],
                  },
                ],
                'messages': {
                  'mail_sent_ok': 'Messaggio inviato con successo. Grazie.',
                },
              },
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({
            'schema': 'storefuse.contact_form_submission.v1',
            'api_version': '1.1.0',
            'data': {
              'contact_form_id': 2055,
              'status': 'mail_sent',
              'submitted': true,
              'message': 'Messaggio inviato con successo. Grazie.',
              'invalid_fields': [],
              'demo_mode': false,
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );

    final formEnvelope = await client.getContactForm(2055);
    final form = ContactFormModel.fromJson(formEnvelope.data);
    expect(form.id, 2055);
    expect(form.submitEndpoint, '/storefuse/v1/contact-forms/2055/submit');
    expect(form.submitButtonLabel, 'Invia');
    expect(form.inputFields.map((f) => f.name), ['your-name', 'your-email']);

    final submitEnvelope = await client.submitContactForm(
      formId: form.id,
      submitEndpoint: form.submitEndpoint,
      body: {
        'your-name': 'Test User',
        'your-email': 'test@example.com',
        'your-phone': '9999999999',
        'your-message': 'Questo è un messaggio di prova',
        'your-consent': '1',
      },
    );
    final submission = ContactFormSubmissionResult.fromJson(submitEnvelope.data);
    expect(submission.submitted, isTrue);
    expect(submission.status, 'mail_sent');
    expect(submission.message, 'Messaggio inviato con successo. Grazie.');

    expect(recordedRequests, hasLength(2));
    expect(recordedRequests[0].method, 'GET');
    expect(
      recordedRequests[0].path,
      '/wp-json/storefuse/v1/contact-forms/2055',
    );
    expect(recordedRequests[1].method, 'POST');
    expect(
      recordedRequests[1].path,
      '/wp-json/storefuse/v1/contact-forms/2055/submit',
    );
    expect((recordedRequests[1].data as Map)['your-consent'], '1');
  });

  test('getContactForm and submitContactForm fall back to CF7 feedback/schema and multipart feedback on 404 rest_no_route', () async {
    final recordedRequests = <({String method, String path, dynamic data})>[];
    final dio = Dio()
      ..httpClientAdapter = FakeTransport((options) {
        recordedRequests.add((
          method: options.method,
          path: options.uri.path,
          data: options.data,
        ));
        if (options.uri.path == '/wp-json/storefuse/v1/contact-forms/2055') {
          return ResponseBody.fromString(
            jsonEncode({
              'schema': 'storefuse.error.v1',
              'api_version': '1.1.0',
              'error': {
                'code': 'rest_no_route',
                'message':
                    "Nessun percorso fornisce una corrispondenza tra l'URL ed il metodo richiesto.",
                'status': 404,
              },
            }),
            404,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        }
        if (options.uri.path ==
            '/wp-json/contact-form-7/v1/contact-forms/2055/feedback/schema') {
          return ResponseBody.fromString(
            jsonEncode({
              'version': 'SWV Core 2026-09-20',
              'locale': 'it_IT',
              'rules': [
                {'rule': 'required', 'field': 'your-name'},
                {'rule': 'required', 'field': 'your-email'},
                {'rule': 'email', 'field': 'your-email'},
                {'rule': 'maxlength', 'field': 'your-subject', 'threshold': '400'},
                {'rule': 'maxlength', 'field': 'your-message', 'threshold': '2000'},
              ],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        }
        if (options.uri.path ==
            '/wp-json/contact-form-7/v1/contact-forms/2055/feedback') {
          return ResponseBody.fromString(
            jsonEncode({
              'contact_form_id': 2055,
              'status': 'mail_sent',
              'message': 'Grazie per il tuo messaggio. È stato inviato.',
              'invalid_fields': [],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );

    final formEnvelope = await client.getContactForm(2055);
    final form = ContactFormModel.fromJson(formEnvelope.data);
    expect(form.id, 2055);
    expect(
      form.submitEndpoint,
      '/wp-json/contact-form-7/v1/contact-forms/2055/feedback',
    );
    expect(
      form.inputFields.map((f) => (f.name, f.basetype, f.required)).toList(),
      [
        ('your-name', 'text', true),
        ('your-email', 'email', true),
        ('your-subject', 'text', false),
        ('your-message', 'textarea', false),
      ],
    );

    final submitEnvelope = await client.submitContactForm(
      formId: form.id,
      submitEndpoint: form.submitEndpoint,
      body: {
        'your-name': 'Mario Rossi',
        'your-email': 'mario@example.com',
        'your-subject': 'Info',
        'your-message': 'Buongiorno',
        'your-consent': '1',
      },
    );
    final submission = ContactFormSubmissionResult.fromJson(submitEnvelope.data);
    expect(submission.submitted, isTrue);
    expect(submission.status, 'mail_sent');

    expect(recordedRequests.map((r) => '${r.method} ${r.path}').toList(), [
      'GET /wp-json/storefuse/v1/contact-forms/2055',
      'GET /wp-json/contact-form-7/v1/contact-forms/2055/feedback/schema',
      'POST /wp-json/contact-form-7/v1/contact-forms/2055/feedback',
    ]);

    final formData = recordedRequests.last.data as FormData;
    final fieldMap = Map.fromEntries(formData.fields);
    expect(fieldMap['_wpcf7'], '2055');
    expect(fieldMap['_wpcf7_unit_tag'], 'wpcf7-f2055-o1');
    expect(fieldMap['your-name'], 'Mario Rossi');
    expect(fieldMap['your-email'], 'mario@example.com');
    expect(fieldMap['your-consent'], '1');
  });
}
