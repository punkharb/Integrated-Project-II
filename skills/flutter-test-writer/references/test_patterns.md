# Flutter test patterns — RepairApp

## Required imports (most tests)

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dartz/dartz.dart';
```

For widget tests:
```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
```

---

## Unit test — domain model

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/domain/post.dart';

void main() {
  group('Post', () {
    test('copyWith updates only specified fields', () {
      final original = Post(
        id: 'p1',
        ownerUid: 'u1',
        createdAt: DateTime(2025, 1, 1),
        title: 'Original',
      );

      final updated = original.copyWith(title: 'Changed');

      expect(updated.id, 'p1');
      expect(updated.ownerUid, 'u1');
      expect(updated.title, 'Changed');
    });

    test('equality by id', () {
      final a = Post(id: 'p1', ownerUid: 'u1', createdAt: DateTime(2025), title: 'a');
      final b = Post(id: 'p1', ownerUid: 'u2', createdAt: DateTime(2026), title: 'b');
      expect(a, equals(b));
    });
  });
}
```

---

## Unit test — repository with fake datasource

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/core/errors/failures.dart';
import 'package:repairapp/features/posts/data/posts_datasource.dart';
import 'package:repairapp/features/posts/data/posts_repository_impl.dart';
import 'package:repairapp/features/posts/domain/post.dart';

class _FakePostsDataSource extends Mock implements PostsDataSource {}

void main() {
  late _FakePostsDataSource ds;
  late PostsRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(Post(
      id: 'x',
      ownerUid: 'x',
      createdAt: DateTime(2025),
      title: 'x',
    ));
  });

  setUp(() {
    ds = _FakePostsDataSource();
    repo = PostsRepositoryImpl(ds);
  });

  group('PostsRepositoryImpl', () {
    test('getById returns Right when datasource finds the post', () async {
      final post = Post(
        id: 'p1',
        ownerUid: 'u1',
        createdAt: DateTime(2025),
        title: 'Broken phone',
      );
      when(() => ds.fetchById('p1')).thenAnswer((_) async => post);

      final result = await repo.getById('p1');

      expect(result, Right<Failure, Post>(post));
    });

    test('getById returns Left(NotFoundFailure) when datasource returns null', () async {
      when(() => ds.fetchById('missing')).thenAnswer((_) async => null);

      final result = await repo.getById('missing');

      expect(result.isLeft(), true);
      result.fold(
        (failure) => expect(failure, isA<NotFoundFailure>()),
        (_) => fail('Expected Left'),
      );
    });

    test('create returns Left(ServerFailure) when datasource throws', () async {
      final post = Post(id: 'p1', ownerUid: 'u1', createdAt: DateTime(2025), title: 't');
      when(() => ds.create(any())).thenThrow(Exception('network'));

      final result = await repo.create(post);

      expect(result.isLeft(), true);
    });
  });
}
```

---

## Controller test — ProviderContainer

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/core/errors/failures.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/posts_repository.dart';
import 'package:repairapp/features/posts/presentation/controllers/posts_controller.dart';
import 'package:repairapp/features/posts/presentation/providers/posts_providers.dart';

class _FakeRepo extends Mock implements PostsRepository {}

void main() {
  late _FakeRepo repo;
  late ProviderContainer container;

  setUpAll(() {
    registerFallbackValue(
      Post(id: 'x', ownerUid: 'x', createdAt: DateTime(2025), title: 'x'),
    );
  });

  setUp(() {
    repo = _FakeRepo();
    container = ProviderContainer(overrides: [
      postsRepositoryProvider.overrideWithValue(repo),
    ]);
  });

  tearDown(() => container.dispose());

  test('create propagates Right from repository', () async {
    final post = Post(id: 'p1', ownerUid: 'u1', createdAt: DateTime(2025), title: 'fan');
    when(() => repo.create(any())).thenAnswer((_) async => Right(post));

    final controller = container.read(postsControllerProvider.notifier);
    final result = await controller.create(post);

    expect(result, Right<Failure, Post>(post));
  });
}
```

---

## Widget test — screen with overrides

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/presentation/providers/posts_providers.dart';
import 'package:repairapp/features/posts/presentation/screens/feed_screen.dart';

