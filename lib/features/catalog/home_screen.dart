import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/shimmer_loading.dart';
import '../../core/widgets/storefuse_brand.dart';
import '../../l10n/l10n_context.dart';
import '../bootstrap/app_ui_config.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../settings/language_provider.dart';
import 'catalog_repository.dart';
import 'novacell_shop_product_card.dart';

/// Home screen presenting a brief Novacell Biotech introduction and Shop product catalog.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const int _perPage = 20;

  final _scrollController = ScrollController();
  final _items = <JsonMap>[];

  String? _orderby;
  String _order = 'asc';
  bool _orderOverridden = false;
  late CatalogLayout _layout;

  int _page = 1;
  int _totalPages = 1;
  bool _initialLoading = true;
  bool _loadingMore = false;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _layout = ref.read(appUiConfigProvider).catalogForScreen('home').layout;
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _loadingMore || _initialLoading) {
      return;
    }
    if (_page >= _totalPages) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      _loadNextPage();
    }
  }

  String? get _effectiveOrder {
    if (_orderby == null && !_orderOverridden) return null;
    return _order;
  }

  Future<void> _loadFirstPage() async {
    final modules = ref.read(bootstrapProvider).valueOrNull?.modules ?? {};
    if (modules['products'] == false) {
      if (!mounted) return;
      setState(() {
        _items.clear();
        _initialLoading = false;
        _loadingMore = false;
        _error = null;
      });
      return;
    }

    final generation = ++_generation;
    setState(() {
      _initialLoading = true;
      _loadingMore = false;
      _error = null;
      _items.clear();
      _page = 1;
    });

    try {
      final result = await ref
          .read(catalogRepositoryProvider)
          .productsPage(
            page: 1,
            perPage: _perPage,
            orderby: _orderby,
            order: _effectiveOrder,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _totalPages = result.meta.totalPages <= 0 ? 1 : result.meta.totalPages;
        _page = result.meta.page;
        _initialLoading = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _initialLoading = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_page >= _totalPages) return;
    final generation = _generation;
    setState(() => _loadingMore = true);
    try {
      final next = _page + 1;
      final result = await ref
          .read(catalogRepositoryProvider)
          .productsPage(
            page: next,
            perPage: _perPage,
            orderby: _orderby,
            order: _effectiveOrder,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _totalPages = result.meta.totalPages <= 0
            ? _page
            : result.meta.totalPages;
        _page = next;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onSortSelected(String? orderby) {
    if (_orderby == orderby) return;
    setState(() {
      _orderby = orderby;
      _orderOverridden = orderby != null;
      if (orderby == 'date' ||
          orderby == 'popularity' ||
          orderby == 'rating') {
        _order = 'desc';
      } else {
        _order = 'asc';
      }
    });
    _loadFirstPage();
  }

  void _toggleOrderDirection() {
    setState(() {
      _orderOverridden = true;
      _order = _order == 'asc' ? 'desc' : 'asc';
    });
    _loadFirstPage();
  }

  void _setLayout(CatalogLayout layout) {
    if (_layout == layout) return;
    setState(() => _layout = layout);
  }

  int _columnsForWidth(double width) {
    if (width >= 1200) return 4;
    if (width >= 900) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(languageProvider.select((v) => v.revision), (prev, next) {
      if (prev != next) {
        _loadFirstPage();
      }
    });
    final name = ref.watch(storeNameProvider);
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final productsDisabled = modules['products'] == false;
    final cardConfig = ref.watch(appUiConfigProvider).productCard;
    final width = MediaQuery.sizeOf(context).width;
    final columns = _columnsForWidth(width);

    return AppScaffold(
      title: name,
      body: productsDisabled
          ? EmptyStateView(
              title: context.l10n.noProductsAvailable,
              icon: Icons.storefront_outlined,
            )
          : RefreshIndicator(
              onRefresh: _loadFirstPage,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: _HomeIntroBanner()),
                  SliverToBoxAdapter(
                    child: _ShopOrderingBar(
                      orderby: _orderby,
                      order: _order,
                      layout: _layout,
                      onSortSelected: _onSortSelected,
                      onToggleOrder: _toggleOrderDirection,
                      onLayoutChanged: _setLayout,
                    ),
                  ),
                  if (_initialLoading)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverToBoxAdapter(
                        child: _ShopLoadingSkeleton(
                          layout: _layout,
                          columns: columns,
                        ),
                      ),
                    )
                  else if (_error != null)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _error is StoreFuseApiException
                          ? ErrorView.fromException(
                              _error! as StoreFuseApiException,
                              onRetry: _loadFirstPage,
                            )
                          : ErrorView(
                              message: _error.toString(),
                              onRetry: _loadFirstPage,
                            ),
                    )
                  else if (_items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyStateView(
                        title: context.l10n.noProductsAvailable,
                        icon: Icons.storefront_outlined,
                      ),
                    )
                  else if (_layout == CatalogLayout.list)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverList.separated(
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (_, index) => NovacellShopProductCard(
                          product: _items[index],
                          cardConfig: cardConfig,
                          layout: CatalogLayout.list,
                        ),
                      ),
                    )
                  else if (columns == 1)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverList.separated(
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (_, index) => NovacellShopProductCard(
                          product: _items[index],
                          cardConfig: cardConfig,
                          layout: CatalogLayout.grid,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverList.separated(
                        itemCount: (_items.length / columns).ceil(),
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (_, rowIndex) {
                          final start = rowIndex * columns;
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (var c = 0; c < columns; c++) ...[
                                  if (c > 0) const SizedBox(width: 16),
                                  Expanded(
                                    child: start + c < _items.length
                                        ? NovacellShopProductCard(
                                            product: _items[start + c],
                                            cardConfig: cardConfig,
                                            layout: CatalogLayout.grid,
                                            stretchHeight: true,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  if (_loadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _HomeIntroBanner extends StatelessWidget {
  const _HomeIntroBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor = isDark
        ? theme.colorScheme.surfaceContainerLow
        : const Color(0xFFFBFAF9);
    final borderColor = isDark
        ? theme.colorScheme.outlineVariant
        : const Color(0xFFDBDBDB);
    final bodyColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF475569);
    final accentColor = isDark
        ? theme.colorScheme.primary
        : novacellAppBarColor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const NovacellMark(size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.novacellCompanyName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.homeNovacellIntro,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: bodyColor,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: accentColor,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => context.push('/settings/about-us'),
                  icon: const Icon(Icons.biotech_outlined, size: 16),
                  label: Text(l10n.aboutUs),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopOrderingBar extends StatelessWidget {
  const _ShopOrderingBar({
    required this.orderby,
    required this.order,
    required this.layout,
    required this.onSortSelected,
    required this.onToggleOrder,
    required this.onLayoutChanged,
  });

  final String? orderby;
  final String order;
  final CatalogLayout layout;
  final ValueChanged<String?> onSortSelected;
  final VoidCallback onToggleOrder;
  final ValueChanged<CatalogLayout> onLayoutChanged;

  static const _sentinelDefault = '__default__';

  String _sortLabel(BuildContext context, String? value) {
    final l10n = context.l10n;
    switch (value) {
      case 'title':
        return l10n.name;
      case 'price':
        return l10n.price;
      case 'date':
        return l10n.date;
      case 'popularity':
        return l10n.popularity;
      case 'rating':
        return l10n.rating;
      default:
        return l10n.defaultOption;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final controlBg = isDark ? theme.colorScheme.surface : Colors.white;
    final mutedBg = isDark
        ? theme.colorScheme.surfaceContainerLow
        : const Color(0xFFFBFAF9);
    final borderColor = isDark
        ? theme.colorScheme.outlineVariant
        : const Color(0xFFDBDBDB);
    final textColor = isDark
        ? theme.colorScheme.onSurface
        : const Color(0xFF333333);
    final mutedIconColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF94A3B8);
    final l10n = context.l10n;

    final sortChoices = <(String?, String)>[
      (null, l10n.defaultOption),
      ('title', l10n.name),
      ('price', l10n.price),
      ('date', l10n.date),
      ('popularity', l10n.popularity),
      ('rating', l10n.rating),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: PopupMenuButton<String>(
              initialValue: orderby ?? _sentinelDefault,
              onSelected: (value) =>
                  onSortSelected(value == _sentinelDefault ? null : value),
              itemBuilder: (ctx) => [
                for (final choice in sortChoices)
                  PopupMenuItem<String>(
                    value: choice.$1 ?? _sentinelDefault,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.sortByValue(choice.$2),
                            style: TextStyle(
                              fontWeight: choice.$1 == orderby
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        if (choice.$1 == orderby)
                          Icon(
                            Icons.check,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                  ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: controlBg,
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Text(
                              l10n.sortByValue(_sortLabel(context, orderby)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: textColor,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: BorderDirectional(
                              start: BorderSide(color: borderColor),
                            ),
                          ),
                          child: Icon(
                            Icons.keyboard_arrow_down,
                            size: 18,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: order == 'asc'
                ? l10n.ascendingOrder
                : l10n.descendingOrder,
            child: InkWell(
              onTap: onToggleOrder,
              borderRadius: BorderRadius.circular(3),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: mutedBg,
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Icon(
                  order == 'asc' ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 17,
                  color: textColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: borderColor),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ViewToggleCell(
                  icon: Icons.grid_view,
                  tooltip: l10n.viewAsGrid,
                  active: layout == CatalogLayout.grid,
                  activeBg: controlBg,
                  inactiveBg: mutedBg,
                  activeColor: textColor,
                  inactiveColor: mutedIconColor,
                  onTap: () => onLayoutChanged(CatalogLayout.grid),
                ),
                Container(width: 1, height: 38, color: borderColor),
                _ViewToggleCell(
                  icon: Icons.view_list,
                  tooltip: l10n.viewAsList,
                  active: layout == CatalogLayout.list,
                  activeBg: controlBg,
                  inactiveBg: mutedBg,
                  activeColor: textColor,
                  inactiveColor: mutedIconColor,
                  onTap: () => onLayoutChanged(CatalogLayout.list),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewToggleCell extends StatelessWidget {
  const _ViewToggleCell({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.activeBg,
    required this.inactiveBg,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final Color activeBg;
  final Color inactiveBg;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 39,
          height: 38,
          color: active ? activeBg : inactiveBg,
          child: Icon(
            icon,
            size: 18,
            color: active ? activeColor : inactiveColor,
          ),
        ),
      ),
    );
  }
}

class _ShopLoadingSkeleton extends StatelessWidget {
  const _ShopLoadingSkeleton({
    required this.layout,
    required this.columns,
  });

  final CatalogLayout layout;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surfaceContainerHighest;

    Widget cardSkeleton() {
      if (layout == CatalogLayout.list) {
        return Container(
          height: 120,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }
      return Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(color: surface),
            ),
            const SizedBox(height: 112),
          ],
        ),
      );
    }

    return ShimmerLoading(
      child: Column(
        children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            if (layout == CatalogLayout.list || columns == 1)
              cardSkeleton()
            else
              Row(
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 16),
                    Expanded(child: cardSkeleton()),
                  ],
                ],
              ),
          ],
        ],
      ),
    );
  }
}
