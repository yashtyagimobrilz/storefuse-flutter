import '../../l10n/l10n_context.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/paginated_product_catalog.dart';
import '../bootstrap/app_ui_config.dart';
import '../catalog/catalog_repository.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: 400), () {
      setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSearch = _query.length >= 2;
    final ui = ref.watch(appUiConfigProvider);
    final catalog = ui.catalogForScreen('search');
    final title = ui.screenTitle('search') ?? context.l10n.search;

    return AppScaffold(
      title: title,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: (ui.searchScreen.placeholder?.isNotEmpty == true)
                    ? ui.searchScreen.placeholder!
                    : context.l10n.searchProductsMin2Chars,
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _onQueryChanged,
            ),
          ),
          if (!canSearch)
            Expanded(
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  if (ui.searchScreen.trendingTerms.isNotEmpty) ...[
                    Text(
                      context.l10n.trendingSearches,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final term in ui.searchScreen.trendingTerms)
                          ActionChip(
                            label: Text(term),
                            onPressed: () {
                              _controller.text = term;
                              setState(() => _query = term);
                            },
                          ),
                      ],
                    ),
                    SizedBox(height: 24),
                  ],
                  SizedBox(height: 32),
                  EmptyStateView(
                    title: context.l10n.startTypingToSearch,
                    message: context.l10n.enterAtLeast2Characters,
                    icon: Icons.search,
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: PaginatedProductCatalog(
                key: ValueKey(_query),
                catalogConfig: catalog,
                cardConfig: ui.productCard,
                emptyTitle: context.l10n.noResults,
                emptyMessage: context.l10n.tryADifferentSearchTerm,
                loadPage: (page) => ref
                    .read(catalogRepositoryProvider)
                    .searchPage(q: _query, page: page),
              ),
            ),
        ],
      ),
    );
  }
}
