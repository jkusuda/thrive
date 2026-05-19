import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../core/scoring/scorer.dart';
import '../models/entry.dart';
import '../services/entries_service.dart';

class EntriesProvider extends ChangeNotifier {
  EntriesProvider(this._auth) {
    _auth.addListener(_onAuthChanged);
    _hydrate();
  }

  final AuthProvider _auth;
  final EntriesService _service = EntriesService(Supabase.instance.client);

  static const _recentLimit = 30;

  List<Entry> _all = const [];
  bool _isSubmitting = false;
  Object? _lastError;

  List<Entry> get entries => _all;
  bool get isSubmitting => _isSubmitting;
  Object? get lastError => _lastError;

  /// Sum of seeds_awarded across all loaded entries.
  /// (Profiles.coin_balance not yet wired — this is the live total for now.)
  int get totalSeeds =>
      _all.fold<int>(0, (sum, e) => sum + e.seedsAwarded);

  List<String> get _recentTexts =>
      _all.take(_recentLimit).map((e) => e.text).toList(growable: false);

  Future<Entry?> submit(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return null;
    final userId = _auth.user?.id;
    if (userId == null) return null;

    _isSubmitting = true;
    _lastError = null;
    notifyListeners();

    try {
      final score = scoreEntry(text, _recentTexts);
      final entry = await _service.insert(
        userId: userId,
        text: text,
        score: score,
      );
      _all = [entry, ..._all];
      return entry;
    } catch (e) {
      _lastError = e;
      rethrow;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _hydrate() async {
    final userId = _auth.user?.id;
    if (userId == null) return;
    try {
      _all = await _service.fetchAll(userId);
      notifyListeners();
    } catch (e) {
      _lastError = e;
      notifyListeners();
    }
  }

  void _onAuthChanged() {
    if (_auth.user == null) {
      if (_all.isNotEmpty) {
        _all = const [];
        notifyListeners();
      }
    } else if (_all.isEmpty) {
      _hydrate();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
