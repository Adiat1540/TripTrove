import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:trip_trove/core/app/providers.dart';
import 'package:trip_trove/features/admin/presentation/admin_screen.dart';
import 'package:trip_trove/features/auth/domain/app_user.dart';
import 'package:trip_trove/features/search/domain/category.dart';
import 'package:trip_trove/features/search/search_providers.dart';
import 'package:trip_trove/shared/firestore_paging.dart';
import 'package:trip_trove/features/search/data/category_repository.dart';
import 'package:trip_trove/features/search/data/destination_repository.dart';

class _MockDestinationRepository extends Mock
    implements DestinationRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

void main() {
  testWidgets('closing destination editor after typing does not throw', (
    tester,
  ) async {
    final destRepo = _MockDestinationRepository();
    final catRepo = _MockCategoryRepository();

    when(
      () => destRepo.fetchPopular(
        startAfter: any(named: 'startAfter'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer(
      (_) async =>
          const FirestorePage(items: [], lastDoc: null, hasMore: false),
    );
    when(
      () => catRepo.ensureDefaultDestinationCategories(),
    ).thenAnswer((_) async {});
    when(() => catRepo.fetchAll()).thenAnswer(
      (_) async => const [
        Category(id: 'c1', name: 'Forest', icon: 'forest', sortOrder: 0),
      ],
    );

    final adminProfile = AppUser(
      uid: 'admin-1',
      name: 'Admin',
      email: 'admin@gmail.com',
      role: AppUserRole.admin,
      photoUrl: '',
      riderVehicleType: '',
      riderVehicleNumber: '',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProfileProvider.overrideWith((ref) => Stream.value(adminProfile)),
          destinationRepositoryProvider.overrideWithValue(destRepo),
          categoryRepositoryProvider.overrideWithValue(catRepo),
        ],
        child: const MaterialApp(home: AdminScreen()),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Destinations'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add destination'));
    await tester.pumpAndSettle();

    expect(find.text('Add destination'), findsWidgets);

    final nameField = find.byType(TextField).first;
    await tester.enterText(nameField, 'Some name');
    await tester.pump();

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Add destination'),
      ),
      findsNothing,
    );
    expect(find.byType(TextField), findsNothing);
  });
}
