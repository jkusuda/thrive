import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/scoring/scorer.dart';
import '../models/entry.dart';

class EntriesService {
  EntriesService(this._client);
  final SupabaseClient _client;

  static const _table = 'entries';

  Future<Entry> insert({
    required String userId,
    required String text,
    required ScoreResult score,
  }) async {
    final row = await _client
        .from(_table)
        .insert(Entry.insertJson(userId: userId, text: text, score: score))
        .select()
        .single();
    return Entry.fromJson(row);
  }

  /// Most-recent entry texts for novelty scoring (newest first).
  Future<List<String>> fetchRecentTexts(String userId, {int limit = 30}) async {
    final rows = await _client
        .from(_table)
        .select('text')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return [for (final r in rows) r['text'] as String];
  }

  Future<List<Entry>> fetchAll(String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return [for (final r in rows) Entry.fromJson(r)];
  }
}
