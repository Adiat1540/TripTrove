import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app/providers.dart';
import '../../food/presentation/foods_screen.dart';
import '../../food/domain/food.dart';
import '../../food/food_providers.dart';
import '../profile_providers.dart';

class SavedFoodsScreen extends ConsumerStatefulWidget {
  const SavedFoodsScreen({super.key});

  @override
  ConsumerState<SavedFoodsScreen> createState() => _SavedFoodsScreenState();
}

class _SavedFoodsScreenState extends ConsumerState<SavedFoodsScreen> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<Food> _items = const [];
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

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) {
        setState(() => _hasMore = false);
        return;
      }

      final saved = await ref.read(savedRepositoryProvider).fetchSavedFoodIds(uid: uid);
      final foods = await ref.read(foodRepositoryProvider).fetchByIds(saved.items);

      setState(() {
        _items = foods;
        _lastDoc = saved.lastDoc;
        _hasMore = saved.hasMore;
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
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) return;

      final saved = await ref.read(savedRepositoryProvider).fetchSavedFoodIds(uid: uid, startAfter: last);
      final foods = await ref.read(foodRepositoryProvider).fetchByIds(saved.items);

      setState(() {
        _items = [..._items, ...foods];
        _lastDoc = saved.lastDoc;
        _hasMore = saved.hasMore;
      });
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _remove(Food f) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;

    try {
      await ref.read(savedRepositoryProvider).unsaveFood(uid: uid, foodId: f.id);
      setState(() => _items = _items.where((x) => x.id != f.id).toList(growable: false));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Foods'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FoodsScreen()),
              );
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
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
          child: Text('No saved foods'),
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

        final f = _items[index];

        return Card(
          child: ListTile(
            title: Text(f.name.isEmpty ? 'Food' : f.name),
            subtitle: Text(f.originCountry),
            trailing: IconButton(
              onPressed: () => _remove(f),
              icon: const Icon(Icons.bookmark_remove),
            ),
          ),
        );
      },
    );
  }
}
