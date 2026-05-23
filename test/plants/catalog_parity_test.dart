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

    final tsIds = <String>{};

    final literalRe = RegExp(r'\bid:\s*"([a-z0-9_]+)"');
    for (final m in literalRe.allMatches(tsSource)) {
      tsIds.add(m.group(1)!);
    }

    expect(tsIds.isNotEmpty, isTrue,
        reason: 'parsed 0 ids from TS — regex out of date?');
    expect(tsIds, equals(kPlantSpecies.keys.toSet()));
  });
}
