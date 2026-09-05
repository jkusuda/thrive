import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/services/profile_service.dart';

void main() {
  group('ProfileSnapshot.fromJson', () {
    test('parses full payload including checkin fields', () {
      final snap = ProfileSnapshot.fromJson({
        'id': 'user-1',
        'seed_balance': 123,
        'last_checkin_at': '2026-05-23T14:00:00.000Z',
        'checkin_streak': 4,
      });
      expect(snap.id, 'user-1');
      expect(snap.seedBalance, 123);
      expect(snap.lastCheckinAt, DateTime.parse('2026-05-23T14:00:00.000Z'));
      expect(snap.checkinStreak, 4);
    });

    test('falls back when checkin fields are missing', () {
      final snap = ProfileSnapshot.fromJson({
        'id': 'user-1',
        'seed_balance': 50,
      });
      expect(snap.lastCheckinAt, isNull);
      expect(snap.checkinStreak, 0);
    });

    test('treats empty last_checkin_at string as null', () {
      final snap = ProfileSnapshot.fromJson({
        'id': 'user-1',
        'seed_balance': 0,
        'last_checkin_at': '',
        'checkin_streak': 0,
      });
      expect(snap.lastCheckinAt, isNull);
    });
  });

  group('ProfileSnapshot.copyWith', () {
    test('overrides only the requested fields', () {
      const base = ProfileSnapshot(
        id: 'u',
        seedBalance: 10,
        checkinStreak: 2,
      );
      final updated = base.copyWith(seedBalance: 35, checkinStreak: 3);
      expect(updated.id, 'u');
      expect(updated.seedBalance, 35);
      expect(updated.checkinStreak, 3);
      expect(updated.lastCheckinAt, isNull);
    });
  });

  group('CheckinResult.fromJson', () {
    test('parses the edge function payload', () {
      final r = CheckinResult.fromJson({
        'seeds_awarded': 25,
        'streak': 1,
        'last_checkin_at': '2026-05-23T14:00:00.000Z',
        'next_claim_at': '2026-05-24T00:00:00.000Z',
        'balance': 200,
      });
      expect(r.seedsAwarded, 25);
      expect(r.streak, 1);
      expect(r.balance, 200);
      expect(r.nextClaimAt.toUtc().hour, 0);
    });
  });
}
