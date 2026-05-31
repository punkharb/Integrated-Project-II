// Widget tests for the deferred image-attachment flow (QoL branch).
// Covers: staging, clearing, and send variants (image-only, image+caption,
// nothing staged). Image-picker calls are intercepted via
// ImagePickerPlatform.instance using XFile.fromData so readAsBytes()
// resolves as a microtask — no real I/O, pumpAndSettle handles it.

import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:repairapp/core/services/supabase_photo_upload.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/chat/domain/chat.dart';
import 'package:repairapp/features/chat/domain/chat_repository.dart';
import 'package:repairapp/features/chat/domain/message.dart';
import 'package:repairapp/features/chat/presentation/chat_detail_screen.dart';
import 'package:repairapp/features/chat/presentation/chat_providers.dart';
import 'package:repairapp/features/posts/presentation/post_providers.dart';

import '../../support/widget_test_helpers.dart';

// ---------------------------------------------------------------------------
// Minimal valid 1×1 PNG — Image.memory decodes it without error.
// ---------------------------------------------------------------------------
final _kFakeImageBytes = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x02,
  0x00,
  0x00,
  0x00,
  0x90,
  0x77,
  0x53,
  0xDE,
  0x00,
  0x00,
  0x00,
  0x0C,
  0x49,
  0x44,
  0x41,
  0x54,
  0x08,
  0xD7,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0x00,
  0x00,
  0x00,
  0x02,
  0x00,
  0x01,
  0xE2,
  0x21,
  0xBC,
  0x33,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

const _kFakeUrl = 'https://fake.supabase.co/photo/chats/c1/img.jpg';

// ---------------------------------------------------------------------------
// Fakes / mocks
// ---------------------------------------------------------------------------
class _FakeImagePickerPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements ImagePickerPlatform {}

class _FakeChatRepository extends Mock implements ChatRepository {}

class _FakePhotoUpload extends Mock implements SupabasePhotoUpload {}

// ---------------------------------------------------------------------------
// Fixtures
// ---------------------------------------------------------------------------
const _me = AppUser(uid: 'me', email: 'me@x.com', role: UserRole.customer);

Chat _chat(String id) => Chat(
  id: id,
  participants: const ['me'],
  lastMessage: '',
  lastMessageAt: DateTime(2026, 1, 1),
  postId: null,
);

