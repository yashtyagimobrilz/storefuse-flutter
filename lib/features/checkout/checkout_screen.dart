import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/storefuse_client.dart' show StoreFuseApiClient;
import '../../core/models/codice_fiscale.dart';
import '../../core/models/json_helpers.dart';
import '../../core/providers/providers.dart';
import '../../core/ui/show_store_error.dart' show SnackBarHelper;
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/guest_login_prompt.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/price_text.dart';
import '../../l10n/l10n_context.dart';

import '../auth/auth_session_provider.dart';
import '../bootstrap/app_ui_config.dart';
import '../bootstrap/bootstrap_provider.dart';
import '../cart/cart_provider.dart';
import 'checkout_webview_screen.dart';

class _RedirectTarget {
  const _RedirectTarget({
    required this.initialUrl,
    this.handoffToken,
    this.paymentOrigins = const [],
  });

  final String initialUrl;
  final String? handoffToken;
  final List<String> paymentOrigins;
}

Future<_RedirectTarget> _fetchRedirectTarget(StoreFuseApiClient client) async {
  if (client.nonces.wcNonce == null) {
    await client.bootstrapNonces();
  }
  final data = (await client.checkoutRedirectUrl()).data;
  final url =
      data['redirect_url'] as String? ??
      data['checkout_url'] as String? ??
      data['url'] as String?;
  if (url == null || url.isEmpty) {
    throw StoreFuseApiException(
      message: 'No checkout URL returned.',
      code: 'no_checkout_url',
    );
  }
  return _RedirectTarget(
    initialUrl: data['handoff_url']?.toString() ?? url,
    handoffToken: data['handoff_token']?.toString(),
    paymentOrigins: (data['payment_origins'] as List? ?? [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList(),
  );
}

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.webViewBuilder});

  @visibleForTesting
  final Widget Function({
    required String initialUrl,
    String? handoffToken,
    required List<String> paymentOrigins,
  })? webViewBuilder;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  JsonMap? _config;
  _RedirectTarget? _redirectTarget;
  StoreFuseApiException? _error;
  bool _loading = false;
  bool _hasLoaded = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(isLoggedInProvider)) {
      _loading = true;
      _load(fromInitState: true);
    }
  }

  Future<void> _load({bool fromInitState = false}) async {
    if (!fromInitState && mounted) {
      setState(() {
        _loading = true;
        _error = null;
        _redirectTarget = null;
      });
    } else {
      _loading = true;
      _error = null;
      _redirectTarget = null;
    }
    try {
      final client = await ref.read(apiClientProvider.future);
      var headless =
          ref.read(bootstrapProvider).valueOrNull?.headlessCheckout ?? false;
      if (ref.read(bootstrapProvider).isLoading) {
        try {
          headless = (await ref.read(bootstrapProvider.future)).headlessCheckout;
        } catch (_) {}
      }
      if (headless) {
        final config = (await client.getCheckoutConfig()).data;
        _config = config;
        if (config['native_fields_supported'] != false) {
          _hasLoaded = true;
          return;
        }
      }
      _redirectTarget = await _fetchRedirectTarget(client);
      _hasLoaded = true;
    } on StoreFuseApiException catch (e) {
      _error = e;
      _hasLoaded = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(isLoggedInProvider, (prev, next) {
      if (prev != true && next == true) {
        _load();
      } else if (prev == true && next == false) {
        setState(() {
          _hasLoaded = false;
          _loading = false;
          _config = null;
          _redirectTarget = null;
          _error = null;
        });
      }
    });

    final loggedIn = ref.watch(isLoggedInProvider);
    if (!loggedIn) {
      _hasLoaded = false;
      final session = ref.watch(authSessionProvider);
      return AppScaffold(
        title: context.l10n.checkout,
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
            icon: Icons.lock_outline,
            title: context.l10n.signInRequired,
            message: context.l10n.signInRequiredToCheckout,
            redirectTo: '/cart/checkout',
          ),
        ),
      );
    }

    if (!_hasLoaded && !_loading) {
      _loading = true;
      Future.microtask(_load);
    }

    final headless =
        ref.watch(bootstrapProvider).valueOrNull?.headlessCheckout ?? false;

    if (!_loading && _error == null && _redirectTarget != null) {
      final target = _redirectTarget!;
      if (widget.webViewBuilder != null) {
        return widget.webViewBuilder!(
          initialUrl: target.initialUrl,
          handoffToken: target.handoffToken,
          paymentOrigins: target.paymentOrigins,
        );
      }
      return CheckoutWebViewScreen(
        initialUrl: target.initialUrl,
        handoffToken: target.handoffToken,
        paymentOrigins: target.paymentOrigins,
      );
    }

    return AppScaffold(
      title: headless ? context.l10n.checkout : context.l10n.secureCheckout,
      body: (_loading || !_hasLoaded)
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ErrorView.fromException(_error!, onRetry: _load)
          : _HeadlessCheckoutForm(config: _config ?? {}),
    );
  }
}

