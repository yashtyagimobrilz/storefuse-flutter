import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/providers/providers.dart';
import '../../l10n/l10n_context.dart';
import '../cart/cart_provider.dart';

@visibleForTesting
enum CheckoutNavAction {
  allow,
  rewriteLocalHost,
  blockSubframeSilent,
  errorUnsupportedScheme,
  errorDestinationDisabled,
}

/// Classifies a WebView navigation request so embedded payment SDK iframes
/// (Stripe Elements, PayPal buttons, reCAPTCHA, 3DS subframes) are allowed
/// without triggering main-frame destination errors, while top-level navigations
/// remain restricted to the store origin or Bridge-approved `paymentOrigins`.
@visibleForTesting
CheckoutNavAction evaluateCheckoutNavigation({
  required Uri? original,
  required Uri? resolved,
  required Uri storeBaseUri,
  required List<String> paymentOrigins,
  required bool isMainFrame,
}) {
  if (!isMainFrame) {
    if (original == null) return CheckoutNavAction.blockSubframeSilent;
    const allowedSubframeSchemes = {'https', 'about', 'blob', 'data'};
    if (allowedSubframeSchemes.contains(original.scheme)) {
      return CheckoutNavAction.allow;
    }
    if (original.scheme == 'http' &&
        resolved != null &&
        resolved.origin == storeBaseUri.origin) {
      return CheckoutNavAction.allow;
    }
    return CheckoutNavAction.blockSubframeSilent;
  }

  if (original == null || !{'http', 'https'}.contains(original.scheme)) {
    return CheckoutNavAction.errorUnsupportedScheme;
  }
  final uri = resolved ?? original;
  final allowed =
      uri.origin == storeBaseUri.origin ||
      (uri.scheme == 'https' && paymentOrigins.contains(uri.origin));
  if (!allowed) {
    return CheckoutNavAction.errorDestinationDisabled;
  }
  if (original != uri) {
    return CheckoutNavAction.rewriteLocalHost;
  }
  return CheckoutNavAction.allow;
}

/// Builds a same-origin auto-submitting POST form document for the checkout
/// handoff token so WebViews send the store's `Origin` and `Sec-Fetch-Site:
/// same-origin` headers rather than `Origin: null` from a blank context.
@visibleForTesting
String buildCheckoutHandoffHtml(Uri uri, String handoffToken) {
  const escape = HtmlEscape(HtmlEscapeMode.attribute);
  final action = escape.convert(uri.toString());
  final token = escape.convert(handoffToken);
  return '<!doctype html><html><body>'
      '<form id="storefuse-handoff" method="POST" action="$action" '
      'enctype="application/x-www-form-urlencoded">'
      '<input type="hidden" name="token" value="$token">'
      '</form>'
      '<script>document.getElementById("storefuse-handoff").submit();</script>'
      '</body></html>';
}

enum _CheckoutWebError {
  loadFailed,
  unsupportedPaymentLink,
  paymentDestinationDisabled,
  unapprovedDestination,
  unableToOpen,
  orderNotVerified,
}

class CheckoutWebViewScreen extends ConsumerStatefulWidget {
  const CheckoutWebViewScreen({
    super.key,
    required this.initialUrl,
    this.handoffToken,
    this.paymentOrigins = const [],
  });
  final String initialUrl;
  final String? handoffToken;
  final List<String> paymentOrigins;

  @override
  ConsumerState<CheckoutWebViewScreen> createState() =>
      _CheckoutWebViewScreenState();
}

