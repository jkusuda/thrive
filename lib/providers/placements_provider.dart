import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../core/plants/plant_species.dart';
import '../models/placement.dart';
import '../services/placements_service.dart';

/// Resolves a placement's render species. The catalog lookup needs the
/// placement's entry, so this is supplied by callers (which have access to
/// `EntriesProvider`) rather than wired as state on the provider. Returns
/// null for placements whose entry hasn't been hydrated yet or whose entry
/// references an unknown species — the footprint check then treats that
/// placement as a single anchor cell (defensive default).
typedef SpeciesResolver = PlantSpecies? Function(Placement placement);

/// True when every cell in the candidate footprint (`anchorX`, `anchorY`,
/// [species]) is free of any existing placement's footprint in [placements],
/// **excluding** a placement with id [ignoreId] (so a move-to-itself
/// doesn't false-positive on overlap). Top-level so it's testable without
/// constructing a full `PlacementsProvider`.
bool footprintIsFree(
  int anchorX,
  int anchorY,
  PlantSpecies species,
  Iterable<Placement> placements,
  SpeciesResolver speciesOf, {
  String? ignoreId,
}) {
  final candidate = cellsCovered(anchorX, anchorY, species).toSet();
  for (final p in placements) {
    if (p.id == ignoreId) continue;
    final s = speciesOf(p);
    final w = s?.cellWidth ?? 1;
    final d = s?.cellDepth ?? 1;
    for (int dx = 0; dx < w; dx++) {
      for (int dy = 0; dy < d; dy++) {
        if (candidate.contains((gx: p.gridX + dx, gy: p.gridY + dy))) {
          return false;
        }
      }
    }
  }
  return true;
}

/// True when the candidate footprint fits within a [rows] × [cols] grid.
bool footprintIsInBounds(
  int anchorX,
  int anchorY,
  PlantSpecies species, {
  required int rows,
  required int cols,
}) {
  if (anchorX < 0 || anchorY < 0) return false;
  if (anchorX + species.cellWidth > cols) return false;
  if (anchorY + species.cellDepth > rows) return false;
  return true;
}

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

  /// Returns the placement whose footprint covers cell (`x`, `y`), or null.
  /// If [speciesOf] returns null for a placement, that placement is treated
  /// as a 1×1 anchor (safe default while entries hydrate).
  Placement? placementForCell(int x, int y, SpeciesResolver speciesOf) {
    for (final p in _all) {
      final s = speciesOf(p);
      final w = s?.cellWidth ?? 1;
      final d = s?.cellDepth ?? 1;
      if (x >= p.gridX && x < p.gridX + w &&
          y >= p.gridY && y < p.gridY + d) {
        return p;
      }
    }
    return null;
  }

  bool isCellOccupied(int x, int y, SpeciesResolver speciesOf) =>
      placementForCell(x, y, speciesOf) != null;

  /// Instance-method wrapper around [footprintIsFree] reading the current
  /// placement list. Kept so call sites read naturally
  /// (`placements.isFootprintFree(...)`) without threading `_all` around.
  bool isFootprintFree(
    int anchorX,
    int anchorY,
    PlantSpecies species,
    SpeciesResolver speciesOf, {
    String? ignoreId,
  }) =>
      footprintIsFree(anchorX, anchorY, species, _all, speciesOf,
          ignoreId: ignoreId);

  /// Instance-method wrapper around [footprintIsInBounds].
  bool isFootprintInBounds(
    int anchorX,
    int anchorY,
    PlantSpecies species, {
    required int rows,
    required int cols,
  }) =>
      footprintIsInBounds(anchorX, anchorY, species,
          rows: rows, cols: cols);

  Future<void> place({
    required String entryId,
    required int gridX,
    required int gridY,
    required PlantSpecies species,
    required SpeciesResolver speciesOf,
  }) async {
    final userId = _auth.user?.id;
    if (userId == null) return;
    if (!isFootprintFree(gridX, gridY, species, speciesOf)) return;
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
    required PlantSpecies species,
    required SpeciesResolver speciesOf,
  }) async {
    if (!isFootprintFree(gridX, gridY, species, speciesOf, ignoreId: id)) {
      return;
    }
    final index = _all.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final previous = _all[index];
    // Optimistic update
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
      // Rollback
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
