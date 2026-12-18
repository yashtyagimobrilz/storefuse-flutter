import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/json_helpers.dart';
import '../routing/store_href.dart';
import '../../features/bootstrap/store_branding.dart';
import '../../features/bootstrap/bootstrap_provider.dart';
import '../../features/cart/cart_provider.dart';
import '../../features/catalog/storefront_providers.dart';
import '../../routing/app_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'store_logo.dart';
import 'storefuse_brand.dart';

class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.showBottomNav = false,
    this.currentNavIndex = 0,
    this.leading,
    this.showBackButton,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBottomNav;
  final int currentNavIndex;
  final Widget? leading;
  final bool? showBackButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartCountProvider);
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final currentPath = GoRouterState.of(context).uri.path;
    final onMainTab = {
      '/home',
      '/contact',
      '/cart',
      '/account',
    }.contains(currentPath);
    final logoUrl = ref.watch(storeLogoUrlProvider);
    final navAsync = ref.watch(navigationProvider);

    final shouldShowBack = showBackButton ?? !onMainTab;

    return Scaffold(
      appBar: AppBar(
        leading:
            leading ??
            (shouldShowBack
                ? IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    color: Colors.white,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  )
                : null),
        title: StoreFuseBrandLockup(name: title, markSize: 28, onAppBar: true),
        actions: [
          ...?actions,
          if (!onMainTab && modules['cart'] != false)
            IconButton(
              tooltip: context.l10n.cart,
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: Icon(Icons.shopping_cart_outlined),
              ),
              onPressed: () => context.push('/cart'),
            ),
          if (!onMainTab && modules['account'] != false)
            IconButton(
              tooltip: context.l10n.account,
              icon: Icon(Icons.person_outline),
              onPressed: () => context.push('/account'),
            ),
        ],
      ),
      drawer: shouldShowBack
          ? null
          : _AppDrawer(
              key: const ValueKey('app_scaffold_drawer'),
              title: title,
              logoUrl: logoUrl,
              navAsync: navAsync,
            ),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showBottomNav
          ? _StoreBottomNav(
              selectedIndex: currentNavIndex,
              currentPath: GoRouterState.of(context).uri.path,
            )
          : null,
    );
  }
}

class _StoreBottomNav extends ConsumerWidget {
  const _StoreBottomNav({
    required this.selectedIndex,
    required this.currentPath,
  });

  final int selectedIndex;
  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final cartCount = ref.watch(cartCountProvider);
    final routes = <String>[
      '/home',
      '/contact',
      if (modules['cart'] != false) '/cart',
      if (modules['account'] != false) '/account',
    ];
    if (routes.length < 2) return SizedBox.shrink();

    final destinations = <NavigationDestination>[
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        label: context.l10n.home,
      ),
      NavigationDestination(
        icon: const Icon(Icons.contact_phone_outlined),
        selectedIcon: const Icon(Icons.contact_phone),
        label: context.l10n.contact,
      ),
      if (modules['cart'] != false)
        NavigationDestination(
          icon: Badge(
            isLabelVisible: cartCount > 0,
            label: Text('$cartCount'),
            child: Icon(Icons.shopping_cart_outlined),
          ),
          label: context.l10n.cart,
        ),
      if (modules['account'] != false)
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: context.l10n.account,
        ),
    ];

    var navIndex = routes.indexOf(currentPath);
    if (navIndex < 0) navIndex = selectedIndex.clamp(0, routes.length - 1);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 0.8)),
      ),
      child: NavigationBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        selectedIndex: navIndex,
        onDestinationSelected: (i) => context.go(routes[i]),
        destinations: destinations,
      ),
    );
  }
}

class _AppDrawer extends ConsumerWidget {
  const _AppDrawer({
    super.key,
    required this.title,
    required this.logoUrl,
    required this.navAsync,
  });

  final String title;
  final String? logoUrl;
  final AsyncValue<JsonMap> navAsync;

