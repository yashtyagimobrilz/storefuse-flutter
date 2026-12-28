import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/storefuse_client.dart' show StoreFuseApiClient;
import '../../core/models/json_helpers.dart';
import '../../core/providers/providers.dart';
import '../auth/auth_session_provider.dart';
import '../bootstrap/bootstrap_provider.dart';

class CartState {
  const CartState({this.data, this.loading = false, this.error});

  final JsonMap? data;
  final bool loading;
  final StoreFuseApiException? error;

  static int totalItemCount(JsonMap? cartData) {
    final rawItems = cartData?['items'];
    if (rawItems is List) {
      var total = 0;
      for (final item in asJsonList(rawItems)) {
        total += parseInt(item['quantity'], fallback: 1);
      }
      return total;
    }
    return parseInt(cartData?['item_count']);
  }

  int get itemCount => totalItemCount(data);

  CartState copyWith({
    JsonMap? data,
    bool? loading,
    StoreFuseApiException? error,
  }) {
    return CartState(
      data: data ?? this.data,
      loading: loading ?? this.loading,
      error: error,
    );
  }
}

class CartNotifier extends Notifier<CartState> {
  Future<void> _mutationQueue = Future.value();

  @override
  CartState build() {
    final loggedIn = ref.watch(isLoggedInProvider);
    if (!loggedIn) return const CartState();
    final bootstrapCart = ref.watch(
      bootstrapProvider.select((s) => s.valueOrNull?.cartData),
    );
    return CartState(data: bootstrapCart);
  }

  void _requireAuthenticated() {
    if (!ref.read(isLoggedInProvider)) {
      throw StoreFuseApiException(
        message:
            'Please sign in or create an account to use your cart and buy products.',
        code: 'auth_required',
        status: 401,
      );
    }
  }

  Future<StoreFuseApiClient> _client() async {
    return ref.read(apiClientProvider.future);
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _mutationQueue = _mutationQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<T> _withNonceRecovery<T>(
    Future<T> Function(StoreFuseApiClient client) action,
  ) async {
    try {
      final client = await _client();
      return await action(client);
    } on StoreFuseApiException catch (e) {
      if (e.code != 'missing_wc_nonce') rethrow;
      final client = await _client();
      await client.bootstrapNonces();
      return action(client);
    }
  }

  Future<void> refresh() {
    return _enqueue(() async {
      if (!ref.read(isLoggedInProvider)) {
        state = const CartState();
        return;
      }
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery(
          (c) async => (await c.getCart()).data,
        );
        state = CartState(data: cart);
      } on StoreFuseApiException catch (e) {
        state = state.copyWith(loading: false, error: e);
      }
    });
  }

  JsonMap? _findMatchingLine({
    JsonMap? cartData,
    required int productId,
    int? variationId,
  }) {
    final requestedVariation = (variationId == null || variationId == 0)
        ? null
        : variationId;
    for (final line in asJsonList((cartData ?? state.data)?['items'])) {
      final nestedProduct = asJsonMap(line['product']);
      final lineProductId = parseInt(
        line['product_id'] ?? nestedProduct?['id'],
      );
      final rawVariation = parseInt(line['variation_id']);
      final lineVariation = rawVariation == 0 ? null : rawVariation;
      final key = line['key']?.toString() ?? '';
      if (key.isNotEmpty &&
          lineProductId == productId &&
          lineVariation == requestedVariation) {
        return line;
      }
    }
    return null;
  }