class _CheckoutWebViewScreenState extends ConsumerState<CheckoutWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  _CheckoutWebError? _error;
  bool _verifying = false;
  bool _orderVerified = false;

  Uri _localUrl(Uri uri) {
    final env = ref.read(appEnvProvider);
    final base = Uri.parse(env.bridgeBaseUrl);
    const local = {'localhost', '127.0.0.1', '10.0.2.2'};
    if (!env.isProd && local.contains(uri.host) && local.contains(base.host)) {
      return uri.replace(
        host: base.host,
        port: base.hasPort ? base.port : null,
      );
    }
    return uri;
  }

  bool _storeOrigin(Uri uri) =>
      uri.origin == Uri.parse(ref.read(appEnvProvider).bridgeBaseUrl).origin;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            if (mounted) setState(() => _progress = value);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() => _error = _CheckoutWebError.loadFailed);
            }
          },
          onNavigationRequest: (request) async {
            final original = Uri.tryParse(request.url);
            final uri = original == null ? null : _localUrl(original);
            final storeBase = Uri.parse(ref.read(appEnvProvider).bridgeBaseUrl);
            final action = evaluateCheckoutNavigation(
              original: original,
              resolved: uri,
              storeBaseUri: storeBase,
              paymentOrigins: widget.paymentOrigins,
              isMainFrame: request.isMainFrame,
            );
            switch (action) {
              case CheckoutNavAction.blockSubframeSilent:
                if (kDebugMode) {
                  debugPrint(
                    '[CheckoutWebView] Blocked subframe URL: ${request.url}',
                  );
                }
                return NavigationDecision.prevent;
              case CheckoutNavAction.errorUnsupportedScheme:
                if (mounted) {
                  setState(
                    () => _error = _CheckoutWebError.unsupportedPaymentLink,
                  );
                }
                return NavigationDecision.prevent;
              case CheckoutNavAction.errorDestinationDisabled:
                if (kDebugMode) {
                  debugPrint(
                    '[CheckoutWebView] Blocked unapproved main-frame origin '
                    '${uri?.origin ?? request.url} '
                    '(paymentOrigins=${widget.paymentOrigins})',
                  );
                }
                if (mounted) {
                  setState(
                    () => _error = _CheckoutWebError.paymentDestinationDisabled,
                  );
                }
                return NavigationDecision.prevent;
              case CheckoutNavAction.rewriteLocalHost:
                if (uri != null) {
                  if (await _maybeComplete(uri)) {
                    return NavigationDecision.prevent;
                  }
                  await _controller.loadRequest(uri);
                }
                return NavigationDecision.prevent;
              case CheckoutNavAction.allow:
                if (request.isMainFrame &&
                    uri != null &&
                    await _maybeComplete(uri)) {
                  return NavigationDecision.prevent;
                }
                return NavigationDecision.navigate;
            }
          },
          onPageFinished: (url) {
            final parsed = Uri.tryParse(url);
            if (parsed != null) {
              _maybeComplete(_localUrl(parsed));
            }
          },
        ),
      );
    _load();
  }

  Future<void> _load() async {
    try {
      final uri = _localUrl(Uri.parse(widget.initialUrl));
      if (!_storeOrigin(uri) && !widget.paymentOrigins.contains(uri.origin)) {
        if (mounted) {
          setState(() => _error = _CheckoutWebError.unapprovedDestination);
        }
        return;
      }
      final handoffToken = widget.handoffToken;
      if (handoffToken != null && handoffToken.isNotEmpty) {
        await WebViewCookieManager().clearCookies();
        await _controller.loadHtmlString(
          buildCheckoutHandoffHtml(uri, handoffToken),
          baseUrl: '${uri.origin}/',
        );
      } else {
        await _controller.loadRequest(uri);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = _CheckoutWebError.unableToOpen);
      }
    }
  }

  Future<bool> _maybeComplete(Uri uri) async {
    final key = uri.queryParameters['key'];
    if (!_storeOrigin(uri) ||
        !uri.pathSegments.contains('order-received') ||
        key == null ||
        !RegExp(r'^wc_order_[a-zA-Z0-9]+$').hasMatch(key)) {
      return false;
    }
    if (_verifying) return true;
    _verifying = true;
    try {
      final client = await ref.read(apiClientProvider.future);
      await client.getOrderByKey(
        key,
      ); // Verify ownership and server order state.
      await ref.read(cartProvider.notifier).refresh();
      _orderVerified = true;
      if (mounted) context.go('/orders/confirm/$key');
    } catch (_) {
      _verifying = false;
      if (mounted) {
        setState(() => _error = _CheckoutWebError.orderNotVerified);
      }
    }
    return true;
  }

  String _localizedError(BuildContext context, _CheckoutWebError error) {
    return switch (error) {
      _CheckoutWebError.loadFailed => context.l10n.checkoutCouldNotLoad,
      _CheckoutWebError.unsupportedPaymentLink =>
        context.l10n.paymentLinkNeedsAdapter,
      _CheckoutWebError.paymentDestinationDisabled =>
        context.l10n.paymentDestinationDisabled,
      _CheckoutWebError.unapprovedDestination =>
        context.l10n.unapprovedCheckoutDestination,
      _CheckoutWebError.unableToOpen => context.l10n.unableToOpenCheckout,
      _CheckoutWebError.orderNotVerified =>
        context.l10n.weCouldNotVerifyTheOrderYetCheckYourOrdersBeforeTryingAgain,
    };
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && mounted) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(_orderVerified);
        } else {
          context.go('/cart');
        }
      }
    },
    child: Scaffold(
      appBar: AppBar(title: Text(context.l10n.secureCheckout)),
      body: Column(
        children: [
          if (_progress < 100 || _verifying)
            LinearProgressIndicator(value: _verifying ? null : _progress / 100),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_localizedError(context, _error!)),
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    ),
  );
}
