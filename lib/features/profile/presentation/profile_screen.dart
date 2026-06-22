import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/app/providers.dart';
import '../../../core/theme/theme_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../booking/data/cab_request_repository.dart';
import '../../booking/booking_providers.dart';
import '../../booking/domain/cab_request.dart';
import '../../booking/presentation/booking_screen.dart';
import '../data/rider_request_repository.dart';
import 'my_reviews_screen.dart';
import 'saved_places_screen.dart';
import '../profile_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _busy = false;

  Future<void> _pickAndUploadPhoto(AppUser user) async {
    setState(() => _busy = true);
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      final url = await ref
          .read(profileRepositoryProvider)
          .uploadProfileImage(uid: user.uid, bytes: bytes, fileName: fileName);

      await ref
          .read(profileRepositoryProvider)
          .updatePhotoUrl(uid: user.uid, photoUrl: url);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveUser = ref.watch(userProfileProvider).value ?? widget.user;
    final modeNotifier = ref.watch(themeModeNotifierProvider);
    final mode = modeNotifier.value;
    final colorScheme = Theme.of(context).colorScheme;
    final repo = ref.watch(cabRequestRepositoryProvider);
    final riderRequest = ref.watch(riderRequestForUserProvider).value;
    final isRider = liveUser.role == AppUserRole.rider;
    final isAdmin = liveUser.role == AppUserRole.admin;
    final isRequestPending =
        riderRequest?.status == RiderRequestStatus.requested;
    final isRequestRejected =
        riderRequest?.status == RiderRequestStatus.rejected;
    final roleLabel = switch (liveUser.role) {
      AppUserRole.admin => 'Admin',
      AppUserRole.rider => 'Rider',
      AppUserRole.user => 'User',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            tooltip: mode == ThemeMode.light
                ? 'Enable dark mode'
                : 'Enable light mode',
            onPressed: _busy
                ? null
                : () {
                    final notifier = ref.read(themeModeNotifierProvider);
                    notifier.value = mode == ThemeMode.light
                        ? ThemeMode.dark
                        : ThemeMode.light;
                  },
            icon: Icon(
              mode == ThemeMode.light ? Icons.dark_mode : Icons.light_mode,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: colorScheme.surface,
                          child: liveUser.photoUrl.isEmpty
                              ? const Icon(Icons.person, size: 36)
                              : ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: liveUser.photoUrl,
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) =>
                                        const SizedBox(
                                          width: 72,
                                          height: 72,
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        ),
                                    errorWidget: (context, url, error) =>
                                        const Icon(
                                          Icons.broken_image,
                                          size: 36,
                                        ),
                                  ),
                                ),
                        ),
                        IconButton.filled(
                          onPressed: _busy
                              ? null
                              : () => _pickAndUploadPhoto(liveUser),
                          icon: const Icon(Icons.camera_alt),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            liveUser.name.isEmpty ? 'No name' : liveUser.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            liveUser.email,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colorScheme.primary.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  liveUser.role == AppUserRole.admin
                                      ? Icons.verified
                                      : liveUser.role == AppUserRole.rider
                                      ? Icons.route
                                      : Icons.person,
                                  size: 16,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  roleLabel,
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (isRider)
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.badge),
                        title: const Text('Rider Profile'),
                        subtitle: Text(
                          liveUser.riderVehicleType.isEmpty
                              ? 'Vehicle: not set'
                              : 'Vehicle: ${liveUser.riderVehicleType}',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.confirmation_number),
                        title: const Text('Vehicle number'),
                        subtitle: Text(
                          liveUser.riderVehicleNumber.isEmpty
                              ? 'Not set'
                              : liveUser.riderVehicleNumber,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (isRider) const SizedBox(height: 16),
            if (isRider)
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.event_available),
                      title: const Text('Cab requests'),
                      trailing: StreamBuilder<List<CabRequest>>(
                        stream: repo.watchOpenRequests(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.length ?? 0;
                          return _CountBadge(count: count);
                        },
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _RiderCabRequestsScreen(user: liveUser),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.task_alt),
                      title: const Text('Accepted list'),
                      trailing: StreamBuilder<List<AcceptedCabProposal>>(
                        stream: repo.watchAcceptedForRider(
                          riderId: liveUser.uid,
                        ),
                        builder: (context, snapshot) {
                          final count = (snapshot.data ?? const [])
                              .where(
                                (a) => a.rideStatus != RideStatus.completed,
                              )
                              .length;
                          return _CountBadge(count: count);
                        },
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _RiderAcceptedListScreen(user: liveUser),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.block),
                      title: const Text('Rejected list'),
                      trailing: StreamBuilder<List<RejectedCabProposal>>(
                        stream: repo.watchRejectedForRider(
                          riderId: liveUser.uid,
                        ),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.length ?? 0;
                          return _CountBadge(count: count);
                        },
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _RiderRejectedListScreen(user: liveUser),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.route),
                      title: const Text('Completed rides'),
                      trailing: StreamBuilder<List<AcceptedCabProposal>>(
                        stream: repo.watchCompletedForRider(
                          riderId: liveUser.uid,
                        ),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.length ?? 0;
                          return _CountBadge(count: count);
                        },
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _RiderCompletedTripsScreen(user: liveUser),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.payments),
                      title: const Text('Rider earnings'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                _RiderEarningsScreen(user: liveUser),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            if (!isRider && !isAdmin)
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Become a Rider',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isRequestPending
                            ? 'Your request is pending approval.'
                            : isRequestRejected
                            ? 'Your request was rejected. You can apply again.'
                            : 'Apply to become a rider and start accepting trips.',
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy || isRequestPending
                              ? null
                              : () => _openBecomeRider(liveUser),
                          child: Text(
                            isRequestPending
                                ? 'Request sent'
                                : 'Become a Rider',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!isRider) const SizedBox(height: 20),
            if (!isRider) const Divider(),
            if (!isRider)
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerHighest,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.event_available),
                      title: const Text('My booking'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const BookingScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.bookmark),
                      title: const Text('Saved places'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SavedPlacesScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.rate_review),
                      title: const Text('My reviews'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyReviewsScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            if (!isRider) const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text('Logout'),
                              content: const Text(
                                'Are you sure you want to logout?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  child: const Text('Logout'),
                                ),
                              ],
                            );
                          },
                        );
                        if (confirm == true) {
                          await ref.read(authRepositoryProvider).signOut();
                        }
                      },
                child: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Logout'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBecomeRider(AppUser user) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _BecomeRiderScreen(user: user)),
    );
    if (!mounted) return;
    if (result == true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Rider request sent')));
    }
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: colorScheme.onPrimary),
      ),
    );
  }
}

