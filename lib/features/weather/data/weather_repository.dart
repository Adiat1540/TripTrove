import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

import '../domain/weather_report.dart';

class WeatherRepository {
  WeatherRepository({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<WeatherReport> fetch7DayForecast(String city) async {
    const openWeatherApiKey = String.fromEnvironment('OPENWEATHER_API_KEY');

    final name = city.trim();
    if (name.isEmpty) {
      throw ArgumentError('City is required');
    }

    final geoUri = Uri.https(
      'geocoding-api.open-meteo.com',
      '/v1/search',
      {
        'name': name,
        'count': '1',
        'language': 'en',
        'format': 'json',
      },
    );

    final geoRes = await _client.get(geoUri);
    if (geoRes.statusCode < 200 || geoRes.statusCode >= 300) {
      throw StateError('Geocoding failed (${geoRes.statusCode})');
    }

    final geoJson = jsonDecode(geoRes.body) as Map<String, dynamic>;
    final results = (geoJson['results'] as List?) ?? const [];
    if (results.isEmpty) {
      throw StateError('City not found');
    }

    final first = results.first as Map<String, dynamic>;
    final lat = (first['latitude'] as num).toDouble();
    final lon = (first['longitude'] as num).toDouble();
    final label = '${first['name']}, ${first['country'] ?? ''}'.trim();

    return _fetchForecastByCoords(
      lat: lat,
      lon: lon,
      locationLabel: label,
      openWeatherApiKey: openWeatherApiKey,
    );
  }

  Future<WeatherReport> fetch7DayForecastByCoords({
    required double lat,
    required double lon,
  }) async {
    const openWeatherApiKey = String.fromEnvironment('OPENWEATHER_API_KEY');
    final label = await _reverseGeocode(lat: lat, lon: lon);
    return _fetchForecastByCoords(
      lat: lat,
      lon: lon,
      locationLabel: label,
      openWeatherApiKey: openWeatherApiKey,
    );
  }

  Future<String> _reverseGeocode({
    required double lat,
    required double lon,
  }) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lon);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final candidates = [
          p.locality,
          p.subAdministrativeArea,
          p.administrativeArea,
        ];
        for (final c in candidates) {
          final v = c?.trim() ?? '';
          if (v.isNotEmpty) return v;
        }
      }
    } catch (_) {}

    final reverseUri = Uri.https(
      'geocoding-api.open-meteo.com',
      '/v1/reverse',
      {
        'latitude': lat.toString(),
        'longitude': lon.toString(),
        'count': '1',
        'language': 'en',
        'format': 'json',
      },
    );

    final res = await _client.get(reverseUri);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return 'Current location';
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final results = (json['results'] as List?) ?? const [];
    if (results.isEmpty) return 'Current location';
    final first = results.first as Map<String, dynamic>;
    final name = (first['name'] as String?)?.trim() ?? '';
    return name.isEmpty ? 'Current location' : name;
  }

  Future<WeatherReport> _fetchForecastByCoords({
    required double lat,
    required double lon,
    required String locationLabel,
    required String openWeatherApiKey,
  }) async {
    final forecastUri = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      {
        'latitude': lat.toString(),
        'longitude': lon.toString(),
        'current': 'temperature_2m',
        'daily': 'temperature_2m_max,temperature_2m_min',
        'timezone': 'auto',
      },
    );

    final forecastRes = await _client.get(forecastUri);
    if (forecastRes.statusCode < 200 || forecastRes.statusCode >= 300) {
      throw StateError('Forecast failed (${forecastRes.statusCode})');
    }

    final forecastJson = jsonDecode(forecastRes.body) as Map<String, dynamic>;
    final current = (forecastJson['current'] as Map<String, dynamic>?) ?? const {};
    var currentTemp = (current['temperature_2m'] as num?)?.toDouble() ?? 0;
    if (openWeatherApiKey.isNotEmpty) {
      currentTemp = await _fetchOpenWeatherCurrentTempC(
        apiKey: openWeatherApiKey,
        lat: lat,
        lon: lon,
      );
    }

    final daily = (forecastJson['daily'] as Map<String, dynamic>?) ?? const {};
    final times = (daily['time'] as List?)?.whereType<String>().toList() ?? const <String>[];
    final max = (daily['temperature_2m_max'] as List?)?.whereType<num>().map((e) => e.toDouble()).toList() ??
        const <double>[];
    final min = (daily['temperature_2m_min'] as List?)?.whereType<num>().map((e) => e.toDouble()).toList() ??
        const <double>[];

    final days = <WeatherDay>[];
    for (var i = 0; i < times.length; i++) {
      final date = DateTime.tryParse(times[i]);
      if (date == null) continue;
      final maxC = i < max.length ? max[i] : 0.0;
      final minC = i < min.length ? min[i] : 0.0;
      days.add(WeatherDay(date: date, tempMinC: minC, tempMaxC: maxC));
    }

    return WeatherReport(
      locationLabel: locationLabel,
      currentTempC: currentTemp,
      days: days,
    );
  }

  Future<double> _fetchOpenWeatherCurrentTempC({
    required String apiKey,
    required double lat,
    required double lon,
  }) async {
    final uri = Uri.https(
      'api.openweathermap.org',
      '/data/2.5/weather',
      {
        'lat': lat.toString(),
        'lon': lon.toString(),
        'appid': apiKey,
        'units': 'metric',
      },
    );

    final res = await _client.get(uri);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError('OpenWeather current failed (${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final main = (json['main'] as Map<String, dynamic>?) ?? const {};
    return (main['temp'] as num?)?.toDouble() ?? 0;
  }
}
