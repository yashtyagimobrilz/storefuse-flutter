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

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => handler(options);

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
}
