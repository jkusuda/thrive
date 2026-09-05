import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../services/profile_service.dart';

/// Source of truth for the user's seed balance, daily check-in state, and
/// streak. The backend is authoritative; local mutations (optimistic balance
/// bump after an entry submit, claim response after a check-in) are reconciled
/// via [refresh].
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

  DateTime? get lastCheckinAt => _profile?.lastCheckinAt;
  int get checkinStreak => _profile?.checkinStreak ?? 0;

  /// True if the most recent check-in falls on today's UTC calendar day. Drives
  /// the cooldown phase of the daily-checkin button.
  bool get hasClaimedToday {
    final last = _profile?.lastCheckinAt;
    if (last == null) return false;
    final lastUtc = last.toUtc();
    final nowUtc = DateTime.now().toUtc();
    return lastUtc.year == nowUtc.year &&
        lastUtc.month == nowUtc.month &&
        lastUtc.day == nowUtc.day;
  }

  /// Wall-clock UTC midnight that opens the next claim window. Null when the
  /// user is currently eligible to claim.
  DateTime? get nextClaimAt {
    if (!hasClaimedToday) return null;
    final nowUtc = DateTime.now().toUtc();
    return DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day + 1);
  }

  void applySeedDelta(int delta) {
    final current = _profile;
    if (current == null) return;
    _profile = current.copyWith(seedBalance: current.seedBalance + delta);
    notifyListeners();
  }

  /// Claim today's check-in. Returns the result so callers can drive the
  /// awarded-amount animation. Rethrows [AlreadyClaimedException] so the UI
  /// can jump straight into cooldown.
  Future<CheckinResult> claimDailyCheckin() async {
    final result = await _service.claimDailyCheckin();
    final current = _profile;
    if (current != null) {
      _profile = current.copyWith(
        seedBalance: result.balance,
        lastCheckinAt: result.lastCheckinAt,
        checkinStreak: result.streak,
      );
      notifyListeners();
    } else {
      await _hydrate();
    }
    return result;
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
