import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/garden_footprint.dart';
import 'package:thrive/models/placement.dart';

void main() {
  group('rotatedDims', () {
    test('even rotations preserve (cellWidth, cellDepth)', () {
      expect(rotatedDims(2, 1, 0), (w: 2, d: 1));
      expect(rotatedDims(2, 1, 2), (w: 2, d: 1));
    });

    test('odd rotations swap cellWidth ↔ cellDepth', () {
      expect(rotatedDims(2, 1, 1), (w: 1, d: 2));
      expect(rotatedDims(2, 1, 3), (w: 1, d: 2));
    });

    test('square footprints are unaffected by rotation', () {
      for (final r in [0, 1, 2, 3]) {
        expect(rotatedDims(4, 4, r), (w: 4, d: 4));
      }
    });
  });

  group('footprintIsFree honors occupant rotation', () {
    test('un-rotated 2×1 occupant blocks along X', () {
      final occupied = [
        OccupiedFootprint(
          id: 'log',
          gridX: 0,
          gridY: 0,
          cellWidth: 2,
          cellDepth: 1,
        ),
      ];
      expect(footprintIsFree(1, 0, 1, 1, occupied), isFalse); // (1,0) taken
      expect(footprintIsFree(0, 1, 1, 1, occupied), isTrue); // (0,1) free
    });

    test('rotation 1 swaps the blocked axis to Y', () {
      final occupied = [
        OccupiedFootprint(
          id: 'log',
          gridX: 0,
          gridY: 0,
          cellWidth: 2,
          cellDepth: 1,
          rotation: 1,
        ),
      ];
      expect(footprintIsFree(1, 0, 1, 1, occupied), isTrue); // X-neighbor free
      expect(footprintIsFree(0, 1, 1, 1, occupied), isFalse); // Y now taken
    });

    test('a rotated candidate must pass its own swapped extent', () {
      // Candidate caller passes already-rotated dims; a vertical 1×2
      // candidate at (0,0) collides with a 1×1 occupant at (0,1).
      final occupied = [
        OccupiedFootprint(
          id: 'pebble',
          gridX: 0,
          gridY: 1,
          cellWidth: 1,
          cellDepth: 1,
        ),
      ];
      final (:w, :d) = rotatedDims(2, 1, 1); // → (1, 2)
      expect(footprintIsFree(0, 0, w, d, occupied), isFalse);
    });
  });

  group('Placement rotation', () {
    test('defaults to 0 and round-trips through fromJson', () {
      final base = Placement.fromJson({
        'id': 'p1',
        'user_id': 'u',
        'source_entry_id': 'e1',
        'grid_x': 1,
        'grid_y': 1,
        'placed_at': '2026-05-21T12:00:00Z',
        'growth_boost_hours': 0,
        'last_gratitude_at': null,
      });
      expect(base.rotation, 0);

      final rotated = Placement.fromJson({
        'id': 'p2',
        'user_id': 'u',
        'source_entry_id': 'e2',
        'grid_x': 1,
        'grid_y': 1,
        'placed_at': '2026-05-21T12:00:00Z',
        'growth_boost_hours': 0,
        'last_gratitude_at': null,
        'rotation': 2,
      });
      expect(rotated.rotation, 2);
    });

    test('copyWith updates rotation without touching other fields', () {
      final p = Placement(
        id: 'p',
        userId: 'u',
        sourceEntryId: 'e',
        gridX: 3,
        gridY: 4,
        placedAt: DateTime.utc(2026, 5, 21),
        growthBoostHours: 12,
        lastGratitudeAt: null,
      );
      final r = p.copyWith(rotation: 3);
      expect(r.rotation, 3);
      expect(r.gridX, 3);
      expect(r.gridY, 4);
      expect(r.growthBoostHours, 12);
    });
  });
}
