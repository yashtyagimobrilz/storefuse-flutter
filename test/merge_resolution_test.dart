import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefuse_app/core/api/api_exception.dart';
import 'package:storefuse_app/core/models/json_helpers.dart';
import 'package:storefuse_app/core/models/paginated_result.dart';
import 'package:storefuse_app/core/widgets/app_scaffold.dart';
import 'package:storefuse_app/core/widgets/error_view.dart';
import 'package:storefuse_app/core/widgets/order_status_badge.dart';
import 'package:storefuse_app/core/widgets/store_logo.dart';
import 'package:storefuse_app/core/widgets/storefuse_brand.dart';
import 'package:storefuse_app/features/auth/forgot_password_screen.dart';
import 'package:storefuse_app/features/auth/login_screen.dart';
import 'package:storefuse_app/features/auth/register_screen.dart';
import 'package:storefuse_app/features/auth/reset_password_screen.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/catalog/catalog_repository.dart';
import 'package:storefuse_app/features/catalog/home_screen.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/features/settings/language_provider.dart';
import 'package:storefuse_app/features/settings/settings_screen.dart';
import 'package:storefuse_app/features/settings/store_language.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

class _FakeBootstrapNotifier extends BootstrapNotifier {
  @override
  Future<BootstrapState> build() async {
    return BootstrapState(
      loading: false,
      settingsData: {
        'site': {'name': 'Novacell', 'tagline': 'Pure Wellness'},
      },
      modules: const {
        'products': true,
        'categories': true,
        'cart': true,
        'account': true,
        'orders': true,
      },
    );
  }
}

class _FakeBootstrapWithRemoteLogoNotifier extends BootstrapNotifier {
  @override
  Future<BootstrapState> build() async {
    return BootstrapState(
      loading: false,
      settingsData: {
        'site': {
          'name': 'Novacell',
          'tagline': 'Pure Wellness',
          'logo_url': 'https://example.com/old-logo.png',
        },
      },
      modules: const {
        'products': true,
        'categories': true,
        'cart': true,
        'account': true,
        'orders': true,
      },
    );
  }
}

