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
import 'package:storefuse_app/core/models/json_helpers.dart';
import 'package:storefuse_app/core/providers/providers.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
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
}
