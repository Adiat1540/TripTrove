import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trip_trove/core/app/app.dart';
import 'package:trip_trove/core/app/firebase_app_gate.dart';
import 'package:trip_trove/core/app/providers.dart';

void main() {
  testWidgets('FirebaseAppGate shows app after init succeeds', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: FirebaseAppGate(
          initialize: () async {},
          minSplashDuration: Duration.zero,
          child: const TripTroveApp(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Trip Trove'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