Widget _wrapWithApp({
  required Widget child,
  Locale locale = const Locale('en'),
  List<Override> overrides = const [],
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (_, _) => child,
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
      ...overrides,
    ],
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

class _EmptyCatalogRepository extends CatalogRepository {
  _EmptyCatalogRepository(super.ref);

  @override
  Future<PaginatedResult<JsonMap>> productsPage({
    int page = 1,
    int perPage = 20,
    String? category,
    String? orderby,
    String? order,
    num? minPrice,
    num? maxPrice,
    bool? onSale,
    bool? featured,
  }) async {
    return PaginatedResult<JsonMap>(
      items: const [],
      meta: ListMeta(page: page, perPage: perPage, total: 0, totalPages: 1),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('App uses only novacell_logo.jpeg and never renders StoreFuse SVG', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              NovacellLogo(height: 32),
              NovacellMark(size: 32),
              StoreLogo(logoUrl: null, height: 32),
              StoreLogo(logoUrl: 'https://example.com/old-logo.png', height: 32),
              StoreFuseBrandLockup(name: 'Account', markSize: 28, onAppBar: true),
              StoreFuseBrandLockup(name: 'Novacell', markSize: 28, onAppBar: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(ClipOval), findsNWidgets(6));
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(6));
    for (final img in images) {
      expect(img.image, isA<AssetImage>());
      expect((img.image as AssetImage).assetName, novacellLogoAsset);
    }
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Novacell'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppScaffold renders novacell_logo.jpeg in AppBar and Drawer even with site logo_url', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        overrides: [
          bootstrapProvider.overrideWith(_FakeBootstrapWithRemoteLogoNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
        ],
        child: const AppScaffold(
          title: 'Novacell',
          body: Text('Body'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final appBarImage = tester.widget<Image>(
      find.descendant(of: find.byType(AppBar), matching: find.byType(Image)),
    );
    expect((appBarImage.image as AssetImage).assetName, novacellLogoAsset);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final drawerImage = tester.widget<Image>(
      find.descendant(
        of: find.byType(DrawerHeader),
        matching: find.byType(Image),
      ),
    );
    expect((drawerImage.image as AssetImage).assetName, novacellLogoAsset);
    expect(tester.takeException(), isNull);
  });

  test('StoreLanguage maps en, it, de, ar interface locales', () {
    expect(StoreLanguage.localeForCode('en'), const Locale('en'));
    expect(StoreLanguage.localeForCode('it_IT'), const Locale('it'));
    expect(StoreLanguage.localeForCode('de-DE'), const Locale('de'));
    expect(StoreLanguage.localeForCode('ar'), const Locale('ar'));
    expect(StoreLanguage.localeForCode('fr'), const Locale('en'));
  });

  testWidgets('SettingsScreen allows switching between English, Italiano, and Deutsch', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        bootstrapProvider.overrideWith(_FakeBootstrapNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const SettingsScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            return MaterialApp.router(
              locale: ref.watch(languageProvider).interfaceLocale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Italiano').last);
    await tester.pumpAndSettle();

    expect(container.read(languageProvider).interfaceLocale, const Locale('it'));
    expect(find.text('Impostazioni'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch').last);
    await tester.pumpAndSettle();

    expect(container.read(languageProvider).interfaceLocale, const Locale('de'));
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppScaffold drawer shows localized items in Italiano and Deutsch', (
    tester,
  ) async {
    for (final entry in const [
      (Locale('it'), 'Categorie', 'Ordini', 'Impostazioni', 'Informazioni'),
      (Locale('de'), 'Kategorien', 'Bestellungen', 'Einstellungen', 'Über'),
    ]) {
      await tester.pumpWidget(
        _wrapWithApp(
          locale: entry.$1,
          overrides: [
            navigationProvider.overrideWith(
              (ref) async => {
                'main': [
                  {'label': 'Home', 'href': '/home'},
                ],
                'categories': [
                  {'label': 'Cat 1', 'slug': 'cat-1'},
                ],
              },
            ),
          ],
          child: const AppScaffold(
            title: 'Novacell',
            body: Text('Body'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(find.text(entry.$2.toUpperCase()), findsOneWidget);
      expect(find.text(entry.$3), findsOneWidget);
      expect(find.text(entry.$4), findsOneWidget);
      expect(find.text(entry.$5), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Auth screens render localized static text in Italiano and Deutsch', (
    tester,
  ) async {
    for (final locale in const [Locale('en'), Locale('it'), Locale('de')]) {
      for (final screen in const [
        LoginScreen(),
        RegisterScreen(),
        ForgotPasswordScreen(),
        ResetPasswordScreen(keyParam: 'k', login: 'user@example.com'),
      ]) {
        await tester.pumpWidget(
          _wrapWithApp(
            locale: locale,
            child: screen,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('OrderStatusBadge and ErrorView localize static text in it and de', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        locale: const Locale('it'),
        child: Scaffold(
          body: Column(
            children: [
              const OrderStatusBadge(status: 'completed'),
              ErrorView.fromException(
                StoreFuseApiException(
                  message: 'Offline',
                  isOffline: true,
                ),
                onRetry: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('completato'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
    expect(
      find.text('Sembri essere offline. Controlla la connessione e riprova.'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _wrapWithApp(
        locale: const Locale('de'),
        child: Scaffold(
          body: Column(
            children: [
              const OrderStatusBadge(status: 'completed'),
              ErrorView.fromException(
                StoreFuseApiException(
                  message: 'Offline',
                  isOffline: true,
                ),
                onRetry: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('abgeschlossen'), findsOneWidget);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    expect(
      find.text(
        'Du scheinst offline zu sein. Prüfe deine Verbindung und versuche es erneut.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('HomeScreen displays localized Shop controls and empty product state only', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        locale: const Locale('de'),
        overrides: [
          navigationProvider.overrideWith((ref) async => {}),
          catalogRepositoryProvider.overrideWith(
            (ref) => _EmptyCatalogRepository(ref),
          ),
        ],
        child: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Willkommen bei Novacell'), findsNothing);
    expect(find.text('Pure Wellness'), findsNothing);
    expect(find.text('Produkte ansehen'), findsNothing);
    expect(find.text('Sortieren nach Standard'), findsOneWidget);
    expect(find.text('Derzeit sind keine Produkte verfügbar.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
