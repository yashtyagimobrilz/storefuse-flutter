import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefuse_app/core/api/api_exception.dart';
import 'package:storefuse_app/core/models/json_helpers.dart';
import 'package:storefuse_app/core/models/paginated_result.dart';
import 'package:storefuse_app/features/auth/auth_session_provider.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/cart/cart_provider.dart';
import 'package:storefuse_app/features/catalog/catalog_repository.dart';
import 'package:storefuse_app/features/catalog/home_screen.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/features/settings/language_provider.dart';
import 'package:storefuse_app/features/settings/store_language.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';
import 'package:storefuse_app/routing/main_shell.dart';

class _FakeBootstrapNotifier extends BootstrapNotifier {
  _FakeBootstrapNotifier({
    this.productsEnabled = true,
    this.includeShopTab = false,
  });

  final bool productsEnabled;
  final bool includeShopTab;

  @override
  Future<BootstrapState> build() async {
    return BootstrapState(
      loading: false,
      settingsData: {
        'site': {'name': 'Novacell', 'tagline': 'Pure Wellness'},
        if (includeShopTab)
          'app': {
            'ui': {
              'navigation': {
                'tabs': ['home', 'shop', 'search', 'cart', 'account'],
              },
            },
          },
      },
      modules: {
        'products': productsEnabled,
        'categories': true,
        'cart': true,
        'account': true,
        'orders': true,
      },
    );
  }
}

class _RecordedCatalogRepository extends CatalogRepository {
  _RecordedCatalogRepository(
    super.ref, {
    required this.pages,
    this.shouldFail = false,
  });

  final Map<int, List<JsonMap>> pages;
  bool shouldFail;
  final List<({int page, int perPage, String? orderby, String? order})> calls =
      [];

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
    calls.add((page: page, perPage: perPage, orderby: orderby, order: order));
    if (shouldFail) {
      throw Exception('Network error');
    }
    final items = pages[page] ?? const [];
    return PaginatedResult<JsonMap>(
      items: items,
      meta: ListMeta(
        page: page,
        perPage: perPage,
        total: pages.values.fold(0, (a, b) => a + b.length),
        totalPages: pages.length,
      ),
    );
  }
}

class _FakeCartNotifier extends CartNotifier {
  final List<({int productId, int quantity, int? variationId})> added = [];

  @override
  CartState build() => const CartState(data: {'item_count': 0});

  @override
  Future<void> addProduct({
    required int productId,
    int quantity = 1,
    int? variationId,
  }) async {
    added.add((
      productId: productId,
      quantity: quantity,
      variationId: variationId,
    ));
    state = CartState(data: {'item_count': added.length});
  }
}

