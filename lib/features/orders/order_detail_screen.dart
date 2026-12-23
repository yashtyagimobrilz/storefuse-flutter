import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/codice_fiscale.dart';
import '../../core/models/json_helpers.dart';
import '../../core/models/order.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/order_status_badge.dart';
import '../../core/widgets/order_tracking_timeline.dart';
import '../auth/auth_session_provider.dart';
import '../cart/cart_provider.dart';
import '../bootstrap/bootstrap_provider.dart';
import 'orders_repository.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  late Future<JsonMap> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(ordersRepositoryProvider).byId(widget.orderId);
  }

  Future<void> _reload() async {
    setState(() {
      _future = ref.read(ordersRepositoryProvider).byId(widget.orderId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.order,
      body: FutureBuilder<JsonMap>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }
          final order = Order.fromJson(snapshot.data!);
          final features =
              asJsonMap(
                ref
                    .watch(bootstrapProvider)
                    .valueOrNull
                    ?.statusData?['features'],
              ) ??
              {};
          return ListView(
            padding: EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n.orderNumber(order.number.toString()),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  OrderStatusBadge(status: order.status ?? ''),
                ],
              ),
              if (order.dateCreated != null)
                Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    order.dateCreated!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              OrderTrackingTimeline(
                status: order.status ?? '',
                dateCreated: order.dateCreated,
              ),
              if (order.totalFormatted != null)
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    context.l10n.formattedTotal(order.totalFormatted ?? ""),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              SizedBox(height: 16),
              Text(
                context.l10n.items,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ...order.lineItems.map(
                (line) => ListTile(
                  title: Text(line.name),
                  subtitle: Text(context.l10n.quantityValue(line.quantity.toString())),
                  trailing: Text(line.totalFormatted ?? ''),
                ),
              ),
              if (order.billing != null) ...[
                SizedBox(height: 16),
                Text(
                  context.l10n.billing,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(_formatAddress(order.billing!)),
              ],
              if (order.shipping != null) ...[
                SizedBox(height: 16),
                Text(
                  context.l10n.shipping,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(_formatAddress(order.shipping!)),
              ],
              SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_canCancel(order.status ?? ''))
                    OutlinedButton(
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: context.l10n.cancelOrder,
                          message: context
                              .l10n
                              .thisWillRequestCancellationForThisOrder,
                        );
                        if (!ok || !context.mounted) return;
                        try {
                          await ref
                              .read(ordersRepositoryProvider)
                              .cancel(widget.orderId);
                          await _reload();
                        } on StoreFuseApiException catch (e) {
                          if (!context.mounted) return;
                          SnackBarHelper.showException(context, e);
                        }
                      },
                      child: Text(context.l10n.cancel),
                    ),
                  OutlinedButton(
                    onPressed: () async {
                      if (!ref.read(isLoggedInProvider)) {
                        final authenticated = await context.push<bool>(
                          '/auth/login?require_auth=1',
                        );
                        if (!context.mounted ||
                            (authenticated != true &&
                                !ref.read(isLoggedInProvider))) {
                          return;
                        }
                      }
                      try {
                        await ref
                            .read(ordersRepositoryProvider)
                            .reorder(widget.orderId);
                        await ref.read(cartProvider.notifier).refresh();
                        if (!context.mounted) return;
                        SnackBarHelper.showMessage(
                          context,
                          context.l10n.itemsAddedToCart,
                        );
                      } on StoreFuseApiException catch (e) {
                        if (!context.mounted) return;
                        SnackBarHelper.showException(context, e);
                      }
                    },
                    child: Text(context.l10n.reorder),
                  ),
                  if (features['returns'] == true &&
                      order.status == 'completed')
                    OutlinedButton(
                      onPressed: () async {
                        final reason = await _promptReturnReason(context);
                        if (reason == null || !context.mounted) return;
                        try {
                          await ref
                              .read(ordersRepositoryProvider)
                              .returnRequest(widget.orderId, reason: reason);
                          if (!context.mounted) return;
                          SnackBarHelper.showMessage(
                            context,
                            context.l10n.returnRequested,
                          );
                        } on StoreFuseApiException catch (e) {
                          if (!context.mounted) return;
                          SnackBarHelper.showException(context, e);
                        }
                      },
                      child: Text(context.l10n.returnOrder),
                    ),
                  if (features['invoice_download'] == true)
                    OutlinedButton(
                      onPressed: () async {
                        try {
                          final invoice = await ref
                              .read(ordersRepositoryProvider)
                              .invoice(widget.orderId);
                          final url =
                              invoice['url']?.toString() ??
                              invoice['invoice_url']?.toString() ??
                              invoice['print_url']?.toString();
                          if (url == null || url.isEmpty) {
                            if (context.mounted) {
                              if (!context.mounted) return;
                              SnackBarHelper.showMessage(
                                context,
                                context.l10n.invoiceNotAvailable,
                              );
                            }
                            return;
                          }
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        } on StoreFuseApiException catch (e) {
                          if (!context.mounted) return;
                          SnackBarHelper.showException(context, e);
                        }
                      },
                      child: Text(context.l10n.invoice),
                    ),
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        final t = await ref
                            .read(ordersRepositoryProvider)
                            .tracking(widget.orderId);
                        if (!context.mounted) return;
                        final url =
                            t['tracking_url']?.toString() ??
                            t['url']?.toString();
                        final carrier =
                            t['carrier']?.toString() ??
                            t['provider']?.toString();
                        final number =
                            t['tracking_number']?.toString() ??
                            t['number']?.toString();
                        final hasData =
                            (carrier != null && carrier.isNotEmpty) ||
                            (number != null && number.isNotEmpty) ||
                            (url != null && url.isNotEmpty);

                        await showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: Text(context.l10n.orderTracking),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (carrier != null && carrier.isNotEmpty) ...[
                                  Text(
                                    context.l10n.carrierValue(carrier),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                ],
                                if (number != null && number.isNotEmpty) ...[
                                  Text('${context.l10n.tracking}: $number'),
                                  SizedBox(height: 8),
                                ],
                                if (!hasData)
                                  Text(
                                    context
                                        .l10n
                                        .trackingInformationIsNotAvailableYet,
                                  ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text(context.l10n.close),
                              ),
                              if (url != null && url.isNotEmpty)
                                FilledButton(
                                  onPressed: () async {
                                    final uri = Uri.parse(url);
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                  child: Text(context.l10n.trackPackage),
                                ),
                            ],
                          ),
                        );
                      } on StoreFuseApiException catch (e) {
                        if (!context.mounted) return;
                        SnackBarHelper.showException(context, e);
                      }
                    },
                    child: Text(context.l10n.tracking),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  bool _canCancel(String status) {
    final s = status.toLowerCase();
    return s == 'pending' || s == 'processing' || s == 'on-hold';
  }

  String _formatAddress(JsonMap a) {
    final cf = extractCodiceFiscale(a);
    return [
      a['first_name'],
      a['last_name'],
      a['address_1'],
      a['city'],
      a['postcode'],
      a['country'],
      cf,
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
  }

  Future<String?> _promptReturnReason(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.returnReason),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: context.l10n.whyAreYouReturning,
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(context.l10n.submit),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}
