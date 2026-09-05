import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileSnapshot {
  final String id;
  final int seedBalance;
  final DateTime? lastCheckinAt;
  final int checkinStreak;

  const ProfileSnapshot({
    required this.id,
    required this.seedBalance,
    this.lastCheckinAt,
    this.checkinStreak = 0,
  });

  factory ProfileSnapshot.fromJson(Map<String, dynamic> json) =>
      ProfileSnapshot(
        id: json['id'] as String,
        seedBalance: (json['seed_balance'] as num?)?.toInt() ?? 0,
        lastCheckinAt: _parseDate(json['last_checkin_at']),
        checkinStreak: (json['checkin_streak'] as num?)?.toInt() ?? 0,
      );

  ProfileSnapshot copyWith({
    int? seedBalance,
    DateTime? lastCheckinAt,
    int? checkinStreak,
  }) =>
      ProfileSnapshot(
        id: id,
        seedBalance: seedBalance ?? this.seedBalance,
        lastCheckinAt: lastCheckinAt ?? this.lastCheckinAt,
        checkinStreak: checkinStreak ?? this.checkinStreak,
      );
}

/// Result of a successful claim. Returned by the `daily-checkin` edge function;
/// the client mirrors it into [ProfileSnapshot] and surfaces [nextClaimAt] to
/// the cooldown UI.
class CheckinResult {
  final int seedsAwarded;
  final int streak;
  final DateTime lastCheckinAt;
  final DateTime nextClaimAt;
  final int balance;

  const CheckinResult({
    required this.seedsAwarded,
    required this.streak,
    required this.lastCheckinAt,
    required this.nextClaimAt,
    required this.balance,
  });

  factory CheckinResult.fromJson(Map<String, dynamic> json) => CheckinResult(
        seedsAwarded: (json['seeds_awarded'] as num).toInt(),
        streak: (json['streak'] as num).toInt(),
        lastCheckinAt: DateTime.parse(json['last_checkin_at'] as String),
        nextClaimAt: DateTime.parse(json['next_claim_at'] as String),
        balance: (json['balance'] as num).toInt(),
      );
}

/// Thrown when the user already claimed today. Carries the time at which the
/// next claim becomes available so the UI can drop directly into cooldown.
class AlreadyClaimedException implements Exception {
  final DateTime nextClaimAt;
  const AlreadyClaimedException(this.nextClaimAt);
  @override
  String toString() => 'AlreadyClaimedException(nextClaimAt: $nextClaimAt)';
}

class ProfileService {
  ProfileService(this._client);
  final SupabaseClient _client;

  static const _table = 'profiles';
  static const _checkinFunction = 'daily-checkin';

  Future<ProfileSnapshot?> fetch(String userId) async {
    final row = await _client
        .from(_table)
        .select('id, seed_balance, last_checkin_at, checkin_streak')
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return ProfileSnapshot.fromJson(row);
  }

  /// Claim today's check-in. Throws [AlreadyClaimedException] on 409; rethrows
  /// other failures so the provider can surface them.
  Future<CheckinResult> claimDailyCheckin() async {
    try {
      final res = await _client.functions.invoke(_checkinFunction);
      final data = res.data;
      if (data is Map && data['checkin'] is Map) {
        return CheckinResult.fromJson(
          Map<String, dynamic>.from(data['checkin'] as Map),
        );
      }
      throw StateError('daily-checkin returned unexpected payload: $data');
    } on FunctionException catch (e) {
      final details = e.details;
      if (e.status == 409 &&
          details is Map &&
          details['error'] == 'already_claimed') {
        final next = DateTime.parse(details['next_claim_at'] as String);
        throw AlreadyClaimedException(next);
      }
      rethrow;
    }
  }
}

DateTime? _parseDate(Object? value) {
  if (value is String && value.isNotEmpty) return DateTime.parse(value);
  return null;
}