class _WebCheckoutFallbackButton extends ConsumerStatefulWidget {
  const _WebCheckoutFallbackButton({this.label});
  final String? label;

  @override
  ConsumerState<_WebCheckoutFallbackButton> createState() =>
      _WebCheckoutFallbackButtonState();
}

class _WebCheckoutFallbackButtonState
    extends ConsumerState<_WebCheckoutFallbackButton> {
  bool _launching = false;

  Future<void> _openWebCheckout() async {
    if (_launching) return;
    setState(() => _launching = true);
    try {
      final client = await ref.read(apiClientProvider.future);
      final target = await _fetchRedirectTarget(client);
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => CheckoutWebViewScreen(
            initialUrl: target.initialUrl,
            handoffToken: target.handoffToken,
            paymentOrigins: target.paymentOrigins,
          ),
        ),
      );
      if (mounted) {
        await ref.read(cartProvider.notifier).refresh();
      }
    } on StoreFuseApiException catch (e) {
      if (!mounted) return;
      SnackBarHelper.showException(context, e);
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.completePurchaseSecurely),
          const SizedBox(height: 12),
          LoadingButton(
            label: widget.label ?? context.l10n.continueToCheckout,
            loading: _launching,
            onPressed: _openWebCheckout,
          ),
        ],
      ),
    );
  }
}

class _HeadlessCheckoutForm extends ConsumerStatefulWidget {
  const _HeadlessCheckoutForm({required this.config});

  final JsonMap config;

  @override
  ConsumerState<_HeadlessCheckoutForm> createState() =>
      _HeadlessCheckoutFormState();
}

class _HeadlessCheckoutFormState extends ConsumerState<_HeadlessCheckoutForm> {
  final _formKey = GlobalKey<FormState>();
  final _billing = <String, String>{};
  final _shipping = <String, String>{};
  final _selectedShipping = <int, String>{};
  List<JsonMap> _methods = [];
  List<JsonMap> _allPaymentMethods = [];
  List<JsonMap> _packages = [];
  JsonMap? _quote;
  String? _payment;
  String _notes = '';
  bool _different = false;
  bool _terms = false;
  bool _busy = true;
  bool _initialized = false;
  String? _error;
  String? _quotedAddress;
  String? _quoteToken;
  JsonMap? _pendingBody;
  bool get _needsShipping => widget.config['has_shipping'] == true;
  bool get _needsTerms {
    if (widget.config['terms_checkbox_enabled'] == true) return true;
    return parseInt(widget.config['terms_and_conditions_page_id']) > 0;
  }

  String? get _termsUrl {
    final url = widget.config['terms_url']?.toString();
    if (url != null && url.startsWith('http')) return url;
    return null;
  }

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final client = await ref.read(apiClientProvider.future);
      JsonMap? me;
      try {
        me = (await client.authMe()).data;
      } catch (_) {}
      final session = ref.read(authSessionProvider).valueOrNull;
      final userData = me ?? session ?? {};
      final isLogged =
          userData['logged_in'] == true || ref.read(isLoggedInProvider);

