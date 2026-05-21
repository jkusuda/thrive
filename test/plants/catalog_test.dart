import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/plants/plant_species.dart';
import 'package:thrive/core/scoring/tier.dart';

void main() {
  test('catalog tier counts (20/20/10/5)', () {
    expect(speciesForTier(QualityTier.common).length, 20);
    expect(speciesForTier(QualityTier.uncommon).length, 20);
    expect(speciesForTier(QualityTier.rare).length, 10);
    expect(speciesForTier(QualityTier.exotic).length, 5);
    expect(kPlantSpecies.length, 55);
  });

  test('species ids are unique, lowercase, [a-z0-9_]', () {
    final ids = kPlantSpecies.keys.toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate ids');
    final re = RegExp(r'^[a-z0-9_]+$');
    for (final id in ids) {
      expect(re.hasMatch(id), isTrue, reason: 'bad id: $id');
    }
  });

  test('speciesById round-trips', () {
    for (final s in kPlantSpecies.values) {
      expect(speciesById(s.id)?.id, s.id);
    }
    expect(speciesById(null), isNull);
    expect(speciesById('does_not_exist'), isNull);
  });

  test('every species belongs to its declared tier', () {
    for (final s in kPlantSpecies.values) {
      expect(speciesForTier(s.tier).contains(s), isTrue);
    }
  });
}
