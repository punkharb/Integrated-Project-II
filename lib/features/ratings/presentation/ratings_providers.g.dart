// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ratings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$ratingDatasourceHash() => r'1a39cc8ee3baffa56a2a1ad29e1420b0f897aad6';

/// See also [ratingDatasource].
@ProviderFor(ratingDatasource)
final ratingDatasourceProvider = Provider<RatingFirestoreDatasource>.internal(
  ratingDatasource,
  name: r'ratingDatasourceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$ratingDatasourceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef RatingDatasourceRef = ProviderRef<RatingFirestoreDatasource>;
String _$ratingRepositoryHash() => r'4c4a94252f09a12d482892ca2ddf4f19dfdfe519';

/// See also [ratingRepository].
@ProviderFor(ratingRepository)
final ratingRepositoryProvider = Provider<RatingRepository>.internal(
  ratingRepository,
  name: r'ratingRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$ratingRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef RatingRepositoryRef = ProviderRef<RatingRepository>;
String _$ratingsForUidHash() => r'b3c7ea648f8325c7496f242f10aa2b31cd4bef8c';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// See also [ratingsForUid].
@ProviderFor(ratingsForUid)
const ratingsForUidProvider = RatingsForUidFamily();

/// See also [ratingsForUid].
class RatingsForUidFamily extends Family<AsyncValue<List<Rating>>> {
  /// See also [ratingsForUid].
  const RatingsForUidFamily();

  /// See also [ratingsForUid].
  RatingsForUidProvider call(String uid) {
    return RatingsForUidProvider(uid);
  }

  @override
  RatingsForUidProvider getProviderOverride(
    covariant RatingsForUidProvider provider,
  ) {
    return call(provider.uid);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'ratingsForUidProvider';
}

/// See also [ratingsForUid].
class RatingsForUidProvider extends AutoDisposeStreamProvider<List<Rating>> {
  /// See also [ratingsForUid].
  RatingsForUidProvider(String uid)
    : this._internal(
        (ref) => ratingsForUid(ref as RatingsForUidRef, uid),
        from: ratingsForUidProvider,
        name: r'ratingsForUidProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$ratingsForUidHash,
        dependencies: RatingsForUidFamily._dependencies,
        allTransitiveDependencies:
            RatingsForUidFamily._allTransitiveDependencies,
        uid: uid,
      );

  RatingsForUidProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.uid,
  }) : super.internal();

  final String uid;

  @override
  Override overrideWith(
    Stream<List<Rating>> Function(RatingsForUidRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: RatingsForUidProvider._internal(
        (ref) => create(ref as RatingsForUidRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        uid: uid,
      ),
    );
  }

  @override
  AutoDisposeStreamProviderElement<List<Rating>> createElement() {
    return _RatingsForUidProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is RatingsForUidProvider && other.uid == uid;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, uid.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin RatingsForUidRef on AutoDisposeStreamProviderRef<List<Rating>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _RatingsForUidProviderElement
    extends AutoDisposeStreamProviderElement<List<Rating>>
    with RatingsForUidRef {
  _RatingsForUidProviderElement(super.provider);

  @override
  String get uid => (origin as RatingsForUidProvider).uid;
}

String _$hasRatedHash() => r'6efd860d207361ff5d625da004e7025870367a5f';

/// Returns whether [fromUid] has already submitted a rating for [jobId].
/// Resolves to false on any error so the UI degrades gracefully.
///
/// Copied from [hasRated].
@ProviderFor(hasRated)
const hasRatedProvider = HasRatedFamily();

/// Returns whether [fromUid] has already submitted a rating for [jobId].
/// Resolves to false on any error so the UI degrades gracefully.
///
/// Copied from [hasRated].
class HasRatedFamily extends Family<AsyncValue<bool>> {
  /// Returns whether [fromUid] has already submitted a rating for [jobId].
  /// Resolves to false on any error so the UI degrades gracefully.
  ///
  /// Copied from [hasRated].
  const HasRatedFamily();

  /// Returns whether [fromUid] has already submitted a rating for [jobId].
  /// Resolves to false on any error so the UI degrades gracefully.
  ///
  /// Copied from [hasRated].
  HasRatedProvider call(({String fromUid, String jobId}) args) {
    return HasRatedProvider(args);
  }

  @override
  HasRatedProvider getProviderOverride(covariant HasRatedProvider provider) {
    return call(provider.args);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'hasRatedProvider';
}

/// Returns whether [fromUid] has already submitted a rating for [jobId].
/// Resolves to false on any error so the UI degrades gracefully.
///
/// Copied from [hasRated].
class HasRatedProvider extends AutoDisposeFutureProvider<bool> {
  /// Returns whether [fromUid] has already submitted a rating for [jobId].
  /// Resolves to false on any error so the UI degrades gracefully.
  ///
  /// Copied from [hasRated].
  HasRatedProvider(({String fromUid, String jobId}) args)
    : this._internal(
        (ref) => hasRated(ref as HasRatedRef, args),
        from: hasRatedProvider,
        name: r'hasRatedProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$hasRatedHash,
        dependencies: HasRatedFamily._dependencies,
        allTransitiveDependencies: HasRatedFamily._allTransitiveDependencies,
        args: args,
      );

  HasRatedProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.args,
  }) : super.internal();

  final ({String fromUid, String jobId}) args;

  @override
  Override overrideWith(FutureOr<bool> Function(HasRatedRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: HasRatedProvider._internal(
        (ref) => create(ref as HasRatedRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        args: args,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<bool> createElement() {
    return _HasRatedProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is HasRatedProvider && other.args == args;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, args.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin HasRatedRef on AutoDisposeFutureProviderRef<bool> {
  /// The parameter `args` of this provider.
  ({String fromUid, String jobId}) get args;
}

class _HasRatedProviderElement extends AutoDisposeFutureProviderElement<bool>
    with HasRatedRef {
  _HasRatedProviderElement(super.provider);

  @override
  ({String fromUid, String jobId}) get args =>
      (origin as HasRatedProvider).args;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
