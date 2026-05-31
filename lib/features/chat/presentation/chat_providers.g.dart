// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$chatRepositoryHash() => r'd12a7df767f7b05fe76f6c52213a73e3ff8ef367';

/// See also [chatRepository].
@ProviderFor(chatRepository)
final chatRepositoryProvider = Provider<ChatRepository>.internal(
  chatRepository,
  name: r'chatRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$chatRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ChatRepositoryRef = ProviderRef<ChatRepository>;
String _$chatsHash() => r'd64c260321681d83df332e8cd17a8a0d8ac7a064';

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

/// See also [chats].
@ProviderFor(chats)
const chatsProvider = ChatsFamily();

/// See also [chats].
class ChatsFamily extends Family<AsyncValue<List<Chat>>> {
  /// See also [chats].
  const ChatsFamily();

  /// See also [chats].
  ChatsProvider call(String uid) {
    return ChatsProvider(uid);
  }

  @override
  ChatsProvider getProviderOverride(covariant ChatsProvider provider) {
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
  String? get name => r'chatsProvider';
}

/// See also [chats].
class ChatsProvider extends AutoDisposeStreamProvider<List<Chat>> {
  /// See also [chats].
  ChatsProvider(String uid)
    : this._internal(
        (ref) => chats(ref as ChatsRef, uid),
        from: chatsProvider,
        name: r'chatsProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$chatsHash,
        dependencies: ChatsFamily._dependencies,
        allTransitiveDependencies: ChatsFamily._allTransitiveDependencies,
        uid: uid,
      );

  ChatsProvider._internal(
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
  Override overrideWith(Stream<List<Chat>> Function(ChatsRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: ChatsProvider._internal(
        (ref) => create(ref as ChatsRef),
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
  AutoDisposeStreamProviderElement<List<Chat>> createElement() {
    return _ChatsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ChatsProvider && other.uid == uid;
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
mixin ChatsRef on AutoDisposeStreamProviderRef<List<Chat>> {
  /// The parameter `uid` of this provider.
  String get uid;
}

class _ChatsProviderElement extends AutoDisposeStreamProviderElement<List<Chat>>
    with ChatsRef {
  _ChatsProviderElement(super.provider);

  @override
  String get uid => (origin as ChatsProvider).uid;
}

String _$chatByIdHash() => r'42034a5963e442b32f74376ec1781dd322b154f8';

/// See also [chatById].
@ProviderFor(chatById)
const chatByIdProvider = ChatByIdFamily();

/// See also [chatById].
class ChatByIdFamily extends Family<AsyncValue<Chat?>> {
  /// See also [chatById].
  const ChatByIdFamily();

  /// See also [chatById].
  ChatByIdProvider call(String chatId) {
    return ChatByIdProvider(chatId);
  }

  @override
  ChatByIdProvider getProviderOverride(covariant ChatByIdProvider provider) {
    return call(provider.chatId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'chatByIdProvider';
}

/// See also [chatById].
class ChatByIdProvider extends AutoDisposeStreamProvider<Chat?> {
  /// See also [chatById].
  ChatByIdProvider(String chatId)
    : this._internal(
        (ref) => chatById(ref as ChatByIdRef, chatId),
        from: chatByIdProvider,
        name: r'chatByIdProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$chatByIdHash,
        dependencies: ChatByIdFamily._dependencies,
        allTransitiveDependencies: ChatByIdFamily._allTransitiveDependencies,
        chatId: chatId,
      );

  ChatByIdProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.chatId,
  }) : super.internal();

  final String chatId;

  @override
  Override overrideWith(Stream<Chat?> Function(ChatByIdRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: ChatByIdProvider._internal(
        (ref) => create(ref as ChatByIdRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        chatId: chatId,
      ),
    );
  }

  @override
  AutoDisposeStreamProviderElement<Chat?> createElement() {
    return _ChatByIdProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ChatByIdProvider && other.chatId == chatId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, chatId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin ChatByIdRef on AutoDisposeStreamProviderRef<Chat?> {
  /// The parameter `chatId` of this provider.
  String get chatId;
}

class _ChatByIdProviderElement extends AutoDisposeStreamProviderElement<Chat?>
    with ChatByIdRef {
  _ChatByIdProviderElement(super.provider);

  @override
  String get chatId => (origin as ChatByIdProvider).chatId;
}

String _$messagesHash() => r'df0082a53a53a4cd48a2448d85f86536b23d4329';

/// See also [messages].
@ProviderFor(messages)
const messagesProvider = MessagesFamily();

/// See also [messages].
class MessagesFamily extends Family<AsyncValue<List<Message>>> {
  /// See also [messages].
  const MessagesFamily();

  /// See also [messages].
  MessagesProvider call(String chatId) {
    return MessagesProvider(chatId);
  }

  @override
  MessagesProvider getProviderOverride(covariant MessagesProvider provider) {
    return call(provider.chatId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'messagesProvider';
}

/// See also [messages].
class MessagesProvider extends AutoDisposeStreamProvider<List<Message>> {
  /// See also [messages].
  MessagesProvider(String chatId)
    : this._internal(
        (ref) => messages(ref as MessagesRef, chatId),
        from: messagesProvider,
        name: r'messagesProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$messagesHash,
        dependencies: MessagesFamily._dependencies,
        allTransitiveDependencies: MessagesFamily._allTransitiveDependencies,
        chatId: chatId,
      );

  MessagesProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.chatId,
  }) : super.internal();

  final String chatId;

  @override
  Override overrideWith(
    Stream<List<Message>> Function(MessagesRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: MessagesProvider._internal(
        (ref) => create(ref as MessagesRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        chatId: chatId,
      ),
    );
  }

  @override
  AutoDisposeStreamProviderElement<List<Message>> createElement() {
    return _MessagesProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is MessagesProvider && other.chatId == chatId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, chatId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin MessagesRef on AutoDisposeStreamProviderRef<List<Message>> {
  /// The parameter `chatId` of this provider.
  String get chatId;
}

class _MessagesProviderElement
    extends AutoDisposeStreamProviderElement<List<Message>>
    with MessagesRef {
  _MessagesProviderElement(super.provider);

  @override
  String get chatId => (origin as MessagesProvider).chatId;
}

String _$unreadCountHash() => r'46b8cfc1a3280d5fecd0fc72a8f632a5597616d1';

/// Count of messages not yet read by [uid] for the given chat. Used by the
/// chats list to render the orange unread badge.
///
/// Copied from [unreadCount].
@ProviderFor(unreadCount)
const unreadCountProvider = UnreadCountFamily();

/// Count of messages not yet read by [uid] for the given chat. Used by the
/// chats list to render the orange unread badge.
///
/// Copied from [unreadCount].
class UnreadCountFamily extends Family<int> {
  /// Count of messages not yet read by [uid] for the given chat. Used by the
  /// chats list to render the orange unread badge.
  ///
  /// Copied from [unreadCount].
  const UnreadCountFamily();

  /// Count of messages not yet read by [uid] for the given chat. Used by the
  /// chats list to render the orange unread badge.
  ///
  /// Copied from [unreadCount].
  UnreadCountProvider call(({String chatId, String uid}) key) {
    return UnreadCountProvider(key);
  }

  @override
  UnreadCountProvider getProviderOverride(
    covariant UnreadCountProvider provider,
  ) {
    return call(provider.key);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'unreadCountProvider';
}

/// Count of messages not yet read by [uid] for the given chat. Used by the
/// chats list to render the orange unread badge.
///
/// Copied from [unreadCount].
class UnreadCountProvider extends AutoDisposeProvider<int> {
  /// Count of messages not yet read by [uid] for the given chat. Used by the
  /// chats list to render the orange unread badge.
  ///
  /// Copied from [unreadCount].
  UnreadCountProvider(({String chatId, String uid}) key)
    : this._internal(
        (ref) => unreadCount(ref as UnreadCountRef, key),
        from: unreadCountProvider,
        name: r'unreadCountProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$unreadCountHash,
        dependencies: UnreadCountFamily._dependencies,
        allTransitiveDependencies: UnreadCountFamily._allTransitiveDependencies,
        key: key,
      );

  UnreadCountProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.key,
  }) : super.internal();

  final ({String chatId, String uid}) key;

  @override
  Override overrideWith(int Function(UnreadCountRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: UnreadCountProvider._internal(
        (ref) => create(ref as UnreadCountRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        key: key,
      ),
    );
  }

  @override
  AutoDisposeProviderElement<int> createElement() {
    return _UnreadCountProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is UnreadCountProvider && other.key == key;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, key.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin UnreadCountRef on AutoDisposeProviderRef<int> {
  /// The parameter `key` of this provider.
  ({String chatId, String uid}) get key;
}

class _UnreadCountProviderElement extends AutoDisposeProviderElement<int>
    with UnreadCountRef {
  _UnreadCountProviderElement(super.provider);

  @override
  ({String chatId, String uid}) get key => (origin as UnreadCountProvider).key;
}

// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
