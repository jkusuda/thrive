import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/models/decoration_item.dart';

void main() {
  test('fromJson — inventory row (placement coords null)', () {
    final item = DecorationItem.fromJson({
      'id': '11111111-1111-1111-1111-111111111111',
      'user_id': '22222222-2222-2222-2222-222222222222',
      'species_id': 'decor_stump',
      'acquired_at': '2026-05-20T10:00:00Z',
      'grid_x': null,
      'grid_y': null,
      'placed_at': null,
    });
    expect(item.isPlaced, isFalse);
    expect(item.speciesId, 'decor_stump');
    expect(item.gridX, isNull);
  });

  test('fromJson — placed row', () {
    final item = DecorationItem.fromJson({
      'id': 'abc',
      'user_id': 'u',
      'species_id': 'decor_rock_large',
      'acquired_at': '2026-05-20T10:00:00Z',
      'grid_x': 2,
      'grid_y': 3,
      'placed_at': '2026-05-21T12:00:00Z',
    });
    expect(item.isPlaced, isTrue);
    expect(item.gridX, 2);
    expect(item.gridY, 3);
  });

  test('copyWith places an inventory row', () {
    final inv = DecorationItem(
      id: 'x',
      userId: 'u',
      speciesId: 'decor_stump',
      acquiredAt: DateTime.utc(2026),
      gridX: null,
      gridY: null,
      placedAt: null,
    );
    final placed =
        inv.copyWith(gridX: 1, gridY: 2, placedAt: DateTime.utc(2026, 5, 22));
    expect(placed.isPlaced, isTrue);
    expect(placed.gridX, 1);
  });

  test('copyWith clearPlacement returns to inventory', () {
    final placed = DecorationItem(
      id: 'x',
      userId: 'u',
      speciesId: 'decor_stump',
      acquiredAt: DateTime.utc(2026),
      gridX: 1,
      gridY: 2,
      placedAt: DateTime.utc(2026, 5, 22),
    );
    final inv = placed.copyWith(clearPlacement: true);
    expect(inv.isPlaced, isFalse);
    expect(inv.gridX, isNull);
    expect(inv.placedAt, isNull);
  });

  test('rotation — defaults to 0, round-trips through fromJson', () {
    final noRot = DecorationItem.fromJson({
      'id': 'a',
      'user_id': 'u',
      'species_id': 'decor_stump',
      'acquired_at': '2026-05-20T10:00:00Z',
      'grid_x': null,
      'grid_y': null,
      'placed_at': null,
    });
    expect(noRot.rotation, 0);

    final rotated = DecorationItem.fromJson({
      'id': 'b',
      'user_id': 'u',
      'species_id': 'decor_fallen_mossy_log',
      'acquired_at': '2026-05-20T10:00:00Z',
      'grid_x': 0,
      'grid_y': 2,
      'placed_at': '2026-05-21T12:00:00Z',
      'rotation': 3,
    });
    expect(rotated.rotation, 3);
  });

  test('copyWith updates rotation and preserves it across clearPlacement', () {
    final placed = DecorationItem(
      id: 'x',
      userId: 'u',
      speciesId: 'decor_fallen_mossy_log',
      acquiredAt: DateTime.utc(2026),
      gridX: 1,
      gridY: 2,
      placedAt: DateTime.utc(2026, 5, 22),
    );
    expect(placed.copyWith(rotation: 1).rotation, 1);
    // Returning to inventory keeps the chosen rotation.
    final inv = placed.copyWith(rotation: 2, clearPlacement: true);
    expect(inv.isPlaced, isFalse);
    expect(inv.rotation, 2);
  });
}
