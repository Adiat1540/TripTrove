import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app/providers.dart';
import '../../search/domain/destination.dart';
import '../../search/search_providers.dart';
import '../profile_providers.dart';

class MyReviewsScreen extends ConsumerStatefulWidget {
  const MyReviewsScreen({super.key});

  @override
  ConsumerState<MyReviewsScreen> createState() => _MyReviewsScreenState();
}

class _MyReviewsScreenState extends ConsumerState<MyReviewsScreen> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<Map<String, dynamic>> _items = const [];
  Map<String, Destination> _destinationsById = const {};
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirst();
  }

  @override
  void dispose() {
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

  Future<void> _hydrateDestinations(List<Map<String, dynamic>> reviews) async {
    final ids = reviews
        .map((m) => (m['destinationId'] as String?)?.trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (ids.isEmpty) {
      setState(() => _destinationsById = const {});
      return;
    }

    final destinations = await ref.read(destinationRepositoryProvider).fetchByIds(ids);
    final map = <String, Destination>{
      for (final d in destinations) d.id: d,
    };
    setState(() => _destinationsById = map);
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _destinationsById = const {};
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) {
        setState(() => _hasMore = false);
        return;
      }

      final page = await ref.read(savedRepositoryProvider).fetchMyReviews(uid: uid);
      setState(() {
        _items = page.items;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      await _hydrateDestinations(page.items);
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
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) return;

      final page = await ref.read(savedRepositoryProvider).fetchMyReviews(uid: uid, startAfter: last);
      final nextItems = [..._items, ...page.items];
      setState(() {
        _items = nextItems;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      await _hydrateDestinations(nextItems);
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Reviews')),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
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

    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No reviews'),
        ),
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: _items.length + (_hasMore ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final r = _items[index];
        final destinationId = (r['destinationId'] as String?)?.trim() ?? '';
        final rating = (r['rating'] as num?)?.toInt() ?? 0;
        final destName = _destinationsById[destinationId]?.name;

        return Card(
          child: ListTile(
            title: Text(destName == null || destName.isEmpty ? destinationId : destName),
            subtitle: Text('Rating: $rating'),
          ),
        );
      },
    );
  }
}