  Future<void> addProduct({
    required int productId,
    int quantity = 1,
    int? variationId,
  }) async {
    _requireAuthenticated();
    await _enqueue(() async {
      _requireAuthenticated();
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery((client) async {
          if (client.nonces.wcNonce == null) {
            await client.bootstrapNonces();
          }
          final currentCart = state.data ?? (await client.getCart()).data;
          final beforeTotal = CartState.totalItemCount(currentCart);
          final existing = _findMatchingLine(
            cartData: currentCart,
            productId: productId,
            variationId: variationId,
          );
          if (existing != null) {
            final key = existing['key'].toString();
            final existingQty = parseInt(existing['quantity'], fallback: 1);
            return (await client.cartUpdate({
              'cart_item_key': key,
              'key': key,
              'quantity': existingQty + quantity,
            })).data;
          }
          final body = <String, dynamic>{
            'product_id': productId,
            'quantity': quantity,
            'variation_id': ?variationId,
          };
          final addedCart = (await client.cartAdd(body)).data;
          if (CartState.totalItemCount(addedCart) > beforeTotal) {
            return addedCart;
          }
          // StoreFuse Bridge /cart/add can return 200 without adding items whose
          // manage_stock is disabled when the cart is already non-empty. Fall
          // back to WooCommerce Store API on the shared logged-in session.
          final storeCart = await client.wcStoreCartAdd(
            productId: (variationId != null && variationId > 0)
                ? variationId
                : productId,
            quantity: quantity,
          );
          if (CartState.totalItemCount(storeCart) > beforeTotal) {
            return storeCart;
          }
          throw StoreFuseApiException(
            message: 'Could not add this product to your cart. Please try again.',
            code: 'cart_add_failed',
          );
        });
        state = CartState(data: cart);
      } on StoreFuseApiException catch (e) {
        state = state.copyWith(loading: false, error: e);
        rethrow;
      }
    });
  }

  Future<void> updateLine({required String key, required int quantity}) async {
    _requireAuthenticated();
    await _enqueue(() async {
      _requireAuthenticated();
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery((client) async {
          if (client.nonces.wcNonce == null) {
            await client.bootstrapNonces();
          }
          return (await client.cartUpdate({
            'cart_item_key': key,
            'key': key,
            'quantity': quantity,
          })).data;
        });
        state = CartState(data: cart);
      } on StoreFuseApiException catch (e) {
        state = state.copyWith(loading: false, error: e);
        rethrow;
      }
    });
  }

  Future<void> removeLine(String key) async {
    _requireAuthenticated();
    await _enqueue(() async {
      _requireAuthenticated();
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery((client) async {
          if (client.nonces.wcNonce == null) {
            await client.bootstrapNonces();
          }
          return (await client.cartRemove({
            'cart_item_key': key,
            'key': key,
          })).data;
        });
        state = CartState(data: cart);
      } on StoreFuseApiException catch (e) {
        state = state.copyWith(loading: false, error: e);
        rethrow;
      }
    });
  }

  static bool _hasCoupon(JsonMap? cartData, String code) {
    final target = code.trim().toLowerCase();
    if (target.isEmpty) return false;
    for (final coupon in asJsonList(cartData?['coupons'])) {
      final applied = coupon['code']?.toString().trim().toLowerCase() ?? '';
      if (applied == target) return true;
    }
    return false;
  }

  Future<void> applyCoupon(String code) async {
    _requireAuthenticated();
    await _enqueue(() async {
      _requireAuthenticated();
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery((client) async {
          if (client.nonces.wcNonce == null) {
            await client.bootstrapNonces();
          }
          return (await client.cartApplyCoupon(code)).data;
        });
        state = CartState(data: cart);
      } catch (_) {
        state = state.copyWith(loading: false, error: null);
        rethrow;
      }
    });
  }

  Future<void> removeCoupon(String code) async {
    _requireAuthenticated();
    await _enqueue(() async {
      _requireAuthenticated();
      state = state.copyWith(loading: true, error: null);
      try {
        final cart = await _withNonceRecovery((client) async {
          if (client.nonces.wcNonce == null) {
            await client.bootstrapNonces();
          }
          try {
            final removedCart = (await client.cartRemoveCoupon(code)).data;
            if (!_hasCoupon(removedCart, code)) {
              return removedCart;
            }
          } on StoreFuseApiException catch (e) {
            if (e.isOffline || e.code == 'missing_wc_nonce') {
              rethrow;
            }
          }
          // StoreFuse Bridge DELETE /cart/coupon can fail with "This coupon is
          // not applied to your cart." even when active, or return 200 without
          // removing it. Fall back to WooCommerce Store API on the same session.
          try {
            return await client.wcStoreCartRemoveCoupon(code);
          } on StoreFuseApiException catch (wcError) {
            if (!wcError.isOffline && wcError.code != 'missing_wc_nonce') {
              try {
                final freshCart = (await client.getCart()).data;
                if (!_hasCoupon(freshCart, code)) {
                  return freshCart;
                }
              } catch (_) {}
            }
            rethrow;
          }
        });
        state = CartState(data: cart);
      } catch (_) {
        state = state.copyWith(loading: false, error: null);
        rethrow;
      }
    });
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).itemCount;
});
