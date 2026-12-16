import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_exception.dart';
import '../../core/providers/providers.dart';
import '../../core/models/json_helpers.dart';
import '../../core/routing/store_href.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/guest_login_prompt.dart';
import '../../core/widgets/cached_thumbnail.dart';
import '../../core/widgets/price_text.dart';
import '../bootstrap/app_ui_config.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'cart_provider.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _couponController = TextEditingController();
  late final Future<Map<String, dynamic>> _recovery;

  @override
  void initState() {
    super.initState();
    _recovery = _loadRecovery();
  }

  Future<Map<String, dynamic>> _loadRecovery() async {
    final client = await ref.read(apiClientProvider.future);
    return {
      'pending': await client.pendingCheckout() != null,
      'key': await client.lastOrderKey(),
    };
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(cartProvider.notifier).refresh();

  void _openEmptyCta(BuildContext context, String href) {
    final route = storeHrefToRoute(href);
    if (route == null) return;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final data = cart.data;
    final items = asJsonList(data?['items']);
    final totals = asJsonMap(data?['totals']);
    final coupons = asJsonList(data?['coupons']);
    final cartUi = ref.watch(appUiConfigProvider).cartScreen;
    final store = asJsonMap(
      ref.watch(bootstrapProvider).valueOrNull?.settingsData?['store'],
    );
    final freeShippingThreshold =
        (store?['free_shipping_threshold'] as num?)?.toDouble() ?? 0;
    final freeShippingLabel = store?['free_shipping_label']?.toString();

    return AppScaffold(
      title: context.l10n.cart,
      body: cart.loading && data == null
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                FutureBuilder<Map<String, dynamic>>(
                  future: _recovery,
                  builder: (context, snapshot) {
                    final pending = snapshot.data?['pending'] == true;
                    final key = snapshot.data?['key']?.toString();
                    if (!pending && (key == null || key.isEmpty)) {
                      return SizedBox.shrink();
                    }
                    return ListTile(
                      leading: Icon(Icons.receipt_long_outlined),
                      title: Text(
                        pending
                            ? context.l10n.recoverPreviousCheckout
                            : context.l10n.viewYourLatestOrder,
                      ),
                      subtitle: pending
                          ? Text(
                              context
                                  .l10n
                                  .checkThePreviousAttemptBeforePlacingAnotherOrder,
                            )
                          : null,
                      onTap: () => context.push(
                        pending ? '/checkout' : '/orders/confirm/$key',
                      ),
                    );
                  },
                ),
                if (cart.error != null)
                  MaterialBanner(
                    content: Text(cart.error!.message),
                    actions: [
                      TextButton(
                        onPressed: _refresh,
                        child: Text(context.l10n.retry),
                      ),
                    ],
                  ),
                if (items.isNotEmpty && cartUi.showGuestPrompt)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: GuestLoginPromptBanner(
                      message: context
                          .l10n
                          .signInToUseYourSavedAddressesAndSpeedUpCheckout,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: items.isEmpty
                        ? ListView(
                            physics: AlwaysScrollableScrollPhysics(),
                            children: [
                              EmptyStateView(
                                title: context.l10n.yourCartIsEmpty,
                                actionLabel: context.l10n.continueShopping,
                                onAction: () =>
                                    _openEmptyCta(context, cartUi.emptyCtaHref),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: AlwaysScrollableScrollPhysics(),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final line = items[index];
                              final key = line['key'] as String? ?? '';
                              final product =
                                  asJsonMap(line['product']) ?? line;
                              final qty = parseInt(
                                line['quantity'],
                                fallback: 1,
                              );
                              final thumb = productThumbnailUrl(product);
                              final variationMap = asJsonMap(line['variation']);
                              final variationText =
                                  variationMap != null &&
                                      variationMap.isNotEmpty
                                  ? variationMap.entries
                                        .map((e) => '${e.key}: ${e.value}')
                                        .join(' Â· ')
                                  : null;
                              return Dismissible(
                                key: ValueKey(key),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  color: Theme.of(context).colorScheme.error,
                                  alignment: AlignmentDirectional.centerEnd,
                                  padding: EdgeInsetsDirectional.only(end: 16),
                                  child: Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                  ),
                                ),
                                onDismissed: (_) => ref
                                    .read(cartProvider.notifier)
                                    .removeLine(key),
                                child: ListTile(
                                  leading: cachedThumbnail(
                                    url: thumb,
                                    size: 48,
                                  ),
                                  title: Text(
                                    product['name']?.toString() ??
                                        context.l10n.item,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (variationText != null &&
                                          variationText.isNotEmpty)
                                        Padding(
                                          padding: EdgeInsets.only(bottom: 2),
                                          child: Text(
                                            variationText,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      PriceText(
                                        price: asJsonMap(
                                          line['price'] ?? product['price'],
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(Icons.remove),
                                        onPressed: qty <= 1
                                            ? () => ref
                                                  .read(cartProvider.notifier)
                                                  .removeLine(key)
                                            : () => ref
                                                  .read(cartProvider.notifier)
                                                  .updateLine(
                                                    key: key,
                                                    quantity: qty - 1,
                                                  ),
                                      ),
                                      Text('$qty'),
                                      IconButton(
                                        icon: Icon(Icons.add),
                                        onPressed: () => ref
                                            .read(cartProvider.notifier)
                                            .updateLine(
                                              key: key,
                                              quantity: qty + 1,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                if (items.isNotEmpty) ...[
                  if (cartUi.showFreeShippingBar &&
                      freeShippingThreshold > 0 &&
                      totals != null)
                    _FreeShippingBar(
                      threshold: freeShippingThreshold,
                      label: freeShippingLabel,
                      subtotalRaw: asJsonMap(totals['subtotal'])?['raw'],
                    ),
                  if (coupons.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Wrap(
                        spacing: 8,
                        children: coupons.map((c) {
                          final code = c['code']?.toString() ?? '';
                          return InputChip(
                            label: Text(code),
                            onDeleted: code.isEmpty
                                ? null
                                : () async {
                                    try {
                                      await ref
                                          .read(cartProvider.notifier)
                                          .removeCoupon(code);
                                    } on StoreFuseApiException catch (e) {
                                      if (context.mounted) {
                                        if (!context.mounted) return;
                                        SnackBarHelper.showException(
                                          context,
                                          e,
                                        );
                                      }
                                    }
                                  },
                          );
                        }).toList(),
                      ),
                    ),
                  if (cartUi.showCoupon)
                    Padding(
                      padding: EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _couponController,
                              decoration: InputDecoration(
                                labelText: context.l10n.couponCode,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.check),
                            onPressed: () async {
                              try {
                                await ref
                                    .read(cartProvider.notifier)
                                    .applyCoupon(_couponController.text.trim());
                              } on StoreFuseApiException catch (e) {
                                if (context.mounted) {
                                  if (!context.mounted) return;
                                  SnackBarHelper.showException(context, e);
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  if (totals != null) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Container(
                        padding: EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest.withAlpha(50),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.outlineVariant.withAlpha(80),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.l10n.cartItemsLabel,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                Text(
                                  context.l10n.pieceCount(cart.itemCount),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.l10n.subtotal,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                PriceText(price: asJsonMap(totals['subtotal'])),
                              ],
                            ),
                            if (((asJsonMap(totals['discount'])?['raw'] as num?)
                                        ?.toDouble() ??
                                    0) >
                                0) ...[
                              SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.l10n.discount,
                                    style: TextStyle(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    '- ${priceFormatted(asJsonMap(totals['discount']))}',
                                    style: TextStyle(
                                      color: Colors.green.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (((asJsonMap(totals['shipping'])?['raw'] as num?)
                                        ?.toDouble() ??
                                    0) >
                                0) ...[
                              SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.l10n.shipping,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                  PriceText(
                                    price: asJsonMap(totals['shipping']),
                                  ),
                                ],
                              ),
                            ],
                            if (((asJsonMap(totals['tax'])?['raw'] as num?)
                                        ?.toDouble() ??
                                    0) >
                                0) ...[
                              SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.l10n.tax,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                  PriceText(price: asJsonMap(totals['tax'])),
                                ],
                              ),
                            ],
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(height: 1),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.l10n.total,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                PriceText(
                                  price: asJsonMap(totals['total']),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  SafeArea(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => context.push('/checkout'),
                          child: Text(context.l10n.checkout),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _FreeShippingBar extends StatelessWidget {
  const _FreeShippingBar({
    required this.threshold,
    required this.label,
    required this.subtotalRaw,
  });

  final double threshold;
  final String? label;
  final dynamic subtotalRaw;

  @override
  Widget build(BuildContext context) {
    final subtotal = subtotalRaw is num ? subtotalRaw.toDouble() : 0.0;
    if (subtotal <= 0) return SizedBox.shrink();
    final progress = (subtotal / threshold).clamp(0.0, 1.0);
    final remaining = threshold - subtotal;
    final message = remaining <= 0
        ? (label?.isNotEmpty == true
              ? label!
              : context.l10n.youQualifyForFreeShipping)
        : (label?.isNotEmpty == true
              ? label!
              : context.l10n.freeShippingRemaining(remaining.toStringAsFixed(0)));

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          SizedBox(height: 6),
          LinearProgressIndicator(value: progress),
        ],
      ),
    );
  }
}
