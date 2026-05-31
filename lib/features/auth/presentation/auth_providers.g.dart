// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$authRepositoryHash() => r'14cef0de648cf4472222968e1d97329e2eb8963d';

/// See also [authRepository].
@ProviderFor(authRepository)
final authRepositoryProvider = Provider<AuthRepository>.internal(
  authRepository,
  name: r'authRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$authRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AuthRepositoryRef = ProviderRef<AuthRepository>;
String _$authStateHash() => r'06e2518cd9a9d992c4794f9ded704528133546ba';

/// See also [authState].
@ProviderFor(authState)
final authStateProvider = StreamProvider<AppUser?>.internal(
  authState,
  name: r'authStateProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$authStateHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AuthStateRef = StreamProviderRef<AppUser?>;
String _$webAuthnServiceHash() => r'ad51daee924051f269e38ab33bf1200d399e0d56';

/// WebAuthn ceremony service (R1 "Web WebAuthn"). Single instance for the app
/// lifetime; overridable in tests to inject a fake outcome.
///
/// Copied from [webAuthnService].
@ProviderFor(webAuthnService)
final webAuthnServiceProvider = Provider<WebAuthnService>.internal(
  webAuthnService,
  name: r'webAuthnServiceProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$webAuthnServiceHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef WebAuthnServiceRef = ProviderRef<WebAuthnService>;
String _$appLockHash() => r'9e46c1cc5b02db9b4f0168cc992a5e486af0f5e8';

/// See also [AppLock].
@ProviderFor(AppLock)
final appLockProvider = NotifierProvider<AppLock, bool>.internal(
  AppLock.new,
  name: r'appLockProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$appLockHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AppLock = Notifier<bool>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
