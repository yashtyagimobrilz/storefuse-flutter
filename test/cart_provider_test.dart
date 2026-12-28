import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:storefuse_app/config/env.dart';
import 'package:storefuse_app/core/api/api_exception.dart';
import 'package:storefuse_app/core/api/storefuse_client.dart';
import 'package:storefuse_app/core/cache/memory_cache.dart';
import 'package:storefuse_app/core/models/json_helpers.dart';
import 'package:storefuse_app/core/providers/providers.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
import 'package:storefuse_app/features/auth/auth_session_provider.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/cart/cart_provider.dart';
import 'package:storefuse_app/features/cart/cart_screen.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/l10n/app_localizations.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.handler);

  final FutureOr<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => await handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonReply(Map<String, dynamic> body, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

class _StaticBootstrapNotifier extends BootstrapNotifier {
  _StaticBootstrapNotifier(this._cartData);

  final JsonMap _cartData;

  @override
  Future<BootstrapState> build() async => BootstrapState(
    loading: false,
    cartData: _cartData,
    modules: const {'cart': true, 'account': true, 'products': true},
    settingsData: const {
      'site': {'name': 'Novacell'},
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('CartState itemCount parses envelope fields', () {
    const state = CartState(data: {'item_count': 3});
    expect(state.itemCount, 3);
  });

  test('CartState itemCount sums line quantities even when backend item_count is 1', () {
    const state = CartState(
      data: {
        'item_count': 1,
        'items': [
          {'key': 'line-a', 'product_id': 14546, 'quantity': 2},
          {'key': 'line-b', 'product_id': 12015, 'quantity': 3},
        ],
      },
    );
    expect(state.itemCount, 5);
  });

  test('CartState itemCount defaults to zero', () {
    expect(const CartState().itemCount, 0);
  });

  test('CartNotifier.addProduct increments existing product via cart/update', () async {
    final calls = <({String method, String path, Map<String, dynamic> data})>[];
    final items = <int, Map<String, dynamic>>{};

    Map<String, dynamic> cartPayload({int? reportedItemCount}) => {
      'data': {
        'items': items.values.toList(),
        'item_count': reportedItemCount ??
            items.values.fold<int>(0, (sum, item) => sum + (item['quantity'] as int)),
      },
    };

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        final body = options.data is Map
            ? Map<String, dynamic>.from(options.data as Map)
            : <String, dynamic>{};
        calls.add((method: options.method, path: options.path, data: body));

        if (options.path.endsWith('/cart/add')) {
          final id = body['product_id'] as int;
          final qty = body['quantity'] as int;
          // Emulate server /cart/add overwriting quantity instead of summing.
          items[id] = {
            'key': 'k-$id',
            'product_id': id,
            'variation_id': body['variation_id'] ?? 0,
            'quantity': qty,
          };
          return _jsonReply(cartPayload(reportedItemCount: 1));
        }
        if (options.path.endsWith('/cart/update')) {
          final key = body['key'] as String;
          final qty = body['quantity'] as int;
          final entry = items.entries.firstWhere((e) => e.value['key'] == key);
          items[entry.key] = {
            ...entry.value,
            'quantity': qty,
          };
          return _jsonReply(cartPayload(reportedItemCount: items.length));
        }
        return _jsonReply(cartPayload());
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wcNonce = 'wc-1',
      cache: MemoryCache(),
      dio: dio,
    );

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWith((ref) async => client),
        isLoggedInProvider.overrideWithValue(true),
        bootstrapProvider.overrideWith(
          () => _StaticBootstrapNotifier({'items': [], 'item_count': 0}),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);

    // 1st add of product 14546 uses /cart/add
    await container.read(cartProvider.notifier).addProduct(productId: 14546);
    expect(container.read(cartCountProvider), 1);

    // 2nd add of same product 14546 increments to 2 via /cart/update
    await container.read(cartProvider.notifier).addProduct(productId: 14546);
    expect(container.read(cartCountProvider), 2);

    // Adding 2 more of product 14546 increments to 4 via /cart/update
    await container
        .read(cartProvider.notifier)
        .addProduct(productId: 14546, quantity: 2);
    expect(container.read(cartCountProvider), 4);

    // Adding different product 12015 uses /cart/add and sums all pieces to 5
    await container.read(cartProvider.notifier).addProduct(productId: 12015);
    expect(container.read(cartCountProvider), 5);

    expect(calls.map((c) => '${c.method} ${c.path}').toList(), [
      'POST /cart/add',
      'PUT /cart/update',
      'PUT /cart/update',
      'POST /cart/add',
    ]);
    expect(calls[1].data['quantity'], 2);
    expect(calls[2].data['quantity'], 4);
  });

  testWidgets('CartScreen displays piece count and updates it on quantity increment', (
    tester,
  ) async {
    var qty = 2;
    Map<String, dynamic> buildCartData({int reportedItemCount = 1}) => {
      'items': [
        {
          'key': 'k-14546',
          'product_id': 14546,
          'variation_id': 0,
          'name': 'Royal Cells Radiance',
          'quantity': qty,
          'price': {'raw': 110, 'formatted': '110,00€'},
        },
      ],
      'totals': {
        'subtotal': {'raw': 110 * qty, 'formatted': '${110 * qty},00€'},
        'total': {'raw': 110 * qty, 'formatted': '${110 * qty},00€'},
      },
      'item_count': reportedItemCount,
    };

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path.endsWith('/cart/update')) {
          final body = Map<String, dynamic>.from(options.data as Map);
          qty = body['quantity'] as int;
          return _jsonReply({'data': buildCartData(reportedItemCount: 1)});
        }
        return _jsonReply({'data': buildCartData()});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wcNonce = 'wc-1',
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/cart',
      routes: [
        GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          isLoggedInProvider.overrideWithValue(true),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(buildCartData()),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Items'), findsOneWidget);
    expect(find.text('2 pieces'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
    expect(find.text('3 pieces'), findsOneWidget);

    // Typing a quantity directly (e.g., 30) and pressing Done updates the line.
    final qtyField = find.byKey(const ValueKey('cart_qty_input_k-14546'));
    await tester.enterText(qtyField, '30');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(qty, 30);
    expect(find.text('30'), findsOneWidget);
    expect(find.text('30 pieces'), findsOneWidget);

    // Typing a quantity and unfocusing (tapping away) also commits the update.
    await tester.enterText(qtyField, '12');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(qty, 12);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('12 pieces'), findsOneWidget);

    // Clearing the field and unfocusing restores the current quantity safely.
    await tester.enterText(qtyField, '');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    expect(qty, 12);
    expect(find.text('12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'CartScreen keeps focused quantity input visible above keyboard and supports quick presets & Apply bar',
    (tester) async {
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());
      addTearDown(() => tester.view.resetViewInsets());
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(390, 800);

      final quantities = {'k-1': 1, 'k-2': 2, 'k-3': 1};
      Map<String, dynamic> buildCartData() => {
        'items': [
          for (final entry in quantities.entries)
            {
              'key': entry.key,
              'product_id': int.parse(entry.key.split('-').last),
              'variation_id': 0,
              'name': 'Product ${entry.key}',
              'quantity': entry.value,
              'price': {'raw': 50, 'formatted': '50,00€'},
            },
        ],
        'totals': {
          'subtotal': {'raw': 200, 'formatted': '200,00€'},
          'total': {'raw': 200, 'formatted': '200,00€'},
        },
        'item_count': quantities.values.fold<int>(0, (a, b) => a + b),
      };

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) {
          if (options.path.endsWith('/cart/update')) {
            final body = Map<String, dynamic>.from(options.data as Map);
            quantities[body['key'] as String] = body['quantity'] as int;
          }
          return _jsonReply({'data': buildCartData()});
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()..wcNonce = 'wc-1',
        cache: MemoryCache(),
        dio: dio,
      );

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWith((ref) async => client),
            isLoggedInProvider.overrideWithValue(true),
            navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
            bootstrapProvider.overrideWith(
              () => _StaticBootstrapNotifier(buildCartData()),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Focus the 3rd item's quantity field while simulating a 320px soft keyboard.
      final thirdQtyField = find.byKey(const ValueKey('cart_qty_input_k-3'));
      await tester.tap(thirdQtyField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('quantity_keyboard_bar')),
        findsOneWidget,
      );
      // Verify the focused input rect is fully above the 320px keyboard (top <= 480).
      final inputRect = tester.getRect(thirdQtyField);
      expect(inputRect.bottom, lessThanOrEqualTo(480));
      expect(tester.takeException(), isNull);

      // Tapping quick preset "5" immediately sets quantity to 5 and closes the bar.
      await tester.tap(find.byKey(const ValueKey('qty_preset_5')));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(quantities['k-3'], 5);
      expect(find.byKey(const ValueKey('quantity_keyboard_bar')), findsNothing);

      // Entering a high quantity (e.g. 125) and tapping the Apply button commits it.
      await tester.tap(thirdQtyField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      await tester.enterText(thirdQtyField, '125');
      await tester.tap(find.byKey(const ValueKey('qty_keyboard_apply_button')));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(quantities['k-3'], 125);
      expect(find.text('125'), findsOneWidget);

      // Quick-select dropdown menu works without opening the keyboard.
      final firstMenu = find.descendant(
        of: find.byKey(const ValueKey('qty_ctrl_k-1')),
        matching: find.byIcon(Icons.keyboard_arrow_down),
      );
      await tester.scrollUntilVisible(
        firstMenu,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(firstMenu);
      await tester.pumpAndSettle();
      await tester.tap(firstMenu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('10').last);
      await tester.pumpAndSettle();

      expect(quantities['k-1'], 10);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'CartNotifier requires login and rejects mutations while logged out',
    () async {
      final container = ProviderContainer(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier({
              'items': [
                {'key': 'k-1', 'product_id': 1, 'quantity': 2},
              ],
              'item_count': 2,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bootstrapProvider.future);

      expect(container.read(cartCountProvider), 0);
      expect(container.read(cartProvider).data, isNull);
      await expectLater(
        container.read(cartProvider.notifier).addProduct(productId: 1),
        throwsA(
          isA<StoreFuseApiException>().having(
            (e) => e.code,
            'code',
            'auth_required',
          ),
        ),
      );
      await expectLater(
        container.read(cartProvider.notifier).updateLine(key: 'k-1', quantity: 3),
        throwsA(isA<StoreFuseApiException>()),
      );
      await expectLater(
        container.read(cartProvider.notifier).removeLine('k-1'),
        throwsA(isA<StoreFuseApiException>()),
      );
      await expectLater(
        container.read(cartProvider.notifier).applyCoupon('SAVE10'),
        throwsA(isA<StoreFuseApiException>()),
      );
    },
  );

  testWidgets('CartScreen shows mandatory auth gate when logged out', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/cart',
      routes: [
        GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
        GoRoute(
          path: '/auth/login',
          builder: (_, _) => const Scaffold(body: Text('LOGIN_ROUTE')),
        ),
        GoRoute(
          path: '/auth/register',
          builder: (_, _) => const Scaffold(body: Text('REGISTER_ROUTE')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          authSessionProvider.overrideWith((ref) async => {'logged_in': false}),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier({'items': [], 'item_count': 0}),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in required'), findsOneWidget);
    expect(
      find.text(
        'Please sign in or create an account to use your cart and buy products.',
      ),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('LOGIN_ROUTE'), findsOneWidget);
  });

  test(
    'CartNotifier falls back to WC Store API when StoreFuse /cart/add silently drops a different product',
    () async {
      final items = <Map<String, dynamic>>[
        {
          'key': 'k-59035',
          'product_id': 59035,
          'variation_id': 0,
          'name': 'Riprogrammazione cellulare',
          'quantity': 1,
        },
      ];
      final recorded = <({String path, Map<String, dynamic> headers})>[];

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) {
          recorded.add((
            path: options.path,
            headers: Map<String, dynamic>.from(options.headers),
          ));
          if (options.path.endsWith('/cart/add')) {
            // Simulate live StoreFuse Bridge bug: 200 OK without adding 59047.
            return _jsonReply({
              'data': {'items': List.of(items), 'item_count': items.length},
            });
          }
          if (options.path.endsWith('/wp-json/wc/store/v1/cart/add-item')) {
            final body = Map<String, dynamic>.from(options.data as Map);
            expect(options.headers['Nonce'], 'wc-1');
            expect(options.headers.containsKey('X-WP-Nonce'), isFalse);
            expect(
              options.headers.containsKey('X-StoreFuse-Cart-Token'),
              isFalse,
            );
            items.add({
              'key': 'k-${body['id']}',
              'product_id': body['id'],
              'variation_id': 0,
              'name': 'Crema notte Royal Cells Vitality',
              'quantity': body['quantity'],
            });
            return _jsonReply({'items': items}, 201);
          }
          if (options.path == '/cart') {
            return _jsonReply({
              'data': {'items': List.of(items), 'item_count': items.length},
            });
          }
          return _jsonReply({'data': <String, dynamic>{}});
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()
          ..wpNonce = 'wp-1'
          ..wcNonce = 'wc-1'
          ..cartToken = 'ct-1',
        cache: MemoryCache(),
        dio: dio,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          isLoggedInProvider.overrideWithValue(true),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier({
              'items': List.of(items),
              'item_count': 1,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bootstrapProvider.future);

      await container.read(cartProvider.notifier).addProduct(productId: 59047);

      expect(container.read(cartCountProvider), 2);
      final cartItems = asJsonList(container.read(cartProvider).data?['items']);
      expect(cartItems.map((e) => e['product_id']), [59035, 59047]);
      expect(
        recorded.any((r) => r.path.endsWith('/wp-json/wc/store/v1/cart/add-item')),
        isTrue,
      );
    },
  );

  test(
    'CartNotifier fallback recovers Store API nonce error and surfaces real WC error messages',
    () async {
      var storeAttempts = 0;
      var failWithOutOfStock = false;
      final items = <Map<String, dynamic>>[
        {
          'key': 'k-59035',
          'product_id': 59035,
          'variation_id': 0,
          'quantity': 1,
        },
      ];

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) {
          if (options.path.endsWith('/admin-ajax.php')) {
            return _jsonReply({
              'success': true,
              'data': {'nonce': 'wp-fresh', 'cart_nonce': 'wc-fresh'},
            });
          }
          if (options.path.endsWith('/cart/add')) {
            return _jsonReply({
              'data': {'items': List.of(items), 'item_count': items.length},
            });
          }
          if (options.path.endsWith('/wp-json/wc/store/v1/cart/add-item')) {
            storeAttempts++;
            if (failWithOutOfStock) {
              return _jsonReply({
                'code': 'woocommerce_rest_product_out_of_stock',
                'message': 'You cannot add &ldquo;Test&rdquo; to the cart.',
                'data': {'status': 400},
              }, 400);
            }
            if (storeAttempts == 1) {
              return _jsonReply({
                'code': 'woocommerce_rest_invalid_nonce',
                'message': 'Nonce is invalid.',
                'data': {'status': 403},
              }, 403);
            }
            expect(options.headers['Nonce'], 'wc-fresh');
            final body = Map<String, dynamic>.from(options.data as Map);
            items.add({
              'key': 'k-${body['id']}',
              'product_id': body['id'],
              'variation_id': 0,
              'quantity': 1,
            });
            return _jsonReply({'items': items}, 201);
          }
          if (options.path == '/cart') {
            return _jsonReply({
              'data': {'items': List.of(items), 'item_count': items.length},
            });
          }
          return _jsonReply({'data': <String, dynamic>{}});
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()..wcNonce = 'wc-stale',
        cache: MemoryCache(),
        dio: dio,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          isLoggedInProvider.overrideWithValue(true),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier({
              'items': List.of(items),
              'item_count': 1,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bootstrapProvider.future);

      await container.read(cartProvider.notifier).addProduct(productId: 59047);
      expect(storeAttempts, 2);
      expect(container.read(cartCountProvider), 2);

      failWithOutOfStock = true;
      await expectLater(
        container.read(cartProvider.notifier).addProduct(productId: 59043),
        throwsA(
          isA<StoreFuseApiException>()
              .having((e) => e.code, 'code', 'woocommerce_rest_product_out_of_stock')
              .having(
                (e) => e.message,
                'message',
                'You cannot add “Test” to the cart.',
              ),
        ),
      );
      expect(container.read(cartCountProvider), 2);
    },
  );

  test(
    'CartNotifier serializes concurrent addProduct calls for different products',
    () async {
      final items = <Map<String, dynamic>>[];

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) async {
          if (options.path.endsWith('/cart/add')) {
            final body = Map<String, dynamic>.from(options.data as Map);
            await Future<void>.delayed(const Duration(milliseconds: 10));
            items.add({
              'key': 'k-${body['product_id']}',
              'product_id': body['product_id'],
              'variation_id': 0,
              'quantity': body['quantity'],
            });
            return _jsonReply({
              'data': {'items': List.of(items), 'item_count': items.length},
            });
          }
          return _jsonReply({
            'data': {'items': List.of(items), 'item_count': items.length},
          });
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()..wcNonce = 'wc-1',
        cache: MemoryCache(),
        dio: dio,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          isLoggedInProvider.overrideWithValue(true),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier({'items': [], 'item_count': 0}),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bootstrapProvider.future);

      final notifier = container.read(cartProvider.notifier);
      await Future.wait([
        notifier.addProduct(productId: 59035),
        notifier.addProduct(productId: 59047),
      ]);

      expect(container.read(cartCountProvider), 2);
      final cartItems = asJsonList(container.read(cartProvider).data?['items']);
      expect(cartItems.map((e) => e['product_id']), [59035, 59047]);
    },
  );

  test(
    'CartNotifier.removeCoupon falls back to WC Store API on Bridge error or no-op and recovers invalid nonce',
    () async {
      final coupons = <Map<String, dynamic>>[
        {
          'code': 'amici-biava',
          'discount': {'raw': 39.65, 'formatted': '39,65€'},
        },
        {
          'code': 'SAVE10',
          'discount': {'raw': 10.0, 'formatted': '10,00€'},
        },
      ];
      var storeAttempts = 0;
      final recorded = <({String method, String path, Map<String, dynamic> headers})>[];

      Map<String, dynamic> cartPayload() => {
        'items': [
          {'key': 'k-1', 'product_id': 59047, 'quantity': 3},
        ],
        'coupons': List.of(coupons),
        'item_count': 3,
      };

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) {
          recorded.add((
            method: options.method,
            path: options.path,
            headers: Map<String, dynamic>.from(options.headers),
          ));
          if (options.path.endsWith('/admin-ajax.php')) {
            return _jsonReply({
              'success': true,
              'data': {'nonce': 'wp-fresh', 'cart_nonce': 'wc-fresh'},
            });
          }
          if (options.path.endsWith('/cart/coupon') &&
              options.method == 'DELETE') {
            final body = Map<String, dynamic>.from(options.data as Map);
            if (body['code'] == 'amici-biava') {
              // Simulate live StoreFuse Bridge 1.1.0 validation_error bug.
              return _jsonReply({
                'schema': 'storefuse.error.v1',
                'api_version': '1.1.0',
                'error': {
                  'code': 'validation_error',
                  'message': 'This coupon is not applied to your cart.',
                  'status': 400,
                },
              }, 400);
            }
            // Simulate silent 200 no-op from Bridge for SAVE10.
            return _jsonReply({'data': cartPayload()});
          }
          if (options.path.endsWith('/wp-json/wc/store/v1/cart/remove-coupon')) {
            storeAttempts++;
            expect(options.headers.containsKey('X-WP-Nonce'), isFalse);
            expect(
              options.headers.containsKey('X-StoreFuse-Cart-Token'),
              isFalse,
            );
            if (storeAttempts == 1) {
              return _jsonReply({
                'code': 'woocommerce_rest_invalid_nonce',
                'message': 'Nonce is invalid.',
                'data': {'status': 403},
              }, 403);
            }
            expect(options.headers['Nonce'], 'wc-fresh');
            final body = Map<String, dynamic>.from(options.data as Map);
            final code = body['code'] as String;
            coupons.removeWhere((c) => c['code'] == code);
            return _jsonReply({'coupons': List.of(coupons)});
          }
          if (options.path == '/cart') {
            return _jsonReply({'data': cartPayload()});
          }
          return _jsonReply({'data': cartPayload()});
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()
          ..wpNonce = 'wp-1'
          ..wcNonce = 'wc-stale'
          ..cartToken = 'ct-1',
        cache: MemoryCache(),
        dio: dio,
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          isLoggedInProvider.overrideWithValue(true),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(cartPayload()),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(bootstrapProvider.future);

      await container.read(cartProvider.notifier).removeCoupon('amici-biava');
      expect(storeAttempts, 2);
      expect(
        asJsonList(container.read(cartProvider).data?['coupons'])
            .map((c) => c['code'])
            .toList(),
        ['SAVE10'],
      );

      await container.read(cartProvider.notifier).removeCoupon('SAVE10');
      expect(storeAttempts, 3);
      expect(
        asJsonList(container.read(cartProvider).data?['coupons']),
        isEmpty,
      );
      expect(
        recorded.any(
          (r) => r.path.endsWith('/wp-json/wc/store/v1/cart/remove-coupon'),
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'CartScreen removes applied coupon via chip close, clears input on apply, and removes product via x button',
    (tester) async {
      final items = <Map<String, dynamic>>[
        {
          'key': 'k-1',
          'product_id': 59035,
          'variation_id': 0,
          'name': 'Riprogrammazione cellulare',
          'quantity': 3,
          'price': {'raw': 50, 'formatted': '50,00€'},
        },
        {
          'key': 'k-2',
          'product_id': 59047,
          'variation_id': 0,
          'name': 'Crema notte Royal Cells Vitality',
          'quantity': 2,
          'price': {'raw': 60, 'formatted': '60,00€'},
        },
      ];
      final coupons = <Map<String, dynamic>>[
        {
          'code': 'amici-biava',
          'discount': {'raw': 39.65, 'formatted': '39,65€'},
        },
      ];
      final removedKeys = <String>[];

      Map<String, dynamic> buildCartData() {
        final subtotal = items.fold<double>(
          0,
          (sum, item) =>
              sum +
              ((item['price']['raw'] as num).toDouble() *
                  (item['quantity'] as int)),
        );
        final discount = coupons.fold<double>(
          0,
          (sum, c) => sum + ((c['discount']['raw'] as num).toDouble()),
        );
        final total = (subtotal - discount).clamp(0, double.infinity);
        return {
          'items': List.of(items),
          'coupons': List.of(coupons),
          'totals': {
            'subtotal': {
              'raw': subtotal,
              'formatted': '${subtotal.toStringAsFixed(2)}€',
            },
            'discount': {
              'raw': discount,
              'formatted': '${discount.toStringAsFixed(2)}€',
            },
            'total': {
              'raw': total,
              'formatted': '${total.toStringAsFixed(2)}€',
            },
          },
          'item_count': items.fold<int>(
            0,
            (sum, item) => sum + (item['quantity'] as int),
          ),
        };
      }

      final dio = Dio()
        ..httpClientAdapter = _FakeHttpAdapter((options) {
          if (options.path.endsWith('/cart/coupon') &&
              options.method == 'DELETE') {
            return _jsonReply({
              'schema': 'storefuse.error.v1',
              'api_version': '1.1.0',
              'error': {
                'code': 'validation_error',
                'message': 'This coupon is not applied to your cart.',
                'status': 400,
              },
            }, 400);
          }
          if (options.path.endsWith('/wp-json/wc/store/v1/cart/remove-coupon')) {
            final body = Map<String, dynamic>.from(options.data as Map);
            coupons.removeWhere((c) => c['code'] == body['code']);
            return _jsonReply({'coupons': List.of(coupons)});
          }
          if (options.path.endsWith('/cart/coupon') &&
              options.method == 'POST') {
            final body = Map<String, dynamic>.from(options.data as Map);
            coupons.add({
              'code': body['code'],
              'discount': {'raw': 15, 'formatted': '15,00€'},
            });
            return _jsonReply({'data': buildCartData()});
          }
          if (options.path.endsWith('/cart/remove') &&
              options.method == 'DELETE') {
            final body = Map<String, dynamic>.from(options.data as Map);
            final key = body['key'] as String;
            removedKeys.add(key);
            items.removeWhere((item) => item['key'] == key);
            return _jsonReply({'data': buildCartData()});
          }
          return _jsonReply({'data': buildCartData()});
        });

      final client = StoreFuseApiClient(
        env: AppEnv.fromDartDefines(),
        nonces: NonceStore()..wcNonce = 'wc-1',
        cache: MemoryCache(),
        dio: dio,
      );

      final router = GoRouter(
        initialLocation: '/cart',
        routes: [
          GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWith((ref) async => client),
            isLoggedInProvider.overrideWithValue(true),
            navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
            bootstrapProvider.overrideWith(
              () => _StaticBootstrapNotifier(buildCartData()),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 pieces'), findsOneWidget);
      final chipFinder = find.byKey(const ValueKey('coupon_chip_amici-biava'));
      await tester.scrollUntilVisible(
        chipFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(chipFinder, findsOneWidget);
      expect(find.text('Discount'), findsOneWidget);

      // Tap the x delete icon on the applied coupon chip.
      final chipDeleteFinder = find.descendant(
        of: chipFinder,
        matching: find.byIcon(Icons.clear),
      );
      await tester.tap(chipDeleteFinder);
      await tester.pumpAndSettle();

      expect(chipFinder, findsNothing);
      expect(find.text('Discount'), findsNothing);

      // Apply a replacement coupon and verify the text field clears on success.
      final couponField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Coupon code',
      );
      await tester.enterText(couponField, 'SAVE15');
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('coupon_chip_SAVE15')),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(couponField).controller?.text,
        isEmpty,
      );

      // Scroll back up and tap the x remove button on the 3-qty product.
      final removeFirstFinder = find.byKey(const ValueKey('cart_remove_k-1'));
      await tester.scrollUntilVisible(
        removeFirstFinder,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(removeFirstFinder);
      await tester.pumpAndSettle();

      expect(removedKeys, ['k-1']);
      expect(find.text('Riprogrammazione cellulare'), findsNothing);
      expect(find.text('Crema notte Royal Cells Vitality'), findsOneWidget);
      expect(find.text('2 pieces'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
