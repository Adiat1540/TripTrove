import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeModeNotifierProvider = Provider<ValueNotifier<ThemeMode>>((ref) {
  final notifier = ValueNotifier<ThemeMode>(ThemeMode.light);
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('theme_mode') ?? 'light';
    notifier.value = raw == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> save(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'theme_mode',
      mode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  // kick off async load
  Future.microtask(load);
  // attach a listener to persist on change
  notifier.addListener(() {
    // ignore result
    save(notifier.value);
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});
