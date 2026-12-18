import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefuse_app/core/widgets/app_scaffold.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/features/settings/about_screen.dart';
import 'package:storefuse_app/features/settings/about_us_screen.dart';
import 'package:storefuse_app/features/settings/contact_screen.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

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

  testWidgets('ContactScreen form validates fields and opens mailto to info@novacell.com', (
    tester,
  ) async {
    final launchedUris = <Uri>[];
    final router = GoRouter(
      initialLocation: '/contact',
      routes: [
        GoRoute(
          path: '/contact',
          builder: (_, _) => ContactScreen(
            onLaunchUri: (uri) async {
              launchedUris.add(uri);
              return true;
            },
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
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

    final sendButton = find.byKey(const ValueKey('contact_send_button'));
    await tester.scrollUntilVisible(
      sendButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(sendButton);
    await tester.pumpAndSettle();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(launchedUris, isEmpty);
    expect(find.text('Il nome è obbligatorio'), findsOneWidget);
    expect(find.text("L'email è obbligatoria"), findsOneWidget);
    expect(find.text('Il messaggio è obbligatorio'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('contact_name_field')),
      'Mario Rossi',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_email_field')),
      'mario@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_subject_field')),
      'Consulenza',
    );
    await tester.enterText(
      find.byKey(const ValueKey('contact_message_field')),
      'Vorrei informazioni sui prodotti.',
    );

    await tester.ensureVisible(sendButton);
    await tester.pumpAndSettle();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(launchedUris, hasLength(1));
    final uri = launchedUris.single;
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'info@novacell.com');
    expect(uri.query, contains('subject=Consulenza'));
    expect(uri.query, contains('Mario%20Rossi'));
    expect(uri.query, contains('mario%40example.com'));
    expect(uri.query, contains('Vorrei%20informazioni%20sui%20prodotti.'));
    expect(uri.query, isNot(contains('+')));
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
}
