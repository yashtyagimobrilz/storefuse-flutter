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
import '../../core/widgets/error_view.dart';
import '../../core/widgets/guest_login_prompt.dart';
import '../../core/widgets/cached_thumbnail.dart';
import '../../core/widgets/price_text.dart';
import '../../core/widgets/quantity_selector.dart';
import '../auth/auth_session_provider.dart';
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
  final _couponFocusNode = FocusNode();
  final _removingCoupons = <String>{};
  late final Future<Map<String, dynamic>> _recovery;
  String? _activeQuantityKey;
  QuantitySelectorSession? _activeQuantitySession;
  bool _couponFocused = false;

  @override
  void initState() {
    super.initState();
    _recovery = _loadRecovery();
    _couponFocusNode.addListener(_handleCouponFocusChange);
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
    _couponFocusNode.removeListener(_handleCouponFocusChange);
    _couponFocusNode.dispose();
    _couponController.dispose();
    super.dispose();
  }

  void _handleCouponFocusChange() {
    if (!mounted) return;
    setState(() => _couponFocused = _couponFocusNode.hasFocus);
  }

  void _handleQuantityEditingChanged(
    String lineKey,
    QuantitySelectorSession? session,
  ) {
    if (!mounted) return;
    if (session != null) {
      setState(() {
        _activeQuantityKey = lineKey;
        _activeQuantitySession = session;
      });
    } else if (_activeQuantityKey == lineKey) {
      setState(() {
        _activeQuantityKey = null;
        _activeQuantitySession = null;
      });
    }
  }

  Future<void> _refresh() => ref.read(cartProvider.notifier).refresh();

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    FocusScope.of(context).unfocus();
    if (code.isEmpty) return;
    try {
      await ref.read(cartProvider.notifier).applyCoupon(code);
      if (mounted) {
        _couponController.clear();
      }
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      SnackBarHelper.showException(context, e);
    } catch (e) {
      if (!mounted) return;
      showStoreError(context, e);
    }
  }

  Future<void> _removeCoupon(String code) async {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty || _removingCoupons.contains(normalized)) return;
    setState(() => _removingCoupons.add(normalized));
    try {
      await ref.read(cartProvider.notifier).removeCoupon(code);
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      SnackBarHelper.showException(context, e);
    } catch (e) {
      if (!mounted) return;
      showStoreError(context, e);
    } finally {
      if (mounted) {
        setState(() => _removingCoupons.remove(normalized));
      }
    }
  }

  Future<void> _removeCartLine(String key) async {
    if (key.isEmpty) return;
    try {
      await ref.read(cartProvider.notifier).removeLine(key);
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      SnackBarHelper.showException(context, e);
    } catch (e) {
      if (!mounted) return;
      showStoreError(context, e);
    }
  }

  void _openEmptyCta(BuildContext context, String href) {
    final route = storeHrefToRoute(href);
    if (route == null) return;
    context.go(route);
  }

  Widget _buildCartFooter({
    required BuildContext context,
    required CartState cart,
    required CartScreenUiConfig cartUi,
    required double freeShippingThreshold,
    required String? freeShippingLabel,
    required JsonMap? totals,
    required List<JsonMap> coupons,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Wrap(
              spacing: 8,
              children: coupons.map((c) {
                final code = c['code']?.toString() ?? '';
                final isRemoving =
                    _removingCoupons.contains(code.trim().toLowerCase());
                return InputChip(
                  key: ValueKey('coupon_chip_$code'),
                  label: Text(code),
                  deleteIcon: isRemoving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onDeleted: code.isEmpty ? null : () => _removeCoupon(code),
                );
              }).toList(),
            ),
          ),
        if (cartUi.showCoupon)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponController,
                    focusNode: _couponFocusNode,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _applyCoupon(),
                    decoration: InputDecoration(
                      labelText: context.l10n.couponCode,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.check),
                  onPressed: cart.loading ? null : _applyCoupon,
                ),
              ],
            ),
          ),
        if (totals != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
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
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.shipping,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        PriceText(price: asJsonMap(totals['shipping'])),
                      ],
                    ),
                  ],
                  if (((asJsonMap(totals['tax'])?['raw'] as num?)
                              ?.toDouble() ??
                          0) >
                      0) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.tax,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        PriceText(price: asJsonMap(totals['tax'])),
                      ],
                    ),
                  ],
                  const Padding(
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
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(isLoggedInProvider);
    if (!loggedIn) {
      final session = ref.watch(authSessionProvider);
      return AppScaffold(
        title: context.l10n.cart,
        body: session.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) {
            if (e is AuthSessionUnavailableException) {
              return ErrorView(
                message: e.localizedMessage(context),
                isOffline: e.isOffline,
                onRetry: () => ref.invalidate(authSessionProvider),
              );
            }
            return ErrorView(
              message: e.toString(),
              onRetry: () => ref.invalidate(authSessionProvider),
            );
          },
          data: (_) => MandatoryAuthGate(
            icon: Icons.shopping_cart_outlined,
            title: context.l10n.signInRequired,
            message: context.l10n.signInRequiredForCartAndPurchase,
          ),
        ),
      );
    }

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
    final isKeyboardEditing = _activeQuantitySession != null || _couponFocused;

    return AppScaffold(
      title: context.l10n.cart,
      body: cart.loading && data == null
          ? const Center(child: CircularProgressIndicator())
          : GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: Column(
                children: [
                  FutureBuilder<Map<String, dynamic>>(
                    future: _recovery,
                    builder: (context, snapshot) {
                      final pending = snapshot.data?['pending'] == true;
                      final key = snapshot.data?['key']?.toString();
                      if (!pending && (key == null || key.isEmpty)) {
                        return const SizedBox.shrink();
                      }
                      return ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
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
                        onTap: () async {
                          await context.push(
                            pending ? '/checkout' : '/orders/confirm/$key',
                          );
                          if (mounted) {
                            await _refresh();
                          }
                        },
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
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                EmptyStateView(
                                  title: context.l10n.yourCartIsEmpty,
                                  actionLabel: context.l10n.continueShopping,
                                  onAction: () => _openEmptyCta(
                                    context,
                                    cartUi.emptyCtaHref,
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: const EdgeInsets.only(bottom: 16),
                              itemCount: items.length + 1,
                              itemBuilder: (context, index) {
                                if (index == items.length) {
                                  return _buildCartFooter(
                                    context: context,
                                    cart: cart,
                                    cartUi: cartUi,
                                    freeShippingThreshold:
                                        freeShippingThreshold,
                                    freeShippingLabel: freeShippingLabel,
                                    totals: totals,
                                    coupons: coupons,
                                  );
                                }

                                final line = items[index];
                                final key = line['key'] as String? ?? '';
                                final product =
                                    asJsonMap(line['product']) ?? line;
                                final qty = parseInt(
                                  line['quantity'],
                                  fallback: 1,
                                );
                                final thumb = productThumbnailUrl(product);
                                final variationMap = asJsonMap(
                                  line['variation'],
                                );
                                final variationText =
                                    variationMap != null &&
                                        variationMap.isNotEmpty
                                    ? variationMap.entries
                                          .map((e) => '${e.key}: ${e.value}')
                                          .join(' · ')
                                    : null;

                                return Dismissible(
                                  key: ValueKey(key),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    color: Theme.of(context).colorScheme.error,
                                    alignment: AlignmentDirectional.centerEnd,
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 16,
                                    ),
                                    child: const Icon(
                                      Icons.delete,
                                      color: Colors.white,
                                    ),
                                  ),
                                  onDismissed: (_) => _removeCartLine(key),
                                  child: Column(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                cachedThumbnail(
                                                  url: thumb,
                                                  size: 52,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        product['name']
                                                                ?.toString() ??
                                                            context.l10n.item,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleSmall
                                                            ?.copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                      ),
                                                      if (variationText !=
                                                              null &&
                                                          variationText
                                                              .isNotEmpty)
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets.only(
                                                                top: 2,
                                                              ),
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
                                                      const SizedBox(height: 4),
                                                      PriceText(
                                                        price: asJsonMap(
                                                          line['price'] ??
                                                              product['price'],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  key: ValueKey(
                                                    'cart_remove_$key',
                                                  ),
                                                  icon: const Icon(
                                                    Icons.close,
                                                    size: 20,
                                                  ),
                                                  tooltip: context
                                                      .l10n
                                                      .removeFromCart,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  padding: EdgeInsets.zero,
                                                  constraints:
                                                      const BoxConstraints(
                                                        minWidth: 36,
                                                        minHeight: 36,
                                                      ),
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                  onPressed:
                                                      cart.loading ||
                                                          key.isEmpty
                                                      ? null
                                                      : () => _removeCartLine(
                                                          key,
                                                        ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Align(
                                              alignment:
                                                  AlignmentDirectional.centerEnd,
                                              child: QuantitySelector(
                                                key: ValueKey('qty_ctrl_$key'),
                                                inputKey: ValueKey(
                                                  'cart_qty_input_$key',
                                                ),
                                                quantity: qty,
                                                enabled: !cart.loading,
                                                minQuantity: 0,
                                                showQuickMenu: true,
                                                onQuantityChanged: (newQty) =>
                                                    ref
                                                        .read(
                                                          cartProvider.notifier,
                                                        )
                                                        .updateLine(
                                                          key: key,
                                                          quantity: newQty,
                                                        ),
                                                onRemove: () => ref
                                                    .read(cartProvider.notifier)
                                                    .removeLine(key),
                                                onError: (e) {
                                                  if (!context.mounted) return;
                                                  if (e is StoreFuseApiException) {
                                                    SnackBarHelper.showException(
                                                      context,
                                                      e,
                                                    );
                                                  } else {
                                                    showStoreError(context, e);
                                                  }
                                                },
                                                onEditingChanged: (session) =>
                                                    _handleQuantityEditingChanged(
                                                      key,
                                                      session,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 1),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                  if (_activeQuantitySession != null)
                    QuantityKeyboardBar(session: _activeQuantitySession!)
                  else if (items.isNotEmpty && !isKeyboardEditing)
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () async {
                              await context.push('/checkout');
                              if (mounted) {
                                await _refresh();
                              }
                            },
                            child: Text(context.l10n.checkout),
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
