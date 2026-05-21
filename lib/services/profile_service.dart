import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileSnapshot {
  final String id;
  final int seedBalance;

  const ProfileSnapshot({required this.id, required this.seedBalance});

  factory ProfileSnapshot.fromJson(Map<String, dynamic> json) =>
      ProfileSnapshot(
        id: json['id'] as String,
        seedBalance: (json['seed_balance'] as num?)?.toInt() ?? 0,
      );
}

class ProfileService {
  ProfileService(this._client);
  final SupabaseClient _client;

  static const _table = 'profiles';

  Future<ProfileSnapshot?> fetch(String userId) async {
    final row = await _client
        .from(_table)
        .select('id, seed_balance')
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return ProfileSnapshot.fromJson(row);
  }
}
