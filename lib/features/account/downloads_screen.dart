import '../../l10n/l10n_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/json_helpers.dart';
import '../../core/ui/show_store_error.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/empty_state_view.dart';
import '../auth/auth_repository.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  late Future<List<JsonMap>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _future = ref.read(authRepositoryProvider).downloads();
  }

  Future<void> _openDownload(JsonMap d) async {
    final url = d['download_url']?.toString() ?? d['url']?.toString() ?? '';
    if (url.isEmpty) {
      if (!context.mounted) return;
      SnackBarHelper.showMessage(context, context.l10n.noDownloadUrlAvailable);
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null) {
      if (!context.mounted) return;
      SnackBarHelper.showMessage(context, context.l10n.invalidDownloadUrl);
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        if (!context.mounted) return;
        SnackBarHelper.showMessage(context, context.l10n.couldNotOpenDownload);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.downloads,
      body: FutureBuilder<List<JsonMap>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return EmptyStateView(title: context.l10n.noDownloadsAvailable);
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final d = items[index];
              final remaining = d['downloads_remaining'];
              return ListTile(
                leading: Icon(Icons.download_outlined),
                title: Text(
                  d['name']?.toString() ??
                      d['product_name']?.toString() ??
                      context.l10n.download,
                ),
                subtitle: Text(
                  [
                    if (d['file'] != null) d['file'].toString(),
                    if (remaining != null) context.l10n.downloadsRemaining(remaining.toString()),
                  ].join(' · '),
                ),
                trailing: Icon(Icons.open_in_new),
                onTap: () => _openDownload(d),
              );
            },
          );
        },
      ),
    );
  }
}