class _RiderCabRequestsScreen extends ConsumerStatefulWidget {
  const _RiderCabRequestsScreen({required this.user});

  final AppUser user;

  @override
  ConsumerState<_RiderCabRequestsScreen> createState() =>
      _RiderCabRequestsScreenState();
}

class _RiderCabRequestsScreenState
    extends ConsumerState<_RiderCabRequestsScreen> {
  final _scrollController = ScrollController();
  final Map<String, CabProposal?> _proposalCache = {};

  bool _loading = false;
  Object? _error;
  List<CabRequest> _items = const [];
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
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _items = const [];
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchOpenRequests();
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    final last = _lastDoc;
    if (last == null) return;

    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchOpenRequests(startAfter: last);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...page.items];
        _lastDoc = page.lastDoc;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendProposal(CabRequest request) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => const _ProposalDialog(),
    );
    if (!mounted || result == null) return;
    final price = int.tryParse(result['price'] ?? '') ?? 0;
    final message = result['message'] ?? '';
    if (price <= 0) return;

    final label = widget.user.name.isNotEmpty
        ? widget.user.name
        : widget.user.email.isNotEmpty
        ? widget.user.email
        : widget.user.uid;

    try {
      await ref
          .read(cabRequestRepositoryProvider)
          .createProposal(
            requestId: request.id,
            riderId: widget.user.uid,
            riderName: label,
            price: price,
            message: message,
          );
      _proposalCache[request.id] = CabProposal(
        id: request.id,
        riderId: widget.user.uid,
        riderName: label,
        price: price,
        message: message,
        status: CabProposalStatus.pending,
        createdAt: DateTime.now(),
      );
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Proposal sent')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Cab requests')),
      body: SafeArea(
        child: _error != null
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
            : _loading && _items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
            ? const Center(child: Text('No cab requests'))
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

                  final r = _items[index];
                  final type = r.vehicleType.isEmpty ? 'Cab' : r.vehicleType;
                  final repo = ref.read(cabRequestRepositoryProvider);
                  final cached = _proposalCache[r.id];
                  final dateLabel = MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(r.tripAt);
                  final timeLabel = MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(TimeOfDay.fromDateTime(r.tripAt));
                  return Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r.pickupLabel} → ${r.dropoffLabel}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$type • Price: ${r.price}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Trip: $dateLabel • $timeLabel',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                          if (r.customerName.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Customer: ${r.customerName}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: cached != null
                                ? FilledButton(
                                    onPressed: null,
                                    child: Text(switch (cached.status) {
                                      CabProposalStatus.accepted => 'Accepted',
                                      CabProposalStatus.rejected => 'Rejected',
                                      CabProposalStatus.pending =>
                                        'Proposal sent',
                                    }),
                                  )
                                : FutureBuilder<CabProposal?>(
                                    future: repo.fetchProposalForRider(
                                      requestId: r.id,
                                      riderId: widget.user.uid,
                                    ),
                                    builder: (context, snapshot) {
                                      final proposal = snapshot.data;
                                      if (proposal != null) {
                                        _proposalCache[r.id] = proposal;
                                        return FilledButton(
                                          onPressed: null,
                                          child: Text(switch (proposal.status) {
                                            CabProposalStatus.accepted =>
                                              'Accepted',
                                            CabProposalStatus.rejected =>
                                              'Rejected',
                                            CabProposalStatus.pending =>
                                              'Proposal sent',
                                          }),
                                        );
                                      }
                                      if (snapshot.connectionState ==
                                          ConnectionState.waiting) {
                                        return const FilledButton(
                                          onPressed: null,
                                          child: Text('Checking...'),
                                        );
                                      }
                                      return FilledButton(
                                        onPressed: () => _sendProposal(r),
                                        child: const Text('Send proposal'),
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
      ),
    );
  }
}

