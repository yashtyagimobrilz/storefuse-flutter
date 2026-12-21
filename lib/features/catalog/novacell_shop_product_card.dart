import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/json_helpers.dart';
import '../../core/theme/store_colors.dart';
import '../../core/ui/show_store_error.dart';
import '../../l10n/l10n_context.dart';
import '../auth/auth_session_provider.dart';
import '../bootstrap/app_ui_config.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../cart/cart_provider.dart';

/// Parsed presentation fields for a Novacell Shop product item.
class _ShopProductInfo {
  const _ShopProductInfo({
    required this.id,
    required this.slug,
    required this.name,
    required this.isVariable,
    required this.purchasable,
    required this.stockKnown,
    required this.inStock,
    required this.priceText,
    required this.regularText,
    required this.showPrice,
    required this.onSale,
    required this.rating,
    required this.thumbUrl,
    required this.excerpt,
  });

  factory _ShopProductInfo.fromJson(JsonMap product, String fallbackName) {
    final id = parseInt(product['id']);
    final slug = product['slug']?.toString() ?? '';
    final rawName = decodeHtmlEntities(
      product['name']?.toString() ?? '',
    ).trim();
    final name = rawName.isEmpty ? fallbackName : rawName;
    final type = product['type']?.toString() ?? 'simple';
    final isVariable = type == 'variable';
    final purchasable = product['purchasable'] != false;
    final stockKnown =
        product.containsKey('is_in_stock') || product['stock_status'] != null;
    final inStock = productInStock(product);
    final priceMap = asJsonMap(product['price']);
    final priceText = priceFormatted(priceMap);
    final rawPrice = priceMap?['raw'];
    final isZeroUnpurchasable =
        !purchasable && (rawPrice == null || (rawPrice is num && rawPrice <= 0));
    final showPrice = priceText.isNotEmpty && !isZeroUnpurchasable;
    final onSale = productOnSale(product);
    final regularMap = asJsonMap(product['regular_price']);
    final regularText = priceFormatted(regularMap);
    final rating = _parseRating(product['average_rating'] ?? product['rating']);
    final thumbUrl = productThumbnailUrl(product);
    final excerpt = _stripHtml(product['short_description']?.toString() ?? '');

    return _ShopProductInfo(
      id: id,
      slug: slug,
      name: name,
      isVariable: isVariable,
      purchasable: purchasable,
      stockKnown: stockKnown,
      inStock: inStock,
      priceText: priceText,
      regularText: regularText,
      showPrice: showPrice,
      onSale: onSale,
      rating: rating,
      thumbUrl: thumbUrl,
      excerpt: excerpt,
    );
  }

  final int id;
  final String slug;
  final String name;
  final bool isVariable;
  final bool purchasable;
  final bool stockKnown;
  final bool inStock;
  final String priceText;
  final String regularText;
  final bool showPrice;
  final bool onSale;
  final double? rating;
  final String? thumbUrl;
  final String excerpt;

  bool get isOutOfStock => stockKnown && !inStock;

  bool canShowBuyAction({required bool cartEnabled}) {
    return cartEnabled &&
        purchasable &&
        !isOutOfStock &&
        (isVariable || (id > 0 && showPrice));
  }

