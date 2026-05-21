import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../services/profile_service.dart';

/// Source of truth for the user's seed balance. The backend is authoritative;
/// the local value is bumped optimistically after [EntriesProvider] submits an
/// entry and re-synced via [refresh] when needed.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._auth) {
    _auth.addListener(_onAuthChanged);
    _hydrate();
  }

  final AuthProvider _auth;
  final ProfileService _service = ProfileService(Supabase.instance.client);

  ProfileSnapshot? _profile;
  Object? _lastError;

  int get seedBalance => _profile?.seedBalance ?? 0;
  ProfileSnapshot? get profile => _profile;
  Object? get lastError => _lastError;

  /// Apply a locally-known seed delta (e.g. just earned from a submission).
  /// Avoids a round-trip; [refresh] reconciles with the server when called.
  void applySeedDelta(int delta) {
    final current = _profile;
    if (current == null) return;
    _profile = ProfileSnapshot(
      id: current.id,
      seedBalance: current.seedBalance + delta,
    );
    notifyListeners();
  }

  Future<void> refresh() => _hydrate();

  Future<void> _hydrate() async {
    final userId = _auth.user?.id;
    if (userId == null) {
      if (_profile != null) {
        _profile = null;
        notifyListeners();
      }
      return;
    }
    try {
      _profile = await _service.fetch(userId);
      _lastError = null;
    } catch (e) {
      _lastError = e;
    }
    notifyListeners();
  }

  void _onAuthChanged() {
    if (_auth.user == null) {
      if (_profile != null) {
        _profile = null;
        notifyListeners();
      }
    } else if (_profile == null) {
      _hydrate();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
