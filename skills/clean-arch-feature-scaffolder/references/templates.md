# Feature scaffolder — file templates

Apply substitutions:
- `<FeatureName>` → PascalCase (e.g. `Posts`)
- `<feature_name>` → snake_case (e.g. `posts`)
- `<Entity>` → PascalCase entity (e.g. `Post`)
- `<entity>` → camelCase entity (e.g. `post`)

---

## domain/<entity>.dart

```dart
// Plain Dart model. NO Flutter, NO Firebase imports.

class <Entity> {
  const <Entity>({
    required this.id,
    required this.ownerUid,
    required this.createdAt,
    // TODO: add fields from projectscope.md schema
  });

  final String id;
  final String ownerUid;
  final DateTime createdAt;

  <Entity> copyWith({
    String? id,
    String? ownerUid,
    DateTime? createdAt,
  }) {
    return <Entity>(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is <Entity> &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
```

---

## domain/<feature_name>_repository.dart

```dart
// Repository interface. Plain Dart. Returns Either<Failure, T>.
import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '<entity>.dart';

abstract class <FeatureName>Repository {
  Stream<List<<Entity>>> watchAll();

  Future<Either<Failure, <Entity>>> getById(String id);

  Future<Either<Failure, <Entity>>> create(<Entity> <entity>);

  Future<Either<Failure, Unit>> update(<Entity> <entity>);

  Future<Either<Failure, Unit>> delete(String id);
}
```

---

## data/<feature_name>_datasource.dart

```dart
// Interface for the datasource. Repository impl depends on this.
import '../domain/<entity>.dart';

abstract class <FeatureName>DataSource {
  Stream<List<<Entity>>> watchAll();
  Future<<Entity>?> fetchById(String id);
  Future<<Entity>> create(<Entity> <entity>);
  Future<void> update(<Entity> <entity>);
  Future<void> delete(String id);
}
```

---

## data/firestore_<feature_name>_datasource.dart

```dart
// Firebase-touching impl. Only this file imports cloud_firestore.
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/<entity>.dart';
import '<feature_name>_datasource.dart';

class Firestore<FeatureName>DataSource implements <FeatureName>DataSource {
  Firestore<FeatureName>DataSource(this._db);
  final FirebaseFirestore _db;

  static const _collection = '<feature_name>';

  @override
  Stream<List<<Entity>>> watchAll() {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(_fromDoc).toList());
  }

  @override
  Future<<Entity>?> fetchById(String id) async {
    final doc = await _db.collection(_collection).doc(id).get();
    if (!doc.exists) return null;
    return _fromDoc(doc);
  }

  @override
  Future<<Entity>> create(<Entity> <entity>) async {
    final ref = await _db.collection(_collection).add({
      'ownerUid': <entity>.ownerUid,
      'createdAt': FieldValue.serverTimestamp(),
      // TODO: serialize remaining fields
    });
    final snap = await ref.get();
    return _fromDoc(snap);
  }

  @override
  Future<void> update(<Entity> <entity>) {
    return _db.collection(_collection).doc(<entity>.id).update({
      // TODO: fields to update
    });
  }

  @override
  Future<void> delete(String id) {
    return _db.collection(_collection).doc(id).delete();
  }

  <Entity> _fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return <Entity>(
      id: doc.id,
      ownerUid: data['ownerUid'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      // TODO: deserialize remaining fields
    );
  }
}
```

---

## data/<feature_name>_repository_impl.dart