      JsonMap? savedAddresses;
      if (isLogged) {
        try {
          savedAddresses = (await client.getAddresses()).data;
        } catch (_) {}
      }

      final billingSource =
          asJsonMap(savedAddresses?['billing']) ??
          asJsonMap(userData['billing']) ??
          {};
      final shippingSource =
          asJsonMap(savedAddresses?['shipping']) ??
          asJsonMap(userData['shipping']) ??
          {};

      for (final entry in billingSource.entries) {
        final val = entry.value?.toString() ?? '';
        if (val.isNotEmpty) {
          _billing[entry.key] = val;
        }
      }
      final savedCf = extractCodiceFiscale(billingSource);
      if ((_billing['codice_fiscale'] ?? '').isEmpty && savedCf != null) {
        _billing['codice_fiscale'] = savedCf;
      }
      for (final entry in shippingSource.entries) {
        final val = entry.value?.toString() ?? '';
        if (val.isNotEmpty) {
          _shipping[entry.key] = val;
        }
      }

      // User profile fallback if first_name, last_name, email not set in billing
      final userFirst = userData['first_name']?.toString() ?? '';
      final userLast = userData['last_name']?.toString() ?? '';
      final userEmail = userData['email']?.toString() ?? '';

      if ((_billing['first_name'] ?? '').isEmpty && userFirst.isNotEmpty) {
        _billing['first_name'] = userFirst;
      }
      if ((_billing['last_name'] ?? '').isEmpty && userLast.isNotEmpty) {
        _billing['last_name'] = userLast;
      }
      if ((_billing['email'] ?? '').isEmpty && userEmail.isNotEmpty) {
        _billing['email'] = userEmail;
      }
      if ((_shipping['first_name'] ?? '').isEmpty && userFirst.isNotEmpty) {
        _shipping['first_name'] = userFirst;
      }
      if ((_shipping['last_name'] ?? '').isEmpty && userLast.isNotEmpty) {
        _shipping['last_name'] = userLast;
      }

      final defaultCountry = widget.config['default_country']?.toString() ?? '';
      if ((_billing['country'] ?? '').isEmpty && defaultCountry.isNotEmpty) {
        _billing['country'] = defaultCountry;
      }
      if ((_shipping['country'] ?? '').isEmpty) {
        _shipping['country'] = _billing['country']?.isNotEmpty == true
            ? _billing['country']!
            : defaultCountry;
      }

