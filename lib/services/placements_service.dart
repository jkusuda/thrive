import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/placement.dart';

class PlacementsService {
  PlacementsService(this._client);
  final SupabaseClient _client;

  static const _table = 'garden_placements';

  Future<List<Placement>> fetchAll(String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('placed_at', ascending: true);
    return [for (final r in rows) Placement.fromJson(r)];
  }

  Future<Placement> insert({
    required String userId,
    required String entryId,
    required int gridX,
    required int gridY,
  }) async {
    final row = await _client
        .from(_table)
        .insert(Placement.insertJson(
          userId: userId,
          entryId: entryId,
          gridX: gridX,
          gridY: gridY,
        ))
        .select()
        .single();
    return Placement.fromJson(row);
  }

  Future<Placement> move({
    required String id,
    required int gridX,
    required int gridY,
  }) async {
    final row = await _client
        .from(_table)
        .update({'grid_x': gridX, 'grid_y': gridY})
        .eq('id', id)
        .select()
        .single();
    return Placement.fromJson(row);
  }

  Future<Placement> rotate({
    required String id,
    required int rotation,
  }) async {
    final row = await _client
        .from(_table)
        .update({'rotation': rotation})
        .eq('id', id)
        .select()
        .single();
    return Placement.fromJson(row);
  }

  Future<void> remove(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }

  Future<Placement> expressGratitude({
    required String id,
    required int newBoostHours,
    required DateTime now,
  }) async {
    final row = await _client
        .from(_table)
        .update({
          'growth_boost_hours': newBoostHours,
          'last_gratitude_at': now.toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();
    return Placement.fromJson(row);
  }
}
