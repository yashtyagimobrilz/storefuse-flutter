import '../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/env.dart';
import '../features/auth/auth_session_provider.dart';
import '../features/bootstrap/bootstrap_provider.dart';
import '../features/account/account_screen.dart';
import '../features/account/addresses_screen.dart';
import '../features/account/downloads_screen.dart';
import '../features/account/wishlist_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/reset_password_screen.dart';
import '../features/bootstrap/splash_screen.dart';
import '../features/cart/cart_screen.dart';
import '../features/catalog/category_detail_screen.dart';
import '../features/catalog/category_list_screen.dart';
import '../features/catalog/home_screen.dart';
import '../features/catalog/product_detail_screen.dart';
import '../features/catalog/product_list_screen.dart';
import '../features/search/posts_screen.dart';
import '../features/checkout/checkout_screen.dart';
import '../features/checkout/order_confirmation_screen.dart';
import '../features/orders/order_detail_screen.dart';
import '../features/orders/order_list_screen.dart';
import '../features/search/search_screen.dart';
import '../features/account/change_password_screen.dart';
import '../features/account/edit_profile_screen.dart';
import '../features/settings/about_screen.dart';
import '../features/settings/about_us_screen.dart';
import '../features/settings/contact_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/localized_catalog.dart';
import 'main_shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _homeNavKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shopNavKey = GlobalKey<NavigatorState>(debugLabel: 'shop');
final _searchNavKey = GlobalKey<NavigatorState>(debugLabel: 'search');
final _cartNavKey = GlobalKey<NavigatorState>(debugLabel: 'cart');
final _accountNavKey = GlobalKey<NavigatorState>(debugLabel: 'account');
final _contactNavKey = GlobalKey<NavigatorState>(debugLabel: 'contact');