  void _navigateTo(BuildContext context, WidgetRef ref, String rawHref) {
    final route = storeHrefToRoute(rawHref);

    String currentPath = '';
    try {
      currentPath = GoRouterState.of(context).uri.path;
    } catch (_) {}

    final scaffold = Scaffold.maybeOf(context);
    if (scaffold?.isDrawerOpen ?? false) {
      scaffold?.closeDrawer();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    if (route != null && route.isNotEmpty) {
      if (route == currentPath) {
        return;
      }
      final router = ref.read(appRouterProvider);
      Future.delayed(const Duration(milliseconds: 250), () {
        router.go(route);
      });
    } else {
      final uri = Uri.tryParse(rawHref);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  IconData _iconForHref(String href, String label) {
    final lowerLabel = label.toLowerCase();
    final lowerHref = href.toLowerCase();

    if (lowerHref.contains('home') || lowerLabel == 'home') {
      return Icons.home_outlined;
    }
    if (lowerHref.contains('product') ||
        lowerHref.contains('shop') ||
        lowerLabel == 'products' ||
        lowerLabel == 'shop') {
      return Icons.storefront_outlined;
    }
    if (lowerHref.contains('categor') || lowerLabel.contains('categor')) {
      return Icons.category_outlined;
    }
    if (lowerHref.contains('search') || lowerLabel == 'search') {
      return Icons.search_outlined;
    }
    if (lowerHref.contains('order') || lowerLabel == 'orders') {
      return Icons.receipt_long_outlined;
    }
    if (lowerHref.contains('cart') || lowerLabel == 'cart') {
      return Icons.shopping_cart_outlined;
    }
    if (lowerHref.contains('account') || lowerLabel == 'account') {
      return Icons.person_outline;
    }
    if (lowerHref.contains('post') ||
        lowerHref.contains('blog') ||
        lowerLabel.contains('blog') ||
        lowerLabel.contains('news')) {
      return Icons.article_outlined;
    }
    if (lowerHref.contains('setting') || lowerLabel == 'settings') {
      return Icons.settings_outlined;
    }
    if (lowerHref.contains('about-us')) {
      return Icons.biotech_outlined;
    }
    if (lowerHref.contains('contact')) {
      return Icons.contact_phone_outlined;
    }
    if (lowerHref.contains('about') || lowerLabel == 'about') {
      return Icons.info_outline;
    }
    return Icons.arrow_forward_ios_outlined;
  }

  Widget _buildNavItem(
    BuildContext context,
    WidgetRef ref, {
    required String label,
    required String href,
    required String currentPath,
  }) {
    final route = storeHrefToRoute(href) ?? href;
    final isSelected =
        currentPath == route ||
        (route != '/home' &&
            route != '/settings' &&
            currentPath.startsWith('$route/'));

    const primaryColor = Color(0xFF5D9E51);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        leading: Icon(
          _iconForHref(href, label),
          color: isSelected ? primaryColor : const Color(0xFF475569),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? primaryColor : const Color(0xFF1E293B),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        selected: isSelected,
        selectedTileColor: primaryColor.withValues(alpha: 0.1),
        onTap: () => _navigateTo(context, ref, href),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final mainItems = navAsync.valueOrNull?['main'];
    final dynamicItems = mainItems is List && mainItems.isNotEmpty
        ? asJsonList(mainItems)
        : _defaultNavItems(context);
    final hasSearchItem = dynamicItems.any(
      (item) => storeHrefToRoute(item['href']?.toString() ?? '') == '/search',
    );
    final categoriesRaw = navAsync.valueOrNull?['categories'];
    final categoryList = categoriesRaw is List
        ? asJsonList(categoriesRaw)
        : <JsonMap>[];

    String currentPath = '/home';
    try {
      currentPath = GoRouterState.of(context).uri.path;
    } catch (_) {}

    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  StoreLogo(
                    logoUrl: logoUrl,
                    height: 40,
                    fallback: StoreFuseBrandLockup(
                      name: ref.watch(storeNameProvider),
                      markSize: 40,
                      textStyle: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                    ),
                  ),
                  if (ref.watch(storeTaglineProvider) != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        ref.watch(storeTaglineProvider)!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final item in dynamicItems)
              if (_moduleAvailable(item['href']?.toString() ?? '', modules))
                _buildNavItem(
                  context,
                  ref,
                  label: item['label']?.toString() ?? '',
                  href: item['href']?.toString() ?? '',
                  currentPath: currentPath,
                ),
            if (!hasSearchItem && _moduleAvailable('/search', modules))
              _buildNavItem(
                context,
                ref,
                label: context.l10n.search,
                href: '/search',
                currentPath: currentPath,
              ),
            if (categoryList.isNotEmpty && modules['categories'] != false) ...[
              const Divider(
                height: 24,
                thickness: 0.8,
                color: Color(0xFFE2E8F0),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                child: Text(
                  context.l10n.categories.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              for (final cat in categoryList)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 1,
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    dense: true,
                    leading: const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                    title: Text(
                      cat['label']?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      final href =
                          cat['href']?.toString() ??
                          '/categories/${cat['slug'] ?? ''}';
                      _navigateTo(context, ref, href);
                    },
                  ),
                ),
            ],
            if (modules['orders'] != false)
              const Divider(
                height: 24,
                thickness: 0.8,
                color: Color(0xFFE2E8F0),
              ),
            if (modules['orders'] != false)
              _buildNavItem(
                context,
                ref,
                label: context.l10n.orders,
                href: '/orders',
                currentPath: currentPath,
              ),
            _buildNavItem(
              context,
              ref,
              label: context.l10n.settings,
              href: '/settings',
              currentPath: currentPath,
            ),
            _buildNavItem(
              context,
              ref,
              label: context.l10n.about,
              href: '/settings/about',
              currentPath: currentPath,
            ),
            // _buildNavItem(
            //   context,
            //   ref,
            //   label: context.l10n.aboutUs,
            //   href: '/settings/about-us',
            //   currentPath: currentPath,
            // ),
            // _buildNavItem(
            //   context,
            //   ref,
            //   label: context.l10n.contact,
            //   href: '/settings/contact',
            //   currentPath: currentPath,
            // ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  bool _moduleAvailable(String href, Map<String, dynamic> modules) {
    if (modules.isEmpty) return true;
    final route = storeHrefToRoute(href);
    if (route == null) return false;
    if (route == '/home/posts' || route.startsWith('/home/posts/')) {
      return modules['posts'] != false;
    }
    final segment = Uri.parse(route).pathSegments.firstOrNull;
    if (segment == null || segment.isEmpty) return true;
    final mapped =
        {'categories': 'products', 'home': 'homepage'}[segment] ?? segment;
    return modules[mapped] != false && modules[segment] != false;
  }

  List<JsonMap> _defaultNavItems(BuildContext context) {
    return [
      {'label': context.l10n.home, 'href': '/home'},
      {'label': context.l10n.products, 'href': '/products'},
      {'label': context.l10n.categories, 'href': '/categories'},
      {'label': context.l10n.search, 'href': '/search'},
    ];
  }
}
