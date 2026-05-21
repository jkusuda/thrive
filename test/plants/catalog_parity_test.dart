import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/plants/plant_species.dart';

/// Cheap drift check: parses the TS catalog as text and asserts the id set
/// matches the Dart catalog. If this fails after editing one side, mirror
/// the change to the other.
void main() {
  test('Dart and TS species id sets match', () {
    final tsPath =
        'supabase/functions/_shared/plants/plant_species.ts';
    final tsFile = File(tsPath);
    expect(tsFile.existsSync(), isTrue,
        reason: 'missing TS catalog at $tsPath');
    final tsSource = tsFile.readAsStringSync();

    // The TS catalog has two id sources:
    //   1. placeholderRange(prefix, labelPrefix, tier, count) — bulk
    //      placeholder species, ids reconstructed from (prefix, count).
    //   2. Hand-rolled `{ id: "...", ... }` literals for named species
    //      with authored .glb models.
    final tsIds = <String>{};

    final rangeRe = RegExp(
      r'placeholderRange\(\s*"([a-z_]+)"\s*,\s*"[^"]+"\s*,\s*"[a-z]+"\s*,\s*(\d+)\s*\)',
    );
    for (final m in rangeRe.allMatches(tsSource)) {
      final prefix = m.group(1)!;
      final count = int.parse(m.group(2)!);
      for (var i = 1; i <= count; i++) {
        tsIds.add('${prefix}_${i.toString().padLeft(2, '0')}');
      }
    }

    final literalRe = RegExp(r'\bid:\s*"([a-z0-9_]+)"');
    for (final m in literalRe.allMatches(tsSource)) {
      tsIds.add(m.group(1)!);
    }

    expect(tsIds.isNotEmpty, isTrue,
        reason: 'parsed 0 ids from TS — regex out of date?');
    expect(tsIds, equals(kPlantSpecies.keys.toSet()));
  });
}
