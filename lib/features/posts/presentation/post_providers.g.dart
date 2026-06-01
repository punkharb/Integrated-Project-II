// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'post_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$postRepositoryHash() => r'f39a1b0207136e5fcff4406326e5edd26494ff1e';

/// See also [postRepository].
@ProviderFor(postRepository)
final postRepositoryProvider = Provider<PostRepository>.internal(
  postRepository,
  name: r'postRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$postRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef PostRepositoryRef = ProviderRef<PostRepository>;
String _$biometricServiceHash() => r'efc4f04936e0aae688e815fcfbea3217e0833239';

/// See also [biometricService].
@ProviderFor(biometricService)
final biometricServiceProvider = Provider<BiometricAuthService>.internal(
  biometricService,
  name: r'biometricServiceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$biometricServiceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef BiometricServiceRef = ProviderRef<BiometricAuthService>;
String _$supabasePhotoUploadHash() =>
    r'dab773b80edd47b83f40491293e6b16841cf685a';

/// See also [supabasePhotoUpload].
@ProviderFor(supabasePhotoUpload)
final supabasePhotoUploadProvider = Provider<SupabasePhotoUpload>.internal(
  supabasePhotoUpload,
  name: r'supabasePhotoUploadProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$supabasePhotoUploadHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SupabasePhotoUploadRef = ProviderRef<SupabasePhotoUpload>;
String _$feedStreamHash() => r'2a9b62011f31ce341be6391576b6ab6f69bdd5df';

/// See also [feedStream].
@ProviderFor(feedStream)
final feedStreamProvider = AutoDisposeStreamProvider<List<Post>>.internal(
  feedStream,
  name: r'feedStreamProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$feedStreamHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef FeedStreamRef = AutoDisposeStreamProviderRef<List<Post>>;
String _$postByIdHash() => r'c8e1a0639f21e07c7615164b1c55a8a2b6fb8a93';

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

/// See also [postById].
@ProviderFor(postById)
const postByIdProvider = PostByIdFamily();

/// See also [postById].
class PostByIdFamily extends Family<AsyncValue<Post?>> {
  /// See also [postById].
  const PostByIdFamily();

  /// See also [postById].
  PostByIdProvider call(String id) {
    return PostByIdProvider(id);
  }

  @override
  PostByIdProvider getProviderOverride(covariant PostByIdProvider provider) {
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
  String? get name => r'postByIdProvider';
}

/// See also [postById].
class PostByIdProvider extends AutoDisposeStreamProvider<Post?> {
  /// See also [postById].
  PostByIdProvider(String id)
    : this._internal(
        (ref) => postById(ref as PostByIdRef, id),
        from: postByIdProvider,
        name: r'postByIdProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$postByIdHash,
        dependencies: PostByIdFamily._dependencies,
        allTransitiveDependencies: PostByIdFamily._allTransitiveDependencies,
        id: id,
      );

  PostByIdProvider._internal(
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
  Override overrideWith(Stream<Post?> Function(PostByIdRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: PostByIdProvider._internal(
        (ref) => create(ref as PostByIdRef),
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
  AutoDisposeStreamProviderElement<Post?> createElement() {
    return _PostByIdProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is PostByIdProvider && other.id == id;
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
mixin PostByIdRef on AutoDisposeStreamProviderRef<Post?> {
  /// The parameter `id` of this provider.
  String get id;
}

class _PostByIdProviderElement extends AutoDisposeStreamProviderElement<Post?>
    with PostByIdRef {
  _PostByIdProviderElement(super.provider);

  @override
  String get id => (origin as PostByIdProvider).id;
}

String _$myPostsHash() => r'fbd9d19adfc4926a72e0ee2cf36a387f26c90c79';

/// See also [myPosts].
@ProviderFor(myPosts)
const myPostsProvider = MyPostsFamily();

/// See also [myPosts].
class MyPostsFamily extends Family<AsyncValue<List<Post>>> {
  /// See also [myPosts].
  const MyPostsFamily();

  /// See also [myPosts].
  MyPostsProvider call(String uid) {
    return MyPostsProvider(uid);
  }

  @override
  MyPostsProvider getProviderOverride(covariant MyPostsProvider provider) {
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
  String? get name => r'myPostsProvider';
}

/// See also [myPosts].
class MyPostsProvider extends AutoDisposeStreamProvider<List<Post>> {
  /// See also [myPosts].
  MyPostsProvider(String uid)
    : this._internal(
        (ref) => myPosts(ref as MyPostsRef, uid),
        from: myPostsProvider,
        name: r'myPostsProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$myPostsHash,
        dependencies: MyPostsFamily._dependencies,
        allTransitiveDependencies: MyPostsFamily._allTransitiveDependencies,
        uid: uid,
      );

  MyPostsProvider._internal(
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
    Stream<List<Post>> Function(MyPostsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: MyPostsProvider._internal(
        (ref) => create(ref as MyPostsRef),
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
  AutoDisposeStreamProviderElement<List<Post>> createElement() {
    return _MyPostsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is MyPostsProvider && other.uid == uid;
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
mixin MyPostsRef on AutoDisposeStreamProviderRef<List<Post>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _MyPostsProviderElement
    extends AutoDisposeStreamProviderElement<List<Post>>
    with MyPostsRef {
  _MyPostsProviderElement(super.provider);

  @override
  String get uid => (origin as MyPostsProvider).uid;
}

String _$completedDealsHash() => r'7744f1ab43349cbae29168b7af2215121208ad00';

/// See also [completedDeals].
@ProviderFor(completedDeals)
const completedDealsProvider = CompletedDealsFamily();

/// See also [completedDeals].
class CompletedDealsFamily extends Family<AsyncValue<List<Post>>> {
  /// See also [completedDeals].
  const CompletedDealsFamily();

  /// See also [completedDeals].
  CompletedDealsProvider call(String uid) {
    return CompletedDealsProvider(uid);
  }

  @override
  CompletedDealsProvider getProviderOverride(
    covariant CompletedDealsProvider provider,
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
  String? get name => r'completedDealsProvider';
}

/// See also [completedDeals].
class CompletedDealsProvider extends AutoDisposeStreamProvider<List<Post>> {
  /// See also [completedDeals].
  CompletedDealsProvider(String uid)
    : this._internal(
        (ref) => completedDeals(ref as CompletedDealsRef, uid),
        from: completedDealsProvider,
        name: r'completedDealsProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$completedDealsHash,
        dependencies: CompletedDealsFamily._dependencies,
        allTransitiveDependencies:
            CompletedDealsFamily._allTransitiveDependencies,
        uid: uid,
      );

  CompletedDealsProvider._internal(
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
    Stream<List<Post>> Function(CompletedDealsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: CompletedDealsProvider._internal(
        (ref) => create(ref as CompletedDealsRef),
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
  AutoDisposeStreamProviderElement<List<Post>> createElement() {
    return _CompletedDealsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is CompletedDealsProvider && other.uid == uid;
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
mixin CompletedDealsRef on AutoDisposeStreamProviderRef<List<Post>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _CompletedDealsProviderElement
    extends AutoDisposeStreamProviderElement<List<Post>>
    with CompletedDealsRef {
  _CompletedDealsProviderElement(super.provider);

  @override
  String get uid => (origin as CompletedDealsProvider).uid;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