```dart
import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../domain/<entity>.dart';
import '../domain/<feature_name>_repository.dart';
import '<feature_name>_datasource.dart';

class <FeatureName>RepositoryImpl implements <FeatureName>Repository {
  <FeatureName>RepositoryImpl(this._ds);
  final <FeatureName>DataSource _ds;

  @override
  Stream<List<<Entity>>> watchAll() => _ds.watchAll();

  @override
  Future<Either<Failure, <Entity>>> getById(String id) async {
    try {
      final result = await _ds.fetchById(id);
      if (result == null) return Left(NotFoundFailure('<Entity> $id not found'));
      return Right(result);
    } catch (e, st) {
      return Left(ServerFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, <Entity>>> create(<Entity> <entity>) async {
    try {
      final created = await _ds.create(<entity>);
      return Right(created);
    } catch (e, st) {
      return Left(ServerFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, Unit>> update(<Entity> <entity>) async {
    try {
      await _ds.update(<entity>);
      return const Right(unit);
    } catch (e, st) {
      return Left(ServerFailure(e.toString(), stackTrace: st));
    }
  }

  @override
  Future<Either<Failure, Unit>> delete(String id) async {
    try {
      await _ds.delete(id);
      return const Right(unit);
    } catch (e, st) {
      return Left(ServerFailure(e.toString(), stackTrace: st));
    }
  }
}
```

---

## presentation/providers/<feature_name>_providers.dart

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/firestore_<feature_name>_datasource.dart';
import '../../data/<feature_name>_datasource.dart';
import '../../data/<feature_name>_repository_impl.dart';
import '../../domain/<entity>.dart';
import '../../domain/<feature_name>_repository.dart';

part '<feature_name>_providers.g.dart';

@Riverpod(keepAlive: true)
<FeatureName>DataSource <feature_name>DataSource(<FeatureName>DataSourceRef ref) {
  return Firestore<FeatureName>DataSource(FirebaseFirestore.instance);
}

@Riverpod(keepAlive: true)
<FeatureName>Repository <feature_name>Repository(<FeatureName>RepositoryRef ref) {
  return <FeatureName>RepositoryImpl(ref.watch(<feature_name>DataSourceProvider));
}

@riverpod
Stream<List<<Entity>>> <feature_name>Stream(<FeatureName>StreamRef ref) {
  return ref.watch(<feature_name>RepositoryProvider).watchAll();
}
```

---

## presentation/controllers/<feature_name>_controller.dart

```dart
import 'package:dartz/dartz.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/<entity>.dart';
import '../providers/<feature_name>_providers.dart';

part '<feature_name>_controller.g.dart';

@riverpod
class <FeatureName>Controller extends _$<FeatureName>Controller {
  @override
  Future<void> build() async {}

  Future<Either<Failure, <Entity>>> create(<Entity> <entity>) async {
    state = const AsyncLoading();
    final repo = ref.read(<feature_name>RepositoryProvider);
    final result = await repo.create(<entity>);
    state = const AsyncData(null);
    return result;
  }

  Future<Either<Failure, Unit>> delete(String id) async {
    state = const AsyncLoading();
    final repo = ref.read(<feature_name>RepositoryProvider);
    final result = await repo.delete(id);
    state = const AsyncData(null);
    return result;
  }
}
```

---

## presentation/screens/<feature_name>_screen.dart

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/<feature_name>_providers.dart';

class <FeatureName>Screen extends ConsumerWidget {
  const <FeatureName>Screen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(<feature_name>StreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text('<FeatureName>', style: AppTypography.headlineMedium)),
      body: stream.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(child: Text('Nothing here yet', style: AppTypography.bodyMedium));
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) {
              final item = items[i];
              return ListTile(
                title: Text(item.id, style: AppTypography.bodyLarge),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e', style: AppTypography.bodyMedium)),
      ),
    );
  }
}
```

---

## Route additions

### lib/core/router/app_routes.dart (append)

```dart
class AppRoutes {
  // ... existing routes
  static const <feature_name> = '/<feature_name>';
}
```

### lib/core/router/app_router.dart (register inside GoRouter routes list)

```dart
GoRoute(
  path: AppRoutes.<feature_name>,
  builder: (context, state) => const <FeatureName>Screen(),
),
```

Apply auth guard if the feature requires authentication (most features do).