final appRouterProvider = Provider<GoRouter>((ref) {
  final env = AppEnv.fromDartDefines();
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/unavailable',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: Text(context.l10n.unavailable)),
          body: Center(
            child: FilledButton(
              onPressed: () => context.go('/home'),
              child: Text(context.l10n.thisFeatureIsUnavailableReturnHome),
            ),
          ),
        ),
      ),
      GoRoute(path: '/', builder: (_, _) => SplashScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavKey,
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => LocalizedCatalog(child: HomeScreen()),
                routes: [
                  GoRoute(
                    path: 'posts',
                    builder: (_, _) => PostsScreen(),
                    routes: [
                      GoRoute(
                        path: ':slug',
                        builder: (_, state) => PostDetailScreen(
                          slug: state.pathParameters['slug']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shopNavKey,
            routes: [
              GoRoute(
                path: '/products',
                builder: (_, _) => LocalizedCatalog(child: ProductListScreen()),
                routes: [
                  GoRoute(
                    path: ':slug',
                    builder: (_, state) => LocalizedCatalog(
                      child: ProductDetailScreen(
                        slug: state.pathParameters['slug']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: '/categories',
                builder: (_, _) =>
                    LocalizedCatalog(child: CategoryListScreen()),
              ),
              GoRoute(
                path: '/categories/:slug',
                builder: (_, state) => LocalizedCatalog(
                  child: CategoryDetailScreen(
                    slug: state.pathParameters['slug']!,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _searchNavKey,
            routes: [
              GoRoute(
                path: '/search',
                builder: (_, _) => LocalizedCatalog(child: SearchScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _cartNavKey,
            routes: [
              GoRoute(
                path: '/cart',
                builder: (_, _) => CartScreen(),
                routes: [
                  GoRoute(
                    path: 'checkout',
                    builder: (_, _) => CheckoutScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _accountNavKey,
            routes: [
              GoRoute(
                path: '/account',
                builder: (_, _) => AccountScreen(),
                routes: [
                  GoRoute(
                    path: 'edit-profile',
                    builder: (_, _) => EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'change-password',
                    builder: (_, _) => ChangePasswordScreen(),
                  ),
                  GoRoute(
                    path: 'addresses',
                    builder: (_, _) => AddressesScreen(),
                  ),
                  GoRoute(
                    path: 'wishlist',
                    builder: (_, _) => WishlistScreen(),
                  ),
                  GoRoute(
                    path: 'downloads',
                    builder: (_, _) => DownloadsScreen(),
                  ),
                ],
              ),
              GoRoute(path: '/orders', builder: (_, _) => OrderListScreen()),
              GoRoute(
                path: '/orders/:id',
                builder: (_, state) {
                  final id =
                      int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
                  return OrderDetailScreen(orderId: id);
                },
              ),
              GoRoute(
                path: '/orders/confirm/:key',
                builder: (_, state) => OrderConfirmationScreen(
                  orderKey: state.pathParameters['key']!,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _contactNavKey,
            routes: [
              GoRoute(
                path: '/contact',
                builder: (_, _) => ContactScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/product/:slug',
        redirect: (_, state) => '/products/${state.pathParameters['slug']}',
      ),
      GoRoute(path: '/posts', redirect: (_, _) => '/home/posts'),
      GoRoute(
        path: '/posts/:slug',
        redirect: (_, state) => '/home/posts/${state.pathParameters['slug']}',
      ),
      GoRoute(path: '/checkout', redirect: (_, _) => '/cart/checkout'),
      GoRoute(path: '/settings', builder: (_, _) => SettingsScreen()),
      GoRoute(path: '/settings/about', builder: (_, _) => AboutScreen()),
      GoRoute(path: '/settings/about-us', builder: (_, _) => AboutUsScreen()),
      GoRoute(path: '/settings/contact', builder: (_, _) => ContactScreen()),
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
    redirect: (context, state) {
      final uri = state.uri;
      final modules = ref.read(bootstrapProvider).valueOrNull?.modules ?? {};
      final sessionAsync = ref.read(authSessionProvider);
      final sessionLoaded = sessionAsync.hasValue;
      final loggedIn = sessionAsync.valueOrNull?['logged_in'] == true;
      const routeModules = {
        '/cart/checkout': 'checkout',
        '/checkout': 'checkout',
        '/account/addresses': 'addresses',
        '/account/wishlist': 'wishlist',
        '/account/downloads': 'downloads',
        '/products': 'products',
        '/categories': 'categories',
        '/search': 'search',
        '/cart': 'cart',
        '/account': 'account',
        '/orders': 'orders',
        '/home/posts': 'posts',
      };
      for (final entry in routeModules.entries) {
        if ((uri.path == entry.key || uri.path.startsWith('${entry.key}/')) &&
            modules[entry.value] == false) {
          return '/unavailable';
        }
      }
      if (sessionLoaded &&
          !loggedIn &&
          (uri.path == '/cart/checkout' || uri.path == '/checkout')) {
        return Uri(
          path: '/auth/login',
          queryParameters: {'redirect': '/cart/checkout', 'require_auth': '1'},
        ).toString();
      }
      if (sessionLoaded &&
          loggedIn &&
          (uri.path == '/auth/login' || uri.path == '/auth/register')) {
        final target = uri.queryParameters['redirect'];
        return (target != null && target.isNotEmpty) ? target : '/account';
      }
      if (uri.scheme == env.deepLinkScheme) {
        if (uri.host == 'reset') {
          return Uri(
            path: '/auth/reset-password',
            queryParameters: uri.queryParameters,
          ).toString();
        }
        if (uri.host == 'product' && uri.pathSegments.isNotEmpty) {
          return '/products/${uri.pathSegments.first}';
        }
        if (uri.host == 'products' && uri.pathSegments.isNotEmpty) {
          return '/products/${uri.pathSegments.first}';
        }
        if (uri.host == 'category' && uri.pathSegments.isNotEmpty) {
          return '/categories/${uri.pathSegments.first}';
        }
        if (uri.host == 'categories' && uri.pathSegments.isNotEmpty) {
          return '/categories/${uri.pathSegments.first}';
        }
        if (uri.host == 'order' && uri.pathSegments.isNotEmpty) {
          return '/orders/${uri.pathSegments.first}';
        }
        if (uri.host == 'orders' && uri.pathSegments.isNotEmpty) {
          return '/orders/${uri.pathSegments.first}';
        }
        if (uri.host == 'cart') {
          return '/cart';
        }
      }
      final storeHost = Uri.tryParse(env.bridgeBaseUrl)?.host;
      if ((uri.scheme == 'http' || uri.scheme == 'https') &&
          storeHost != null &&
          uri.host == storeHost &&
          uri.queryParameters.containsKey('key') &&
          uri.queryParameters.containsKey('login') &&
          (uri.path.contains('wp-login.php') ||
              uri.path.contains('lost-password') ||
              uri.path.contains('reset'))) {
        return Uri(
          path: '/auth/reset-password',
          queryParameters: {
            'key': uri.queryParameters['key']!,
            'login': uri.queryParameters['login']!,
          },
        ).toString();
      }
      return null;
    },
  );
});
