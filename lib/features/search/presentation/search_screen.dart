import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/app/providers.dart';
import '../../../shared/firestore_paging.dart';
import '../../profile/profile_providers.dart';
import '../../auth/domain/app_user.dart';
import '../domain/destination.dart';
import '../search_providers.dart';
import 'destination_details_screen.dart';
import 'subcategory_screen.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProfileProvider).value;
    final isRider = user?.role == AppUserRole.rider;
    if (isRider) {
      return Scaffold(
        appBar: AppBar(title: const Text('Map')),
        body: const _MapTab(),
      );
    }
    return DefaultTabController(
      length: 2,
      child: const Scaffold(
        appBar: _SearchAppBar(),
        body: TabBarView(children: [_DestinationSearchTab(), _MapTab()]),
      ),
    );
  }
}

class _SearchAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SearchAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Search'),
      bottom: const TabBar(
        tabs: [
          Tab(text: 'Destinations'),
          Tab(text: 'Map'),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 48);
}

class _DestinationSearchTab extends ConsumerStatefulWidget {
  const _DestinationSearchTab();

  @override
  ConsumerState<_DestinationSearchTab> createState() =>
      _DestinationSearchTabState();
}

class _DestinationSearchTabState extends ConsumerState<_DestinationSearchTab> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  String _query = '';
  String? _selectedCategoryId;
  bool _loading = false;
  Object? _error;
  List<Destination> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loading) return;
    final position = _scrollController.position;
    if (!position.hasPixels) return;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<FirestorePage<Destination>> _fetchPage({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    final repo = ref.read(destinationRepositoryProvider);
    final q = _query.trim();

    if (q.isNotEmpty) {
      return repo.searchByName(queryText: q, startAfter: startAfter);
    }

    final categoryId = _selectedCategoryId;
    if (categoryId != null && categoryId.isNotEmpty) {
      return repo.fetchByCategory(
        categoryId: categoryId,
        startAfter: startAfter,
      );
    }

    return repo.fetchPopular(startAfter: startAfter);
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final page = await _fetchPage();
      setState(() {
        _items = page.items;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final last = _lastDoc;
    if (last == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final page = await _fetchPage(startAfter: last);
      setState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _savePlace(Destination d) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    try {
      await ref
          .read(savedRepositoryProvider)
          .savePlace(uid: uid, destinationId: d.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Saved')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _review(Destination d) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    String ratingText = '5';
    String commentText = '';

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(d.name.isEmpty ? 'Review' : 'Review ${d.name}'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextFormField(
                  initialValue: ratingText,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Rating (1-5)'),
                  onChanged: (v) => ratingText = v,
                ),
                TextFormField(
                  initialValue: commentText,
                  decoration: const InputDecoration(labelText: 'Comment'),
                  minLines: 2,
                  maxLines: 4,
                  onChanged: (v) => commentText = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final rating = int.tryParse(ratingText.trim()) ?? 0;
                Navigator.of(
                  context,
                ).pop({'rating': rating, 'comment': commentText.trim()});
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    final rating = (result['rating'] as int?) ?? 0;
    final comment = (result['comment'] as String?) ?? '';
    if (rating < 1 || rating > 5) return;

    try {
      await ref
          .read(reviewRepositoryProvider)
          .createReview(
            destinationId: d.id,
            userId: uid,
            rating: rating,
            comment: comment,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Review submitted')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _openDestinationDetails(Destination d) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DestinationDetailsScreen(destination: d),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _query.trim().isNotEmpty;
    final hasCategory = (_selectedCategoryId ?? '').trim().isNotEmpty;
    final header = hasQuery
        ? 'Results'
        : (hasCategory ? 'Category' : 'Explore');

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBar(
              controller: _controller,
              hintText: 'Search destinations',
              leading: const Icon(Icons.search),
              trailing: [
                if (_controller.text.trim().isNotEmpty)
                  IconButton(
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                      _loadFirstPage();
                    },
                    icon: const Icon(Icons.close),
                    tooltip: 'Clear',
                  ),
              ],
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 12),
              ),
              elevation: const WidgetStatePropertyAll(0),
              backgroundColor: WidgetStatePropertyAll(
                Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              onSubmitted: (v) {
                setState(() => _query = v.trim());
                _loadFirstPage();
              },
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (hasCategory)
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedCategoryId = null);
                      _loadFirstPage();
                    },
                    child: const Text('Clear category'),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final showExplore =
        _query.trim().isEmpty && (_selectedCategoryId ?? '').trim().isEmpty;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error.toString()),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadFirstPage,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final headerCount = showExplore ? 2 : 0;

    if (!_loading && _items.isEmpty && !showExplore) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off,
                size: 44,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.55),
              ),
              const SizedBox(height: 12),
              const Text('No destinations found'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadFirstPage,
                child: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }

    Widget categoryGrid() {
      return _DestinationCategoryCards(
        onSelect: (item) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SubcategoryScreen(
                categoryId: item.id,
                categoryName: item.name,
              ),
            ),
          );
        },
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount:
            headerCount +
            (_loading && _items.isEmpty
                ? 6
                : _items.length + (_hasMore ? 1 : 0)),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (showExplore && index == 0) {
            return categoryGrid();
          }
          if (showExplore && index == 1) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.trending_up,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Popular destinations',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            );
          }

          final itemIndex = index - headerCount;

          if (_loading && _items.isEmpty) {
            return const _DestinationSkeleton();
          }

          if (itemIndex >= _items.length) {
            return const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final d = _items[itemIndex];
          return _DestinationResultTile(
            destination: d,
            onOpen: () => _openDestinationDetails(d),
            onSave: () => _savePlace(d),
            onReview: () => _review(d),
          );
        },
      ),
    );
  }
}

