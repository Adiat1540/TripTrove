import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/auth_entry_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/home/presentation/home_shell.dart';
import '../app/providers.dart';

class SessionGate extends ConsumerWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const AuthEntryScreen();
        }

        if (!user.emailVerified) {
          return VerifyEmailScreen(user: user);
        }

        final profile = ref.watch(userProfileProvider);

        return profile.when(
          data: (appUser) {
            final safeUser = appUser ??
                AppUser(
                  uid: user.uid,
                  name: user.displayName ?? '',
                  email: user.email ?? '',
                  role: AppUserRole.user,
                  photoUrl: '',
                  riderVehicleType: '',
                  riderVehicleNumber: '',
                );
            return HomeShell(user: safeUser);
          },
          loading: () {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          },
          error: (e, _) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(e.toString()),
                ),
              ),
            );
          },
        );
      },
      loading: () {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
      error: (e, _) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(e.toString()),
            ),
          ),
        );
      },
    );
  }
}
