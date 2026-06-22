import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/weather_report.dart';
import '../weather_providers.dart';

class WeatherScreen extends ConsumerStatefulWidget {
  const WeatherScreen({
    super.key,
    required this.tabIndexListenable,
    required this.tabIndex,
  });

  final ValueListenable<int> tabIndexListenable;
  final int tabIndex;

  @override
  ConsumerState<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends ConsumerState<WeatherScreen> {
  bool _loading = false;
  Object? _error;
  WeatherReport? _report;
  bool _permissionDenied = false;
  bool _permissionPermanentlyDenied = false;
  bool _serviceDisabled = false;
  bool _promptingPermission = false;
  DateTime? _lastFetchedAt;

  @override
  void initState() {
    super.initState();
    widget.tabIndexListenable.addListener(_onTabChanged);
    _restoreCachedReport();
    if (widget.tabIndexListenable.value == widget.tabIndex) {
      _handleTabSelected();
    }
  }

  @override
  void dispose() {
    widget.tabIndexListenable.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (widget.tabIndexListenable.value == widget.tabIndex) {
      _handleTabSelected();
    }
  }

  Future<void> _handleTabSelected() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      setState(() {
        _serviceDisabled = true;
        _permissionDenied = false;
        _permissionPermanentlyDenied = false;
        _error = null;
        _promptingPermission = false;
      });
      return;
    }

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      if (!mounted) return;
      setState(() {
        _permissionDenied = true;
        _serviceDisabled = false;
        _permissionPermanentlyDenied = false;
        _error = null;
        _promptingPermission = true;
      });
      final result = await Geolocator.requestPermission();
      if (!mounted) return;
      setState(() => _promptingPermission = false);
      if (result == LocationPermission.whileInUse ||
          result == LocationPermission.always) {
        setState(() => _permissionDenied = false);
        if (_report != null && !_isCacheStale()) {
          return;
        }
        await _loadWeather(force: true);
      }
      return;
    }
    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      setState(() {
        _permissionDenied = true;
        _serviceDisabled = false;
        _permissionPermanentlyDenied = true;
        _error = null;
        _promptingPermission = false;
      });
      return;
    }

    setState(() {
      _permissionDenied = false;
      _serviceDisabled = false;
      _permissionPermanentlyDenied = false;
    });
    if (_report != null && !_isCacheStale()) {
      return;
    }
    await _loadWeather(force: true);
  }

  Future<void> _loadWeather({bool force = false}) async {
    if (!force && _report != null && !_isCacheStale()) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final repo = ref.read(weatherRepositoryProvider);
      final report = await repo.fetch7DayForecastByCoords(
        lat: position.latitude,
        lon: position.longitude,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _lastFetchedAt = DateTime.now();
      });
      await _cacheReport(report);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _formatShortDate(DateTime d) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[d.weekday - 1];
  }

  String _formatMonthDay(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[d.month - 1];
    return '$month ${d.day.toString().padLeft(2, '0')}';
  }

  String _conditionLabel(double tempC) {
    if (tempC >= 32) return 'Sunny';
    if (tempC >= 26) return 'Partly Cloudy';
    if (tempC >= 20) return 'Cloudy';
    return 'Light Rain';
  }

  IconData _conditionIcon(double tempC) {
    if (tempC >= 32) return Icons.wb_sunny;
    if (tempC >= 26) return Icons.wb_cloudy;
    if (tempC >= 20) return Icons.cloud;
    return Icons.grain;
  }

  Future<void> _restoreCachedReport() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('cachedWeatherReport');
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final cached = WeatherReport.fromMap(map);
      final cachedAtMs = prefs.getInt('cachedWeatherReportAt');
      if (!mounted) return;
      setState(() {
        _report = cached;
        _lastFetchedAt = cachedAtMs == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(cachedAtMs);
      });
    } catch (_) {}
  }

  Future<void> _cacheReport(WeatherReport report) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cachedWeatherReport', jsonEncode(report.toMap()));
    await prefs.setInt(
      'cachedWeatherReportAt',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  bool _isCacheStale() {
    final label = _report?.locationLabel.trim() ?? '';
    if (label.isEmpty || label == 'Current location') return true;
    final fetchedAt = _lastFetchedAt;
    if (fetchedAt == null) return true;
    final age = DateTime.now().difference(fetchedAt);
    return age.inMinutes >= 30;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Weather')),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.toString()),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _loadWeather(force: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final report = _report;
    if (report == null) {
      if (_serviceDisabled) {
        return _PermissionState(
          icon: Icons.location_disabled,
          title: 'Location services are off',
          message: 'Turn on location services to get local weather updates.',
          actionLabel: 'Open settings',
          onAction: () async {
            await Geolocator.openLocationSettings();
          },
        );
      }

      if (_permissionDenied) {
        return _PermissionState(
          icon: Icons.location_off,
          title: _permissionPermanentlyDenied
              ? 'Enable location in Settings'
              : _promptingPermission
              ? 'Requesting permission'
              : 'Location permission needed',
          message: _permissionPermanentlyDenied
              ? 'Location access is blocked. Open Settings to allow access.'
              : _promptingPermission
              ? 'Please respond to the system permission prompt.'
              : 'Allow location access to show your current weather.',
          actionLabel: _permissionPermanentlyDenied
              ? 'Open settings'
              : 'Allow access',
          onAction: _permissionPermanentlyDenied
              ? () async {
                  await Geolocator.openAppSettings();
                }
              : _handleTabSelected,
        );
      }
      return const SizedBox.shrink();
    }

    final hi = report.days.isEmpty
        ? report.currentTempC
        : report.days.map((d) => d.tempMaxC).reduce((a, b) => a > b ? a : b);
    final lo = report.days.isEmpty
        ? report.currentTempC
        : report.days.map((d) => d.tempMinC).reduce((a, b) => a < b ? a : b);
    final rawLabel = report.locationLabel.trim();
    final locationLabel = rawLabel.isEmpty
        ? 'Current location'
        : rawLabel.split(',').first.trim();
    final conditionLabel = _conditionLabel(report.currentTempC);
    final conditionIcon = _conditionIcon(report.currentTempC);
    final colorScheme = Theme.of(context).colorScheme;
    final headerGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [colorScheme.primary, colorScheme.secondary],
    );
    final headerTextColor = colorScheme.onPrimary;

    return RefreshIndicator(
      onRefresh: () => _loadWeather(force: true),
      child: CustomScrollView(
        slivers: [
          if (_serviceDisabled || _permissionDenied)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _InlineNotice(
                  icon: _serviceDisabled
                      ? Icons.location_disabled
                      : Icons.location_off,
                  title: _serviceDisabled
                      ? 'Location services are off'
                      : _permissionPermanentlyDenied
                      ? 'Enable location in Settings'
                      : _promptingPermission
                      ? 'Requesting permission'
                      : 'Location permission needed',
                  message: _serviceDisabled
                      ? 'Turn on location services to update weather.'
                      : _permissionPermanentlyDenied
                      ? 'Open Settings to allow location access.'
                      : _promptingPermission
                      ? 'Please respond to the system prompt.'
                      : 'Allow location access to update weather.',
                  actionLabel: _serviceDisabled
                      ? 'Open settings'
                      : _permissionPermanentlyDenied
                      ? 'Open settings'
                      : 'Allow access',
                  onAction: _serviceDisabled
                      ? () async {
                          await Geolocator.openLocationSettings();
                        }
                      : _permissionPermanentlyDenied
                      ? () async {
                          await Geolocator.openAppSettings();
                        }
                      : _handleTabSelected,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: headerGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.place, color: headerTextColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          locationLabel,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: headerTextColor,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Icon(conditionIcon, color: headerTextColor, size: 28),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: report.currentTempC,
                        ),
                        duration: const Duration(milliseconds: 600),
                        builder: (context, value, child) {
                          return Text(
                            '${value.toStringAsFixed(0)}°',
                            style: Theme.of(context).textTheme.displayLarge
                                ?.copyWith(
                                  color: headerTextColor,
                                  fontWeight: FontWeight.w700,
                                ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              conditionLabel,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: headerTextColor),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'H:${hi.toStringAsFixed(0)}°  L:${lo.toStringAsFixed(0)}°',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: headerTextColor.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        decoration: BoxDecoration(
                          color: headerTextColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: headerTextColor.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              conditionIcon,
                              color: headerTextColor,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Current temperature',
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(color: headerTextColor),
                              ),
                            ),
                            Text(
                              '${report.currentTempC.toStringAsFixed(1)} °C',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: headerTextColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                '7-day forecast',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          SliverList.separated(
            itemCount: report.days.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final day = report.days[index];
              final min = day.tempMinC.toStringAsFixed(0);
              final max = day.tempMaxC.toStringAsFixed(0);
              final condition = _conditionLabel(day.tempMaxC);
              final conditionIcon = _conditionIcon(day.tempMaxC);

              return Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(conditionIcon, color: colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_formatShortDate(day.date)} · ${_formatMonthDay(day.date)}',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            condition,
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
                    Text(
                      '$min° / $max°',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _PermissionState extends StatelessWidget {
  const _PermissionState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final Future<void> Function() onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest,
              child: Icon(icon, size: 32),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: () => onAction(), child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final Future<void> Function() onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(message),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(
                      onPressed: () => onAction(),
                      child: Text(actionLabel),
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
