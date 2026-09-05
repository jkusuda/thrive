import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thrive/core/decorations/decoration_credits.dart';
import 'package:thrive/core/decorations/decoration_species.dart';

void main() {
  test('catalog is non-empty', () {
    expect(kDecorationSpecies.isNotEmpty, isTrue);
  });

  test('ids are unique, lowercase, [a-z0-9_], and prefixed `decor_`', () {
    final ids = kDecorationSpecies.keys.toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate ids');
    final re = RegExp(r'^decor_[a-z0-9_]+$');
    for (final id in ids) {
      expect(re.hasMatch(id), isTrue, reason: 'bad id: $id');
    }
  });

  test('decorationSpeciesById round-trips and rejects unknown', () {
    for (final d in kDecorationSpecies.values) {
      expect(decorationSpeciesById(d.id)?.id, d.id);
    }
    expect(decorationSpeciesById(null), isNull);
    expect(decorationSpeciesById('does_not_exist'), isNull);
  });

  test('every modelPath references an existing asset', () {
    for (final d in kDecorationSpecies.values) {
      final file = File(d.modelPath);
      expect(
        file.existsSync(),
        isTrue,
        reason:
            'missing asset for ${d.id} → ${d.modelPath} (cwd ${Directory.current.path})',
      );
    }
  });

  test('every creditId resolves to a known artist', () {
    for (final d in kDecorationSpecies.values) {
      if (d.creditId != null) {
        expect(decorationCreditName(d.creditId), isNotNull, reason: d.id);
        expect(d.creditName, isNotNull, reason: d.id);
      }
    }
  });

  test('footprints and prices are sane', () {
    for (final d in kDecorationSpecies.values) {
      expect(d.cellWidth, greaterThanOrEqualTo(1), reason: '${d.id} cellWidth');
      expect(d.cellDepth, greaterThanOrEqualTo(1), reason: '${d.id} cellDepth');
      // Cap at the grid size — nothing wider than the whole garden.
      expect(d.cellWidth, lessThanOrEqualTo(6), reason: '${d.id} cellWidth');
      expect(d.cellDepth, lessThanOrEqualTo(6), reason: '${d.id} cellDepth');
      expect(d.priceSeeds, greaterThanOrEqualTo(0),
          reason: '${d.id} priceSeeds');
      expect(d.displayScale, greaterThan(0), reason: '${d.id} displayScale');
    }
  });
}
