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

/// Approximate weight (kg) of one typical item per tag — used by the
/// profile eco card to surface "X kg of stuff kept out of landfill"
/// alongside the CO₂ number.
const Map<String, double> kEcoWeightPerItemKg = {
  'phone': 0.2,
  'tablet': 0.5,
  'laptop': 2.0,
  'computer': 7.0,
  'audio': 1.5,
  'gaming': 4.0,
  'kitchen_major': 65.0,
  'kitchen_small': 4.0,
  'laundry': 70.0,
  'bicycle': 12.0,
  'scooter': 18.0,
  'motorcycle': 180.0,
  'car': 1400.0,
  'truck': 3000.0,
  'bag': 0.8,
  'shoe': 0.6,
  'plumbing': 3.0,
  'electrical': 1.5,
  'hvac': 30.0,
  'roofing': 10.0,
  'alterations': 0.5,
};

const double kEcoWeightDefaultKg = 2.0;

double ecoWeightFor(String tagId) =>
    kEcoWeightPerItemKg[tagId] ?? kEcoWeightDefaultKg;

/// Speciality picks a mechanic can self-tag during signup / edit profile.
/// Reuses the tag id space (so the same string drives eco + market insight
/// + speciality chip in one ontology).
const List<Map<String, String>> kMechanicSpecialityCatalog = [
  {'id': 'phone', 'label': 'Phones'},
  {'id': 'laptop', 'label': 'Laptops'},
  {'id': 'tablet', 'label': 'Tablets'},
  {'id': 'audio', 'label': 'Audio'},
  {'id': 'gaming', 'label': 'Gaming'},
  {'id': 'kitchen_small', 'label': 'Small appliances'},
  {'id': 'kitchen_major', 'label': 'Big appliances'},
  {'id': 'laundry', 'label': 'Laundry'},
  {'id': 'bicycle', 'label': 'Bicycles'},
  {'id': 'scooter', 'label': 'Scooters'},
  {'id': 'motorcycle', 'label': 'Motorcycles'},
  {'id': 'car', 'label': 'Cars'},
  {'id': 'plumbing', 'label': 'Plumbing'},
  {'id': 'electrical', 'label': 'Electrical'},
  {'id': 'hvac', 'label': 'HVAC'},
  {'id': 'roofing', 'label': 'Roofing'},
  {'id': 'alterations', 'label': 'Alterations'},
];

String specialityLabel(String id) {
  for (final s in kMechanicSpecialityCatalog) {
    if (s['id'] == id) return s['label']!;
  }
  return id;
}
