import 'post_status.dart';

class Post {
  final String id;
  final String ownerUid;
  final String title;
  final String description;
  final PostCategory category;
  final String tagId;
  final List<String> photos;
  final double priceMin;
  final double priceMax;
  final String city;
  final PostStatus status;
  final String? matchedMechanicUid;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Post({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.description,
    required this.category,
    this.tagId = '',
    required this.photos,
    required this.priceMin,
    required this.priceMax,
    required this.city,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.matchedMechanicUid,
  });

  Post copyWith({
    String? title,
    String? description,
    PostCategory? category,
    List<String>? photos,
    double? priceMin,
    double? priceMax,
    String? city,
    PostStatus? status,
    String? matchedMechanicUid,
    DateTime? updatedAt,
  }) => Post(
    id: id,
    ownerUid: ownerUid,
    title: title ?? this.title,
    description: description ?? this.description,
    category: category ?? this.category,
    photos: photos ?? this.photos,
    priceMin: priceMin ?? this.priceMin,
    priceMax: priceMax ?? this.priceMax,
    city: city ?? this.city,
    status: status ?? this.status,
    matchedMechanicUid: matchedMechanicUid ?? this.matchedMechanicUid,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