class _DestinationResultTile extends StatelessWidget {
  const _DestinationResultTile({
    required this.destination,
    required this.onOpen,
    required this.onSave,
    required this.onReview,
  });

  final Destination destination;
  final VoidCallback onOpen;
  final VoidCallback onSave;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final name = destination.name.trim().isEmpty
        ? 'Unnamed destination'
        : destination.name;
    final country = destination.country.trim().isEmpty
        ? 'Unknown location'
        : destination.country;
    final ratingAvg = destination.ratingAvg;
    final ratingCount = destination.ratingCount;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: destination.imageUrl.trim().isEmpty
                    ? ColoredBox(
                        color: colorScheme.surface,
                        child: const SizedBox(
                          width: 74,
                          height: 74,
                          child: Icon(Icons.place, size: 30),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: destination.imageUrl,
                        width: 74,
                        height: 74,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => ColoredBox(
                          color: colorScheme.surface,
                          child: const SizedBox(width: 74, height: 74),
                        ),
                        errorWidget: (context, url, error) => ColoredBox(
                          color: colorScheme.surface,
                          child: const SizedBox(
                            width: 74,
                            height: 74,
                            child: Icon(Icons.broken_image, size: 26),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (ratingAvg != null && ratingCount != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star,
                                  size: 18,
                                  color: colorScheme.tertiary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ratingAvg.toStringAsFixed(1),
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            country,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                    if (destination.tags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in destination.tags.take(2))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                t,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'save') onSave();
                  if (value == 'review') onReview();
                  if (value == 'details') onOpen();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'save', child: Text('Save')),
                  PopupMenuItem(value: 'review', child: Text('Review')),
                  PopupMenuItem(value: 'details', child: Text('Details')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationCategoryCards extends StatelessWidget {
  const _DestinationCategoryCards({required this.onSelect});

  final ValueChanged<_DestinationCategoryCardData> onSelect;

  static const _items = <_DestinationCategoryCardData>[
    _DestinationCategoryCardData(
      id: 'forest',
      name: 'Forest',
      description: 'Explore lush green forests and wildlife trails.',
      imageUrl:
          'https://images.unsplash.com/photo-1542202229-7d93c33f5d07?q=80&w=870&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
    ),
    _DestinationCategoryCardData(
      id: 'beach',
      name: 'Beach',
      description: 'Relax on sandy shores with sea breeze sunsets.',
      imageUrl:
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=800&q=60',
    ),
    _DestinationCategoryCardData(
      id: 'mountain',
      name: 'Mountain',
      description: 'Hike scenic hills and enjoy panoramic viewpoints.',
      imageUrl:
          'https://images.unsplash.com/photo-1501785888041-af3ef285b470?auto=format&fit=crop&w=800&q=60',
    ),
    _DestinationCategoryCardData(
      id: 'camping',
      name: 'Camping',
      description: 'Camp under stars with nature all around you.',
      imageUrl:
          'https://images.unsplash.com/photo-1500534314209-a25ddb2bd429?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60',
    ),
    _DestinationCategoryCardData(
      id: 'historical',
      name: 'Historical',
      description: 'Discover heritage sites and timeless architecture.',
      imageUrl:
          'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60',
    ),
    _DestinationCategoryCardData(
      id: 'tea_garden',
      name: 'Tea garden',
      description: 'Walk through peaceful tea estates and green valleys.',
      imageUrl:
          'https://images.unsplash.com/photo-1491497895121-1334fc14d8c9?q=80&w=870&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1200
            ? 5
            : width >= 900
            ? 4
            : width >= 600
            ? 3
            : 2;
        final ratio = columns <= 2 ? 0.92 : 1.12;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
          itemCount: _items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: ratio,
          ),
          itemBuilder: (context, index) {
            final item = _items[index];
            return Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onSelect(item),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: item.imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => ColoredBox(
                        color: colorScheme.surfaceContainerHighest,
                      ),
                      errorWidget: (context, url, error) => ColoredBox(
                        color: colorScheme.surfaceContainerHighest,
                        child: const Center(child: Icon(Icons.broken_image)),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Color(0x66000000),
                            Color(0xAA000000),
                          ],
                          stops: [0.35, 0.7, 1.0],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DestinationCategoryCardData {
  const _DestinationCategoryCardData({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String imageUrl;
}

class _MapTab extends ConsumerStatefulWidget {
  const _MapTab();

  @override
  ConsumerState<_MapTab> createState() => _MapTabState();
}

class _MapTabState extends ConsumerState<_MapTab> {
  bool _loading = false;
  Object? _error;
  List<Destination> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  @override
  void initState() {
    super.initState();
    _loadFirst();
  }

  Future<void> _loadFirst() async {
    _safeSetState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final repo = ref.read(destinationRepositoryProvider);
      final page = await repo.fetchWithGeo();
      _safeSetState(() {
        _items = page.items
            .where((d) => d.geoLat != null && d.geoLng != null)
            .toList(growable: false);
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      _safeSetState(() => _error = e);
    } finally {
      _safeSetState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final last = _lastDoc;
    if (last == null) return;

    _safeSetState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repo = ref.read(destinationRepositoryProvider);
      final page = await repo.fetchWithGeo(startAfter: last);
      _safeSetState(() {
        _items = [
          ..._items,
          ...page.items.where((d) => d.geoLat != null && d.geoLng != null),
        ];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      _safeSetState(() => _error = e);
    } finally {
      _safeSetState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error.toString()),
                const SizedBox(height: 12),
                FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }

    final markers = _items
        .where((d) => d.geoLat != null && d.geoLng != null)
        .map(
          (d) => Marker(
            point: LatLng(d.geoLat!, d.geoLng!),
            width: 44,
            height: 44,
            child: Tooltip(
              message: d.name,
              child: Icon(
                Icons.location_pin,
                color: Theme.of(context).colorScheme.primary,
                size: 40,
              ),
            ),
          ),
        )
        .toList(growable: false);

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: const LatLng(23.6850, 90.3563),
                  initialZoom: 6,
                  minZoom: 3,
                  maxZoom: 18,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'trip_trove',
                    maxZoom: 18,
                  ),
                  MarkerLayer(markers: markers),
                ],
              ),
              if (_loading && _items.isEmpty)
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
        if (_hasMore)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _loadMore,
                child: const Text('Load more'),
              ),
            ),
          ),
      ],
    );
  }
}

class _DestinationSkeleton extends StatelessWidget {
  const _DestinationSkeleton();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = colorScheme.surfaceContainerHighest;
    return Card(
      elevation: 0,
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 14, color: colorScheme.surface),
                  const SizedBox(height: 10),
                  Container(height: 14, width: 160, color: colorScheme.surface),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        height: 24,
                        width: 70,
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 24,
                        width: 70,
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ],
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
