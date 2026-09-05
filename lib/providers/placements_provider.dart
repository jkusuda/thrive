import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../core/garden_footprint.dart';
import '../core/plants/plant_species.dart';
import '../models/placement.dart';
import '../services/placements_service.dart';

/// Resolves a plant placement's species. Callers (which have access to
/// `EntriesProvider`) supply this so the provider doesn't reach into the
/// entries graph itself. Returns null while the entry hasn't hydrated or
/// for unknown ids — the footprint check then treats that placement as
/// a single anchor cell (defensive default).
typedef SpeciesResolver = PlantSpecies? Function(Placement placement);

class PlacementsProvider extends ChangeNotifier {
  PlacementsProvider(this._auth) {
    _auth.addListener(_onAuthChanged);
    _hydrate();
  }

  final AuthProvider _auth;
  final PlacementsService _service =
      PlacementsService(Supabase.instance.client);

  List<Placement> _all = const [];
  Object? _lastError;

  List<Placement> get placements => _all;
  Object? get lastError => _lastError;

  Set<String> get placedEntryIds =>
      {for (final p in _all) p.sourceEntryId};

  /// Project each placement to its grid footprint for collision checks.
  /// Unknown species (entry not yet hydrated) fall back to 1×1.
  Iterable<OccupiedFootprint> occupiedFootprints(SpeciesResolver speciesOf) =>
      _all.map((p) {
        final s = speciesOf(p);
        return OccupiedFootprint(
          id: p.id,
          gridX: p.gridX,
          gridY: p.gridY,
          cellWidth: s?.cellWidth ?? 1,
          cellDepth: s?.cellDepth ?? 1,
          rotation: p.rotation,
        );
      });

  /// Returns the placement whose footprint covers cell (`x`, `y`), or null.
  Placement? placementForCell(int x, int y, SpeciesResolver speciesOf) {
    for (final p in _all) {
      final s = speciesOf(p);
      final (:w, :d) =
          rotatedDims(s?.cellWidth ?? 1, s?.cellDepth ?? 1, p.rotation);
      if (x >= p.gridX && x < p.gridX + w &&
          y >= p.gridY && y < p.gridY + d) {
        return p;
      }
    }
    return null;
  }

  Future<void> place({
    required String entryId,
    required int gridX,
    required int gridY,
  }) async {
    final userId = _auth.user?.id;
    if (userId == null) return;
    if (placedEntryIds.contains(entryId)) return;
    try {
      final placement = await _service.insert(
        userId: userId,
        entryId: entryId,
        gridX: gridX,
        gridY: gridY,
      );
      _all = [..._all, placement];
      notifyListeners();
    } catch (e) {
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> move({
    required String id,
    required int gridX,
    required int gridY,
  }) async {
    final index = _all.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final previous = _all[index];
    _all = [..._all]
      ..[index] = previous.copyWith(gridX: gridX, gridY: gridY);
    notifyListeners();
    try {
      final updated =
          await _service.move(id: id, gridX: gridX, gridY: gridY);
      final i = _all.indexWhere((p) => p.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((p) => p.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = previous;
      }
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> rotate({
    required String id,
    required int rotation,
  }) async {
    final index = _all.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final previous = _all[index];
    _all = [..._all]..[index] = previous.copyWith(rotation: rotation);
    notifyListeners();
    try {
      final updated = await _service.rotate(id: id, rotation: rotation);
      final i = _all.indexWhere((p) => p.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((p) => p.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = previous;
      }
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> remove(String id) async {
    final index = _all.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final previous = _all[index];
    _all = [..._all]..removeAt(index);
    notifyListeners();
    try {
      await _service.remove(id);
    } catch (e) {
      _all = [..._all, previous];
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> expressGratitude(String id) async {
    final index = _all.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final current = _all[index];
    final now = DateTime.now();
    if (!current.canExpressGratitude(now)) return;
    final newBoost = current.growthBoostHours + 12;
    try {
      final updated = await _service.expressGratitude(
        id: id,
        newBoostHours: newBoost,
        now: now,
      );
      final i = _all.indexWhere((p) => p.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      _lastError = e;
      notifyListeners();
      rethrow;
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
