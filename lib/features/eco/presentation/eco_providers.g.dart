// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'eco_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$ecoRepositoryHash() => r'cf0acec77ac4c2f830a32bc3c2afd3dd88069739';

/// See also [ecoRepository].
@ProviderFor(ecoRepository)
final ecoRepositoryProvider = Provider<EcoRepository>.internal(
  ecoRepository,
  name: r'ecoRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$ecoRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef EcoRepositoryRef = ProviderRef<EcoRepository>;
String _$ecoImpactStreamHash() => r'324333e99b53fa95dfc864f0d9305d533ea32f31';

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

/// Streams the eco contribution of a single user.
///
/// Copied from [ecoImpactStream].
@ProviderFor(ecoImpactStream)
const ecoImpactStreamProvider = EcoImpactStreamFamily();

/// Streams the eco contribution of a single user.
///
/// Copied from [ecoImpactStream].
class EcoImpactStreamFamily extends Family<AsyncValue<EcoSummary>> {
  /// Streams the eco contribution of a single user.
  ///
  /// Copied from [ecoImpactStream].
  const EcoImpactStreamFamily();

  /// Streams the eco contribution of a single user.
  ///
  /// Copied from [ecoImpactStream].
  EcoImpactStreamProvider call(String uid) {
    return EcoImpactStreamProvider(uid);
  }

  @override
  EcoImpactStreamProvider getProviderOverride(
    covariant EcoImpactStreamProvider provider,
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
  String? get name => r'ecoImpactStreamProvider';
}

/// Streams the eco contribution of a single user.
///
/// Copied from [ecoImpactStream].
class EcoImpactStreamProvider extends AutoDisposeStreamProvider<EcoSummary> {
  /// Streams the eco contribution of a single user.
  ///
  /// Copied from [ecoImpactStream].
  EcoImpactStreamProvider(String uid)
    : this._internal(
        (ref) => ecoImpactStream(ref as EcoImpactStreamRef, uid),
        from: ecoImpactStreamProvider,
        name: r'ecoImpactStreamProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$ecoImpactStreamHash,
        dependencies: EcoImpactStreamFamily._dependencies,
        allTransitiveDependencies:
            EcoImpactStreamFamily._allTransitiveDependencies,
        uid: uid,
      );

  EcoImpactStreamProvider._internal(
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
    Stream<EcoSummary> Function(EcoImpactStreamRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: EcoImpactStreamProvider._internal(
        (ref) => create(ref as EcoImpactStreamRef),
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
  AutoDisposeStreamProviderElement<EcoSummary> createElement() {
    return _EcoImpactStreamProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is EcoImpactStreamProvider && other.uid == uid;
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
mixin EcoImpactStreamRef on AutoDisposeStreamProviderRef<EcoSummary> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _EcoImpactStreamProviderElement
    extends AutoDisposeStreamProviderElement<EcoSummary>
    with EcoImpactStreamRef {
  _EcoImpactStreamProviderElement(super.provider);

  @override
  String get uid => (origin as EcoImpactStreamProvider).uid;
}

String _$leaderboardHash() => r'd376868dba853019fc5046b892afb8ee6d0b477f';

/// Streams the top-20 leaderboard entries ranked by CO₂ saved.
///
/// Copied from [leaderboard].
@ProviderFor(leaderboard)
final leaderboardProvider =
    AutoDisposeStreamProvider<List<LeaderboardEntry>>.internal(
      leaderboard,
      name: r'leaderboardProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$leaderboardHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef LeaderboardRef = AutoDisposeStreamProviderRef<List<LeaderboardEntry>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
