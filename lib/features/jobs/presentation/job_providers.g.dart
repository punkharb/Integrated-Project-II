// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'job_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$jobRepositoryHash() => r'caa431cdc5f2af93903caf30677e0175b650a781';

/// See also [jobRepository].
@ProviderFor(jobRepository)
final jobRepositoryProvider = Provider<JobRepository>.internal(
  jobRepository,
  name: r'jobRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$jobRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef JobRepositoryRef = ProviderRef<JobRepository>;
String _$myJobsHash() => r'ddf9b41dbeeada658d6008d94dc85a6785e6ce06';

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

/// See also [myJobs].
@ProviderFor(myJobs)
const myJobsProvider = MyJobsFamily();

/// See also [myJobs].
class MyJobsFamily extends Family<AsyncValue<List<Job>>> {
  /// See also [myJobs].
  const MyJobsFamily();

  /// See also [myJobs].
  MyJobsProvider call(String uid) {
    return MyJobsProvider(uid);
  }

  @override
  MyJobsProvider getProviderOverride(covariant MyJobsProvider provider) {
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
  String? get name => r'myJobsProvider';
}

/// See also [myJobs].
class MyJobsProvider extends AutoDisposeStreamProvider<List<Job>> {
  /// See also [myJobs].
  MyJobsProvider(String uid)
    : this._internal(
        (ref) => myJobs(ref as MyJobsRef, uid),
        from: myJobsProvider,
        name: r'myJobsProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$myJobsHash,
        dependencies: MyJobsFamily._dependencies,
        allTransitiveDependencies: MyJobsFamily._allTransitiveDependencies,
        uid: uid,
      );

  MyJobsProvider._internal(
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
  Override overrideWith(Stream<List<Job>> Function(MyJobsRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: MyJobsProvider._internal(
        (ref) => create(ref as MyJobsRef),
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
  AutoDisposeStreamProviderElement<List<Job>> createElement() {
    return _MyJobsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is MyJobsProvider && other.uid == uid;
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
mixin MyJobsRef on AutoDisposeStreamProviderRef<List<Job>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _MyJobsProviderElement extends AutoDisposeStreamProviderElement<List<Job>>
    with MyJobsRef {
  _MyJobsProviderElement(super.provider);

  @override
  String get uid => (origin as MyJobsProvider).uid;
}

String _$jobByIdHash() => r'768bf7384e7880e081cb8432df4edbd3f90f70b6';

/// See also [jobById].
@ProviderFor(jobById)
const jobByIdProvider = JobByIdFamily();

/// See also [jobById].
class JobByIdFamily extends Family<AsyncValue<Job?>> {
  /// See also [jobById].
  const JobByIdFamily();

  /// See also [jobById].
  JobByIdProvider call(String id) {
    return JobByIdProvider(id);
  }

  @override
  JobByIdProvider getProviderOverride(covariant JobByIdProvider provider) {
    return call(provider.id);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'jobByIdProvider';
}

/// See also [jobById].
class JobByIdProvider extends AutoDisposeStreamProvider<Job?> {
  /// See also [jobById].
  JobByIdProvider(String id)
    : this._internal(
        (ref) => jobById(ref as JobByIdRef, id),
        from: jobByIdProvider,
        name: r'jobByIdProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$jobByIdHash,
        dependencies: JobByIdFamily._dependencies,
        allTransitiveDependencies: JobByIdFamily._allTransitiveDependencies,
        id: id,
      );

  JobByIdProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.id,
  }) : super.internal();

  final String id;

  @override
  Override overrideWith(Stream<Job?> Function(JobByIdRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: JobByIdProvider._internal(
        (ref) => create(ref as JobByIdRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        id: id,
      ),
    );
  }

  @override
  AutoDisposeStreamProviderElement<Job?> createElement() {
    return _JobByIdProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is JobByIdProvider && other.id == id;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, id.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin JobByIdRef on AutoDisposeStreamProviderRef<Job?> {
  /// The parameter `id` of this provider.
  String get id;
}

class _JobByIdProviderElement extends AutoDisposeStreamProviderElement<Job?>
    with JobByIdRef {
  _JobByIdProviderElement(super.provider);

  @override
  String get id => (origin as JobByIdProvider).id;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
