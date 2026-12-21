import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/storefuse_client.dart' show StoreFuseApiClient;
import '../../core/models/json_helpers.dart';
import '../../core/providers/providers.dart';
import '../account/wishlist_ids_provider.dart';
import '../auth/auth_session_provider.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../cart/cart_provider.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref);
});

class AuthRepository {
  AuthRepository(this.ref);

  final Ref ref;

  Future<StoreFuseApiClient> _client() => ref.read(apiClientProvider.future);

  Future<void> _finalizeAuthenticatedSession(StoreFuseApiClient client) async {
    final me = (await client.authMe()).data;
    if (me['logged_in'] != true) {
      throw StoreFuseApiException(
        message: 'Sign-in succeeded, but your session could not be verified.',
        code: 'session_not_verified',
        status: 401,
      );
    }
    ref.invalidate(authSessionProvider);
    await ref.read(authSessionProvider.future);
    await ref.read(cartProvider.notifier).refresh();
    try {
      await ref.read(wishlistIdsProvider.notifier).refresh();
    } catch (_) {
      // Wishlist module may be disabled on the store.
    }
    await _registerPushTokenIfConfigured(client);
  }

  Future<void> login({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    final client = await _client();
    await client.bootstrapNonces();
    await client.authLogin({
      'email': email,
      'password': password,
      'remember': remember,
    });
    await _finalizeAuthenticatedSession(client);
  }

  Future<void> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
  }) async {
    final client = await _client();
    await client.bootstrapNonces();
    final trimmedFirst = firstName?.trim();
    final trimmedLast = lastName?.trim();
    await client.authRegister({
      'email': email,
      'password': password,
      if (trimmedFirst != null && trimmedFirst.isNotEmpty)
        'first_name': trimmedFirst,
      if (trimmedLast != null && trimmedLast.isNotEmpty)
        'last_name': trimmedLast,
    });
    await _finalizeAuthenticatedSession(client);
  }

  Future<void> _registerPushTokenIfConfigured(StoreFuseApiClient client) async {
    const enabled = bool.fromEnvironment(
      'REGISTER_DEVICE_TOKEN',
      defaultValue: false,
    );
    if (!enabled && !kDebugMode) return;
    if (ref.read(appEnvProvider).isProd) return;

    final features = asJsonMap(
      ref.read(bootstrapProvider).valueOrNull?.statusData?['features'],
    );
    if (!enabled && !kDebugMode && features?['push_notifications'] != true) {
      return;
    }

    const token = String.fromEnvironment(
      'DEVICE_PUSH_TOKEN',
      defaultValue: 'dev-stub-token',
    );
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios'
        : 'android';
    try {
      await client.registerDeviceToken(token: token, platform: platform);
    } catch (_) {
      // Push delivery still requires merchant FCM/APNs wiring.
    }
  }

  Future<void> logout() async {
    final client = await _client();
    try {
      await client.authLogout();
    } finally {
      await client.clearSessionCookies();
      try {
        await client.bootstrapNonces();
      } catch (_) {
        // Offline logout still clears local cookies and session state.
      }
      ref.invalidate(authSessionProvider);
      ref.invalidate(wishlistIdsProvider);
      await ref.read(cartProvider.notifier).refresh();
    }
  }

  Future<void> forgotPassword(String email) async {
    final client = await _client();
    await client.bootstrapNonces();
    await client.authForgotPassword(email);
  }

  Future<void> resetPassword({
    required String key,
    required String login,
    required String password,
  }) async {
    final client = await _client();
    await client.bootstrapNonces();
    await client.authResetPassword({
      'key': key,
      'login': login,
      'password': password,
    });
  }

  Future<JsonMap> account() async {
    final client = await _client();
    return (await client.getAccount()).data;
  }

  Future<JsonMap> updateAccount(JsonMap body) async {
    final client = await _client();
    return (await client.updateAccount(body)).data;
  }

  Future<JsonMap> addresses() async {
    final client = await _client();
    return (await client.getAddresses()).data;
  }

  Future<void> updateBilling(JsonMap body) async {
    final client = await _client();
    await client.updateBilling(body);
  }

  Future<void> updateShipping(JsonMap body) async {
    final client = await _client();
    await client.updateShipping(body);
  }

  Future<List<JsonMap>> wishlist() async {
    final client = await _client();
    return asJsonList((await client.getWishlist()).data['items']);
  }

  Future<void> wishlistAdd(int productId) async {
    final client = await _client();
    await client.wishlistAdd(productId);
  }

  Future<void> wishlistRemove(int productId) async {
    final client = await _client();
    await client.wishlistRemove(productId);
  }

  Future<List<JsonMap>> downloads() async {
    final client = await _client();
    return listItemsFromPageData((await client.getDownloads()).data);
  }

  Future<void> submitReview({
    required int productId,
    required int rating,
    required String review,
  }) async {
    final client = await _client();
    await client.submitReview(
      body: {
        'product_id': productId,
        'rating': rating,
        'content': review,
        'review': review,
      },
    );
  }

  Future<bool> isLoggedIn() async {
    final client = await _client();
    final me = (await client.authMe()).data;
    return me['logged_in'] == true;
  }
}
