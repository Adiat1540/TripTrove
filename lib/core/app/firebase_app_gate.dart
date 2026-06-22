import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';
import '../theme/app_theme.dart';
import 'splash_screen.dart';

class FirebaseAppGate extends StatefulWidget {
  const FirebaseAppGate({
    super.key,
    required this.child,
    this.initialize,
    this.minSplashDuration = const Duration(seconds: 4),
  });

  final Widget child;
  final Future<void> Function()? initialize;
  final Duration minSplashDuration;

  @override
  State<FirebaseAppGate> createState() => _FirebaseAppGateState();
}

class _FirebaseAppGateState extends State<FirebaseAppGate> {
  late final Future<void> _init;
  ThemeMode _splashMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadThemeMode();
    _init = Future.wait<void>([
      (widget.initialize ?? _defaultInitialize)(),
      Future<void>.delayed(widget.minSplashDuration),
    ]);
  }

  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('theme_mode') ?? 'light';
      setState(() {
        _splashMode = raw == 'dark' ? ThemeMode.dark : ThemeMode.light;
      });
    } catch (_) {
      setState(() => _splashMode = ThemeMode.light);
    }
  }

  Future<void> _defaultInitialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _init,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: _splashMode,
            home: const SplashScreen(),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(snapshot.error.toString()),
                ),
              ),
            ),
          );
        }

        return widget.child;
      },
    );
  }
}
