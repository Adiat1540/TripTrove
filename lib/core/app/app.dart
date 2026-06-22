import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/session_gate.dart';
import '../theme/app_theme.dart';
import '../theme/theme_providers.dart';

class TripTroveApp extends ConsumerWidget {
  const TripTroveApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modeNotifier = ref.watch(themeModeNotifierProvider);
    return AnimatedBuilder(
      animation: modeNotifier,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Trip Trove',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: modeNotifier.value,
          home: const SessionGate(),
        );
      },
    );
  }
}
