import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefuse_app/config/env.dart';
import 'package:storefuse_app/core/api/storefuse_client.dart';
import 'package:storefuse_app/core/cache/memory_cache.dart';
import 'package:storefuse_app/core/providers/providers.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
import 'package:storefuse_app/core/widgets/app_scaffold.dart';
import 'package:storefuse_app/features/auth/auth_session_provider.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/features/settings/about_screen.dart';
import 'package:storefuse_app/features/settings/about_us_screen.dart';
import 'package:storefuse_app/features/settings/contact_screen.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

class _FakeTransport implements HttpClientAdapter {
  _FakeTransport(this.reply);
  final ResponseBody Function(RequestOptions) reply;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => reply(options);

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _defaultContactFormEnvelope() => {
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
        'placeholder': '',
        'default_value': '',
        'values': [],
        'raw_values': [],
        'labels': [],
        'options': [],
      },
      {
        'type': 'email*',
        'basetype': 'email',
        'name': 'your-email',
        'required': true,
        'placeholder': '',
        'default_value': '',
        'values': [],
        'raw_values': [],
        'labels': [],
        'options': [],
      },
      {
        'type': 'text',
        'basetype': 'text',
        'name': 'your-subject',
        'required': false,
        'placeholder': '',
        'default_value': '',
        'values': [],
        'raw_values': [],
        'labels': [],
        'options': [],
      },
      {
        'type': 'textarea',
        'basetype': 'textarea',
        'name': 'your-message',
        'required': false,
        'placeholder': '',
        'default_value': '',
        'values': [],
        'raw_values': [],
        'labels': [],
        'options': [],
      },
      {
        'type': 'acceptance',
        'basetype': 'acceptance',
        'name': 'your-consent',
        'required': false,
        'placeholder': '',
        'default_value': '',
        'values': [],
        'raw_values': [],
        'labels': [],
        'options': [],
      },
      {
        'type': 'submit',
        'basetype': 'submit',
        'name': '',
        'required': false,
        'placeholder': '',
        'default_value': 'Invia',
        'values': ['Invia'],
        'raw_values': ['Invia'],
        'labels': ['Invia'],
        'options': [],
      },
    ],
    'messages': {
      'mail_sent_ok': 'Messaggio inviato con successo. Grazie.',
      'invalid_required': 'The field is required.',
    },
  },
};

