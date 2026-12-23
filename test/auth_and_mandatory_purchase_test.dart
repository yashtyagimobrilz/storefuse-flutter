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
import 'package:storefuse_app/core/models/address.dart';
import 'package:storefuse_app/core/models/codice_fiscale.dart';
import 'package:storefuse_app/core/models/json_helpers.dart';
import 'package:storefuse_app/core/providers/providers.dart';
import 'package:storefuse_app/core/session/nonce_store.dart';
import 'package:storefuse_app/features/account/addresses_screen.dart';
import 'package:storefuse_app/features/auth/auth_repository.dart';
import 'package:storefuse_app/features/auth/auth_session_provider.dart';
import 'package:storefuse_app/features/auth/forgot_password_screen.dart';
import 'package:storefuse_app/features/auth/login_screen.dart';
import 'package:storefuse_app/features/auth/register_screen.dart';
import 'package:storefuse_app/features/auth/reset_password_screen.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/cart/cart_provider.dart';
import 'package:storefuse_app/features/catalog/catalog_repository.dart';
import 'package:storefuse_app/features/catalog/product_detail_screen.dart';
import 'package:storefuse_app/features/catalog/storefront_providers.dart';
import 'package:storefuse_app/features/checkout/checkout_screen.dart';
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
  _StaticBootstrapNotifier({this.headlessCheckout = false});

  final bool headlessCheckout;

  @override
  Future<BootstrapState> build() async => BootstrapState(
    loading: false,
    headlessCheckout: headlessCheckout,
    modules: const {
      'cart': true,
      'account': true,
      'products': true,
      'checkout': true,
      'wishlist': true,
      'reviews': false,
    },
    statusData: {
      'status': 'ok',
      'features': {
        'registration': true,
        'headless_checkout': headlessCheckout,
      },
    },
    settingsData: const {
      'site': {'name': 'Novacell'},
    },
    cartData: const {'items': [], 'item_count': 0},
  );
}

class _RecordedCatalogRepo extends CatalogRepository {
  _RecordedCatalogRepo(super.ref);

  @override
  Future<JsonMap> productBySlug(String slug) async => {
    'id': 59047,
    'slug': slug,
    'name': 'Crema notte Royal Cells Vitality',
    'type': 'simple',
    'purchasable': true,
    'is_in_stock': true,
    'price': {'raw': 64.5, 'formatted': '64,50€'},
    'images': const <JsonMap>[],
    'related_products': const <JsonMap>[],
  };
}

class _RecordedCartNotifier extends CartNotifier {
  final List<({int productId, int quantity, int? variationId})> added = [];

