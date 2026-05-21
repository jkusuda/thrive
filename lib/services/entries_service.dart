import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/entry.dart';

class EntriesService {
  EntriesService(this._client);
  final SupabaseClient _client;

  static const _table = 'entries';
  static const _submitFunction = 'submit-entry';

  /// Submit a new entry via the Edge Function. Scoring and seed accounting
  /// happen server-side; the returned Entry carries the authoritative values.
  Future<Entry> submit(String text) async {
    final res = await _client.functions.invoke(
      _submitFunction,
      body: {'text': text},
    );
    final data = res.data;
    if (data is! Map || data['entry'] is! Map) {
      throw StateError('submit-entry returned unexpected payload: $data');
    }
    return Entry.fromJson(Map<String, dynamic>.from(data['entry'] as Map));
  }

  Future<List<Entry>> fetchPage(
    String userId, {
    int limit = 100,
    DateTime? before,
  }) async {
    var q = _client
        .from(_table)
        .select()
        .eq('user_id', userId);
    if (before != null) {
      q = q.lt('created_at', before.toIso8601String());
    }
    final rows = await q.order('created_at', ascending: false).limit(limit);
    return [for (final r in rows) Entry.fromJson(r)];
  }
}
