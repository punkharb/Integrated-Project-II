class PortfolioItem {
  const PortfolioItem({
    required this.id,
    required this.photoUrl,
    required this.createdAt,
  });

  final String id;
  final String photoUrl;
  final DateTime createdAt;
}
