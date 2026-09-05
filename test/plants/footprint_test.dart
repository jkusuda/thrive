import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/garden_footprint.dart';
import 'package:thrive/core/plants/plant_species.dart';
import 'package:thrive/core/scoring/tier.dart';

OccupiedFootprint _occ({
  required String id,
  required int x,
  required int y,
  int w = 1,
  int d = 1,
  int rotation = 0,
}) =>
    OccupiedFootprint(
      id: id,
      gridX: x,
      gridY: y,
      cellWidth: w,
      cellDepth: d,
      rotation: rotation,
    );

void main() {
  group('cellsCovered (PlantSpecies wrapper)', () {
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
      expect(cells.contains((gx: 2, gy: 2)), isTrue);
      expect(cells.contains((gx: 5, gy: 5)), isTrue);
      expect(cells.contains((gx: 5, gy: 2)), isTrue);
      expect(cells.contains((gx: 2, gy: 5)), isTrue);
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
    test('1×1 fits at every interior cell of a 6×6 grid', () {
      expect(footprintIsInBounds(0, 0, 1, 1, rows: 6, cols: 6), isTrue);
      expect(footprintIsInBounds(5, 5, 1, 1, rows: 6, cols: 6), isTrue);
    });

    test('rejects negative anchor', () {
      expect(footprintIsInBounds(-1, 0, 1, 1, rows: 6, cols: 6), isFalse);
    });

    test('4×4 at anchor (3,3) overflows a 6×6 grid', () {
      expect(footprintIsInBounds(3, 3, 4, 4, rows: 6, cols: 6), isFalse);
      // Max valid anchor is (2, 2): covers (2..5, 2..5).
      expect(footprintIsInBounds(2, 2, 4, 4, rows: 6, cols: 6), isTrue);
    });

    test('2×1 fits when anchor + width ≤ cols', () {
      expect(footprintIsInBounds(4, 0, 2, 1, rows: 6, cols: 6), isTrue);
      expect(footprintIsInBounds(5, 0, 2, 1, rows: 6, cols: 6), isFalse);
    });
  });

  group('footprintIsFree', () {
    test('candidate cell shared with a 1×1 occupant is blocked', () {
      final occupied = [_occ(id: 'a', x: 2, y: 2)];
      expect(footprintIsFree(2, 2, 1, 1, occupied), isFalse);
      expect(footprintIsFree(2, 3, 1, 1, occupied), isTrue);
    });

    test('4×4 tree blocks every cell in its footprint', () {
      final occupied = [_occ(id: 'tree', x: 0, y: 0, w: 4, d: 4)];
      expect(footprintIsFree(2, 2, 1, 1, occupied), isFalse);
      expect(footprintIsFree(4, 0, 1, 1, occupied), isTrue);
    });

    test('overlapping candidate footprint is blocked', () {
      final occupied = [_occ(id: 'bench', x: 1, y: 1, w: 2, d: 1)];
      expect(footprintIsFree(2, 1, 2, 1, occupied), isFalse);
      expect(footprintIsFree(2, 2, 2, 1, occupied), isTrue);
    });

    test('ignoreId lets a placement move to its own cells', () {
      final occupied = [_occ(id: 'a', x: 2, y: 2)];
      expect(
        footprintIsFree(2, 2, 1, 1, occupied, ignoreId: 'a'),
        isTrue,
      );
    });

    test('rotated 2×1 occupant blocks the swapped (vertical) extent', () {
      // A 2×1 occupant authored along X, rotated 90° (rotation 1), now
      // spans cells (0,0)–(0,1) along Y instead of (0,0)–(1,0) along X.
      final occupied = [_occ(id: 'log', x: 0, y: 0, w: 2, d: 1, rotation: 1)];
      // Down the Y axis is now blocked.
      expect(footprintIsFree(0, 1, 1, 1, occupied), isFalse);
      // The original X-neighbor is now free.
      expect(footprintIsFree(1, 0, 1, 1, occupied), isTrue);
    });

    test('plants and decorations collide via merged occupied list', () {
      // Simulates the screen-layer merge: one plant + one decoration.
      final merged = [
        _occ(id: 'plant_a', x: 0, y: 0, w: 1, d: 1),
        _occ(id: 'decor_b', x: 1, y: 1, w: 2, d: 2),
      ];
      expect(footprintIsFree(0, 0, 1, 1, merged), isFalse);
      expect(footprintIsFree(2, 2, 1, 1, merged), isFalse);
      expect(footprintIsFree(3, 3, 1, 1, merged), isTrue);
    });
  });
}
