import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/post_repository.dart';
import '../domain/post_status.dart';
import 'post_providers.dart';

class NewPostFormState {
  final List<Uint8List> photoBytes;
  final List<String> uploadedUrls;
  final String title;
  final String description;
  final PostCategory category;
  final String tagId;
  final double priceMin;
  final double priceMax;
  final String city;
  final bool submitting;
  final String? error;

  const NewPostFormState({
    this.photoBytes = const [],
    this.uploadedUrls = const [],
    this.title = '',
    this.description = '',
    this.category = PostCategory.repair,
    this.tagId = '',
    this.priceMin = 0,
    this.priceMax = 0,
    this.city = '',
    this.submitting = false,
    this.error,
  });

  bool get hasPhotos => photoBytes.isNotEmpty;
  bool get detailsValid =>
      title.trim().isNotEmpty && description.trim().isNotEmpty;
  bool get priceValid => priceMax >= priceMin && priceMax > 0;
  bool get readyToSubmit =>
      hasPhotos && detailsValid && priceValid && city.trim().isNotEmpty;

  NewPostFormState copyWith({
    List<Uint8List>? photoBytes,
    List<String>? uploadedUrls,
    String? title,
    String? description,
    PostCategory? category,
    String? tagId,
    double? priceMin,
    double? priceMax,
    String? city,
    bool? submitting,
    String? error,
  }) => NewPostFormState(
    photoBytes: photoBytes ?? this.photoBytes,
    uploadedUrls: uploadedUrls ?? this.uploadedUrls,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    tagId: tagId ?? this.tagId,
    priceMin: priceMin ?? this.priceMin,
    priceMax: priceMax ?? this.priceMax,
    city: city ?? this.city,
    submitting: submitting ?? this.submitting,
    error: error,
  );
}

class NewPostController extends StateNotifier<NewPostFormState> {
  NewPostController(this._ref) : super(const NewPostFormState());

  final Ref _ref;

  void addPhoto(Uint8List bytes) {
    if (state.photoBytes.length >= 5) return;
    state = state.copyWith(photoBytes: [...state.photoBytes, bytes]);
  }

  void removePhoto(int i) {
    final next = [...state.photoBytes]..removeAt(i);
    state = state.copyWith(photoBytes: next);
  }

  void setTitle(String v) => state = state.copyWith(title: v);
  void setDescription(String v) => state = state.copyWith(description: v);
  void setCategory(PostCategory c) => state = state.copyWith(category: c);
  void setTagId(String id) => state = state.copyWith(tagId: id);
  void setPriceMin(double v) => state = state.copyWith(priceMin: v);
  void setPriceMax(double v) => state = state.copyWith(priceMax: v);
  void setCity(String v) => state = state.copyWith(city: v);

  Future<String?> submit() async {
    if (!state.readyToSubmit) return 'Form incomplete';
    state = state.copyWith(submitting: true, error: null);
    try {
      final repo = _ref.read(postRepositoryProvider);
      final created = await repo.createPost(
        NewPostDraft(
          title: state.title.trim(),
          description: state.description.trim(),
          category: state.category,
          tagId: state.tagId,
          photos: const [],
          priceMin: state.priceMin,
          priceMax: state.priceMax,
          city: state.city.trim(),
        ),
      );
      final postId = created.fold<String?>((f) => null, (p) => p.id);
      if (postId == null) {
        state = state.copyWith(
          submitting: false,
          error: created.fold((f) => f.message, (_) => null),
        );
        return state.error;
      }

      final uploader = _ref.read(supabasePhotoUploadProvider);
      final urls = <String>[];
      for (var i = 0; i < state.photoBytes.length; i++) {
        final url = await uploader.uploadPostPhoto(
          postId: postId,
          index: i,
          bytes: state.photoBytes[i],
        );
        urls.add(url);
      }

      if (urls.isNotEmpty) {
        await repo.attachPhotos(postId, urls);
      }
      state = const NewPostFormState();
      return null;
    } catch (e) {
      final msg = e is Failure ? e.message : e.toString();
      state = state.copyWith(submitting: false, error: msg);
      return msg;
    }
  }

  void reset() => state = const NewPostFormState();
}

final newPostControllerProvider =
    StateNotifierProvider.autoDispose<NewPostController, NewPostFormState>(
      NewPostController.new,
    );

final currentUidProvider = Provider<String?>(
  (_) => FirebaseAuth.instance.currentUser?.uid,
);