      _allPaymentMethods = asJsonList(
        (await client.getPaymentMethods()).data['methods'],
      );
      _methods = _filterHeadlessMethods(_allPaymentMethods);
      _payment = _methods.firstOrNull?['id']?.toString();
      final pending = await client.pendingCheckout();
      if (pending != null) {
        final body = asJsonMap(pending['body']) ?? {};
        _pendingBody = body;
        _billing.addAll(
          (asJsonMap(body['billing']) ?? {}).map(
            (k, v) => MapEntry(k, v.toString()),
          ),
        );
        _shipping.addAll(
          (asJsonMap(body['shipping']) ?? {}).map(
            (k, v) => MapEntry(k, v.toString()),
          ),
        );
        _different = body['ship_to_different_address'] == true;
        _payment = body['payment_method']?.toString() ?? _payment;
        _notes = body['order_notes']?.toString() ?? '';
        _terms = body['terms'] == true;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _initialized = true;
          _busy = false;
        });
      }
    }
  }

  List<JsonMap> _filterHeadlessMethods(List<JsonMap> methods) {
    final allowed = asStringList(widget.config['headless_gateways']).toSet();
    if (allowed.isEmpty) return methods;
    return methods.where((m) => allowed.contains(m['id']?.toString())).toList();
  }

  List<JsonMap> _unsupportedHeadlessMethods(List<JsonMap> all) {
    final allowed = _filterHeadlessMethods(all);
    final allowedIds = allowed.map((m) => m['id']).toSet();
    return all.where((m) => !allowedIds.contains(m['id'])).toList();
  }

  JsonMap _body() => {
    'quote_token': _quoteToken,
    'billing': _billing,
    'shipping': _different ? _shipping : _billing,
    'ship_to_different_address': _different,
    'payment_method': _payment,
    'shipping_method': [
      for (final package in _packages)
        _selectedShipping[parseInt(package['index'])] ?? '',
    ],
    'order_notes': _notes,
    'terms': _terms,
  };

  String _addressSignature() => jsonEncode([_billing, _shipping, _different]);

  void _changed() {
    setState(() {
      _quote = null;
      _quotedAddress = null;
    });
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = await ref.read(apiClientProvider.future);
      final data = (await client.checkoutQuote(_body())).data;
      _packages = asJsonList(data['packages']);
      _selectedShipping.clear();
      for (final package in _packages) {
        final methods = asJsonList(package['methods']);
        final chosen =
            methods.where((m) => m['is_selected'] == true).firstOrNull ??
            methods.firstOrNull;
        if (chosen != null) {
          _selectedShipping[parseInt(package['index'])] = chosen['id']
              .toString();
        }
      }
      _quote = asJsonMap(data['cart']);
      _quoteToken = data['quote_token']?.toString();
      _quotedAddress = _addressSignature();
      _allPaymentMethods = asJsonList(
        (await client.getPaymentMethods()).data['methods'],
      );
      _methods = _filterHeadlessMethods(_allPaymentMethods);
      if (!_methods.any((m) => m['id'] == _payment)) {
        _payment = _methods.firstOrNull?['id']?.toString();
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recover() async {
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = await ref.read(apiClientProvider.future);
      final data = (await client.checkoutHeadless(_pendingBody!)).data;
      final key = await client.resolveCheckoutOrderKey(data);
      if (key == null) {
        throw StateError(
          l10n.orderRecoveryIsPendingContactTheStoreBeforePlacingAnotherOrder,
        );
      }
      await ref.read(cartProvider.notifier).refresh();
      if (mounted) context.go('/orders/confirm/$key');
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _placeOrder() async {
    final l10n = context.l10n;
    if (_pendingBody != null) {
      await _recover();
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if ((_needsTerms && !_terms) || _payment == null) {
      setState(
        () => _error = context.l10n.selectAPaymentMethodAndAcceptTheStoreTerms,
      );
      return;
    }
    if (_quotedAddress != _addressSignature() ||
        _quote == null ||
        (_needsShipping &&
            (_packages.isEmpty ||
                _selectedShipping.length != _packages.length))) {
      setState(
        () => _error = context
            .l10n
            .reviewDeliveryOptionsAndTheUpdatedTotalBeforePlacingYourOrder,
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final client = await ref.read(apiClientProvider.future);
      final data = (await client.checkoutHeadless(_body())).data;
      final key = await client.resolveCheckoutOrderKey(data);
      if (key == null) {
        throw StateError(
          l10n.orderRecoveryIsPendingCheckYourOrdersBeforeRetrying,
        );
      }
      await ref.read(cartProvider.notifier).refresh();
      if (mounted) context.go('/orders/confirm/$key');
    } catch (e) {
      _error = e.toString();
      final client = await ref.read(apiClientProvider.future);
      _pendingBody = asJsonMap((await client.pendingCheckout())?['body']);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _addressFields(String kind, Map<String, String> values) {
    final fields = asJsonList(widget.config['${kind}_fields']);
    final countries =
        asJsonMap(
          widget.config[kind == 'shipping'
              ? 'shipping_countries'
              : 'allowed_countries'],
        ) ??
        {};
    final stateMap =
        asJsonMap(
          widget.config[kind == 'shipping' ? 'shipping_states' : 'states'],
        ) ??
        {};
    final country = values['country'] ?? '';
    final states = asJsonMap(stateMap[country]) ?? {};
    final locale =
        asJsonMap(asJsonMap(widget.config['country_locale'])?[country]) ?? {};
    var hasCodiceFiscale = false;
    final widgets = fields.map((original) {
      final name = original['name']?.toString() ?? '';
      final field = {...original, ...?asJsonMap(locale[name])};
      if (field['hidden'] == true) return SizedBox.shrink();
      final isCodiceFiscale =
          codiceFiscaleFieldNames.contains(name.toLowerCase()) ||
          codiceFiscaleFieldNames.contains(
            (original['key']?.toString() ?? '').toLowerCase(),
          );
      if (isCodiceFiscale) hasCodiceFiscale = true;
      final required =
          field['required'] == true ||
          (isCodiceFiscale && isItalyCountry(country));
      final options = name == 'country'
          ? countries
          : name == 'state'
          ? states
          : asJsonMap(field['options']) ?? {};
      final label = '${field['label'] ?? name}${required ? ' *' : ''}';
      String? validate(String? value) {
        if (isCodiceFiscale) {
          return validateCodiceFiscale(
            context,
            value: value,
            country: country,
            forceRequired: field['required'] == true,
          );
        }
        return required && (value == null || value.trim().isEmpty)
            ? context.l10n.required
            : null;
      }
      if (options.isNotEmpty) {
        return DropdownButtonFormField<String>(
          key: ValueKey('$kind-$name-$country-${values[name]}'),
          initialValue: options.containsKey(values[name]) ? values[name] : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          validator: validate,
          items: options.entries
              .map(
                (e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(e.value.toString()),
                ),
              )
              .toList(),
          onChanged: (value) {
            values[name] = value ?? '';
            if (name == 'country') values['state'] = '';
            _changed();
          },
        );
      }
      return TextFormField(
        key: ValueKey('$kind-$name-$country'),
        initialValue: values[name] ?? '',
        decoration: InputDecoration(labelText: label),
        validator: validate,
        textCapitalization: isCodiceFiscale
            ? TextCapitalization.characters
            : TextCapitalization.none,
        keyboardType: name == 'email'
            ? TextInputType.emailAddress
            : name == 'phone'
            ? TextInputType.phone
            : TextInputType.streetAddress,
        textInputAction: TextInputAction.next,
        onChanged: (value) {
          values[name] = isCodiceFiscale
              ? value.trim().toUpperCase()
              : value.trim();
          _changed();
        },
      );
    }).toList();

    if (kind == 'billing' && !hasCodiceFiscale) {
      final isItaly = isItalyCountry(country);
      widgets.add(
        TextFormField(
          key: ValueKey('billing-codice_fiscale-$country'),
          initialValue: values['codice_fiscale'] ?? '',
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: '${context.l10n.codiceFiscale}${isItaly ? ' *' : ''}',
          ),
          validator: (value) => validateCodiceFiscale(
            context,
            value: value,
            country: country,
          ),
          textInputAction: TextInputAction.next,
          onChanged: (value) {
            values['codice_fiscale'] = value.trim().toUpperCase();
            _changed();
          },
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }
    final totals = asJsonMap(_quote?['totals']) ?? {};
    final checkoutUi = ref.watch(appUiConfigProvider).checkoutScreen;
    return AbsorbPointer(
      absorbing: _busy,
      child: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            if (_busy) LinearProgressIndicator(),
            if (checkoutUi.showGuestPrompt)
              GuestLoginPromptBanner(
                message: context
                    .l10n
                    .signInToUseYourSavedAddressesAndSpeedUpCheckout,
              ),
            if (_pendingBody != null)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        context.l10n.earlierCheckoutNotConfirmed,
                      ),
                      FilledButton(
                        onPressed: _recover,
                        child: Text(context.l10n.recoverPreviousOrder),
                      ),
                    ],
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Text(
              context.l10n.billingAddress,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            ..._addressFields('billing', _billing),
            if (_needsShipping)
              SwitchListTile(
                title: Text(context.l10n.deliverToADifferentAddress),
                value: _different,
                onChanged: (value) {
                  _different = value;
                  _changed();
                },
              ),
            if (_needsShipping && _different)
              ..._addressFields('shipping', _shipping),
            SizedBox(height: 16),
            OutlinedButton(
              onPressed: _calculate,
              child: Text(context.l10n.reviewDeliveryAndTotal),
            ),
            for (final package in _packages) ...[
              Text(context.l10n.shipmentNumber((parseInt(package['index']) + 1).toString())),
              if (asJsonList(package['methods']).isEmpty)
                Text(context.l10n.deliveryIsUnavailableForThisAddress),
              for (final method in asJsonList(package['methods']))
                ListTile(
                  title: Text(method['label']?.toString() ?? ''),
                  subtitle: PriceText(price: asJsonMap(method['cost'])),
                  leading: Icon(
                    _selectedShipping[parseInt(package['index'])] ==
                            method['id']
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  onTap: () async {
                    _selectedShipping[parseInt(package['index'])] = method['id']
                        .toString();
                    await _calculate();
                  },
                ),
            ],
            if (_quote != null) ...[
              for (final key in [
                'subtotal',
                'shipping',
                'discount',
                'tax',
                'total',
              ])
                if (totals[key] != null)
                  ListTile(
                    title: Text(
                      switch (key) {
                        'subtotal' => context.l10n.subtotal,
                        'shipping' => context.l10n.shipping,
                        'discount' => context.l10n.discount,
                        'tax' => context.l10n.tax,
                        'total' => context.l10n.total,
                        _ => key.replaceAll('_', ' '),
                      },
                    ),
                    trailing: PriceText(price: asJsonMap(totals[key])),
                  ),
            ],
            if (_methods.isEmpty && _pendingBody == null)
              _WebCheckoutFallbackButton(
                label: widget.config['checkout_redirect_label']?.toString(),
              ),
            for (final method in _methods)
              ListTile(
                title: Text(method['title']?.toString() ?? ''),
                leading: Icon(
                  _payment == method['id']
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                onTap: () => setState(() => _payment = method['id'].toString()),
              ),
            for (final method in _unsupportedHeadlessMethods(
              _allPaymentMethods,
            ))
              ListTile(
                enabled: false,
                title: Text(method['title']?.toString() ?? ''),
                subtitle: Text(
                  context.l10n.completeThisPaymentOnTheStoreWebsiteCheckout,
                ),
                leading: Icon(Icons.lock_outline),
              ),
            if (widget.config['order_notes_enabled'] == true)
              TextFormField(
                initialValue: _notes,
                decoration: InputDecoration(
                  labelText: context.l10n.orderNotesOptional,
                ),
                onChanged: (v) => _notes = v,
              ),
            if (_needsTerms)
              CheckboxListTile(
                value: _terms,
                onChanged: (v) => setState(() => _terms = v ?? false),
                title: _termsUrl == null
                    ? Text(context.l10n.iAgreeToTheTermsAndConditions)
                    : Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('${context.l10n.iAgreeToThe} '),
                          InkWell(
                            onTap: () => launchUrl(
                              Uri.parse(_termsUrl!),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Text(
                              context.l10n.termsAndConditions2,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    decoration: TextDecoration.underline,
                                  ),
                            ),
                          ),
                        ],
                      ),
              ),
            for (final entry in {
              if (_termsUrl == null)
                context.l10n.termsAndConditions: widget.config['terms_url'],
              context.l10n.privacyPolicy: widget.config['privacy_url'],
            }.entries)
              if (entry.value is String &&
                  entry.value.toString().startsWith('http'))
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(entry.value.toString()),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: Text(entry.key),
                ),
            LoadingButton(
              label: context.l10n.placeOrder,
              loading: _busy,
              onPressed: _placeOrder,
            ),
          ],
        ),
      ),
    );
  }
}
