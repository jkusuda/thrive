import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/plants/plant_species.dart';
import 'package:thrive/core/scoring/tier.dart';

void main() {
  test('catalog tier counts (11/14/8/1)', () {
    expect(speciesForTier(QualityTier.common).length, 11);
    expect(speciesForTier(QualityTier.uncommon).length, 14);
    expect(speciesForTier(QualityTier.rare).length, 8);
    expect(speciesForTier(QualityTier.exotic).length, 1);
    expect(kPlantSpecies.length, 34);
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