class _RiderAcceptedListScreen extends ConsumerWidget {
  const _RiderAcceptedListScreen({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(cabRequestRepositoryProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Accepted list')),
      body: SafeArea(
        child: StreamBuilder<List<AcceptedCabProposal>>(
          stream: repo.watchAcceptedForRider(riderId: user.uid),
          builder: (context, snapshot) {
            final items = snapshot.data ?? const <AcceptedCabProposal>[];
            final activeItems = items
                .where((a) => a.rideStatus != RideStatus.completed)
                .toList(growable: false);
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(snapshot.error.toString()),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                activeItems.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (activeItems.isEmpty) {
              return const Center(child: Text('No accepted proposals'));
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: activeItems.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final a = activeItems[index];
                final type = a.vehicleType.isEmpty ? 'Cab' : a.vehicleType;
                final dateLabel = MaterialLocalizations.of(
                  context,
                ).formatMediumDate(a.tripAt);
                final timeLabel = MaterialLocalizations.of(
                  context,
                ).formatTimeOfDay(TimeOfDay.fromDateTime(a.tripAt));
                final paymentLabel = switch (a.paymentStatus) {
                  CabPaymentStatus.pending => 'Payment Pending',
                  CabPaymentStatus.verification => 'Payment Verification',
                  CabPaymentStatus.accepted => 'Payment Accepted',
                  CabPaymentStatus.none => 'Payment Pending',
                };
                final rideLabel = switch (a.rideStatus) {
                  RideStatus.pending => 'Pending',
                  RideStatus.inProgress => 'In Progress',
                  RideStatus.completed => 'Completed',
                };
                return Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.pickupLabel} → ${a.dropoffLabel}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$type • Price: ${a.price}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Trip: $dateLabel • $timeLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Status → $paymentLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ride → $rideLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        if (a.paymentTransactionId.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Transaction ID: ${a.paymentTransactionId}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                        if (a.customerName.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Customer: ${a.customerName}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                        if (a.message.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            a.message,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (a.paymentStatus == CabPaymentStatus.verification)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () {
                                  repo.acceptPayment(accepted: a);
                                },
                                child: const Text('Accept payment'),
                              ),
                            ),
                          ),
                        if (a.paymentStatus == CabPaymentStatus.accepted &&
                            a.rideStatus == RideStatus.pending)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () {
                                  repo.startRide(accepted: a);
                                },
                                child: const Text('Start ride'),
                              ),
                            ),
                          ),
                        if (a.paymentStatus == CabPaymentStatus.accepted &&
                            a.rideStatus == RideStatus.inProgress)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () {
                                  repo.completeRide(accepted: a);
                                },
                                child: const Text('Complete ride'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _RiderCompletedTripsScreen extends ConsumerWidget {
  const _RiderCompletedTripsScreen({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(cabRequestRepositoryProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Completed rides')),
      body: SafeArea(
        child: StreamBuilder<List<AcceptedCabProposal>>(
          stream: repo.watchCompletedForRider(riderId: user.uid),
          builder: (context, snapshot) {
            final items = snapshot.data ?? const <AcceptedCabProposal>[];
            final sortedItems = [...items]
              ..sort((a, b) => b.tripAt.compareTo(a.tripAt));
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(snapshot.error.toString()),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                sortedItems.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (sortedItems.isEmpty) {
              return const Center(child: Text('No completed rides'));
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: sortedItems.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final a = sortedItems[index];
                final type = a.vehicleType.isEmpty ? 'Cab' : a.vehicleType;
                final dateLabel = MaterialLocalizations.of(
                  context,
                ).formatMediumDate(a.tripAt);
                final timeLabel = MaterialLocalizations.of(
                  context,
                ).formatTimeOfDay(TimeOfDay.fromDateTime(a.tripAt));
                return Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${a.pickupLabel} → ${a.dropoffLabel}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Icon(
                              Icons.check_circle,
                              color: colorScheme.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$type • Price: ${a.price}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Trip: $dateLabel • $timeLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ride → Completed',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        if (a.customerName.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Customer: ${a.customerName}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                        if (a.message.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            a.message,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _RiderEarningsScreen extends ConsumerWidget {
  const _RiderEarningsScreen({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(cabRequestRepositoryProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Rider earnings')),
      body: SafeArea(
        child: StreamBuilder<List<AcceptedCabProposal>>(
          stream: repo.watchCompletedForRider(riderId: user.uid),
          builder: (context, snapshot) {
            final items = snapshot.data ?? const <AcceptedCabProposal>[];
            final sortedItems = [...items]
              ..sort((a, b) => b.tripAt.compareTo(a.tripAt));
            final total = sortedItems.fold<int>(
              0,
              (totalSoFar, a) =>
                  totalSoFar +
                  ((a.price < 0 ? 0 : a.price) -
                      CabRequestRepository.commissionForFare(a.price)),
            );
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(snapshot.error.toString()),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                sortedItems.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (sortedItems.isEmpty) {
              return const Center(child: Text('No earnings yet'));
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: sortedItems.length + 1,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total earnings',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$total',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '15% service charge applied by admin',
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
                }

                final a = sortedItems[index - 1];
                final type = a.vehicleType.isEmpty ? 'Cab' : a.vehicleType;
                final gross = a.price < 0 ? 0 : a.price;
                final commission = CabRequestRepository.commissionForFare(
                  gross,
                );
                final net = gross - commission;
                final dateLabel = MaterialLocalizations.of(
                  context,
                ).formatMediumDate(a.tripAt);
                final timeLabel = MaterialLocalizations.of(
                  context,
                ).formatTimeOfDay(TimeOfDay.fromDateTime(a.tripAt));
                return Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.pickupLabel} → ${a.dropoffLabel}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$type • Earned: $net',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Service charge (15%): -$commission',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Trip: $dateLabel • $timeLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        if (a.customerName.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Customer: ${a.customerName}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _RiderRejectedListScreen extends ConsumerWidget {
  const _RiderRejectedListScreen({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(cabRequestRepositoryProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Rejected list')),
      body: SafeArea(
        child: StreamBuilder<List<RejectedCabProposal>>(
          stream: repo.watchRejectedForRider(riderId: user.uid),
          builder: (context, snapshot) {
            final items = snapshot.data ?? const <RejectedCabProposal>[];
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(snapshot.error.toString()),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                items.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (items.isEmpty) {
              return const Center(child: Text('No rejected proposals'));
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final a = items[index];
                final type = a.vehicleType.isEmpty ? 'Cab' : a.vehicleType;
                final dateLabel = MaterialLocalizations.of(
                  context,
                ).formatMediumDate(a.tripAt);
                final timeLabel = MaterialLocalizations.of(
                  context,
                ).formatTimeOfDay(TimeOfDay.fromDateTime(a.tripAt));
                return Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.pickupLabel} → ${a.dropoffLabel}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$type • Price: ${a.price}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Trip: $dateLabel • $timeLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                        if (a.customerName.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Customer: ${a.customerName}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ],
                        if (a.message.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            a.message,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ProposalDialog extends StatefulWidget {
  const _ProposalDialog();

  @override
  State<_ProposalDialog> createState() => _ProposalDialogState();
}

class _ProposalDialogState extends State<_ProposalDialog> {
  final _priceController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _priceController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    final price = int.tryParse(_priceController.text.trim());
    return price != null && price > 0;
  }

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop({
      'price': _priceController.text.trim(),
      'message': _messageController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Send proposal'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Proposed price'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Message'),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _canSubmit ? _submit : null,
          child: const Text('Send'),
        ),
      ],
    );
  }
}

class _BecomeRiderScreen extends ConsumerStatefulWidget {
  const _BecomeRiderScreen({required this.user});

  final AppUser user;

  @override
  ConsumerState<_BecomeRiderScreen> createState() => _BecomeRiderScreenState();
}

class _BecomeRiderScreenState extends ConsumerState<_BecomeRiderScreen> {
  final _vehicleNumberController = TextEditingController();
  final List<String> _types = const ['Car', 'Microbus', 'Launch', 'Bike'];
  String _vehicleType = 'Car';
  bool _submitting = false;

  @override
  void dispose() {
    _vehicleNumberController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _vehicleNumberController.text.trim().isNotEmpty && !_submitting;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(riderRequestRepositoryProvider)
          .createRequest(
            userId: widget.user.uid,
            vehicleType: _vehicleType,
            vehicleNumber: _vehicleNumberController.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Become a Rider')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _vehicleType,
              items: [
                for (final type in _types)
                  DropdownMenuItem(value: type, child: Text(type)),
              ],
              onChanged: _submitting
                  ? null
                  : (value) {
                      if (value == null) return;
                      setState(() => _vehicleType = value);
                    },
              decoration: const InputDecoration(labelText: 'Vehicle type'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _vehicleNumberController,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Vehicle number'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _canSubmit ? _submit() : null,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _canSubmit ? _submit : null,
                child: _submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
