import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:storefuse_app/features/auth/auth_session_provider.dart';
import 'package:storefuse_app/features/bootstrap/bootstrap_provider.dart';
import 'package:storefuse_app/features/cart/cart_provider.dart';

void main() {
  test('cartCountProvider reads item_count from bootstrap cart when logged in', () async {
    final container = ProviderContainer(
      overrides: [
        isLoggedInProvider.overrideWithValue(true),
        bootstrapProvider.overrideWith(
          () => _StaticBootstrapNotifier(
            BootstrapState(
              loading: false,
              cartData: {'item_count': 3},
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);
    expect(container.read(cartCountProvider), 3);
  });

  test('cartCountProvider stays 0 when logged out', () async {
    final container = ProviderContainer(
      overrides: [
        isLoggedInProvider.overrideWithValue(false),
        bootstrapProvider.overrideWith(
          () => _StaticBootstrapNotifier(
            BootstrapState(
              loading: false,
              cartData: {'item_count': 3},
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);
    expect(container.read(cartCountProvider), 0);
  });
}

class _StaticBootstrapNotifier extends BootstrapNotifier {
  _StaticBootstrapNotifier(this._state);

  final BootstrapState _state;

  @override
  Future<BootstrapState> build() async => _state;
}
