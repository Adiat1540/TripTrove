import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/destination.dart';
import 'destination_details_screen.dart';
import '../search_providers.dart';

class SubcategoryScreen extends ConsumerStatefulWidget {
  const SubcategoryScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  final String categoryId;
  final String categoryName;

  @override
  ConsumerState<SubcategoryScreen> createState() => _SubcategoryScreenState();
}

class _SubcategoryScreenState extends ConsumerState<SubcategoryScreen> {
  bool _loading = false;
  Object? _error;
  List<Destination> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _last;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadFirst();
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _last = null;
      _hasMore = true;
    });
    try {
      final page = await ref
          .read(destinationRepositoryProvider)
          .fetchByCategory(categoryId: widget.categoryId);
      setState(() {
        _items = page.items;
        _last = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final last = _last;
    if (last == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref
          .read(destinationRepositoryProvider)
          .fetchByCategory(categoryId: widget.categoryId, startAfter: last);
      setState(() {
        _items = [..._items, ...page.items];
        _last = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.categoryName)),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error.toString()),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadFirst,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: _loading && _items.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : _items.isEmpty
                      ? const Center(child: Text('No destinations found'))
                      : RefreshIndicator(
                          onRefresh: _loadFirst,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth >= 900
                                  ? 2
                                  : 1;
                              final ratio = columns == 1 ? 1.7 : 1.35;
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  8,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      childAspectRatio: ratio,
                                    ),
                                itemCount: _items.length,
                                itemBuilder: (context, index) {
                                  final d = _items[index];
                                  return _DestinationCard(d: d);
                                },
                              );
                            },
                          ),
                        ),
                ),
                if (_hasMore)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _loadMore,
                        child: const Text('Load more'),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.d});

  final Destination d;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DestinationDetailsScreen(destination: d),
            ),
          );
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: d.imageUrl.isEmpty
                  ? ColoredBox(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: const Center(child: Icon(Icons.place, size: 36)),
                    )
                  : CachedNetworkImage(
                      imageUrl: d.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => ColoredBox(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                      errorWidget: (context, url, error) => const Center(
                        child: Icon(Icons.broken_image, size: 32),
                      ),
                    ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.45),
                    ],
                    stops: const [0.4, 0.75, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name.isEmpty ? 'Unnamed destination' : d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.description.isEmpty ? d.country : d.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
