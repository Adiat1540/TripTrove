import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app/providers.dart';
import '../../auth/domain/app_user.dart';
import '../../booking/booking_providers.dart';
import '../../booking/domain/cab_request.dart';
import '../../profile/data/rider_request_repository.dart';
import '../../profile/profile_providers.dart';
import '../domain/admin_profit_transaction.dart';
import '../../search/domain/category.dart';
import '../../search/domain/subcategory.dart';
import '../../search/domain/destination.dart';
import '../../search/search_providers.dart';
import '../admin_providers.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final role = profile.value?.role ?? AppUserRole.user;

    if (role != AppUserRole.admin) {
      return const Scaffold(body: Center(child: Text('Access denied')));
    }

    return Scaffold(
      appBar: const _AdminAppBar(),
      body: Builder(
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Card(
                      elevation: 0,
                      color: colorScheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: colorScheme.primary.withValues(
                                alpha: 0.15,
                              ),
                              child: Icon(
                                Icons.admin_panel_settings_outlined,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Admin Dashboard',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Quickly manage content, users, bookings, and riders',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: colorScheme.onSurface
                                              .withValues(alpha: 0.7),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      'Quick actions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 900
                            ? 4
                            : width >= 600
                            ? 3
                            : 2;
                        final spacing = 12.0;
                        final tileWidth =
                            (width - spacing * (columns - 1)) / columns;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            SizedBox(
                              width: tileWidth,
                              child: _AdminQuickAction(
                                icon: Icons.map_outlined,
                                label: 'Destinations',
                                subtitle: 'Add & edit',
                                color: colorScheme.primaryContainer,
                                onTap: () => _openAdminSection(
                                  context,
                                  title: 'Destinations',
                                  child: _AdminDestinationsTab(),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: _AdminQuickAction(
                                icon: Icons.people_alt_outlined,
                                label: 'Users',
                                subtitle: 'Manage roles',
                                color: colorScheme.secondaryContainer,
                                onTap: () => _openAdminSection(
                                  context,
                                  title: 'Users',
                                  child: _AdminUsersTab(),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: _AdminQuickAction(
                                icon: Icons.event_available_outlined,
                                label: 'Booking',
                                subtitle: 'Cab requests',
                                color: colorScheme.tertiaryContainer,
                                onTap: () => _openAdminSection(
                                  context,
                                  title: 'Booking',
                                  child: _AdminCabRequestsTab(),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: _AdminQuickAction(
                                icon: Icons.directions_car_outlined,
                                label: 'Riders',
                                subtitle: 'Approve riders',
                                color: colorScheme.surfaceContainerHighest,
                                onTap: () => _openAdminSection(
                                  context,
                                  title: 'Riders',
                                  child: _AdminRiderRequestsTab(),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: tileWidth,
                              child: _AdminQuickAction(
                                icon: Icons.payments_outlined,
                                label: 'Profits',
                                subtitle: 'Commission',
                                color: colorScheme.surfaceContainerHighest,
                                onTap: () => _openAdminSection(
                                  context,
                                  title: 'Admin profits',
                                  child: _AdminProfitsTab(),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AdminAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(title: const Text('Admin'));
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

Future<void> _openAdminSection(
  BuildContext context, {
  required String title,
  required Widget child,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => _AdminSectionScreen(title: title, child: child),
    ),
  );
}

class _AdminSectionScreen extends StatelessWidget {
  const _AdminSectionScreen({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: child),
    );
  }
}

class _AdminQuickAction extends StatelessWidget {
  const _AdminQuickAction({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: color,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: colorScheme.surface.withValues(alpha: 0.7),
                child: Icon(icon, color: colorScheme.onSurface),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.7),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminProfitsTab extends ConsumerStatefulWidget {
  const _AdminProfitsTab();

  @override
  ConsumerState<_AdminProfitsTab> createState() => _AdminProfitsTabState();
}

class _AdminProfitsTabState extends ConsumerState<_AdminProfitsTab> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<AdminProfitTransaction> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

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
    _safeSetState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });
    try {
      final repo = ref.read(adminProfitRepositoryProvider);
      final page = await repo.fetchTransactions();
      _safeSetState(() {
        _items = page.items;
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
      final repo = ref.read(adminProfitRepositoryProvider);
      final page = await repo.fetchTransactions(startAfter: last);
      _safeSetState(() {
        _items = [..._items, ...page.items];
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
    final colorScheme = Theme.of(context).colorScheme;
    final repo = ref.watch(adminProfitRepositoryProvider);

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirst,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _items.length + 1 + (_hasMore ? 1 : 0),
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return StreamBuilder<int>(
              stream: repo.watchTotalCommission(),
              builder: (context, snapshot) {
                final total = snapshot.data ?? 0;
                return Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total commission',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          total.toString(),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Auto-credited at ride completion (15%)',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }

          final itemIndex = index - 1;
          if (itemIndex >= _items.length) {
            return _hasMore
                ? const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox.shrink();
          }

          final t = _items[itemIndex];
          final title = t.vehicleType.isEmpty ? 'Ride' : t.vehicleType;
          final route = '${t.pickupLabel} → ${t.dropoffLabel}';
          final rider = t.riderName.isNotEmpty
              ? t.riderName
              : (t.riderId.isEmpty ? '-' : t.riderId);
          final customer = t.customerName.isNotEmpty ? t.customerName : '-';
          final txn = t.transactionId.trim();

          return Card(
            elevation: 0,
            color: colorScheme.surfaceContainerHighest,
            child: ListTile(
              title: Text('$title • $route'),
              subtitle: Text(
                'Fare: ${t.fare}  Commission: ${t.commissionAmount}\nRider: $rider  Customer: $customer${txn.isEmpty ? '' : '\nTxn: $txn'}',
              ),
              trailing: Text(
                t.commissionAmount.toString(),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdminDestinationsTab extends ConsumerStatefulWidget {
  const _AdminDestinationsTab();

  @override
  ConsumerState<_AdminDestinationsTab> createState() =>
      _AdminDestinationsTabState();
}

class _AdminDestinationsTabState extends ConsumerState<_AdminDestinationsTab> {
  final _scrollController = ScrollController();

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
    _safeSetState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final repo = ref.read(destinationRepositoryProvider);
      final page = await repo.fetchPopular();
      _safeSetState(() {
        _items = page.items;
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
      final page = await repo.fetchPopular(startAfter: last);
      _safeSetState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      _safeSetState(() => _error = e);
    } finally {
      _safeSetState(() => _loading = false);
    }
  }

  Future<void> _openEditor({Destination? existing}) async {
    final rootContext = context;
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    final imageUrlController = TextEditingController(
      text: existing?.imageUrl ?? '',
    );
    final latController = TextEditingController(
      text: existing?.geoLat?.toString() ?? '',
    );
    final lngController = TextEditingController(
      text: existing?.geoLng?.toString() ?? '',
    );
    String? coordsError;

    String? validateCoords(String latText, String lngText) {
      if (latText.isEmpty && lngText.isEmpty) return null;
      if (latText.isEmpty || lngText.isEmpty) {
        return 'Enter both latitude and longitude together';
      }
      final lat = double.tryParse(latText);
      final lng = double.tryParse(lngText);
      if (lat == null || lng == null) {
        return 'Enter valid latitude and longitude numbers';
      }
      if (lat < -90 || lat > 90) {
        return 'Latitude must be between -90 and 90';
      }
      if (lng < -180 || lng > 180) {
        return 'Longitude must be between -180 and 180';
      }
      return null;
    }

    coordsError = validateCoords(
      latController.text.trim(),
      lngController.text.trim(),
    );

    final countryValue = existing?.country ?? 'Bangladesh';
    final popularityValue = existing?.popularity ?? 0;
    final tagsValue = existing?.tags ?? const <String>[];
    String? selectedCategoryId = existing?.categoryId;
    String? selectedSubcategoryId = existing?.subcategoryId;

    List<Category> categories = const [];
    List<Subcategory> subcategories = const [];
    try {
      final repo = ref.read(categoryRepositoryProvider);
      await repo.ensureDefaultDestinationCategories();
      categories = await repo.fetchAll();
      categories = [...categories]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      if (selectedCategoryId != null && selectedCategoryId.isNotEmpty) {
        final subRepo = ref.read(subcategoryRepositoryProvider);
        subcategories = await subRepo.fetchForCategory(selectedCategoryId);
      }
    } catch (_) {}

    if (!mounted) return;

    Destination? result;
    try {
      var closing = false;
      result = await showDialog<Destination>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (context) {
          return Dialog.fullscreen(
            child: StatefulBuilder(
              builder: (context, setDialogState) {
                final categoryIds = categories.map((e) => e.id).toSet();
                final selectedId = selectedCategoryId;
                final subcategoryIds = subcategories.map((e) => e.id).toSet();
                final selectedSubId = selectedSubcategoryId;

                final items = <DropdownMenuItem<String?>>[
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('None'),
                  ),
                  ...categories.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Text(c.name.isEmpty ? 'Category' : c.name),
                    ),
                  ),
                  if (selectedId != null && !categoryIds.contains(selectedId))
                    DropdownMenuItem<String?>(
                      value: selectedId,
                      child: Text(selectedId),
                    ),
                ];

                void safeClose([Destination? value]) {
                  if (closing) return;
                  closing = true;
                  FocusManager.instance.primaryFocus?.unfocus();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!context.mounted) return;
                    Navigator.of(context).pop(value);
                  });
                }

                return PopScope(
                  canPop: true,
                  onPopInvokedWithResult: (didPop, result) {
                    if (didPop) closing = true;
                  },
                  child: Scaffold(
                    appBar: AppBar(
                      title: Text(
                        existing == null
                            ? 'Add destination'
                            : 'Edit destination',
                      ),
                      leading: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => safeClose(),
                      ),
                      actions: [
                        TextButton(
                          onPressed: coordsError != null
                              ? null
                              : () {
                                  void showMessage(String message) {
                                    ScaffoldMessenger.of(
                                      rootContext,
                                    ).showSnackBar(
                                      SnackBar(content: Text(message)),
                                    );
                                  }

                                  final name = nameController.text.trim();
                                  final desc = descriptionController.text
                                      .trim();
                                  final img = imageUrlController.text.trim();
                                  final latText = latController.text.trim();
                                  final lngText = lngController.text.trim();

                                  if (selectedCategoryId == null ||
                                      selectedCategoryId!.isEmpty) {
                                    showMessage('Select a category');
                                    return;
                                  }
                                  if (name.isEmpty ||
                                      desc.isEmpty ||
                                      img.isEmpty) {
                                    showMessage(
                                      'Name, Description, and Image are required',
                                    );
                                    return;
                                  }

                                  final lat = latText.isEmpty
                                      ? null
                                      : double.tryParse(latText);
                                  final lng = lngText.isEmpty
                                      ? null
                                      : double.tryParse(lngText);
                                  if (coordsError != null) {
                                    showMessage(coordsError!);
                                    return;
                                  }
                                  safeClose(
                                    Destination(
                                      id: existing?.id ?? '',
                                      name: name,
                                      country: countryValue,
                                      description: desc,
                                      imageUrl: img,
                                      popularity: popularityValue,
                                      tags: tagsValue,
                                      categoryId: selectedCategoryId,
                                      subcategoryId: selectedSubcategoryId,
                                      geoLat: lat,
                                      geoLng: lng,
                                      ratingAvg: existing?.ratingAvg,
                                      ratingCount: existing?.ratingCount,
                                    ),
                                  );
                                },
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                    body: SafeArea(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        children: [
                          TextField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: 'Name',
                            ),
                            keyboardType: TextInputType.text,
                          ),
                          TextField(
                            controller: descriptionController,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                            ),
                            minLines: 2,
                            maxLines: 4,
                          ),
                          TextField(
                            controller: imageUrlController,
                            decoration: const InputDecoration(
                              labelText: 'Image URL',
                            ),
                          ),
                          const SizedBox(height: 12),
                          InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Name',
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: selectedId,
                                isExpanded: true,
                                items: items,
                                onChanged: (v) async {
                                  if (closing) return;
                                  setDialogState(() {
                                    selectedCategoryId = v;
                                    selectedSubcategoryId = null;
                                    subcategories = const [];
                                  });
                                  if (v != null && v.isNotEmpty) {
                                    try {
                                      final subs = await ref
                                          .read(subcategoryRepositoryProvider)
                                          .fetchForCategory(v);
                                      if (context.mounted && !closing) {
                                        setDialogState(() {
                                          subcategories = subs;
                                        });
                                      }
                                    } catch (_) {}
                                  }
                                },
                              ),
                            ),
                          ),
                          if (selectedCategoryId != null &&
                              selectedCategoryId!.isNotEmpty)
                            InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Subcategory',
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: selectedSubId,
                                  isExpanded: true,
                                  items: <DropdownMenuItem<String?>>[
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('None'),
                                    ),
                                    ...subcategories.map(
                                      (s) => DropdownMenuItem<String?>(
                                        value: s.id,
                                        child: Text(s.name),
                                      ),
                                    ),
                                    if (selectedSubId != null &&
                                        !subcategoryIds.contains(selectedSubId))
                                      DropdownMenuItem<String?>(
                                        value: selectedSubId,
                                        child: Text(selectedSubId),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (closing) return;
                                    setDialogState(
                                      () => selectedSubcategoryId = v,
                                    );
                                  },
                                ),
                              ),
                            ),
                          TextField(
                            controller: latController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Latitude (optional)',
                            ),
                            onChanged: (v) {
                              if (closing) return;
                              setDialogState(() {
                                coordsError = validateCoords(
                                  v.trim(),
                                  lngController.text.trim(),
                                );
                              });
                            },
                          ),
                          TextField(
                            controller: lngController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Longitude (optional)',
                              errorText: coordsError,
                            ),
                            onChanged: (v) {
                              if (closing) return;
                              setDialogState(() {
                                coordsError = validateCoords(
                                  latController.text.trim(),
                                  v.trim(),
                                );
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      );
    } finally {
      nameController.dispose();
      descriptionController.dispose();
      imageUrlController.dispose();
      latController.dispose();
      lngController.dispose();
    }

    if (result == null) return;

    try {
      final repo = ref.read(destinationRepositoryProvider);
      if (existing == null) {
        await repo.createDestination(result);
      } else {
        await repo.updateDestination(result);
      }
      _loadFirst();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Destination d) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete destination'),
          content: Text('Delete "${d.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await ref.read(destinationRepositoryProvider).deleteDestination(d.id);
      _loadFirst();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _loading ? null : () => _openEditor(),
              icon: const Icon(Icons.add),
              label: const Text('Add destination'),
            ),
          ),
        ),
        Expanded(
          child: _loading && _items.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _items.isEmpty
              ? const Center(child: Text('No destinations'))
              : ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: _items.length + (_hasMore ? 1 : 0),
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index >= _items.length) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final d = _items[index];

                    return Card(
                      child: ListTile(
                        title: Text(
                          d.name.isEmpty ? 'Unnamed destination' : d.name,
                        ),
                        subtitle: Text(d.country),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _openEditor(existing: d);
                            }
                            if (value == 'delete') {
                              _delete(d);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();

  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<AppUser> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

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
    _safeSetState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final repo = ref.read(adminUserRepositoryProvider);
      final page = await repo.fetchUsers();
      _safeSetState(() {
        _items = page.items;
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
      final repo = ref.read(adminUserRepositoryProvider);
      final page = await repo.fetchUsers(startAfter: last);
      _safeSetState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      _safeSetState(() => _error = e);
    } finally {
      _safeSetState(() => _loading = false);
    }
  }

  Future<void> _confirmMakeAdmin(AppUser user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Make Admin'),
          content: const Text('Do you want to make this user an admin?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
    if (confirm == true) {
      try {
        await ref
            .read(adminUserRepositoryProvider)
            .setRole(uid: user.uid, role: AppUserRole.admin);
        _loadFirst();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return const Center(child: Text('No users'));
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

        final u = _items[index];
        final role = switch (u.role) {
          AppUserRole.admin => 'admin',
          AppUserRole.rider => 'rider',
          AppUserRole.user => 'user',
        };

        return Card(
          child: ListTile(
            title: Text(u.name.isEmpty ? u.email : u.name),
            subtitle: Text(u.email),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(role),
                const SizedBox(width: 8),
                if (u.role != AppUserRole.admin)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'make_admin') {
                        _confirmMakeAdmin(u);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'make_admin',
                        child: Text('Make admin'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminCabRequestsTab extends ConsumerStatefulWidget {
  const _AdminCabRequestsTab();

  @override
  ConsumerState<_AdminCabRequestsTab> createState() =>
      _AdminCabRequestsTabState();
}

class _AdminCabRequestsTabState extends ConsumerState<_AdminCabRequestsTab> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<CabRequest> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;
  final Map<String, String> _userLabels = {};
  final Set<String> _loadingUserIds = {};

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
      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchAll();
      setState(() {
        _items = page.items;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      _prefetchUserLabels(page.items.map((e) => e.userId));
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
      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchAll(startAfter: last);
      setState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      _prefetchUserLabels(page.items.map((e) => e.userId));
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(CabRequest r, CabRequestStatus status) async {
    try {
      await ref
          .read(cabRequestRepositoryProvider)
          .updateStatus(requestId: r.id, status: status);
      _loadFirst();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return const Center(child: Text('No bookings'));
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
        final statusLabel = switch (r.status) {
          CabRequestStatus.requested => 'requested',
          CabRequestStatus.assigned => 'assigned',
          CabRequestStatus.completed => 'completed',
          CabRequestStatus.cancelled => 'cancelled',
        };
        final paymentLabel = switch (r.paymentStatus) {
          CabPaymentStatus.pending => 'payment pending',
          CabPaymentStatus.verification => 'payment verification',
          CabPaymentStatus.accepted => 'payment accepted',
          CabPaymentStatus.none => 'payment none',
        };

        final vehicleLabel = r.vehicleType.isEmpty ? 'Cab' : r.vehicleType;

        return Card(
          child: ListTile(
            title: Text('$vehicleLabel • ${r.pickupLabel} → ${r.dropoffLabel}'),
            subtitle: Text(
              '${_userLabels[r.userId] ?? r.userId}\nPrice: ${r.price}\nPayment: $paymentLabel${r.paymentTransactionId.isEmpty ? '' : '\nTxn: ${r.paymentTransactionId}'}',
            ),
            trailing: PopupMenuButton<CabRequestStatus>(
              onSelected: (s) => _setStatus(r, s),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: CabRequestStatus.requested,
                  child: Text('requested'),
                ),
                PopupMenuItem(
                  value: CabRequestStatus.assigned,
                  child: Text('assigned'),
                ),
                PopupMenuItem(
                  value: CabRequestStatus.completed,
                  child: Text('completed'),
                ),
                PopupMenuItem(
                  value: CabRequestStatus.cancelled,
                  child: Text('cancelled'),
                ),
              ],
              child: Text(statusLabel),
            ),
          ),
        );
      },
    );
  }

  Future<void> _prefetchUserLabels(Iterable<String> userIds) async {
    final firestore = ref.read(firestoreProvider);

    for (final uid in userIds) {
      final id = uid.trim();
      if (id.isEmpty) continue;
      if (_userLabels.containsKey(id)) continue;
      if (_loadingUserIds.contains(id)) continue;
      _loadingUserIds.add(id);

      try {
        final snap = await firestore.collection('users').doc(id).get();
        final data = snap.data();
        final name = (data?['name'] as String?)?.trim() ?? '';
        final email = (data?['email'] as String?)?.trim() ?? '';
        final label = name.isNotEmpty ? name : (email.isNotEmpty ? email : id);
        if (!mounted) return;
        setState(() => _userLabels[id] = label);
      } catch (_) {
        if (!mounted) return;
        setState(() => _userLabels[id] = id);
      } finally {
        _loadingUserIds.remove(id);
      }
    }
  }
}

class _AdminRiderRequestsTab extends ConsumerStatefulWidget {
  const _AdminRiderRequestsTab();

  @override
  ConsumerState<_AdminRiderRequestsTab> createState() =>
      _AdminRiderRequestsTabState();
}

class _AdminRiderRequestsTabState
    extends ConsumerState<_AdminRiderRequestsTab> {
  final _scrollController = ScrollController();

  bool _loading = false;
  Object? _error;
  List<RiderRequest> _items = const [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;
  bool _hasMore = true;
  final Map<String, String> _userLabels = {};
  final Set<String> _loadingUserIds = {};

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
      final repo = ref.read(riderRequestRepositoryProvider);
      final page = await repo.fetchAll();
      setState(() {
        _items = page.items;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      _prefetchUserLabels(page.items.map((e) => e.userId));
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
      final repo = ref.read(riderRequestRepositoryProvider);
      final page = await repo.fetchAll(startAfter: last);
      setState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
      _prefetchUserLabels(page.items.map((e) => e.userId));
    } catch (e) {
      setState(() => _error = e);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(RiderRequest r, RiderRequestStatus status) async {
    try {
      await ref
          .read(riderRequestRepositoryProvider)
          .updateStatus(requestId: r.id, status: status);
      if (status == RiderRequestStatus.approved) {
        await ref
            .read(adminUserRepositoryProvider)
            .setRiderRole(
              uid: r.userId,
              vehicleType: r.vehicleType,
              vehicleNumber: r.vehicleNumber,
            );
      }
      _loadFirst();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadFirst, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return const Center(child: Text('No rider requests'));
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
        final statusLabel = switch (r.status) {
          RiderRequestStatus.requested => 'requested',
          RiderRequestStatus.approved => 'approved',
          RiderRequestStatus.rejected => 'rejected',
        };

        return Card(
          child: ListTile(
            title: Text('${r.vehicleType} • ${r.vehicleNumber}'),
            subtitle: Text(_userLabels[r.userId] ?? r.userId),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(statusLabel),
                const SizedBox(width: 8),
                PopupMenuButton<RiderRequestStatus>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (s) => _setStatus(r, s),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: RiderRequestStatus.requested,
                      child: Text('requested'),
                    ),
                    PopupMenuItem(
                      value: RiderRequestStatus.approved,
                      child: Text('approved'),
                    ),
                    PopupMenuItem(
                      value: RiderRequestStatus.rejected,
                      child: Text('rejected'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _prefetchUserLabels(Iterable<String> userIds) async {
    final firestore = ref.read(firestoreProvider);

    for (final uid in userIds) {
      final id = uid.trim();
      if (id.isEmpty) continue;
      if (_userLabels.containsKey(id)) continue;
      if (_loadingUserIds.contains(id)) continue;
      _loadingUserIds.add(id);

      try {
        final snap = await firestore.collection('users').doc(id).get();
        final data = snap.data();
        final name = (data?['name'] as String?)?.trim() ?? '';
        final email = (data?['email'] as String?)?.trim() ?? '';
        final label = name.isNotEmpty ? name : (email.isNotEmpty ? email : id);
        if (!mounted) return;
        setState(() => _userLabels[id] = label);
      } catch (_) {
        if (!mounted) return;
        setState(() => _userLabels[id] = id);
      } finally {
        _loadingUserIds.remove(id);
      }
    }
  }
}