  static double? _parseRating(dynamic avg) {
    if (avg is num && avg > 0) return avg.toDouble();
    if (avg is String) {
      final parsed = double.tryParse(avg);
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  static String _stripHtml(String input) {
    if (input.isEmpty) return '';
    final stripped = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
    return decodeHtmlEntities(stripped).replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

/// Product item modeled after the Novacell website Shop section (grid & list).
class NovacellShopProductCard extends ConsumerStatefulWidget {
  const NovacellShopProductCard({
    super.key,
    required this.product,
    this.cardConfig = ProductCardUiConfig.defaults,
    this.layout = CatalogLayout.grid,
    this.stretchHeight = false,
  });

  final JsonMap product;
  final ProductCardUiConfig cardConfig;
  final CatalogLayout layout;
  final bool stretchHeight;

  @override
  ConsumerState<NovacellShopProductCard> createState() =>
      _NovacellShopProductCardState();
}

class _NovacellShopProductCardState
    extends ConsumerState<NovacellShopProductCard> {
  bool _adding = false;

  void _openDetails(String slug) {
    if (slug.isEmpty) return;
    context.push('/products/$slug');
  }

  Future<void> _addToCart(_ShopProductInfo info) async {
    if (_adding) return;
    if (!ref.read(isLoggedInProvider)) {
      final authenticated = await context.push<bool>(
        '/auth/login?require_auth=1',
      );
      if (!mounted ||
          (authenticated != true && !ref.read(isLoggedInProvider))) {
        return;
      }
    }
    setState(() => _adding = true);
    try {
      await ref
          .read(cartProvider.notifier)
          .addProduct(productId: info.id, quantity: 1);
      if (mounted) {
        SnackBarHelper.showMessage(context, context.l10n.addedToCart);
      }
    } on StoreFuseApiException catch (e) {
      if (mounted) {
        SnackBarHelper.showException(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _adding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _ShopProductInfo.fromJson(widget.product, context.l10n.product);
    final modules = ref.watch(bootstrapProvider).valueOrNull?.modules ?? {};
    final cartEnabled = modules['cart'] != false;
    final canBuy = info.canShowBuyAction(cartEnabled: cartEnabled);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? theme.colorScheme.surface : Colors.white;
    final borderColor = isDark
        ? theme.colorScheme.outlineVariant
        : const Color(0xFFEBEAEA);
    final titleColor = isDark
        ? theme.colorScheme.onSurface
        : const Color(0xFF333333);
    final excerptColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF64748B);

    final openDetails =
        info.slug.isEmpty ? null : () => _openDetails(info.slug);
    final onAddOrSelect = info.isVariable
        ? () => _openDetails(info.slug)
        : () => _addToCart(info);

    if (widget.layout == CatalogLayout.list) {
      return _buildListCard(
        context: context,
        theme: theme,
        info: info,
        canBuy: canBuy,
        cardBg: cardBg,
        borderColor: borderColor,
        titleColor: titleColor,
        excerptColor: excerptColor,
        openDetails: openDetails,
        onAddOrSelect: onAddOrSelect,
      );
    }

    return _buildGridCard(
      context: context,
      theme: theme,
      info: info,
      canBuy: canBuy,
      cardBg: cardBg,
      borderColor: borderColor,
      titleColor: titleColor,
      openDetails: openDetails,
      onAddOrSelect: onAddOrSelect,
    );
  }

  Widget _buildGridCard({
    required BuildContext context,
    required ThemeData theme,
    required _ShopProductInfo info,
    required bool canBuy,
    required Color cardBg,
    required Color borderColor,
    required Color titleColor,
    required VoidCallback? openDetails,
    required VoidCallback onAddOrSelect,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black26 : const Color(0x14000000),
            offset: const Offset(0, 1.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize:
                widget.stretchHeight ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: openDetails,
                    child: _ShopProductImage(
                      thumbUrl: info.thumbUrl,
                      showSaleBadge:
                          widget.cardConfig.showSaleBadge && info.onSale,
                      showOutOfStockBar:
                          widget.cardConfig.showStockBadge && info.isOutOfStock,
                      aspectRatio: 16 / 9,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: openDetails,
                          child: Text(
                            info.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: titleColor,
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (info.showPrice ||
                            (widget.cardConfig.showRating &&
                                info.rating != null)) ...[
                          const SizedBox(height: 8),
                          _ShopPriceAndRatingRow(
                            info: info,
                            showRating: widget.cardConfig.showRating,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _DoubleHairlineDivider(),
                    const SizedBox(height: 8),
                    _ShopProductActionRow(
                      canBuy: canBuy,
                      isVariable: info.isVariable,
                      adding: _adding,
                      onAddOrSelect: onAddOrSelect,
                      onDetails: openDetails,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListCard({
    required BuildContext context,
    required ThemeData theme,
    required _ShopProductInfo info,
    required bool canBuy,
    required Color cardBg,
    required Color borderColor,
    required Color titleColor,
    required Color excerptColor,
    required VoidCallback? openDetails,
    required VoidCallback onAddOrSelect,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: openDetails,
                    child: SizedBox(
                      width: 112,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: _ShopProductImage(
                            thumbUrl: info.thumbUrl,
                            showSaleBadge:
                                widget.cardConfig.showSaleBadge && info.onSale,
                            showOutOfStockBar:
                                widget.cardConfig.showStockBadge &&
                                info.isOutOfStock,
                            aspectRatio: 4 / 3,
                            compactBadges: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: openDetails,
                          child: Text(
                            info.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: titleColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (info.showPrice ||
                            (widget.cardConfig.showRating &&
                                info.rating != null)) ...[
                          const SizedBox(height: 6),
                          _ShopPriceAndRatingRow(
                            info: info,
                            showRating: widget.cardConfig.showRating,
                          ),
                        ],
                        if (info.excerpt.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            info.excerpt,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: excerptColor,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _DoubleHairlineDivider(),
              const SizedBox(height: 6),
              _ShopProductActionRow(
                canBuy: canBuy,
                isVariable: info.isVariable,
                adding: _adding,
                onAddOrSelect: onAddOrSelect,
                onDetails: openDetails,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopProductImage extends StatelessWidget {
  const _ShopProductImage({
    required this.thumbUrl,
    required this.showSaleBadge,
    required this.showOutOfStockBar,
    required this.aspectRatio,
    this.compactBadges = false,
  });

  final String? thumbUrl;
  final bool showSaleBadge;
  final bool showOutOfStockBar;
  final double aspectRatio;
  final bool compactBadges;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final imageBg = isDark
        ? theme.colorScheme.surfaceContainerLow
        : Colors.white;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ColoredBox(
        color: imageBg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbUrl != null && thumbUrl!.isNotEmpty)
              Padding(
                padding: EdgeInsets.all(compactBadges ? 4 : 6),
                child: CachedNetworkImage(
                  imageUrl: thumbUrl!,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => ColoredBox(
                    color: isDark
                        ? theme.colorScheme.surfaceContainerHighest
                        : const Color(0xFFF8FAFC),
                  ),
                  errorWidget: (_, _, _) => Icon(
                    Icons.image_not_supported_outlined,
                    color: theme.colorScheme.outline,
                    size: compactBadges ? 24 : 36,
                  ),
                ),
              )
            else
              ColoredBox(
                color: isDark
                    ? theme.colorScheme.surfaceContainerHighest
                    : const Color(0xFFF6F6F6),
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: theme.colorScheme.outline,
                  size: compactBadges ? 24 : 36,
                ),
              ),
            if (showOutOfStockBar)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ColoredBox(
                  color: const Color(0xE6D20000),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: compactBadges ? 3 : 5,
                    ),
                    child: Text(
                      context.l10n.outOfStock.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compactBadges ? 9 : 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ),
            if (showSaleBadge)
              PositionedDirectional(
                top: showOutOfStockBar ? (compactBadges ? 22 : 28) : 8,
                start: 8,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compactBadges ? 6 : 10,
                    vertical: compactBadges ? 2 : 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF595F6B),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    context.l10n.sale,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compactBadges ? 10 : 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopPriceAndRatingRow extends StatelessWidget {
  const _ShopPriceAndRatingRow({
    required this.info,
    required this.showRating,
  });

  final _ShopProductInfo info;
  final bool showRating;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final priceColor = isDark
        ? theme.colorScheme.onSurface
        : const Color(0xFF595F6B);
    final mutedColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF747474);
    final hasRating = showRating && info.rating != null;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          if (info.showPrice)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 2,
              children: [
                if (info.onSale && info.regularText.isNotEmpty)
                  Text(
                    info.regularText,
                    semanticsLabel: context.l10n.originalPrice(
                      info.regularText,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: mutedColor,
                      fontSize: 13,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                Text(
                  info.priceText,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: priceColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          if (hasRating) _FiveStarRating(rating: info.rating!),
        ],
      ),
    );
  }
}

class _FiveStarRating extends StatelessWidget {
  const _FiveStarRating({required this.rating});

  final double rating;

  @override
  Widget build(BuildContext context) {
    final filledColor = Colors.amber[700] ?? const Color(0xFFD99B26);
    final emptyColor = Theme.of(context).brightness == Brightness.dark
        ? Colors.white24
        : const Color(0xFFCBD5E1);

    return Semantics(
      label: context.l10n.averageRating(rating.toStringAsFixed(1)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (i) {
          final threshold = i + 1;
          final IconData icon;
          final Color color;
          if (rating >= threshold - 0.25) {
            icon = Icons.star;
            color = filledColor;
          } else if (rating >= i + 0.25) {
            icon = Icons.star_half;
            color = filledColor;
          } else {
            icon = Icons.star_border;
            color = emptyColor;
          }
          return Icon(icon, size: 15, color: color);
        }),
      ),
    );
  }
}

class _DoubleHairlineDivider extends StatelessWidget {
  const _DoubleHairlineDivider();

  @override
  Widget build(BuildContext context) {
    final sepColor = Theme.of(context).brightness == Brightness.dark
        ? Theme.of(context).colorScheme.outlineVariant
        : const Color(0xFFE0DEDE);
    return Container(
      height: 5,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: sepColor, width: 1),
          bottom: BorderSide(color: sepColor, width: 1),
        ),
      ),
    );
  }
}

class _ShopProductActionRow extends StatelessWidget {
  const _ShopProductActionRow({
    required this.canBuy,
    required this.isVariable,
    required this.adding,
    required this.onAddOrSelect,
    required this.onDetails,
  });

  final bool canBuy;
  final bool isVariable;
  final bool adding;
  final VoidCallback onAddOrSelect;
  final VoidCallback? onDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryTextColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : const Color(0xFF595F6B);
    final primaryTextColor = isDark
        ? theme.colorScheme.primary
        : novacellAppBarColor;

    if (!canBuy) {
      return Center(
        child: _FooterActionLink(
          icon: Icons.format_list_bulleted,
          label: context.l10n.details,
          color: secondaryTextColor,
          onTap: onDetails,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          _FooterActionLink(
            icon: isVariable
                ? Icons.tune_outlined
                : Icons.shopping_cart_outlined,
            label: isVariable
                ? context.l10n.selectOptions
                : context.l10n.addToCart,
            color: primaryTextColor,
            loading: adding,
            onTap: adding ? null : onAddOrSelect,
          ),
          _FooterActionLink(
            icon: Icons.format_list_bulleted,
            label: context.l10n.details,
            color: secondaryTextColor,
            onTap: onDetails,
          ),
        ],
      ),
    );
  }
}

class _FooterActionLink extends StatelessWidget {
  const _FooterActionLink({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: color,
                ),
              )
            else
              Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
