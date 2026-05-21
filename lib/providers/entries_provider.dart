import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../models/entry.dart';
import '../services/entries_service.dart';
import 'profile_provider.dart';

class EntriesProvider extends ChangeNotifier {
  EntriesProvider(this._auth, this._profile) {
    _auth.addListener(_onAuthChanged);
    _hydrate();
  }

  final AuthProvider _auth;
  final ProfileProvider _profile;
  final EntriesService _service = EntriesService(Supabase.instance.client);

  static const _pageSize = 100;

  List<Entry> _all = const [];
  bool _isSubmitting = false;
  Object? _lastError;

  List<Entry> get entries => _all;
  bool get isSubmitting => _isSubmitting;
  Object? get lastError => _lastError;

  Future<Entry?> submit(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return null;
    if (_auth.user == null) return null;

    _isSubmitting = true;
    _lastError = null;
    notifyListeners();

    try {
      final entry = await _service.submit(text);
      _all = [entry, ..._all];
      _profile.applySeedDelta(entry.seedsAwarded);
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
      _all = await _service.fetchPage(userId, limit: _pageSize);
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