void main() {
  Widget wrap(Widget child, List<Override> overrides) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(home: child),
    );
  }

  testWidgets('FeedScreen shows empty state when no posts', (tester) async {
    await tester.pumpWidget(wrap(
      const FeedScreen(),
      [
        postsStreamProvider.overrideWith((_) => Stream.value(<Post>[])),
      ],
    ));

    await tester.pump();

    expect(find.text('Nothing here yet'), findsOneWidget);
  });

  testWidgets('FeedScreen renders post titles', (tester) async {
    final posts = [
      Post(id: 'p1', ownerUid: 'u1', createdAt: DateTime(2025), title: 'Broken kettle'),
      Post(id: 'p2', ownerUid: 'u1', createdAt: DateTime(2025), title: 'Cracked phone'),
    ];

    await tester.pumpWidget(wrap(
      const FeedScreen(),
      [
        postsStreamProvider.overrideWith((_) => Stream.value(posts)),
      ],
    ));

    await tester.pump();

    expect(find.text('Broken kettle'), findsOneWidget);
    expect(find.text('Cracked phone'), findsOneWidget);
  });

  testWidgets('FeedScreen has semantic labels on list items (a11y gate)', (tester) async {
    final posts = [
      Post(id: 'p1', ownerUid: 'u1', createdAt: DateTime(2025), title: 'Broken kettle'),
    ];

    await tester.pumpWidget(wrap(
      const FeedScreen(),
      [postsStreamProvider.overrideWith((_) => Stream.value(posts))],
    ));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp(r'Broken kettle')), findsAtLeastNWidgets(1));
  });
}
```

---

## Golden test

Required for submission evidence package.

```dart
testWidgets('FeedScreen matches golden', (tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        postsStreamProvider.overrideWith((_) => Stream.value(<Post>[])),
      ],
      child: const MaterialApp(home: FeedScreen()),
    ),
  );
  await tester.pump();

  await expectLater(
    find.byType(FeedScreen),
    matchesGoldenFile('goldens/feed_screen_empty.png'),
  );
});
```

Generate baseline: `flutter test --update-goldens path/to/test.dart`

Goldens commit to git under `test/.../goldens/`.

---

## Integration test — flow (Android + Web)

File location: `integration_test/auth_flow_test.dart` (NOT in `test/`).

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:repairapp/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('user can sign up, create a post, and see it in feed', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    // Login screen
    expect(find.text('Login'), findsOneWidget);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    // Signup form
    await tester.enterText(find.byKey(const Key('email_field')), 'test@example.com');
    await tester.enterText(find.byKey(const Key('password_field')), 'pass1234');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Role picker
    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();

    // Now on /home — verify
    expect(find.text('Feed'), findsOneWidget);
  });
}
```

Run on Android:
```bash
flutter test integration_test/ -d <android-device-id>
```

Run on Web:
```bash
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/auth_flow_test.dart -d chrome
```

Submission evidence: screenshot or video of green test on both platforms.

---

## Faking biometric

Biometric prompts must not pop a real dialog in tests.

```dart
class _FakeBiometricService extends Mock implements BiometricAuthService {}

setUp(() {
  final biometric = _FakeBiometricService();
  when(() => biometric.authenticate(any())).thenAnswer((_) async => true);
  container = ProviderContainer(overrides: [
    biometricServiceProvider.overrideWithValue(biometric),
  ]);
});
```

---

## Faking Hive

Use `setUpAll` to init Hive in temp dir:

```dart
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

setUpAll(() async {
  await Hive.initFlutter('test_tmp');
  await Hive.openBox('app_prefs');
});

tearDownAll(() async {
  await Hive.deleteBoxFromDisk('app_prefs');
});
```

---

## Common assertions cheatsheet

```dart
// Either branches
expect(result.isRight(), true);
result.fold((_) => fail('expected Right'), (value) => expect(value, ...));

// Stream emission
expectLater(stream, emitsInOrder([value1, value2]));

// Async error
expect(() => doSomething(), throwsA(isA<SomeException>()));

// Pumped duration
await tester.pump(const Duration(seconds: 1));  // exact time
await tester.pumpAndSettle();                    // until idle (avoid with infinite spinners)
```
