enum PostStatus {
  open,
  matched,
  inProgress,
  done,
  cancelled;

  String get id => switch (this) {
    PostStatus.open => 'open',
    PostStatus.matched => 'matched',
    PostStatus.inProgress => 'in_progress',
    PostStatus.done => 'done',
    PostStatus.cancelled => 'cancelled',
  };

  String get label => switch (this) {
    PostStatus.open => 'Open',
    PostStatus.matched => 'Matched',
    PostStatus.inProgress => 'In progress',
    PostStatus.done => 'Done',
    PostStatus.cancelled => 'Cancelled',
  };

  static PostStatus fromId(String? v) {
    return PostStatus.values.firstWhere(
      (s) => s.id == v,
      orElse: () => PostStatus.open,
    );
  }
}

enum PostCategory {
  repair,
  sell;

  String get id => name;

  static PostCategory fromId(String? v) => PostCategory.values.firstWhere(
    (c) => c.id == v,
    orElse: () => PostCategory.repair,
  );
}