// ---------------------------------------------------------------------------
// Widget wrapper
// ---------------------------------------------------------------------------
Widget _wrap(
  String chatId, {
  required _FakeChatRepository chatRepo,
  required _FakePhotoUpload photoUpload,
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ChatDetailScreen(chatId: chatId),
      ),
      GoRoute(
        path: '/chats',
        builder: (_, _) => const Scaffold(body: Text('chats')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((_) => Stream.value(_me)),
      chatByIdProvider(chatId).overrideWith((_) => Stream.value(_chat(chatId))),
      messagesProvider(chatId).overrideWith((_) => Stream.value(<Message>[])),
      chatRepositoryProvider.overrideWithValue(chatRepo),
      supabasePhotoUploadProvider.overrideWithValue(photoUpload),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

// Returns an XFile backed by in-memory bytes so readAsBytes() resolves as a
// microtask — no real file I/O, pumpAndSettle() can flush it.
XFile _fakeXFile() =>
    XFile.fromData(_kFakeImageBytes, name: 'test.png', mimeType: 'image/png');

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------
void main() {
  late _FakeImagePickerPlatform pickerPlatform;
  late _FakeChatRepository chatRepo;
  late _FakePhotoUpload photoUpload;

  setUpAll(() {
    registerFallbackValue(ImageSource.gallery);
    registerFallbackValue(const ImagePickerOptions());
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    pickerPlatform = _FakeImagePickerPlatform();
    ImagePickerPlatform.instance = pickerPlatform;

    chatRepo = _FakeChatRepository();
    photoUpload = _FakePhotoUpload();

    // Default: picker returns an in-memory XFile.
    when(
      () => pickerPlatform.getImageFromSource(
        source: any(named: 'source'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) async => _fakeXFile());

    // Default: upload succeeds and returns a URL.
    when(
      () => photoUpload.uploadChatImage(
        chatId: any(named: 'chatId'),
        uid: any(named: 'uid'),
        bytes: any(named: 'bytes'),
      ),
    ).thenAnswer((_) async => _kFakeUrl);

    // Default: sendMessage succeeds.
    when(
      () => chatRepo.sendMessage(
        chatId: any(named: 'chatId'),
        senderUid: any(named: 'senderUid'),
        text: any(named: 'text'),
        imageUrl: any(named: 'imageUrl'),
        replyToMessageId: any(named: 'replyToMessageId'),
        replyToPreview: any(named: 'replyToPreview'),
      ),
    ).thenAnswer((_) async => const Right(unit));

    // markMessagesRead is called from didChangeDependencies; swallowed on
    // error anyway, but stub it to keep interactions clean.
    when(
      () => chatRepo.markMessagesRead(
        chatId: any(named: 'chatId'),
        uid: any(named: 'uid'),
        messageIds: any(named: 'messageIds'),
      ),
    ).thenAnswer((_) async {});
  });

  // Pump helpers -----------------------------------------------------------

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap('c1', chatRepo: chatRepo, photoUpload: photoUpload),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Taps Attach and waits for the async _attachImage() chain to settle.
  /// XFile.fromData makes readAsBytes() a microtask, so pumpAndSettle works.
  Future<void> stageImage(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Attach image'));
    await tester.pumpAndSettle();
  }

  // ── staging ──────────────────────────────────────────────────────────────

  group('staging', () {
    testWidgets('tapping attach shows thumbnail + X button without sending', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await pumpScreen(tester);

      await stageImage(tester);

      expect(find.bySemanticsLabel('Remove image'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      verifyNever(
        () => chatRepo.sendMessage(
          chatId: any(named: 'chatId'),
          senderUid: any(named: 'senderUid'),
          text: any(named: 'text'),
          imageUrl: any(named: 'imageUrl'),
          replyToMessageId: any(named: 'replyToMessageId'),
          replyToPreview: any(named: 'replyToPreview'),
        ),
      );
    });

    testWidgets('attach button is disabled while an image is staged', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await pumpScreen(tester);

      await stageImage(tester); // first tap stages the image

      // Second tap should be a no-op — button is disabled.
      await tester.tap(find.bySemanticsLabel('Attach image'));
      await tester.pumpAndSettle();

      // Picker should have been opened exactly once (the first tap).
      verify(
        () => pickerPlatform.getImageFromSource(
          source: any(named: 'source'),
          options: any(named: 'options'),
        ),
      ).called(1);
    });

    testWidgets('cancelling the picker leaves no thumbnail', (tester) async {
      setPhoneSurface(tester);
      when(
        () => pickerPlatform.getImageFromSource(
          source: any(named: 'source'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => null); // user cancelled

      await pumpScreen(tester);
      await tester.tap(find.bySemanticsLabel('Attach image'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Remove image'), findsNothing);
      expect(find.byType(Image), findsNothing);
    });
  });

  // ── clearing ─────────────────────────────────────────────────────────────

  group('clearing', () {
    testWidgets('tapping X removes the thumbnail and re-enables attach', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await pumpScreen(tester);

      await stageImage(tester);
      expect(find.bySemanticsLabel('Remove image'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Remove image'));
      await tester.pump();

      expect(find.bySemanticsLabel('Remove image'), findsNothing);
      expect(find.byType(Image), findsNothing);

      // Attach button is re-enabled: a new tap should open the picker again.
      await tester.tap(find.bySemanticsLabel('Attach image'));
      await tester.pumpAndSettle();

      // getImageFromSource called twice total (stage + re-attach).
      verify(
        () => pickerPlatform.getImageFromSource(
          source: any(named: 'source'),
          options: any(named: 'options'),
        ),
      ).called(2);
    });
  });

  // ── send ─────────────────────────────────────────────────────────────────

  group('send', () {
    testWidgets(
      'image-only: calls uploadChatImage then sendMessage with imageUrl + empty text',
      (tester) async {
        setPhoneSurface(tester);
        await pumpScreen(tester);

        await stageImage(tester);
        await tester.tap(find.bySemanticsLabel('Send message'));
        await tester.pumpAndSettle();

        verify(
          () => photoUpload.uploadChatImage(
            chatId: 'c1',
            uid: 'me',
            bytes: any(named: 'bytes'),
          ),
        ).called(1);

        verify(
          () => chatRepo.sendMessage(
            chatId: 'c1',
            senderUid: 'me',
            text: '',
            imageUrl: _kFakeUrl,
            replyToMessageId: null,
            replyToPreview: null,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'image + caption: sendMessage receives both imageUrl and text',
      (tester) async {
        setPhoneSurface(tester);
        await pumpScreen(tester);

        await stageImage(tester);
        await tester.enterText(find.byType(TextField), 'great photo');
        await tester.tap(find.bySemanticsLabel('Send message'));
        await tester.pumpAndSettle();

        verify(
          () => chatRepo.sendMessage(
            chatId: 'c1',
            senderUid: 'me',
            text: 'great photo',
            imageUrl: _kFakeUrl,
            replyToMessageId: null,
            replyToPreview: null,
          ),
        ).called(1);
      },
    );

    testWidgets(
      'nothing staged: Send does not call sendMessage or uploadChatImage',
      (tester) async {
        setPhoneSurface(tester);
        await pumpScreen(tester);

        await tester.tap(find.bySemanticsLabel('Send message'));
        await tester.pump();

        verifyNever(
          () => chatRepo.sendMessage(
            chatId: any(named: 'chatId'),
            senderUid: any(named: 'senderUid'),
            text: any(named: 'text'),
            imageUrl: any(named: 'imageUrl'),
            replyToMessageId: any(named: 'replyToMessageId'),
            replyToPreview: any(named: 'replyToPreview'),
          ),
        );
        verifyNever(
          () => photoUpload.uploadChatImage(
            chatId: any(named: 'chatId'),
            uid: any(named: 'uid'),
            bytes: any(named: 'bytes'),
          ),
        );
      },
    );

    testWidgets('thumbnail clears after a successful send', (tester) async {
      setPhoneSurface(tester);
      await pumpScreen(tester);

      await stageImage(tester);
      expect(find.bySemanticsLabel('Remove image'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Send message'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Remove image'), findsNothing);
    });
  });
}