StoreFuseApiClient _makeFakeClient(
  ResponseBody Function(RequestOptions options) reply,
) {
  final dio = Dio()..httpClientAdapter = _FakeTransport(reply);
  return StoreFuseApiClient(
    env: AppEnv.fromDartDefines(),
    nonces: NonceStore(),
    cache: MemoryCache(),
    dio: dio,
  );
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

class _FakeBootstrapNotifier extends BootstrapNotifier {
  @override
  Future<BootstrapState> build() async {
    return const BootstrapState(
      loading: false,
      settingsData: {
        'site': {'name': 'Novacell', 'tagline': 'Pure Wellness'},
        'app': {
          'privacy_url': 'https://novapp.mobrilz.ai/privacy/',
          'terms_url': 'https://novapp.mobrilz.ai/terms/',
          'support_url': 'https://novapp.mobrilz.ai/support/',
          'deletion_url': 'https://novapp.mobrilz.ai/?storefuse_account_deletion=1',
        },
      },
      modules: {
        'products': true,
        'categories': true,
        'cart': true,
        'account': true,
        'orders': true,
      },
    );
  }
}

Widget _wrapRouter({
  required String initialLocation,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => const AppScaffold(title: 'Novacell', body: Text('Home')),
      ),
      GoRoute(path: '/settings/about', builder: (_, _) => const AboutScreen()),
      GoRoute(path: '/settings/about-us', builder: (_, _) => const AboutUsScreen()),
      GoRoute(path: '/settings/contact', builder: (_, _) => const ContactScreen()),
    ],
  );
  return ProviderScope(
    overrides: [
      bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
      navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
      apiClientProvider.overrideWith((ref) async {
        return _makeFakeClient((_) => _jsonResponse(_defaultContactFormEnvelope()));
      }),
    ],
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('AboutUsScreen renders Novacell Biotech details in en, it, de, and ar', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 640);

    final cases = [
      (
        locale: const Locale('en'),
        title: 'About Us',
        whoTitle: 'Who We Are',
        researchTitle: 'Research & Scientific Collaboration',
        scienceTitle: 'Zebrafish Caviar™ & Cellular Health',
        contactLabel: 'Contact',
      ),
      (
        locale: const Locale('it'),
        title: 'Chi siamo',
        whoTitle: 'Chi siamo',
        researchTitle: 'Ricerca e Collaborazioni Scientifiche',
        scienceTitle: 'Zebrafish Caviar™ e Salute Cellulare',
        contactLabel: 'Contatti',
      ),
      (
        locale: const Locale('de'),
        title: 'Über uns',
        whoTitle: 'Wer wir sind',
        researchTitle: 'Forschung & Wissenschaftliche Zusammenarbeit',
        scienceTitle: 'Zebrafish Caviar™ & Zellgesundheit',
        contactLabel: 'Kontakt',
      ),
      (
        locale: const Locale('ar'),
        title: 'من نحن',
        whoTitle: 'من نحن',
        researchTitle: 'الأبحاث والتعاون العلمي',
        scienceTitle: 'Zebrafish Caviar™ وصحة الخلايا',
        contactLabel: 'اتصل بنا',
      ),
    ];

    for (final c in cases) {
      await tester.pumpWidget(
        _wrapRouter(
          initialLocation: '/settings/about-us',
          locale: c.locale,
          textScale: 1.8,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Novacell Biotech Company Srl'), findsOneWidget);
      expect(find.text(c.title), findsWidgets);
      expect(find.text(c.whoTitle), findsWidgets);

      await tester.scrollUntilVisible(
        find.text(c.researchTitle),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.researchTitle), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.scienceTitle),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.scienceTitle), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.contactLabel),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.contactLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ContactScreen renders headquarters, phones, emails, and distributors in en, it, de, and ar', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 640);

    final cases = [
      (
        locale: const Locale('en'),
        title: 'Contact',
        doctor: 'Dr. Pier Mario Biava',
        consultationHeading: 'FOR A FREE CONSULTATION',
        consultationSnippet:
            'For an accurate assessment via a free consultation, please email us at info@novacell.com',
        formTitle: 'Write to Us',
        office: 'Headquarters & Office Hours',
        phones: 'Phone Numbers',
        emails: 'Email Directory',
        distributors: 'Distributors',
      ),
      (
        locale: const Locale('it'),
        title: 'Contatti',
        doctor: 'Dott. Pier Mario Biava',
        consultationHeading: 'PER UNA CONSULENZA GRATUITA',
        consultationSnippet:
            'Per ricevere un parere preciso tramite una consulenza gratuita, potete inviare un’e-mail a info@novacell.com',
        formTitle: 'Scrivici',
        office: "Sede e Orari d'ufficio",
        phones: 'Recapiti Telefonici',
        emails: 'Indirizzi Email',
        distributors: 'Distributori',
      ),
      (
        locale: const Locale('de'),
        title: 'Kontakt',
        doctor: 'Dr. Pier Mario Biava',
        consultationHeading: 'FÜR EINE KOSTENLOSE BERATUNG',
        consultationSnippet:
            'Für eine genaue Einschätzung im Rahmen einer kostenlosen Beratung senden Sie uns bitte eine E-Mail an info@novacell.com',
        formTitle: 'Schreiben Sie uns',
        office: 'Hauptsitz & Bürozeiten',
        phones: 'Telefonnummern',
        emails: 'E-Mail-Adressen',
        distributors: 'Vertriebspartner',
      ),
      (
        locale: const Locale('ar'),
        title: 'اتصل بنا',
        doctor: 'د. بيير ماريو بيافا',
        consultationHeading: 'للحصول على استشارة مجانية',
        consultationSnippet: 'للحصول على تقييم دقيق عبر استشارة مجانية',
        formTitle: 'راسلنا',
        office: 'المقر الرئيسي وساعات العمل',
        phones: 'أرقام الهاتف',
        emails: 'عناوين البريد الإلكتروني',
        distributors: 'الموزعون',
      ),
    ];

    for (final c in cases) {
      await tester.pumpWidget(
        _wrapRouter(
          initialLocation: '/settings/contact',
          locale: c.locale,
          textScale: 1.8,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(c.title), findsOneWidget);
      expect(
        find.image(const AssetImage(drBiavaPhotoAsset)),
        findsOneWidget,
      );
      expect(find.text(c.doctor), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.consultationHeading),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.consultationHeading), findsOneWidget);
      expect(find.textContaining(c.consultationSnippet), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.formTitle),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.formTitle), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.office),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.office), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.phones),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.phones), findsOneWidget);
      expect(find.text('+39 02 4775 0809'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text(c.emails),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.emails), findsOneWidget);
      expect(find.text('biava@novacell.com'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(c.distributors),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(c.distributors), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('AboutScreen links to About Us, Contact, and existing legal pages', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapRouter(initialLocation: '/settings/about'));
    await tester.pumpAndSettle();

    expect(find.text('About Us'), findsOneWidget);
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Terms and conditions'), findsOneWidget);
    expect(find.text('Account deletion'), findsOneWidget);

    await tester.tap(find.text('About Us'));
    await tester.pumpAndSettle();
    expect(find.text('Who We Are'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Contact'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contact'));
    await tester.pumpAndSettle();
    expect(find.text('FOR A FREE CONSULTATION'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ContactScreen loads form via GET API, validates, and submits via POST API with static your-consent=1', (
    tester,
  ) async {
    final recordedRequests = <({String method, String path, dynamic data})>[];
    final fakeClient = _makeFakeClient((options) {
      recordedRequests.add((
        method: options.method,
        path: options.uri.path,
        data: options.data,
      ));
      if (options.method == 'GET') {
        return _jsonResponse(_defaultContactFormEnvelope());
      }
      return _jsonResponse({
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
      });
    });

    final router = GoRouter(
      initialLocation: '/contact',
      routes: [
        GoRoute(
          path: '/contact',
          builder: (_, _) => const ContactScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          apiClientProvider.overrideWith((ref) async => fakeClient),
        ],
        child: MaterialApp.router(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      recordedRequests.where((r) => r.method == 'GET'),
      hasLength(1),
    );
    expect(
      recordedRequests.first.path,
      '/wp-json/storefuse/v1/contact-forms/2055',
    );
    expect(find.byKey(const ValueKey('contact_field_your-consent')), findsNothing);

    final sendButton = find.byKey(const ValueKey('contact_send_button'));
    await tester.scrollUntilVisible(
      sendButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(sendButton);
    await tester.pumpAndSettle();
    expect(find.text('Invia'), findsOneWidget);

    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(recordedRequests.where((r) => r.method == 'POST'), isEmpty);
    expect(find.text('Il nome è obbligatorio'), findsOneWidget);
    expect(find.text("L'email è obbligatoria"), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-name')),
      'Mario Rossi',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-email')),
      'mario@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-subject')),
      'Consulenza',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-message')),
      'Vorrei informazioni sui prodotti.',
    );

    await tester.ensureVisible(sendButton);
    await tester.pumpAndSettle();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    final postRequests =
        recordedRequests.where((r) => r.method == 'POST').toList();
    expect(postRequests, hasLength(1));
    expect(
      postRequests.single.path,
      '/wp-json/storefuse/v1/contact-forms/2055/submit',
    );
    final payload = Map<String, dynamic>.from(postRequests.single.data as Map);
    expect(payload['your-name'], 'Mario Rossi');
    expect(payload['your-email'], 'mario@example.com');
    expect(payload['your-subject'], 'Consulenza');
    expect(payload['your-message'], 'Vorrei informazioni sui prodotti.');
    expect(payload['your-consent'], '1');

    expect(
      find.text('Messaggio inviato con successo. Grazie.'),
      findsWidgets,
    );
    expect(
      find.byKey(const ValueKey('contact_form_status_banner')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('ContactScreen supports retry on GET failure and renders server invalid_fields on POST failure', (
    tester,
  ) async {
    var getCount = 0;
    final fakeClient = _makeFakeClient((options) {
      if (options.method == 'GET') {
        getCount++;
        if (getCount == 1) {
          return _jsonResponse(
            {
              'schema': 'storefuse.error.v1',
              'error': {'code': 'not_found', 'message': 'Form unavailable', 'status': 500},
            },
            statusCode: 500,
          );
        }
        return _jsonResponse(_defaultContactFormEnvelope());
      }
      return _jsonResponse({
        'schema': 'storefuse.contact_form_submission.v1',
        'api_version': '1.1.0',
        'data': {
          'contact_form_id': 2055,
          'status': 'validation_failed',
          'submitted': false,
          'message': 'Controlla i campi evidenziati.',
          'invalid_fields': [
            {
              'field': 'your-email',
              'message': 'Indirizzo email non valido dal server.',
            },
          ],
          'demo_mode': false,
        },
      });
    });

    final router = GoRouter(
      initialLocation: '/contact',
      routes: [
        GoRoute(
          path: '/contact',
          builder: (_, _) => const ContactScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          apiClientProvider.overrideWith((ref) async => fakeClient),
        ],
        child: MaterialApp.router(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final retryBtn = find.byKey(const ValueKey('contact_form_retry_button'));
    await tester.scrollUntilVisible(
      retryBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(retryBtn);
    await tester.pumpAndSettle();
    expect(find.text('Form unavailable'), findsOneWidget);

    await tester.tap(retryBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contact_field_your-name')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-name')),
      'Test User',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_field_your-email')),
      'test@example.com',
    );

    final sendButton = find.byKey(const ValueKey('contact_send_button'));
    await tester.scrollUntilVisible(
      sendButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(sendButton);
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Indirizzo email non valido dal server.'),
      findsOneWidget,
    );
    expect(find.text('Controlla i campi evidenziati.'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppScaffold drawer lists About and AboutScreen localizes About Us and Contact in en, it, and de', (
    tester,
  ) async {
    for (final entry in const [
      (Locale('en'), 'About Us', 'Contact', 'About'),
      (Locale('it'), 'Chi siamo', 'Contatti', 'Informazioni'),
      (Locale('de'), 'Über uns', 'Kontakt', 'Über'),
    ]) {
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey('drawer_${entry.$1.languageCode}'),
          child: _wrapRouter(initialLocation: '/home', locale: entry.$1),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      final drawerScrollable = find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text(entry.$4),
        120,
        scrollable: drawerScrollable,
      );
      expect(find.text(entry.$4), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey('about_${entry.$1.languageCode}'),
          child: _wrapRouter(
            initialLocation: '/settings/about',
            locale: entry.$1,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
      expect(find.text(entry.$3), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ContactScreen avoids rest_no_route red banner via CF7 schema fallback and switches Milan address on Jan 1, 2027', (
    tester,
  ) async {
    final fakeClient = _makeFakeClient((options) {
      if (options.uri.path == '/wp-json/storefuse/v1/contact-forms/2055') {
        return _jsonResponse(
          {
            'schema': 'storefuse.error.v1',
            'api_version': '1.1.0',
            'error': {
              'code': 'rest_no_route',
              'message':
                  "Nessun percorso fornisce una corrispondenza tra l'URL ed il metodo richiesto.",
              'status': 404,
            },
          },
          statusCode: 404,
        );
      }
      if (options.uri.path ==
          '/wp-json/contact-form-7/v1/contact-forms/2055/feedback/schema') {
        return _jsonResponse({
          'version': 'SWV Core 2026-09-20',
          'locale': 'it_IT',
          'rules': [
            {'rule': 'required', 'field': 'your-name'},
            {'rule': 'required', 'field': 'your-email'},
            {'rule': 'email', 'field': 'your-email'},
            {'rule': 'maxlength', 'field': 'your-subject', 'threshold': '400'},
            {'rule': 'maxlength', 'field': 'your-message', 'threshold': '2000'},
          ],
        });
      }
      return _jsonResponse({
        'contact_form_id': 2055,
        'status': 'mail_sent',
        'message': 'Messaggio inviato.',
        'invalid_fields': [],
      });
    });

    Widget buildWithDate(DateTime date) {
      final router = GoRouter(
        initialLocation: '/contact',
        routes: [
          GoRoute(
            path: '/contact',
            builder: (_, _) => ContactScreen(currentDate: date),
          ),
        ],
      );
      return ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          apiClientProvider.overrideWith((ref) async => fakeClient),
        ],
        child: MaterialApp.router(
          locale: const Locale('it'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    // Before Jan 1, 2027: shows Via Mauro Macchi 27 and no red error banner.
    await tester.pumpWidget(
      KeyedSubtree(
        key: const ValueKey('contact_2026'),
        child: buildWithDate(DateTime(2026, 12, 31, 23, 59)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Nessun percorso fornisce una corrispondenza'),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('contact_form_error')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('contact_field_your-name')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('contact_field_your-name')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('Via Mauro Macchi 27, 20124 Milano'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Via Mauro Macchi 27, 20124 Milano'),
      findsWidgets,
    );

    // On and after Jan 1, 2027: automatically shows Piazza San Sepolcro 2, 20123 Milano.
    await tester.pumpWidget(
      KeyedSubtree(
        key: const ValueKey('contact_2027'),
        child: buildWithDate(DateTime(2027, 1, 1, 0, 0)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('Piazza San Sepolcro 2, 20123 Milano'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Piazza San Sepolcro 2, 20123 Milano'),
      findsWidgets,
    );
    expect(find.textContaining('Via Mauro Macchi 27'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
