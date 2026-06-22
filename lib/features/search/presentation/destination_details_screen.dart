import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/app/providers.dart';
import '../../auth/domain/app_user.dart';
import '../../booking/booking_providers.dart';
import '../../booking/presentation/booking_screen.dart';
import '../domain/destination.dart';
import '../search_providers.dart';

class DestinationDetailsScreen extends ConsumerStatefulWidget {
  const DestinationDetailsScreen({super.key, required this.destination});

  final Destination destination;

  @override
  ConsumerState<DestinationDetailsScreen> createState() =>
      _DestinationDetailsScreenState();
}

class _DestinationDetailsScreenState
    extends ConsumerState<DestinationDetailsScreen> {
  bool _checkingDirection = false;
  bool _geocoding = false;
  LatLng? _cachedDestinationLocation;
  bool _geocodeAttempted = false;
  bool _geocodeFailed = false;

  String get _destinationTitle => widget.destination.name.trim();

  String _titleFor(Destination destination) => destination.name.trim();

  bool _isValidLatLng(LatLng value) {
    final lat = value.latitude;
    final lng = value.longitude;
    return lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
  }

  bool _isValidCoords(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    return lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
  }

  LatLng? _coordsFromDestination(Destination d) {
    final lat = d.geoLat;
    final lng = d.geoLng;
    if (!_isValidCoords(lat, lng)) return null;
    return LatLng(lat!, lng!);
  }

  @override
  void didUpdateWidget(covariant DestinationDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldLat = oldWidget.destination.geoLat;
    final oldLng = oldWidget.destination.geoLng;
    final newLat = widget.destination.geoLat;
    final newLng = widget.destination.geoLng;
    final sameCoords = oldLat == newLat && oldLng == newLng;
    if (oldWidget.destination.id != widget.destination.id || !sameCoords) {
      _cachedDestinationLocation = null;
      _geocodeAttempted = false;
      _geocodeFailed = false;
    }
  }

  Future<LatLng?> _resolveDestinationLocation({
    required String title,
    required String country,
  }) async {
    if (title.isEmpty) return null;
    final firstWord = title.split(RegExp(r'\s+')).first.trim();
    if (firstWord.isEmpty) return null;
    final query = country.isEmpty ? firstWord : '$firstWord, $country';
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return null;
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final results = (json['results'] as List?) ?? const [];
    if (results.isEmpty) return null;
    final first = results.first as Map<String, dynamic>;
    final lat = (first['latitude'] as num?)?.toDouble();
    final lng = (first['longitude'] as num?)?.toDouble();
    if (!_isValidCoords(lat, lng)) return null;
    return LatLng(lat!, lng!);
  }

  Future<void> _openDirection() async {
    if (_checkingDirection) return;
    setState(() => _checkingDirection = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Location services are off'),
              content: const Text('Enable location services to continue.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    await Geolocator.openLocationSettings();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Open settings'),
                ),
              ],
            );
          },
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Location permission needed'),
              content: const Text('Allow location access to find directions.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    permission = await Geolocator.requestPermission();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Allow'),
                ),
              ],
            );
          },
        );
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          return;
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permission granted. Tap Find Direction again.'),
          ),
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Location permission blocked'),
              content: const Text(
                'Enable location permission in system settings.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    await Geolocator.openAppSettings();
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Open settings'),
                ),
              ],
            );
          },
        );
        return;
      }

      Destination? latest;
      try {
        final id = widget.destination.id.trim();
        latest = id.isEmpty
            ? widget.destination
            : await ref.read(destinationRepositoryProvider).fetchById(id);
      } catch (_) {
        latest = widget.destination;
      }
      if (!mounted) return;
      if (latest == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Destination is no longer available')),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 12));

      LatLng? destinationLocation;

      final latestCoords = _coordsFromDestination(latest);
      if (latestCoords != null) {
        destinationLocation = latestCoords;
        _cachedDestinationLocation = null;
        _geocodeAttempted = false;
        _geocodeFailed = false;
      }

      destinationLocation ??= _coordsFromDestination(widget.destination);

      final cached = _cachedDestinationLocation;
      if (destinationLocation == null &&
          cached != null &&
          _isValidLatLng(cached)) {
        destinationLocation = cached;
      }

      if (destinationLocation == null &&
          (!_geocodeAttempted || _geocodeFailed)) {
        final title = _titleFor(latest);
        if (title.isEmpty) {
          _geocodeAttempted = true;
          _geocodeFailed = true;
        } else {
          setState(() => _geocoding = true);
          LatLng? resolved;
          try {
            resolved = await _resolveDestinationLocation(
              title: title,
              country: latest.country.trim(),
            );
          } catch (_) {
            resolved = null;
          }
          _geocodeAttempted = true;
          _geocodeFailed = resolved == null || !_isValidLatLng(resolved);
          if (!_geocodeFailed) {
            destinationLocation = resolved;
            _cachedDestinationLocation = resolved;
          }
          if (mounted) setState(() => _geocoding = false);
        }
      }

      if (destinationLocation == null || !_isValidLatLng(destinationLocation)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location unavailable. Try again later or ask admin to add coordinates.',
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      final Destination safeLatest = latest;
      final LatLng safeDestinationLocation = destinationLocation;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DestinationRouteMapScreen(
            destination: safeLatest,
            destinationLocation: safeDestinationLocation,
            userLocation: LatLng(position.latitude, position.longitude),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) {
        setState(() {
          _checkingDirection = false;
          _geocoding = false;
        });
      }
    }
  }

  Future<void> _openCabRequest() async {
    try {
      final role = ref.read(userProfileProvider).value?.role;
      if (role == AppUserRole.rider) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Riders cannot request a cab')),
        );
        return;
      }

      final initialDropoff = _destinationTitle;
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) {
          return CabRequestDialog(
            initialDropoff: initialDropoff.isEmpty ? null : initialDropoff,
          );
        },
      );

      if (result == null) return;
      final type = (result['vehicleType'] as String?) ?? '';
      final pickup = (result['pickup'] as String?) ?? '';
      final dropoff = (result['dropoff'] as String?) ?? '';
      final priceStr = (result['price'] as String?) ?? '';
      final tripAt = result['tripAt'] as DateTime?;

      if (pickup.trim().isEmpty || dropoff.trim().isEmpty) return;
      if (tripAt == null) return;

      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) return;

      final profile = ref.read(userProfileProvider).value;
      final customerName = profile?.name.trim().isNotEmpty == true
          ? profile!.name
          : profile?.email.trim().isNotEmpty == true
          ? profile!.email
          : uid;

      final price = int.tryParse(priceStr.trim()) ?? 0;

      await ref
          .read(cabRequestRepositoryProvider)
          .createRequest(
            userId: uid,
            customerName: customerName,
            vehicleType: type.trim().isEmpty ? 'Car' : type.trim(),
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
    final title = _destinationTitle;
    final hasValidCoords = _isValidCoords(
      widget.destination.geoLat,
      widget.destination.geoLng,
    );
    final canResolve = hasValidCoords || title.isNotEmpty;
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 900;
    final maxWidth = isWide ? 900.0 : double.infinity;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            foregroundColor: Colors.white,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(title.isEmpty ? 'Destination' : title),
            titleTextStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  widget.destination.imageUrl.isEmpty
                      ? ColoredBox(
                          color: colorScheme.surfaceContainerHighest,
                          child: const Center(
                            child: Icon(Icons.place, size: 64),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: widget.destination.imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => ColoredBox(
                            color: colorScheme.surfaceContainerHighest,
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(Icons.broken_image, size: 48),
                          ),
                        ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.0),
                            Colors.black.withValues(alpha: 0.35),
                            Colors.black.withValues(alpha: 0.65),
                          ],
                          stops: const [0.4, 0.7, 1.0],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? 'Unnamed destination' : title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.destination.country.isEmpty
                                  ? 'Unknown location'
                                  : widget.destination.country,
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (widget.destination.ratingAvg != null &&
                          widget.destination.ratingCount != null)
                        Row(
                          children: [
                            Icon(Icons.star, color: colorScheme.tertiary),
                            const SizedBox(width: 6),
                            Text(
                              '${widget.destination.ratingAvg!.toStringAsFixed(1)} • ${widget.destination.ratingCount} reviews',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      if (widget.destination.tags.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final tag in widget.destination.tags)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(tag),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        color: colorScheme.surfaceContainerHighest,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'About',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.destination.description.isEmpty
                                    ? 'No description available for this destination.'
                                    : widget.destination.description,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: colorScheme.onSurface.withValues(
                                        alpha: 0.8,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (hasValidCoords) ...[
                        const SizedBox(height: 12),
                        Card(
                          elevation: 0,
                          color: colorScheme.surfaceContainerHighest,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.pin_drop,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Coordinates',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${widget.destination.geoLat!.toStringAsFixed(5)}, ${widget.destination.geoLng!.toStringAsFixed(5)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: colorScheme.onSurface
                                                  .withValues(alpha: 0.8),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 12),
                      Card(
                        elevation: 0,
                        color: colorScheme.surfaceContainerHighest,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _checkingDirection || _geocoding || !canResolve
                              ? null
                              : _openDirection,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.directions,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Find Direction',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                if (_checkingDirection || _geocoding)
                                  const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.chevron_right,
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.6,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _openCabRequest,
                          icon: const Icon(Icons.local_taxi_outlined),
                          label: const Text('Cab Request'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DestinationRouteMapScreen extends StatefulWidget {
  const DestinationRouteMapScreen({
    super.key,
    required this.destination,
    required this.destinationLocation,
    required this.userLocation,
  });

  final Destination destination;
  final LatLng destinationLocation;
  final LatLng userLocation;

  @override
  State<DestinationRouteMapScreen> createState() =>
      _DestinationRouteMapScreenState();
}

class _DestinationRouteMapScreenState extends State<DestinationRouteMapScreen> {
  bool _loading = false;
  Object? _error;
  List<LatLng> _routePoints = const [];

  bool _isValidLatLng(LatLng value) {
    final lat = value.latitude;
    final lng = value.longitude;
    return lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
  }

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    setState(() {
      _loading = true;
      _error = null;
      _routePoints = const [];
    });
    try {
      if (!_isValidLatLng(widget.userLocation) ||
          !_isValidLatLng(widget.destinationLocation)) {
        throw StateError('Destination location not found');
      }
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${widget.userLocation.longitude},${widget.userLocation.latitude};'
        '${widget.destinationLocation.longitude},${widget.destinationLocation.latitude}'
        '?overview=full&geometries=geojson',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw StateError('Route lookup failed (${res.statusCode})');
      }
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final routes = (json['routes'] as List?) ?? const [];
      if (routes.isEmpty) {
        throw StateError('No route found');
      }
      final geometry = routes.first['geometry'] as Map<String, dynamic>;
      final coords = (geometry['coordinates'] as List?) ?? const [];
      var points = <LatLng>[
        for (final c in coords.whereType<List>())
          if (c.length >= 2 && c[0] is num && c[1] is num)
            LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
      ];
      if (points.length > 1000) {
        final step = (points.length / 1000).ceil();
        points = [
          for (var i = 0; i < points.length; i += step) points[i],
          if (points.isNotEmpty) points.last,
        ];
      }
      if (!mounted) return;
      setState(() => _routePoints = points);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.destination.name.isEmpty
        ? 'Map'
        : widget.destination.name;
    if (!_isValidLatLng(widget.destinationLocation) ||
        !_isValidLatLng(widget.userLocation)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off, size: 44),
                const SizedBox(height: 12),
                const Text('Destination location not found'),
                const SizedBox(height: 12),
                FilledButton(onPressed: _loadRoute, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      );
    }
    final destLat = widget.destinationLocation.latitude;
    final destLng = widget.destinationLocation.longitude;
    final center = _routePoints.isNotEmpty
        ? _routePoints[_routePoints.length ~/ 2]
        : LatLng(destLat, destLng);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: 13,
              minZoom: 3,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'trip_trove',
                maxZoom: 18,
              ),
              PolylineLayer(
                polylines: [
                  if (_routePoints.isNotEmpty)
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.userLocation,
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.my_location,
                      color: Theme.of(context).colorScheme.tertiary,
                      size: 36,
                    ),
                  ),
                  Marker(
                    point: LatLng(destLat, destLng),
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.location_pin,
                      color: Theme.of(context).colorScheme.primary,
                      size: 40,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (_error != null && !_loading)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error.toString()),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadRoute,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
