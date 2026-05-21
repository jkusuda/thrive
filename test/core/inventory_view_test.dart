import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/inventory_view.dart';
import 'package:thrive/core/scoring/tier.dart';
import 'package:thrive/models/entry.dart';

Entry _entry({
  required String id,
  required QualityTier tier,
  String? speciesId,
  DateTime? at,
}) =>
    Entry(
      id: id,
      userId: 'u1',
      text: 't',
      createdAt: at ?? DateTime(2026, 1, 1),
      charLength: 1,
      specificityScore: 0,
      noveltyScore: 0,
      qualityTier: tier,
      seedsAwarded: 0,
      plantSpeciesId: speciesId,
    );

void main() {
  test('groups by species id, not tier', () {
    final groups = groupPlantsForInventory(
      [
        _entry(id: 'a', tier: QualityTier.common, speciesId: 'common_01'),
        _entry(id: 'b', tier: QualityTier.common, speciesId: 'common_01'),
        _entry(id: 'c', tier: QualityTier.common, speciesId: 'common_02'),
      ],
      {},
    );
    expect(groups.length, 2);
    final byKey = {for (final g in groups) g.groupKey: g};
    expect(byKey['common_01']!.total, 2);
    expect(byKey['common_02']!.total, 1);
  });

  test('groups sort by (tier, displayName)', () {
    final groups = groupPlantsForInventory(
      [
        _entry(id: 'a', tier: QualityTier.exotic, speciesId: 'exotic_01'),
        _entry(id: 'b', tier: QualityTier.common, speciesId: 'common_02'),
        _entry(id: 'c', tier: QualityTier.common, speciesId: 'common_01'),
      ],
      {},
    );
    expect(groups.map((g) => g.groupKey).toList(),
        ['common_01', 'common_02', 'exotic_01']);
  });

  test('placedCount counts entries present in placedIds', () {
    final groups = groupPlantsForInventory(
      [
        _entry(id: 'a', tier: QualityTier.common, speciesId: 'common_01'),
        _entry(id: 'b', tier: QualityTier.common, speciesId: 'common_01'),
      ],
      {'a'},
    );
    final g = groups.single;
    expect(g.total, 2);
    expect(g.placedCount, 1);
    expect(g.allPlaced, isFalse);
  });

  test('null species id falls into unknown:<tier> synthetic group', () {
    final groups = groupPlantsForInventory(
      [
        _entry(id: 'a', tier: QualityTier.rare, speciesId: null),
        _entry(id: 'b', tier: QualityTier.rare, speciesId: null),
      ],
      {},
    );
    expect(groups.length, 1);
    final g = groups.single;
    expect(g.groupKey, 'unknown:rare');
    expect(g.species, isNull);
    expect(g.tier, QualityTier.rare);
    expect(g.displayName, 'Unknown rare');
  });

  test('nextUnplaced returns the oldest unplaced entry', () {
    final older = _entry(
      id: 'a',
      tier: QualityTier.common,
      speciesId: 'common_01',
      at: DateTime(2026, 1, 1),
    );
    final newer = _entry(
      id: 'b',
      tier: QualityTier.common,
      speciesId: 'common_01',
      at: DateTime(2026, 2, 1),
    );
    final g = groupPlantsForInventory([newer, older], {}).single;
    expect(g.nextUnplaced({})?.id, 'a');
    expect(g.nextUnplaced({'a'})?.id, 'b');
    expect(g.nextUnplaced({'a', 'b'}), isNull);
  });
}
