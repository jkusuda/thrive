import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/plants/plant_species.dart';
import 'package:thrive/core/scoring/tier.dart';
import 'package:thrive/models/placement.dart';
import 'package:thrive/providers/placements_provider.dart';

Placement _placement({
  required String id,
  required int x,
  required int y,
}) =>
    Placement(
      id: id,
      userId: 'u',
      sourceEntryId: id,
      gridX: x,
      gridY: y,
      placedAt: DateTime.utc(2026),
      growthBoostHours: 0,
      lastGratitudeAt: null,
    );

const _oneByOne = PlantSpecies(
  id: 'one',
  displayName: 'One',
  tier: QualityTier.common,
);

const _twoByOne = PlantSpecies(
  id: 'bench',
  displayName: 'Bench',
  tier: QualityTier.uncommon,
  cellWidth: 2,
  cellDepth: 1,
);

const _fourByFour = PlantSpecies(
  id: 'tree',
  displayName: 'Tree',
  tier: QualityTier.rare,
  cellWidth: 4,
  cellDepth: 4,
);

final Map<String, PlantSpecies> _bySource = {
  'one_a': _oneByOne,
  'one_b': _oneByOne,
  'bench_a': _twoByOne,
  'tree_a': _fourByFour,
};

PlantSpecies? _resolver(Placement p) => _bySource[p.sourceEntryId];

void main() {
  group('cellsCovered', () {
    test('1×1 species covers one cell at the anchor', () {
      final species = const PlantSpecies(
        id: 'x',
        displayName: 'X',
        tier: QualityTier.common,
      );
      final cells = cellsCovered(3, 4, species).toList();
      expect(cells, [(gx: 3, gy: 4)]);
    });

    test('4×4 tree at anchor (2,2) covers the 16-cell square', () {
      final tree = const PlantSpecies(
        id: 'tree',
        displayName: 'Tree',
        tier: QualityTier.rare,
        cellWidth: 4,
        cellDepth: 4,
      );
      final cells = cellsCovered(2, 2, tree).toSet();
      expect(cells.length, 16);
      // Spot-check the corners.
      expect(cells.contains((gx: 2, gy: 2)), isTrue);
      expect(cells.contains((gx: 5, gy: 5)), isTrue);
      expect(cells.contains((gx: 5, gy: 2)), isTrue);
      expect(cells.contains((gx: 2, gy: 5)), isTrue);
      // Outside the square should not appear.
      expect(cells.contains((gx: 6, gy: 2)), isFalse);
      expect(cells.contains((gx: 1, gy: 2)), isFalse);
    });

    test('2×1 bench covers two cells along X', () {
      final bench = const PlantSpecies(
        id: 'bench',
        displayName: 'Bench',
        tier: QualityTier.uncommon,
        cellWidth: 2,
        cellDepth: 1,
      );
      final cells = cellsCovered(0, 0, bench).toList();
      expect(cells.toSet(), {(gx: 0, gy: 0), (gx: 1, gy: 0)});
    });
  });

  test('PlantSpecies asserts non-zero footprint', () {
    expect(
      () => PlantSpecies(
        id: 'bad',
        displayName: 'Bad',
        tier: QualityTier.common,
        cellWidth: 0,
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  group('footprintIsInBounds', () {
    test('1×1 species fits inside a 6×6 grid at every interior cell', () {
      expect(
        footprintIsInBounds(0, 0, _oneByOne, rows: 6, cols: 6),
        isTrue,
      );
      expect(
        footprintIsInBounds(5, 5, _oneByOne, rows: 6, cols: 6),
        isTrue,
      );
    });

    test('rejects negative anchor', () {
      expect(
        footprintIsInBounds(-1, 0, _oneByOne, rows: 6, cols: 6),
        isFalse,
      );
    });

    test('4×4 tree at anchor (3,3) overflows a 6×6 grid', () {
      expect(
        footprintIsInBounds(3, 3, _fourByFour, rows: 6, cols: 6),
        isFalse,
      );
      // Max valid anchor is (2, 2): covers (2..5, 2..5).
      expect(
        footprintIsInBounds(2, 2, _fourByFour, rows: 6, cols: 6),
        isTrue,
      );
    });

    test('2×1 bench fits when anchor + width ≤ cols', () {
      expect(
        footprintIsInBounds(4, 0, _twoByOne, rows: 6, cols: 6),
        isTrue,
      );
      expect(
        footprintIsInBounds(5, 0, _twoByOne, rows: 6, cols: 6),
        isFalse,
      );
    });
  });

  group('footprintIsFree', () {
    test('candidate cell shared with a 1×1 placement is blocked', () {
      final placed = [_placement(id: 'one_a', x: 2, y: 2)];
      expect(
        footprintIsFree(2, 2, _oneByOne, placed, _resolver),
        isFalse,
      );
      expect(
        footprintIsFree(2, 3, _oneByOne, placed, _resolver),
        isTrue,
      );
    });

    test('4×4 tree blocks every cell in its footprint', () {
      final placed = [_placement(id: 'tree_a', x: 0, y: 0)];
      // 1×1 candidate inside the tree footprint is blocked.
      expect(
        footprintIsFree(2, 2, _oneByOne, placed, _resolver),
        isFalse,
      );
      // 1×1 candidate just past the tree's far edge is free.
      expect(
        footprintIsFree(4, 0, _oneByOne, placed, _resolver),
        isTrue,
      );
    });

    test('overlapping candidate footprint is blocked', () {
      final placed = [_placement(id: 'bench_a', x: 1, y: 1)];
      // 2×1 bench at (2,1) overlaps the placed bench's cell (2,1).
      expect(
        footprintIsFree(2, 1, _twoByOne, placed, _resolver),
        isFalse,
      );
      // Same bench shifted down by one row is free.
      expect(
        footprintIsFree(2, 2, _twoByOne, placed, _resolver),
        isTrue,
      );
    });

    test('ignoreId lets a placement move to its own cells', () {
      final placed = [_placement(id: 'one_a', x: 2, y: 2)];
      expect(
        footprintIsFree(2, 2, _oneByOne, placed, _resolver,
            ignoreId: 'one_a'),
        isTrue,
      );
    });

    test('unknown species treated as 1×1 (defensive default)', () {
      final placed = [_placement(id: 'mystery', x: 2, y: 2)];
      PlantSpecies? noneResolver(Placement p) => null;
      // Candidate landing on the same anchor is blocked.
      expect(
        footprintIsFree(2, 2, _oneByOne, placed, noneResolver),
        isFalse,
      );
      // Adjacent cell is free.
      expect(
        footprintIsFree(3, 2, _oneByOne, placed, noneResolver),
        isTrue,
      );
    });
  });
}
