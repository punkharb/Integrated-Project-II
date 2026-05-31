// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$profileRepositoryHash() => r'd215deb703b2aff4e9e83efec3150a7c6885b6c9';

/// See also [profileRepository].
@ProviderFor(profileRepository)
final profileRepositoryProvider = Provider<ProfileRepository>.internal(
  profileRepository,
  name: r'profileRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$profileRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ProfileRepositoryRef = ProviderRef<ProfileRepository>;
String _$profileByUidHash() => r'4d6961b8205d3a574f9a6e695e68c93f778b4248';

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

/// See also [profileByUid].
@ProviderFor(profileByUid)
const profileByUidProvider = ProfileByUidFamily();

/// See also [profileByUid].
class ProfileByUidFamily extends Family<AsyncValue<Profile?>> {
  /// See also [profileByUid].
  const ProfileByUidFamily();

  /// See also [profileByUid].
  ProfileByUidProvider call(String uid) {
    return ProfileByUidProvider(uid);
  }

  @override
  ProfileByUidProvider getProviderOverride(
    covariant ProfileByUidProvider provider,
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
  String? get name => r'profileByUidProvider';
}

/// See also [profileByUid].
class ProfileByUidProvider extends AutoDisposeStreamProvider<Profile?> {
  /// See also [profileByUid].
  ProfileByUidProvider(String uid)
    : this._internal(
        (ref) => profileByUid(ref as ProfileByUidRef, uid),
        from: profileByUidProvider,
        name: r'profileByUidProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$profileByUidHash,
        dependencies: ProfileByUidFamily._dependencies,
        allTransitiveDependencies:
            ProfileByUidFamily._allTransitiveDependencies,
        uid: uid,
      );

  ProfileByUidProvider._internal(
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
    Stream<Profile?> Function(ProfileByUidRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: ProfileByUidProvider._internal(
        (ref) => create(ref as ProfileByUidRef),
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
  AutoDisposeStreamProviderElement<Profile?> createElement() {
    return _ProfileByUidProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ProfileByUidProvider && other.uid == uid;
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
mixin ProfileByUidRef on AutoDisposeStreamProviderRef<Profile?> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _ProfileByUidProviderElement
    extends AutoDisposeStreamProviderElement<Profile?>
    with ProfileByUidRef {
  _ProfileByUidProviderElement(super.provider);

  @override
  String get uid => (origin as ProfileByUidProvider).uid;
}

String _$portfolioHash() => r'51d624ddbabbb52d163e4c20966a4b870917c6f8';

/// See also [portfolio].
@ProviderFor(portfolio)
const portfolioProvider = PortfolioFamily();

/// See also [portfolio].
class PortfolioFamily extends Family<AsyncValue<List<PortfolioItem>>> {
  /// See also [portfolio].
  const PortfolioFamily();

  /// See also [portfolio].
  PortfolioProvider call(String uid) {
    return PortfolioProvider(uid);
  }

  @override
  PortfolioProvider getProviderOverride(covariant PortfolioProvider provider) {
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
  String? get name => r'portfolioProvider';
}

/// See also [portfolio].
class PortfolioProvider extends AutoDisposeStreamProvider<List<PortfolioItem>> {
  /// See also [portfolio].
  PortfolioProvider(String uid)
    : this._internal(
        (ref) => portfolio(ref as PortfolioRef, uid),
        from: portfolioProvider,
        name: r'portfolioProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$portfolioHash,
        dependencies: PortfolioFamily._dependencies,
        allTransitiveDependencies: PortfolioFamily._allTransitiveDependencies,
        uid: uid,
      );

  PortfolioProvider._internal(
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
    Stream<List<PortfolioItem>> Function(PortfolioRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: PortfolioProvider._internal(
        (ref) => create(ref as PortfolioRef),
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
  AutoDisposeStreamProviderElement<List<PortfolioItem>> createElement() {
    return _PortfolioProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is PortfolioProvider && other.uid == uid;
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
mixin PortfolioRef on AutoDisposeStreamProviderRef<List<PortfolioItem>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _PortfolioProviderElement
    extends AutoDisposeStreamProviderElement<List<PortfolioItem>>
    with PortfolioRef {
  _PortfolioProviderElement(super.provider);

  @override
  String get uid => (origin as PortfolioProvider).uid;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
