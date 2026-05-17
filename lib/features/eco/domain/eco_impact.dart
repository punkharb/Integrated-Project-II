/// Approximate CO₂e savings per saved/repaired item, in kg.
/// Sources: industry sustainability reports averaged for MVP demo.
/// When eco aggregation moves to a Cloud Function, the table moves
/// with it. For now this is the single source of truth.
const Map<String, double> kEcoCo2PerItemKg = {
  'phone': 70,
  'tablet': 110,
  'laptop': 200,
  'computer': 250,
  'audio': 30,
  'gaming': 90,
  'kitchen_major': 350,
  'kitchen_small': 60,
  'laundry': 280,
  'bicycle': 240,
  'scooter': 320,
  'motorcycle': 500,
  'car': 1500,
  'truck': 2200,
  'bag': 25,
  'shoe': 14,
  'plumbing': 40,
  'electrical': 35,
  'hvac': 120,
  'roofing': 80,
  'alterations': 12,
};

const double kEcoCo2DefaultKg = 50;

double ecoCo2For(String tagId) => kEcoCo2PerItemKg[tagId] ?? kEcoCo2DefaultKg;