Widget _wrapHome({
  Key? key,
  required List<Override> overrides,
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/products/:slug',
        builder: (_, state) => Scaffold(
          body: Text('PDP:${state.pathParameters['slug']}'),
        ),
      ),
      GoRoute(
        path: '/settings/about-us',
        builder: (_, _) => const Scaffold(body: Text('ABOUT_US_ROUTE')),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('COMPLETE_LOGIN'),
            ),
          ),
        ),
      ),
    ],
  );
  return ProviderScope(
    key: key,
    overrides: [
      navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
      ...overrides,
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

final List<JsonMap> _sampleProducts = [
  {
    'id': 3395,
    'slug': 'cell-reprogram',
    'name': 'Cell Reprogram',
    'type': 'simple',
    'purchasable': true,
    'is_in_stock': true,
    'on_sale': false,
    'price': {'raw': 32.9, 'formatted': '32,90€'},
    'regular_price': {'raw': 32.9, 'formatted': '32,90€'},
    'short_description': '<p>Cellular reprogramming supplement</p>',
    'average_rating': '5.00',
    'images': <JsonMap>[],
  },
  {
    'id': 42380,
    'slug': 'cell-reprogram-gocce',
    'name': 'Cell Reprogram Gocce',
    'type': 'simple',
    'purchasable': false,
    'is_in_stock': true,
    'on_sale': false,
    'price': {'raw': 0, 'formatted': '0,00€'},
    'regular_price': {'raw': 0, 'formatted': '0,00€'},
    'short_description': '',
    'average_rating': '5.00',
    'images': <JsonMap>[],
  },
  {
    'id': 9001,
    'slug': 'sale-formula',
    'name': 'Sale Formula',
    'type': 'simple',
    'purchasable': true,
    'is_in_stock': true,
    'on_sale': true,
    'price': {'raw': 25.0, 'formatted': '25,00€'},
    'regular_price': {'raw': 35.0, 'formatted': '35,00€'},
    'short_description': '',
    'average_rating': '4.00',
    'images': <JsonMap>[],
  },
  {
    'id': 9002,
    'slug': 'var-product',
    'name': 'Variable Pack',
    'type': 'variable',
    'purchasable': true,
    'is_in_stock': true,
    'on_sale': false,
    'price': {'raw': 50.0, 'formatted': '50,00€'},
    'regular_price': {'raw': 50.0, 'formatted': '50,00€'},
    'short_description': '',
    'average_rating': '0',
    'images': <JsonMap>[],
  },
  {
    'id': 9003,
    'slug': 'sold-out-item',
    'name': 'Sold Out Item',
    'type': 'simple',
    'purchasable': true,
    'is_in_stock': false,
    'on_sale': false,
    'price': {'raw': 40.0, 'formatted': '40,00€'},
    'regular_price': {'raw': 40.0, 'formatted': '40,00€'},
    'short_description': '',
    'average_rating': '0',
    'images': <JsonMap>[],
  },
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('HomeScreen displays only Novacell Shop products and hides non-product sections', (
    tester,
  ) async {
    late _RecordedCatalogRepository repo;
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          homepageProvider.overrideWith(
            (ref) async => {
              'announcement_bar': {'enabled': true, 'text': 'Promo'},
              'hero': {
                'headline': 'Welcome to Novacell',
                'subheadline': 'Trusted cellular nutrition',
                'cta_primary_label': 'Shop Now',
              },
              'featured_categories': [
                {'label': 'CellFood', 'slug': 'cellfood'},
              ],
            },
          ),
          catalogRepositoryProvider.overrideWith((ref) {
            repo = _RecordedCatalogRepository(ref, pages: {1: _sampleProducts});
            return repo;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Novacell'), findsNothing);
    expect(find.text('Trusted cellular nutrition'), findsNothing);
    expect(find.text('Shop Now'), findsNothing);
    expect(find.text('Best Sellers'), findsNothing);
    expect(find.text('New Arrivals'), findsNothing);
    expect(find.text('CellFood'), findsNothing);

    expect(find.text('Sort by Default'), findsOneWidget);
    expect(find.text('Cell Reprogram'), findsOneWidget);
    expect(find.text('32,90€'), findsOneWidget);
    expect(find.text('Cell Reprogram Gocce'), findsOneWidget);
    expect(find.text('0,00€'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Select options'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sale Formula'), findsOneWidget);
    expect(find.text('Sale'), findsOneWidget);
    expect(find.text('35,00€'), findsOneWidget);
    expect(find.text('25,00€'), findsOneWidget);
    expect(find.text('Variable Pack'), findsOneWidget);
    expect(find.text('Select options'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sold Out Item'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sold Out Item'), findsOneWidget);
    expect(find.text('OUT OF STOCK'), findsOneWidget);
    expect(repo.calls.first.perPage, 20);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen supports sorting, order toggle, and Grid/List view toggle', (
    tester,
  ) async {
    late _RecordedCatalogRepository repo;
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          catalogRepositoryProvider.overrideWith((ref) {
            repo = _RecordedCatalogRepository(
              ref,
              pages: {1: _sampleProducts.take(2).toList()},
            );
            return repo;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(repo.calls.length, 1);
    expect(repo.calls.last.orderby, isNull);
    expect(repo.calls.last.order, isNull);

    // Switch sort to Name
    await tester.tap(find.text('Sort by Default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort by Name'));
    await tester.pumpAndSettle();

    expect(repo.calls.length, 2);
    expect(repo.calls.last.orderby, 'title');
    expect(repo.calls.last.order, 'asc');
    expect(find.text('Sort by Name'), findsOneWidget);

    // Toggle direction asc -> desc
    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pumpAndSettle();

    expect(repo.calls.length, 3);
    expect(repo.calls.last.orderby, 'title');
    expect(repo.calls.last.order, 'desc');
    expect(find.byIcon(Icons.arrow_downward), findsOneWidget);

    // Switch Grid -> List view (list view renders short_description excerpt)
    expect(find.text('Cellular reprogramming supplement'), findsNothing);
    await tester.tap(find.byIcon(Icons.view_list));
    await tester.pumpAndSettle();
    expect(find.text('Cellular reprogramming supplement'), findsOneWidget);

    // Switch back to Grid view
    await tester.tap(find.byIcon(Icons.grid_view));
    await tester.pumpAndSettle();
    expect(find.text('Cellular reprogramming supplement'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen quick Add to cart and Details navigation work', (
    tester,
  ) async {
    final fakeCart = _FakeCartNotifier();
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          isLoggedInProvider.overrideWithValue(true),
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          cartProvider.overrideWith(() => fakeCart),
          catalogRepositoryProvider.overrideWith(
            (ref) => _RecordedCatalogRepository(
              ref,
              pages: {1: [_sampleProducts.first]},
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Add to cart'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();

    expect(fakeCart.added, hasLength(1));
    expect(fakeCart.added.first.productId, 3395);
    expect(fakeCart.added.first.quantity, 1);
    expect(find.text('Added to cart'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('PDP:cell-reprogram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen Add to cart requires login when guest and adds after login', (
    tester,
  ) async {
    final fakeCart = _FakeCartNotifier();
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          cartProvider.overrideWith(() => fakeCart),
          catalogRepositoryProvider.overrideWith(
            (ref) => _RecordedCatalogRepository(
              ref,
              pages: {1: [_sampleProducts.first]},
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Add to cart'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();

    expect(fakeCart.added, isEmpty);
    expect(find.text('COMPLETE_LOGIN'), findsOneWidget);

    await tester.tap(find.text('COMPLETE_LOGIN'));
    await tester.pumpAndSettle();

    expect(fakeCart.added, hasLength(1));
    expect(fakeCart.added.first.productId, 3395);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen fits narrow screen with large text in Arabic RTL and wide desktop grid', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 640);

    await tester.pumpWidget(
      _wrapHome(
        locale: const Locale('ar'),
        textScale: 2.0,
        overrides: [
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          catalogRepositoryProvider.overrideWith(
            (ref) => _RecordedCatalogRepository(
              ref,
              pages: {1: _sampleProducts.take(2).toList()},
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cell Reprogram'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Cell Reprogram'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Also test wide desktop 4-column Shop grid layout
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.text('Cell Reprogram'), findsOneWidget);
    expect(find.text('Cell Reprogram Gocce'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen shows empty state when products module is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          bootstrapProvider.overrideWith(
            () => _FakeBootstrapNotifier(productsEnabled: false),
          ),
          catalogRepositoryProvider.overrideWith(
            (ref) => _RecordedCatalogRepository(ref, pages: {1: _sampleProducts}),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No products are available right now.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen displays error view and retries catalog load', (
    tester,
  ) async {
    late _RecordedCatalogRepository repo;
    await tester.pumpWidget(
      _wrapHome(
        overrides: [
          bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
          catalogRepositoryProvider.overrideWith((ref) {
            repo = _RecordedCatalogRepository(
              ref,
              pages: {1: [_sampleProducts.first]},
              shouldFail: true,
            );
            return repo;
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);

    repo.shouldFail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cell Reprogram'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Cell Reprogram'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeScreen renders localized Shop labels and sort options in en, it, and de', (
    tester,
  ) async {
    addTearDown(() => tester.view.resetPhysicalSize());
    addTearDown(() => tester.view.resetDevicePixelRatio());
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(360, 740);

    final cases = [
      (
        locale: const Locale('en'),
        sortDefault: 'Sort by Default',
        sortChoices: const [
          'Sort by Name',
          'Sort by Price',
          'Sort by Date',
          'Sort by Popularity',
          'Sort by Rating',
        ],
        addToCart: 'Add to cart',
        selectOptions: 'Select options',
        details: 'Details',
        sale: 'Sale',
        outOfStock: 'OUT OF STOCK',
      ),
      (
        locale: const Locale('it'),
        sortDefault: 'Ordina per Predefinito',
        sortChoices: const [
          'Ordina per Nome',
          'Ordina per Prezzo',
          'Ordina per Data',
          'Ordina per Popolarità',
          'Ordina per Valutazione',
        ],
        addToCart: 'Aggiungi al carrello',
        selectOptions: 'Scegli opzioni',
        details: 'Dettagli',
        sale: 'Offerta',
        outOfStock: 'ESAURITO',
      ),
      (
        locale: const Locale('de'),
        sortDefault: 'Sortieren nach Standard',
        sortChoices: const [
          'Sortieren nach Name',
          'Sortieren nach Preis',
          'Sortieren nach Datum',
          'Sortieren nach Beliebtheit',
          'Sortieren nach Bewertung',
        ],
        addToCart: 'In den Warenkorb',
        selectOptions: 'Optionen wählen',
        details: 'Details',
        sale: 'Angebot',
        outOfStock: 'NICHT AUF LAGER',
      ),
    ];

    for (final c in cases) {
      await tester.pumpWidget(
        _wrapHome(
          key: ValueKey('locale_${c.locale.languageCode}'),
          locale: c.locale,
          overrides: [
            bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
            catalogRepositoryProvider.overrideWith(
              (ref) => _RecordedCatalogRepository(ref, pages: {1: _sampleProducts}),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(c.sortDefault), findsOneWidget);
      expect(find.text(c.addToCart), findsWidgets);
      expect(find.text(c.details), findsWidgets);

      await tester.tap(find.text(c.sortDefault));
      await tester.pumpAndSettle();
      for (final choice in c.sortChoices) {
        expect(find.text(choice), findsOneWidget);
      }
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Sale Formula'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(c.sale), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Variable Pack'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(c.selectOptions), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Sold Out Item'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(c.outOfStock), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('HomeScreen localizes offline StoreFuseApiException in en, it, and de', (
    tester,
  ) async {
    for (final entry in const [
      (
        Locale('en'),
        'You appear to be offline. Check your connection and try again.',
        'Try again',
      ),
      (
        Locale('it'),
        'Sembri essere offline. Controlla la connessione e riprova.',
        'Riprova',
      ),
      (
        Locale('de'),
        'Du scheinst offline zu sein. Prüfe deine Verbindung und versuche es erneut.',
        'Erneut versuchen',
      ),
    ]) {
      await tester.pumpWidget(
        _wrapHome(
          key: ValueKey('err_${entry.$1.languageCode}'),
          locale: entry.$1,
          overrides: [
            bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
            catalogRepositoryProvider.overrideWith(
              (ref) => _ApiErrorCatalogRepository(
                ref,
                StoreFuseApiException(message: 'Offline', isOffline: true),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
      expect(find.text(entry.$3), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('HomeScreen decodes HTML entities and reloads when language changes between en, it, and de', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
        bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
        languageProvider.overrideWith(_MultiLangController.new),
        catalogRepositoryProvider.overrideWith(
          (ref) => _LocalizedCatalogRepository(ref),
        ),
      ],
    );
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            locale: ref.watch(languageProvider).interfaceLocale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sort by Default'), findsOneWidget);
    expect(find.text('Cell Reprogram Drops'), findsOneWidget);

    await container.read(languageProvider.notifier).select('it');
    await tester.pumpAndSettle();
    expect(find.text('Ordina per Predefinito'), findsOneWidget);
    expect(find.text("Età dell’integrità cellulare"), findsOneWidget);

    await container.read(languageProvider.notifier).select('de');
    await tester.pumpAndSettle();
    expect(find.text('Sortieren nach Standard'), findsOneWidget);
    expect(find.text('Zellintegritätsalter – Tropfen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'HomeScreen shows brief Novacell Biotech intro in en, it, de, and ar and links to About Us',
    (tester) async {
      final origSize = tester.view.physicalSize;
      final origDpr = tester.view.devicePixelRatio;
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.physicalSize = origSize;
        tester.view.devicePixelRatio = origDpr;
      });

      for (final entry in const [
        (Locale('en'), 'About Us', 'integrative treatments in oncology'),
        (Locale('it'), 'Chi siamo', 'trattamenti integrativi'),
        (Locale('de'), 'Über uns', 'integrative Behandlungen'),
        (Locale('ar'), 'من نحن', 'العلاجات التكاملية'),
      ]) {
        await tester.pumpWidget(
          _wrapHome(
            key: ValueKey('intro_${entry.$1.languageCode}'),
            locale: entry.$1,
            textScale: entry.$1.languageCode == 'ar' ? 1.5 : 1.0,
            overrides: [
              bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
              cartProvider.overrideWith(_FakeCartNotifier.new),
              catalogRepositoryProvider.overrideWith(
                (ref) => _RecordedCatalogRepository(
                  ref,
                  pages: {1: _sampleProducts.take(1).toList()},
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Novacell Biotech Company Srl'), findsOneWidget);
        expect(find.textContaining(entry.$3), findsOneWidget);
        expect(find.text(entry.$2), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Verify English intro still supports ordering products directly and navigating to About Us.
      final cart = _FakeCartNotifier();
      await tester.pumpWidget(
        _wrapHome(
          key: const ValueKey('intro_actions'),
          overrides: [
            isLoggedInProvider.overrideWithValue(true),
            bootstrapProvider.overrideWith(() => _FakeBootstrapNotifier()),
            cartProvider.overrideWith(() => cart),
            catalogRepositoryProvider.overrideWith(
              (ref) => _RecordedCatalogRepository(
                ref,
                pages: {1: _sampleProducts.take(1).toList()},
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Add to cart'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to cart'));
      await tester.pumpAndSettle();
      expect(cart.added.single.productId, 3395);

      await tester.scrollUntilVisible(
        find.text('About Us'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('About Us'));
      await tester.pumpAndSettle();
      expect(find.text('ABOUT_US_ROUTE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MainShell shows Contatti in place of Cerca in bottom nav and keeps Cerca in drawer',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) =>
                MainShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/products',
                    builder: (_, _) => const Scaffold(body: Text('Products')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/search',
                    builder: (_, _) => const Scaffold(body: Text('Search')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/cart',
                    builder: (_, _) => const Scaffold(body: Text('Cart')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/account',
                    builder: (_, _) => const Scaffold(body: Text('Account')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/contact',
                    builder: (_, _) => const Scaffold(body: Text('Contact')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            navigationProvider.overrideWith(
              (ref) async => {
                'main': [
                  {'label': 'Home', 'href': '/home'},
                  {'label': 'Prodotti', 'href': '/products'},
                ],
              },
            ),
            bootstrapProvider.overrideWith(
              () => _FakeBootstrapNotifier(includeShopTab: true),
            ),
            catalogRepositoryProvider.overrideWith(
              (ref) => _RecordedCatalogRepository(
                ref,
                pages: {1: _sampleProducts.take(1).toList()},
              ),
            ),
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

      final navBar = find.byType(NavigationBar);
      expect(navBar, findsOneWidget);
      expect(
        find.descendant(of: navBar, matching: find.text('Negozio')),
        findsNothing,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Cerca')),
        findsNothing,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Home')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Contatti')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Carrello')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: navBar, matching: find.text('Account')),
        findsOneWidget,
      );

      // Verify tapping Contatti switches to Contact branch.
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Contatti')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Contact'), findsOneWidget);

      // Return to Home and verify Cerca is available inside the drawer menu.
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('Home')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(Drawer), matching: find.text('Cerca')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class _ApiErrorCatalogRepository extends CatalogRepository {
  _ApiErrorCatalogRepository(super.ref, this.error);

  final StoreFuseApiException error;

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
    throw error;
  }
}

class _MultiLangController extends LanguageController {
  @override
  LanguageState build() {
    return const LanguageState(
      available: StoreLanguages(
        enabled: true,
        defaultCode: 'en',
        items: [
          StoreLanguage(code: 'en', locale: 'en-US', name: 'English', rtl: false),
          StoreLanguage(code: 'it', locale: 'it-IT', name: 'Italiano', rtl: false),
          StoreLanguage(code: 'de', locale: 'de-DE', name: 'Deutsch', rtl: false),
        ],
        routes: {'products', 'settings'},
      ),
      code: 'en',
      revision: 0,
    );
  }
}

class _LocalizedCatalogRepository extends CatalogRepository {
  _LocalizedCatalogRepository(super.ref);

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
    final code = ref.read(languageProvider).code ?? 'en';
    final name = switch (code) {
      'it' => 'Et&agrave; dell&#8217;integrit&agrave; cellulare',
      'de' => 'Zellintegrit&auml;tsalter &ndash; Tropfen',
      _ => 'Cell Reprogram Drops',
    };
    return PaginatedResult<JsonMap>(
      items: [
        {
          'id': 1,
          'slug': 'item-$code',
          'name': name,
          'type': 'simple',
          'purchasable': true,
          'is_in_stock': true,
          'price': {'raw': 39.1, 'formatted': '39,10&euro;'},
          'images': <JsonMap>[],
        },
      ],
      meta: const ListMeta(page: 1, perPage: 20, total: 1, totalPages: 1),
    );
  }
}