  @override
  CartState build() => const CartState(data: {'items': [], 'item_count': 0});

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
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('fallback /auth/nonce never sends stale X-WP-Nonce header', () async {
    final seenAuthNonceHeaders = <Map<String, dynamic>>[];
    var meCalls = 0;

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path.endsWith('/wp-admin/admin-ajax.php')) {
          return _jsonReply({'success': false}, 500);
        }
        if (options.path == '/auth/nonce') {
          seenAuthNonceHeaders.add(Map<String, dynamic>.from(options.headers));
          return _jsonReply({
            'data': {'nonce': 'fresh-wp', 'cart_nonce': 'fresh-wc'},
          });
        }
        if (options.path == '/auth/me') {
          meCalls++;
          if (meCalls == 1) {
            return _jsonReply({
              'error': {
                'code': 'rest_cookie_invalid_nonce',
                'message': 'Expired',
                'status': 403,
              },
            }, 403);
          }
          return _jsonReply({
            'data': {'logged_in': true, 'id': 42},
          });
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wpNonce = 'stale-nonce',
      cache: MemoryCache(),
      dio: dio,
    );

    final me = await client.authMe();
    expect(me.data['logged_in'], isTrue);
    expect(seenAuthNonceHeaders, hasLength(1));
    expect(seenAuthNonceHeaders.single.containsKey('X-WP-Nonce'), isFalse);
  });

  test('AuthRepository.login throws session_not_verified if authMe remains logged out', () async {
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path.endsWith('/admin-ajax.php')) {
          return _jsonReply({
            'success': true,
            'data': {'nonce': 'wp-1', 'cart_nonce': 'wc-1'},
          });
        }
        if (options.path == '/auth/login') {
          return _jsonReply({
            'data': {'id': 1, 'logged_in': true},
          });
        }
        if (options.path == '/auth/me') {
          return _jsonReply({
            'data': {'logged_in': false},
          });
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );

    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWith((ref) async => client),
        bootstrapProvider.overrideWith(_StaticBootstrapNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);

    await expectLater(
      container
          .read(authRepositoryProvider)
          .login(email: 'user@example.com', password: 'Password123'),
      throwsA(
        isA<StoreFuseApiException>().having(
          (e) => e.code,
          'code',
          'session_not_verified',
        ),
      ),
    );
  });

  testWidgets('LoginScreen -> RegisterScreen enforces 8+ char password and returns to caller on registration', (
    tester,
  ) async {
    var loggedIn = false;
    final calls = <String>[];

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        calls.add('${options.method} ${options.path}');
        if (options.path.endsWith('/admin-ajax.php')) {
          return _jsonReply({
            'success': true,
            'data': {'nonce': 'wp-1', 'cart_nonce': 'wc-1'},
          });
        }
        if (options.path == '/auth/register') {
          final body = Map<String, dynamic>.from(options.data as Map);
          expect(body['email'], 'mario@example.com');
          expect(body['password'], 'Secret123!');
          loggedIn = true;
          return _jsonReply({
            'data': {'id': 10, 'logged_in': true},
          });
        }
        if (options.path == '/auth/me') {
          return _jsonReply({
            'data': {'logged_in': loggedIn, 'id': loggedIn ? 10 : null},
          });
        }
        if (options.path == '/cart') {
          return _jsonReply({
            'data': {'items': [], 'item_count': 0},
          });
        }
        if (options.path == '/wishlist') {
          return _jsonReply({
            'data': {'items': []},
          });
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, _) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => context.push('/auth/login?require_auth=1'),
                child: const Text('OPEN_LOGIN'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/auth/login',
          builder: (_, state) => LoginScreen(
            redirectTo: state.uri.queryParameters['redirect'],
            requireAuthNotice: state.uri.queryParameters['require_auth'] == '1',
          ),
        ),
        GoRoute(
          path: '/auth/register',
          builder: (_, state) => RegisterScreen(
            redirectTo: state.uri.queryParameters['redirect'],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          bootstrapProvider.overrideWith(_StaticBootstrapNotifier.new),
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

    await tester.tap(find.text('OPEN_LOGIN'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('login_auth_required_notice')),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Create account'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    // Enter a 6-character password to verify client rejects < 8 chars before API call.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'mario@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '123456',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      '123456',
    );
    final createBtn = find.widgetWithText(FilledButton, 'Create account');
    await tester.scrollUntilVisible(
      createBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(createBtn);
    await tester.pumpAndSettle();
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(find.text('Min 8 characters'), findsOneWidget);
    expect(calls.where((c) => c.contains('/auth/register')), isEmpty);

    // Enter valid 8+ char password and submit.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'Secret123!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'Secret123!',
    );
    await tester.scrollUntilVisible(
      createBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(createBtn);
    await tester.pumpAndSettle();
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    expect(calls.where((c) => c == 'POST /auth/register'), hasLength(1));
    expect(find.text('OPEN_LOGIN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ForgotPasswordScreen -> ResetPasswordScreen parses pasted reset URL and resets password', (
    tester,
  ) async {
    final calls = <({String path, Map<String, dynamic> data})>[];

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path.endsWith('/admin-ajax.php')) {
          return _jsonReply({
            'success': true,
            'data': {'nonce': 'wp-1', 'cart_nonce': 'wc-1'},
          });
        }
        final body = options.data is Map
            ? Map<String, dynamic>.from(options.data as Map)
            : <String, dynamic>{};
        calls.add((path: options.path, data: body));
        return _jsonReply({
          'data': {'sent': true, 'reset': true},
        });
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore(),
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/auth/forgot-password',
      routes: [
        GoRoute(
          path: '/auth/login',
          builder: (_, _) => const LoginScreen(),
        ),
        GoRoute(
          path: '/auth/forgot-password',
          builder: (_, state) => ForgotPasswordScreen(
            initialEmail: state.uri.queryParameters['email'],
          ),
        ),
        GoRoute(
          path: '/auth/reset-password',
          builder: (_, state) => ResetPasswordScreen(
            keyParam: state.uri.queryParameters['key'] ?? '',
            login: state.uri.queryParameters['login'] ?? '',
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith((ref) async => client),
          bootstrapProvider.overrideWith(_StaticBootstrapNotifier.new),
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

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'user@example.com',
    );
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(find.text('Check your email'), findsOneWidget);
    expect(
      calls.singleWhere((c) => c.path == '/auth/forgot-password').data['email'],
      'user@example.com',
    );

    await tester.tap(find.text('I have a reset link or code'));
    await tester.pumpAndSettle();

    // Paste full WP reset URL into the key field.
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Reset link or code'),
      'https://novapp.mobrilz.ai/wp-login.php?action=rp&key=resetKey99&login=mario',
    );
    await tester.pumpAndSettle();

    expect(find.text('resetKey99'), findsOneWidget);
    expect(find.text('mario'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'New password'),
      'NewPass123!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm new password'),
      'NewPass123!',
    );

    final updateBtn = find.widgetWithText(FilledButton, 'Update password');
    await tester.scrollUntilVisible(
      updateBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(updateBtn);
    await tester.pumpAndSettle();

    final resetCall = calls.singleWhere((c) => c.path == '/auth/reset-password');
    expect(resetCall.data['key'], 'resetKey99');
    expect(resetCall.data['login'], 'mario');
    expect(resetCall.data['password'], 'NewPass123!');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProductDetailScreen blocks guest Add to cart until login completes', (
    tester,
  ) async {
    final recordedCart = _RecordedCartNotifier();

    final router = GoRouter(
      initialLocation: '/products/crema-notte',
      routes: [
        GoRoute(
          path: '/products/:slug',
          builder: (_, state) =>
              ProductDetailScreen(slug: state.pathParameters['slug']!),
        ),
        GoRoute(
          path: '/auth/login',
          builder: (context, _) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('COMPLETE_LOGIN'),
              ),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          bootstrapProvider.overrideWith(_StaticBootstrapNotifier.new),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          catalogRepositoryProvider.overrideWith(_RecordedCatalogRepo.new),
          cartProvider.overrideWith(() => recordedCart),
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

    final addToCartBtn = find.widgetWithText(FilledButton, 'Add to cart');
    await tester.scrollUntilVisible(
      addToCartBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(addToCartBtn);
    await tester.pumpAndSettle();

    expect(recordedCart.added, isEmpty);
    expect(find.text('COMPLETE_LOGIN'), findsOneWidget);

    await tester.tap(find.text('COMPLETE_LOGIN'));
    await tester.pumpAndSettle();

    expect(recordedCart.added, hasLength(1));
    expect(recordedCart.added.single.productId, 59047);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CheckoutScreen blocks guests and allows headless checkout when logged in even with requires_login=true', (
    tester,
  ) async {
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path == '/checkout/config') {
          return _jsonReply({
            'data': {
              'checkout_mode': 'headless',
              'requires_login': true,
              'native_fields_supported': true,
              'default_country': 'IT',
              'billing_fields': [],
              'shipping_fields': [],
            },
          });
        }
        if (options.path == '/auth/me') {
          return _jsonReply({
            'data': {'logged_in': true, 'email': 'user@example.com'},
          });
        }
        if (options.path == '/addresses') {
          return _jsonReply({
            'data': {'billing': {}, 'shipping': {}},
          });
        }
        if (options.path == '/checkout/payment-methods') {
          return _jsonReply({
            'data': {
              'methods': [
                {'id': 'bacs', 'title': 'Bank Transfer'},
              ],
            },
          });
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wcNonce = 'wc-1',
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/cart/checkout',
      routes: [
        GoRoute(
          path: '/cart/checkout',
          builder: (_, _) => const CheckoutScreen(),
        ),
        GoRoute(
          path: '/auth/login',
          builder: (_, _) => const Scaffold(body: Text('LOGIN_GATE')),
        ),
        GoRoute(
          path: '/auth/register',
          builder: (_, _) => const Scaffold(body: Text('REGISTER_GATE')),
        ),
      ],
    );

    // 1. Logged out -> MandatoryAuthGate displayed.
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('checkout_guest'),
        overrides: [
          isLoggedInProvider.overrideWithValue(false),
          authSessionProvider.overrideWith((ref) async => {'logged_in': false}),
          apiClientProvider.overrideWith((ref) async => client),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(headlessCheckout: true),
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
        'Please sign in or create an account to complete your purchase.',
      ),
      findsOneWidget,
    );
    expect(find.text('Place order'), findsNothing);

    // 2. Logged in + requires_login=true -> headless form still renders.
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('checkout_authed'),
        overrides: [
          isLoggedInProvider.overrideWithValue(true),
          authSessionProvider.overrideWith(
            (ref) async => {'logged_in': true, 'email': 'user@example.com'},
          ),
          apiClientProvider.overrideWith((ref) async => client),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(headlessCheckout: true),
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

    expect(find.text('Billing address'), findsOneWidget);
    expect(find.text('Bank Transfer'), findsOneWidget);
    expect(find.text('Codice Fiscale (Tax Code) *'), findsOneWidget);
    expect(find.text('Place order'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CheckoutScreen redirect mode skips intermediate Proceed to Checkout screen and opens WebView directly', (
    tester,
  ) async {
    var redirectCalls = 0;
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path == '/checkout/redirect-url') {
          redirectCalls++;
          return _jsonReply({
            'data': {
              'redirect_url': 'https://novapp.mobrilz.ai/checkout/',
              'handoff_url': 'https://novapp.mobrilz.ai/?storefuse_checkout=1',
              'handoff_token': 'tok-123',
              'payment_origins': ['https://www.paypal.com'],
            },
          });
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wcNonce = 'wc-1',
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/cart/checkout',
      routes: [
        GoRoute(
          path: '/cart/checkout',
          builder: (_, _) => CheckoutScreen(
            webViewBuilder: ({
              required String initialUrl,
              String? handoffToken,
              required List<String> paymentOrigins,
            }) => Scaffold(
              appBar: AppBar(title: const Text('Secure checkout')),
              body: Text('WEBVIEW:$initialUrl|$handoffToken|${paymentOrigins.join(",")}'),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(true),
          authSessionProvider.overrideWith(
            (ref) async => {'logged_in': true, 'email': 'user@example.com'},
          ),
          apiClientProvider.overrideWith((ref) async => client),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(headlessCheckout: false),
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

    expect(redirectCalls, 1);
    expect(find.text('Continue to checkout'), findsNothing);
    expect(find.text('Proceed to Checkout'), findsNothing);
    expect(
      find.text(
        'WEBVIEW:https://novapp.mobrilz.ai/?storefuse_checkout=1|tok-123|https://www.paypal.com',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('AddressesScreen requires valid Codice Fiscale for Italy and saves it in billing payload', (
    tester,
  ) async {
    Map<String, dynamic>? savedBilling;
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) {
        if (options.path == '/addresses') {
          return _jsonReply({
            'data': {
              'billing': {
                'first_name': 'Mario',
                'last_name': 'Rossi',
                'address_1': 'Via Roma 1',
                'city': 'Milano',
                'postcode': '20121',
                'country': 'IT',
                'state': 'MI',
                'phone': '+3902123456',
              },
              'shipping': {},
            },
          });
        }
        if (options.path == '/checkout/config') {
          return _jsonReply({
            'data': {'default_country': 'IT'},
          });
        }
        if (options.path == '/addresses/billing' && options.method == 'PUT') {
          savedBilling = Map<String, dynamic>.from(options.data as Map);
          return _jsonReply({'data': savedBilling});
        }
        return _jsonReply({'data': {}});
      });

    final client = StoreFuseApiClient(
      env: AppEnv.fromDartDefines(),
      nonces: NonceStore()..wpNonce = 'wp-1',
      cache: MemoryCache(),
      dio: dio,
    );

    final router = GoRouter(
      initialLocation: '/account/addresses',
      routes: [
        GoRoute(
          path: '/account/addresses',
          builder: (_, _) => const AddressesScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isLoggedInProvider.overrideWithValue(true),
          apiClientProvider.overrideWith((ref) async => client),
          navigationProvider.overrideWith((ref) async => <String, dynamic>{}),
          bootstrapProvider.overrideWith(
            () => _StaticBootstrapNotifier(headlessCheckout: false),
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

    expect(find.text('Codice Fiscale *'), findsOneWidget);

    final saveBillingBtn = find.text('Salva fatturazione');
    await tester.scrollUntilVisible(
      saveBillingBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveBillingBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBillingBtn);
    await tester.pumpAndSettle();

    expect(savedBilling, isNull);
    expect(find.text("Il Codice Fiscale è obbligatorio per l'Italia"), findsOneWidget);

    final cfField = find.byKey(const ValueKey('billing_codice_fiscale_IT'));
    await tester.scrollUntilVisible(
      cfField,
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(cfField);
    await tester.enterText(cfField, 'INVALIDCF');
    await tester.scrollUntilVisible(
      saveBillingBtn,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveBillingBtn);
    await tester.tap(saveBillingBtn);
    await tester.pumpAndSettle();

    expect(savedBilling, isNull);
    expect(find.text('Inserisci un Codice Fiscale valido'), findsOneWidget);

    await tester.scrollUntilVisible(
      cfField,
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(cfField);
    await tester.enterText(cfField, 'rssmra85m01h501z');
    await tester.scrollUntilVisible(
      saveBillingBtn,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(saveBillingBtn);
    await tester.tap(saveBillingBtn);
    await tester.pumpAndSettle();

    expect(savedBilling, isNotNull);
    expect(savedBilling?['codice_fiscale'], 'RSSMRA85M01H501Z');
    expect(find.text('Indirizzo di fatturazione salvato'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Italian Codice Fiscale validator and Address model accept 16-char individual and 11-digit numeric entity codes', () {
    expect(isValidItalianCodiceFiscale('RSSMRA85M01H501Z'), isTrue);
    expect(isValidItalianCodiceFiscale('11642120155'), isTrue);
    expect(isValidItalianCodiceFiscale('SHORT'), isFalse);

    final addr = Address.fromJson({
      'first_name': 'Mario',
      'last_name': 'Rossi',
      'country': 'IT',
      'billing_codice_fiscale': 'rssmra85m01h501z',
    });
    expect(addr.codiceFiscale, 'RSSMRA85M01H501Z');
    expect(addr.toJson()['codice_fiscale'], 'RSSMRA85M01H501Z');
    expect(addr.formattedLines, contains('RSSMRA85M01H501Z'));
  });
}
