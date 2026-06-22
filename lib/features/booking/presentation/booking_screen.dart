import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app/providers.dart';
import '../../auth/domain/app_user.dart';
import '../booking_providers.dart';
import '../domain/cab_request.dart';

class BookingScreen extends StatelessWidget {
  const BookingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking')),
      body: const SafeArea(child: _CabsTab()),
    );
  }
}

class _CabsTab extends ConsumerStatefulWidget {
  const _CabsTab();

  @override
  ConsumerState<_CabsTab> createState() => _CabsTabState();
}

class _CabsTabState extends ConsumerState<_CabsTab> {
  void _openRequestList() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const _RequestListScreen()));
  }

  Future<void> _requestCab({String? vehicleType}) async {
    final role = ref.read(userProfileProvider).value?.role;
    if (role == AppUserRole.rider) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Riders cannot request a cab')),
      );
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => CabRequestDialog(initialType: vehicleType),
    );

    if (result == null) return;
    final type = result['vehicleType'] ?? '';
    final pickup = result['pickup'] ?? '';
    final dropoff = result['dropoff'] ?? '';
    final priceStr = result['price'] ?? '';
    final tripAt = result['tripAt'] as DateTime?;
    if (pickup.isEmpty || dropoff.isEmpty) return;
    if (tripAt == null) return;
    final price = int.tryParse(priceStr) ?? 0;

    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final profile = ref.read(userProfileProvider).value;
    final customerName = profile?.name.trim().isNotEmpty == true
        ? profile!.name
        : profile?.email.trim().isNotEmpty == true
        ? profile!.email
        : uid;

    try {
      await ref
          .read(cabRequestRepositoryProvider)
          .createRequest(
            userId: uid,
            customerName: customerName,
            vehicleType: type.isEmpty ? 'Car' : type,
            pickupLabel: pickup,
            dropoffLabel: dropoff,
            price: price,
            tripAt: tripAt,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Cab requested')));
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
    final userProfile = ref.watch(userProfileProvider).value;
    final isRider = userProfile?.role == AppUserRole.rider;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return ListView(
      padding: EdgeInsets.only(bottom: 16 + bottomInset),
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
                      Icons.local_taxi_outlined,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cab requests',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose vehicle type and request a ride fast',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: colorScheme.onSurface.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    onPressed: isRider ? null : _requestCab,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Card(
            elevation: 0,
            color: colorScheme.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('Request List'),
              subtitle: const Text('View all your requests'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openRequestList,
            ),
          ),
        ),
        if (isRider)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Riders cannot request a cab. Check your profile for incoming requests.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quick request',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              TextButton(
                onPressed: isRider ? null : _requestCab,
                child: const Text('Custom'),
              ),
            ],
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
              final tileWidth = (width - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: _VehicleQuickAction(
                      label: 'Car',
                      icon: Icons.directions_car_outlined,
                      onTap: () => _requestCab(vehicleType: 'Car'),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _VehicleQuickAction(
                      label: 'Microbus',
                      icon: Icons.airport_shuttle_outlined,
                      onTap: () => _requestCab(vehicleType: 'Microbus'),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _VehicleQuickAction(
                      label: 'Launch',
                      icon: Icons.directions_boat_outlined,
                      onTap: () => _requestCab(vehicleType: 'Launch'),
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _VehicleQuickAction(
                      label: 'Bike',
                      icon: Icons.directions_bike_outlined,
                      onTap: () => _requestCab(vehicleType: 'Bike'),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CabProposalsSection extends ConsumerWidget {
  const _CabProposalsSection({required this.request});

  final CabRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(cabRequestRepositoryProvider);
    return StreamBuilder<List<CabProposal>>(
      stream: repo.watchProposals(requestId: request.id),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <CabProposal>[];
        if (items.isEmpty) {
          if (request.status == CabRequestStatus.assigned &&
              request.assignedRiderName.isNotEmpty) {
            return const SizedBox.shrink();
          }
          return const SizedBox.shrink();
        }

        final canRespond = request.status == CabRequestStatus.requested;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Proposals', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final p in items)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.riderName.isEmpty ? p.riderId : p.riderName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Price: ${p.price}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (p.message.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        p.message,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (canRespond && p.status == CabProposalStatus.pending)
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              repo.updateProposalStatus(
                                requestId: request.id,
                                proposalId: p.id,
                                status: CabProposalStatus.rejected,
                                proposal: p,
                                request: request,
                              );
                            },
                            child: const Text('Reject'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              repo.acceptProposal(
                                requestId: request.id,
                                request: request,
                                proposal: p,
                              );
                            },
                            child: const Text('Accept'),
                          ),
                        ],
                      )
                    else
                      Text(switch (p.status) {
                        CabProposalStatus.accepted => 'Accepted',
                        CabProposalStatus.rejected => 'Rejected',
                        CabProposalStatus.pending => 'Pending',
                      }, style: Theme.of(context).textTheme.labelMedium),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RequestListScreen extends ConsumerStatefulWidget {
  const _RequestListScreen();

  @override
  ConsumerState<_RequestListScreen> createState() => _RequestListScreenState();
}

class _RequestListScreenState extends ConsumerState<_RequestListScreen> {
  final _scrollController = ScrollController();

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

      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchForUser(userId: uid);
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
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) return;

      final repo = ref.read(cabRequestRepositoryProvider);
      final page = await repo.fetchForUser(userId: uid, startAfter: last);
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

  Future<void> _confirmDelete(CabRequest request) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete request'),
          content: const Text('Delete this cab request?'),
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
    if (confirm != true || !mounted) return;
    try {
      await ref
          .read(cabRequestRepositoryProvider)
          .deleteRequest(requestId: request.id);
      if (!mounted) return;
      setState(() => _items = _items.where((i) => i.id != request.id).toList());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Request deleted')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _submitPayment(CabRequest request) async {
    if (request.assignedRiderId.isEmpty) return;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => const _PaymentDialog(),
    );
    if (!mounted || result == null || result.trim().isEmpty) return;
    try {
      await ref
          .read(cabRequestRepositoryProvider)
          .submitPayment(request: request, transactionId: result);
      if (!mounted) return;
      setState(() {
        _items = _items
            .map(
              (r) => r.id == request.id
                  ? CabRequest(
                      id: r.id,
                      userId: r.userId,
                      customerName: r.customerName,
                      vehicleType: r.vehicleType,
                      pickupLabel: r.pickupLabel,
                      dropoffLabel: r.dropoffLabel,
                      price: r.price,
                      status: r.status,
                      paymentStatus: CabPaymentStatus.verification,
                      paymentTransactionId: result.trim(),
                      rideStatus: r.rideStatus,
                      createdAt: r.createdAt,
                      tripAt: r.tripAt,
                      assignedRiderId: r.assignedRiderId,
                      assignedRiderName: r.assignedRiderName,
                      assignedPrice: r.assignedPrice,
                      assignedMessage: r.assignedMessage,
                    )
                  : r,
            )
            .toList();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Payment submitted')));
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
    final userProfile = ref.watch(userProfileProvider).value;
    final isRider = userProfile?.role == AppUserRole.rider;

    return Scaffold(
      appBar: AppBar(title: const Text('Request List')),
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
                  final status = switch (r.status) {
                    CabRequestStatus.requested => 'requested',
                    CabRequestStatus.assigned => 'assigned',
                    CabRequestStatus.completed => 'completed',
                    CabRequestStatus.cancelled => 'cancelled',
                  };
                  final type = r.vehicleType.isEmpty ? 'Cab' : r.vehicleType;
                  final dateLabel = MaterialLocalizations.of(
                    context,
                  ).formatMediumDate(r.tripAt);
                  final timeLabel = MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(TimeOfDay.fromDateTime(r.tripAt));
                  final paymentLabel = switch (r.paymentStatus) {
                    CabPaymentStatus.pending => 'Payment Pending',
                    CabPaymentStatus.verification => 'Payment Verification',
                    CabPaymentStatus.accepted => 'Payment Accepted',
                    CabPaymentStatus.none => 'Payment Pending',
                  };

                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onLongPress: () => _confirmDelete(r),
                    child: Card(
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
                                    '${r.pickupLabel} → ${r.dropoffLabel}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                _StatusPill(label: status),
                              ],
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
                            if (r.status == CabRequestStatus.assigned &&
                                r.assignedRiderName.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Assigned to ${r.assignedRiderName} • ${r.assignedPrice}',
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        color: colorScheme.onSurface.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                ),
                              ),
                            if (r.status == CabRequestStatus.assigned) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Status → $paymentLabel',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colorScheme.onSurface.withValues(
                                        alpha: 0.7,
                                      ),
                                    ),
                              ),
                              if (r.paymentStatus ==
                                      CabPaymentStatus.verification ||
                                  r.paymentStatus ==
                                      CabPaymentStatus.accepted) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Transaction ID: ${r.paymentTransactionId}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colorScheme.onSurface.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                ),
                              ],
                              if (r.paymentStatus == CabPaymentStatus.pending ||
                                  r.paymentStatus == CabPaymentStatus.none) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Pay via offline bKash and submit Transaction ID',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: colorScheme.onSurface.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () => _submitPayment(r),
                                    child: const Text('Submit payment'),
                                  ),
                                ),
                              ],
                            ],
                            if (!isRider)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: _CabProposalsSection(request: r),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog();

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _transactionController = TextEditingController();

  @override
  void dispose() {
    _transactionController.dispose();
    super.dispose();
  }

  bool get _canSubmit => _transactionController.text.trim().isNotEmpty;

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop(_transactionController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Submit payment'),
      content: TextField(
        controller: _transactionController,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(labelText: 'Transaction ID'),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _canSubmit ? _submit : null,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

class CabRequestDialog extends StatefulWidget {
  const CabRequestDialog({
    super.key,
    this.initialType,
    this.initialPickup,
    this.initialDropoff,
  });

  final String? initialType;
  final String? initialPickup;
  final String? initialDropoff;

  @override
  State<CabRequestDialog> createState() => _CabRequestDialogState();
}

class _CabRequestDialogState extends State<CabRequestDialog> {
  final _pickupController = TextEditingController();
  final _dropoffController = TextEditingController();
  final _priceController = TextEditingController();
  final _tripController = TextEditingController();
  final List<String> _types = const ['Car', 'Microbus', 'Launch', 'Bike'];
  late String _vehicleType;
  DateTime? _tripAt;

  @override
  void initState() {
    super.initState();
    _vehicleType = widget.initialType ?? _types.first;
    final initialPickup = widget.initialPickup?.trim() ?? '';
    if (initialPickup.isNotEmpty) {
      _pickupController.text = initialPickup;
    }
    final initialDropoff = widget.initialDropoff?.trim() ?? '';
    if (initialDropoff.isNotEmpty) {
      _dropoffController.text = initialDropoff;
    }
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _dropoffController.dispose();
    _priceController.dispose();
    _tripController.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    final price = int.tryParse(_priceController.text.trim());
    return _pickupController.text.trim().isNotEmpty &&
        _dropoffController.text.trim().isNotEmpty &&
        _tripAt != null &&
        (price != null && price >= 0);
  }

  Future<void> _pickTripDate() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _tripAt ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
    );
    if (!mounted || pickedDate == null) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _tripAt != null
          ? TimeOfDay.fromDateTime(_tripAt!)
          : TimeOfDay.now(),
    );
    if (!mounted || pickedTime == null) return;
    final nextTrip = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    final formattedDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(nextTrip);
    final formattedTime = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(pickedTime);
    setState(() {
      _tripAt = nextTrip;
      _tripController.text = '$formattedDate • $formattedTime';
    });
  }

  void _swapLocations() {
    final a = _pickupController.text;
    _pickupController.text = _dropoffController.text;
    _dropoffController.text = a;
    setState(() {});
  }

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop({
      'vehicleType': _vehicleType,
      'pickup': _pickupController.text.trim(),
      'dropoff': _dropoffController.text.trim(),
      'price': _priceController.text.trim(),
      'tripAt': _tripAt,
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final viewInsets = MediaQuery.of(context).viewInsets;
    final isTablet = size.width >= 600;
    final isDesktop = size.width >= 900;
    final maxWidth = isDesktop
        ? 640.0
        : isTablet
        ? 560.0
        : double.infinity;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
          title: const Text('Request cab'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + viewInsets.bottom,
                ),
                child: Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in _types)
                          ChoiceChip(
                            label: Text(type),
                            selected: _vehicleType == type,
                            onSelected: (_) =>
                                setState(() => _vehicleType = type),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (isTablet)
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pickupController,
                              autofocus: true,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Pickup',
                                prefixIcon: Icon(Icons.my_location_outlined),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton.filledTonal(
                            onPressed: _swapLocations,
                            icon: const Icon(Icons.swap_horiz_rounded),
                            tooltip: 'Swap',
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _dropoffController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Dropoff',
                                prefixIcon: Icon(Icons.place_outlined),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      TextField(
                        controller: _pickupController,
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Pickup',
                          prefixIcon: Icon(Icons.my_location_outlined),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _dropoffController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Dropoff',
                          prefixIcon: const Icon(Icons.place_outlined),
                          suffixIcon: IconButton(
                            onPressed: _swapLocations,
                            icon: const Icon(Icons.swap_vert),
                            tooltip: 'Swap',
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tripController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Trip date',
                        prefixIcon: Icon(Icons.event),
                      ),
                      onTap: _pickTripDate,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Price',
                        prefixIcon: Icon(Icons.attach_money_outlined),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _canSubmit ? _submit : null,
                            child: const Text('Request'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VehicleQuickAction extends StatelessWidget {
  const _VehicleQuickAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
                child: Icon(icon, color: colorScheme.primary),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
