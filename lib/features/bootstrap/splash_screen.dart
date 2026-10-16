import '../../l10n/l10n_context.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/env.dart';
import '../../core/providers/providers.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/store_logo.dart';
import '../../core/widgets/storefuse_brand.dart';
import 'bootstrap_provider.dart';
import 'store_branding.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _slowTimer;
  var _showSlowMessage = false;

  @override
  void initState() {
    super.initState();
    _slowTimer = Timer(Duration(seconds: 10), () {
      if (mounted) setState(() => _showSlowMessage = true);
    });
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  void _goHomeIfReady(BuildContext context, BootstrapState state) {
    if (!state.loading &&
        state.error == null &&
        !state.bridgeVersionUnsupported) {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(bootstrapProvider);
    final env = ref.watch(appEnvProvider);
    final storeName = ref.watch(storeNameProvider);
    final logoUrl = ref.watch(storeLogoUrlProvider);
    final tagline = ref.watch(storeTaglineProvider);

    ref.listen(bootstrapProvider, (prev, next) {
      next.whenData((data) => _goHomeIfReady(context, data));
    });

    final ready = bootstrap.valueOrNull;
    if (ready != null &&
        !ready.loading &&
        ready.error == null &&
        !ready.bridgeVersionUnsupported) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _goHomeIfReady(context, ready);
      });
    }

    return Scaffold(
      body: bootstrap.when(
        loading: () => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StoreLogo(
                logoUrl: logoUrl,
                height: 64,
                fallback: StoreFuseBrandLockup(
                  name: storeName,
                  markSize: 64,
                  textStyle: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (tagline != null) ...[
                SizedBox(height: 8),
                Text(tagline, style: Theme.of(context).textTheme.bodyMedium),
              ],
              SizedBox(height: 24),
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text(
                _showSlowMessage
                    ? context.l10n.takingTooLong
                    : context.l10n.connectingToYourStore,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (_showSlowMessage) ...[
                SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: () =>
                      ref.read(bootstrapProvider.notifier).refresh(),
                  child: Text(context.l10n.retry),
                ),
              ],
              if (!env.isProd || kDebugMode) ...[
                SizedBox(height: 16),
                Text(
                  env.isProd ? env.apiBaseUrl : env.bridgeBaseUrl,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (kDebugMode && env.bridgeBaseUrl.contains('10.0.2.2')) ...[
                  SizedBox(height: 8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'Local dev URL. Hot restart cannot switch stores - '
                      'stop the app, then Run with '
                      '"StoreFuse (prod, dart_defines.local.json)" or '
                      'scripts/run_android_prod.ps1.',
                      style: Theme.of(context).textTheme.labelSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        error: (e, _) => ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(bootstrapProvider),
        ),
        data: (data) {
          if (data.error != null) {
            return ErrorView.fromException(
              data.error!,
              onRetry: () => ref.read(bootstrapProvider.notifier).refresh(),
            );
          }
          if (data.bridgeVersionUnsupported) {
            final version = data.statusData?['version'] ?? 'unknown';
            return ErrorView(
              message:
                  '${context.l10n.bridgeMinVersionError(version.toString(), AppEnv.minSupportedBridgeVersion)} '
                  '${context.l10n.updateTheStorefuseBridgePluginOnWordpress}',
              onRetry: () => ref.read(bootstrapProvider.notifier).refresh(),
            );
          }
          return Center(
            child: StoreLogo(
              logoUrl: logoUrl,
              height: 64,
              fallback: StoreFuseBrandLockup(
                name: storeName,
                markSize: 64,
                textStyle: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          );
        },
      ),
    );
  }
}
