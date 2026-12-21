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

  int get itemCount {
    final rawItems = data?['items'];
    if (rawItems is List) {
      var total = 0;
      for (final item in asJsonList(rawItems)) {
        total += parseInt(item['quantity'], fallback: 1);
      }
      return total;
    }
    return parseInt(data?['item_count']);
  }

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

  Future<void> refresh() async {
    if (!ref.read(isLoggedInProvider)) {
      state = const CartState();
      return;
    }
    state = state.copyWith(loading: true, error: null);
    try {
      final cart = (await _withNonceRecovery(
        (c) async => (await c.getCart()).data,
      ));
      state = CartState(data: cart);
    } on StoreFuseApiException catch (e) {
      state = state.copyWith(loading: false, error: e);
    }
  }

  JsonMap? _findMatchingLine({
    required int productId,
    int? variationId,
  }) {
    final requestedVariation = (variationId == null || variationId == 0)
        ? null
        : variationId;
    for (final line in asJsonList(state.data?['items'])) {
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
    state = state.copyWith(loading: true, error: null);
    try {
      final existing = _findMatchingLine(
        productId: productId,
        variationId: variationId,
      );
      final cart = await _withNonceRecovery((client) async {
        if (client.nonces.wcNonce == null) {
          await client.bootstrapNonces();
        }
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
        return (await client.cartAdd(body)).data;
      });
      state = CartState(data: cart);
    } on StoreFuseApiException catch (e) {
      state = state.copyWith(loading: false, error: e);
      rethrow;
    }
  }

  Future<void> updateLine({required String key, required int quantity}) async {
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
  }

  Future<void> removeLine(String key) async {
    _requireAuthenticated();
    state = state.copyWith(loading: true, error: null);
    try {
      final cart = await _withNonceRecovery(
        (client) async =>
            (await client.cartRemove({'cart_item_key': key, 'key': key})).data,
      );
      state = CartState(data: cart);
    } on StoreFuseApiException catch (e) {
      state = state.copyWith(loading: false, error: e);
      rethrow;
    }
  }

  Future<void> applyCoupon(String code) async {
    _requireAuthenticated();
    final cart = await _withNonceRecovery((client) async {
      if (client.nonces.wcNonce == null) {
        await client.bootstrapNonces();
      }
      return (await client.cartApplyCoupon(code)).data;
    });
    state = CartState(data: cart);
  }

  Future<void> removeCoupon(String code) async {
    _requireAuthenticated();
    final cart = await _withNonceRecovery((client) async {
      if (client.nonces.wcNonce == null) {
        await client.bootstrapNonces();
      }
      return (await client.cartRemoveCoupon(code)).data;
    });
    state = CartState(data: cart);
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).itemCount;
});
