import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/decoration_item.dart';

class DecorationsService {
  DecorationsService(this._client);
  final SupabaseClient _client;

  static const _table = 'user_decorations';

  Future<List<DecorationItem>> fetchAll(String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('acquired_at', ascending: true);
    return [for (final r in rows) DecorationItem.fromJson(r)];
  }

  /// Atomic buy: deducts [priceSeeds] from the user's balance and inserts a
  /// new owned decoration in inventory state (grid coords null). The RPC
  /// raises if the balance is insufficient.
  Future<DecorationItem> buy({
    required String speciesId,
    required int priceSeeds,
  }) async {
    final row = await _client.rpc(
      'buy_decoration',
      params: {
        'p_species_id': speciesId,
        'p_price_seeds': priceSeeds,
      },
    );
    return DecorationItem.fromJson(row as Map<String, dynamic>);
  }

  /// Place an inventory item on the grid. Sets all three placement columns
  /// atomically (the table's CHECK enforces all-or-nothing).
  Future<DecorationItem> place({
    required String id,
    required int gridX,
    required int gridY,
    required DateTime now,
  }) async {
    final row = await _client
        .from(_table)
        .update({
          'grid_x': gridX,
          'grid_y': gridY,
          'placed_at': now.toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();
    return DecorationItem.fromJson(row);
  }

  Future<DecorationItem> move({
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
    return DecorationItem.fromJson(row);
  }

  Future<DecorationItem> rotate({
    required String id,
    required int rotation,
  }) async {
    final row = await _client
        .from(_table)
        .update({'rotation': rotation})
        .eq('id', id)
        .select()
        .single();
    return DecorationItem.fromJson(row);
  }

  /// Return a placed decoration to inventory. Clears all three placement
  /// columns at once so the consistency CHECK stays satisfied.
  Future<DecorationItem> unearth(String id) async {
    final row = await _client
        .from(_table)
        .update({
          'grid_x': null,
          'grid_y': null,
          'placed_at': null,
        })
        .eq('id', id)
        .select()
        .single();
    return DecorationItem.fromJson(row);
  }

  Future<void> destroy(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }
}
