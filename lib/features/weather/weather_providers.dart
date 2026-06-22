import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app/providers.dart';
import 'data/safety_repository.dart';
import 'data/weather_repository.dart';

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return WeatherRepository();
});

final safetyRepositoryProvider = Provider<SafetyRepository>((ref) {
  return SafetyRepository(firestore: ref.watch(firestoreProvider));
});
