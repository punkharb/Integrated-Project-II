/// Plain-Dart eco contribution snapshot for a single user.
///
/// Lives in the domain layer so it can be returned by [EcoRepository]
/// without dragging in Firebase or Flutter imports.
class EcoSummary {
  final int itemsSavedCount;
  final double co2SavedKg;
  final double itemsWeightKg;

  const EcoSummary({
    required this.itemsSavedCount,
    required this.co2SavedKg,
    required this.itemsWeightKg,
  });

  static const empty = EcoSummary(
    itemsSavedCount: 0,
    co2SavedKg: 0,
    itemsWeightKg: 0,
  );
}
