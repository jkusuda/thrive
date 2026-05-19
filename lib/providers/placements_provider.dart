import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../models/placement.dart';
import '../services/placements_service.dart';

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

  Placement? placementForCell(int x, int y) {
    for (final p in _all) {
      if (p.gridX == x && p.gridY == y) return p;
    }
    return null;
  }

  bool isCellOccupied(int x, int y) => placementForCell(x, y) != null;

  Future<void> place({
    required String entryId,
    required int gridX,
    required int gridY,
  }) async {
    final userId = _auth.user?.id;
    if (userId == null) return;
    if (isCellOccupied(gridX, gridY)) return;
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
    if (isCellOccupied(gridX, gridY)) return;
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
