import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trip_trove/core/session/session_gate.dart';
import 'package:trip_trove/core/app/providers.dart';
import 'package:trip_trove/core/theme/theme_providers.dart';
import 'package:trip_trove/features/auth/domain/app_user.dart';
import 'package:trip_trove/features/booking/booking_providers.dart';
import 'package:trip_trove/features/booking/data/cab_request_repository.dart';
import 'package:trip_trove/features/profile/profile_providers.dart';

class _MockUser extends Mock implements User {}
class _MockCabRequestRepository extends Mock implements CabRequestRepository {}

void main() {
  testWidgets('shows auth entry when unauthenticated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(home: SessionGate()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });

  testWidgets('shows Admin tab when role is admin', (tester) async {
    final user = _MockUser();
    final cabRepo = _MockCabRequestRepository();
    when(() => user.uid).thenReturn('uid-1');
    when(() => user.email).thenReturn('admin50@gmail.com');
    when(() => user.displayName).thenReturn('Admin');
    when(() => user.emailVerified).thenReturn(true);

    final adminProfile = AppUser(
      uid: 'uid-1',
      name: 'Admin',
      email: 'admin50@gmail.com',
      role: AppUserRole.admin,
      photoUrl: '',
      riderVehicleType: '',
      riderVehicleNumber: '',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(user)),
          userProfileProvider.overrideWith((ref) => Stream.value(adminProfile)),
          themeModeNotifierProvider.overrideWithValue(
            ValueNotifier<ThemeMode>(ThemeMode.light),
          ),
          cabRequestRepositoryProvider.overrideWithValue(cabRepo),
          riderRequestForUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(home: SessionGate()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsWidgets);
  });

  testWidgets('hides Admin tab when role is user', (tester) async {
    final user = _MockUser();
    final cabRepo = _MockCabRequestRepository();
    when(() => user.uid).thenReturn('uid-2');
    when(() => user.email).thenReturn('user1@gmail.com');
    when(() => user.displayName).thenReturn('User');
    when(() => user.emailVerified).thenReturn(true);

    final profile = AppUser(
      uid: 'uid-2',
      name: 'User',
      email: 'user1@gmail.com',
      role: AppUserRole.user,
      photoUrl: '',
      riderVehicleType: '',
      riderVehicleNumber: '',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(user)),
          userProfileProvider.overrideWith((ref) => Stream.value(profile)),
          themeModeNotifierProvider.overrideWithValue(
            ValueNotifier<ThemeMode>(ThemeMode.light),
          ),
          cabRequestRepositoryProvider.overrideWithValue(cabRepo),
          riderRequestForUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(home: SessionGate()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsNothing);
  });

  testWidgets('shows verify email screen when email is not verified', (tester) async {
    final user = _MockUser();
    when(() => user.uid).thenReturn('uid-3');
    when(() => user.email).thenReturn('user3@gmail.com');
    when(() => user.displayName).thenReturn('User 3');
    when(() => user.emailVerified).thenReturn(false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(user)),
        ],
        child: const MaterialApp(home: SessionGate()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('Refresh'), findsOneWidget);
    expect(find.text('Resend verification email'), findsOneWidget);
  });
}
