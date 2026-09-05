import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_provider.dart';
import '../core/decorations/decoration_species.dart';
import '../core/garden_footprint.dart';
import '../models/decoration_item.dart';
import '../services/decorations_service.dart';
import 'profile_provider.dart';

/// Source of truth for the user's owned decorations — both unplaced
/// (inventory) and placed on the garden grid. Each row in user_decorations
/// is one owned copy; rows transition between the two states via
/// [placeFromInventory] / [unearth] without changing identity.
class DecorationsProvider extends ChangeNotifier {
  DecorationsProvider(this._auth, this._profile) {
    _auth.addListener(_onAuthChanged);
    _hydrate();
  }

  final AuthProvider _auth;
  final ProfileProvider _profile;
  final DecorationsService _service =
      DecorationsService(Supabase.instance.client);

  List<DecorationItem> _all = const [];
  Object? _lastError;

  List<DecorationItem> get all => _all;
  Iterable<DecorationItem> get inventory => _all.where((d) => !d.isPlaced);
  Iterable<DecorationItem> get placed => _all.where((d) => d.isPlaced);
  Object? get lastError => _lastError;

  DecorationItem? itemById(String id) {
    for (final d in _all) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Decoration whose footprint covers cell (`x`, `y`), or null. Iterates
  /// placed items only.
  DecorationItem? decorationForCell(int x, int y) {
    for (final item in placed) {
      final species = decorationSpeciesById(item.speciesId);
      final (:w, :d) = rotatedDims(
          species?.cellWidth ?? 1, species?.cellDepth ?? 1, item.rotation);
      if (x >= item.gridX! && x < item.gridX! + w &&
          y >= item.gridY! && y < item.gridY! + d) {
        return item;
      }
    }
    return null;
  }

  /// Project placed decorations to footprints for collision checks. Unknown
  /// species (e.g. an id removed from the catalog) defaults to 1×1.
  Iterable<OccupiedFootprint> occupiedFootprints() => placed.map((d) {
        final species = decorationSpeciesById(d.speciesId);
        return OccupiedFootprint(
          id: d.id,
          gridX: d.gridX!,
          gridY: d.gridY!,
          cellWidth: species?.cellWidth ?? 1,
          cellDepth: species?.cellDepth ?? 1,
          rotation: d.rotation,
        );
      });

  /// Atomic purchase: deducts seeds via the RPC and appends the new owned
  /// row to local state. Bumps the local seed balance on success.
  ///
  /// [priceSeedsOverride] lets callers (e.g. the shop's discounted Today's-
  /// pick carousel) charge a different amount than the catalog price.
  /// Defaults to [DecorationSpecies.priceSeeds] when null. Must be ≥ 0.
  Future<DecorationItem> buy(
    DecorationSpecies species, {
    int? priceSeedsOverride,
  }) async {
    final userId = _auth.user?.id;
    if (userId == null) {
      throw StateError('not authenticated');
    }
    final price = priceSeedsOverride ?? species.priceSeeds;
    assert(price >= 0, 'price must be non-negative');
    try {
      final item = await _service.buy(
        speciesId: species.id,
        priceSeeds: price,
      );
      _all = [..._all, item];
      _profile.applySeedDelta(-price);
      notifyListeners();
      return item;
    } catch (e) {
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> placeFromInventory({
    required String id,
    required int gridX,
    required int gridY,
  }) async {
    final index = _all.indexWhere((d) => d.id == id);
    if (index == -1) return;
    final previous = _all[index];
    if (previous.isPlaced) return;
    final now = DateTime.now();
    // Optimistic
    _all = [..._all]
      ..[index] = previous.copyWith(gridX: gridX, gridY: gridY, placedAt: now);
    notifyListeners();
    try {
      final updated = await _service.place(
        id: id,
        gridX: gridX,
        gridY: gridY,
        now: now,
      );
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = previous;
      }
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
    final index = _all.indexWhere((d) => d.id == id);
    if (index == -1) return;
    final previous = _all[index];
    if (!previous.isPlaced) return;
    _all = [..._all]
      ..[index] = previous.copyWith(gridX: gridX, gridY: gridY);
    notifyListeners();
    try {
      final updated =
          await _service.move(id: id, gridX: gridX, gridY: gridY);
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((d) => d.id == id);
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
    final index = _all.indexWhere((d) => d.id == id);
    if (index == -1) return;
    final previous = _all[index];
    if (!previous.isPlaced) return;
    _all = [..._all]..[index] = previous.copyWith(rotation: rotation);
    notifyListeners();
    try {
      final updated = await _service.rotate(id: id, rotation: rotation);
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = previous;
      }
      _lastError = e;
      notifyListeners();
      rethrow;
    }
  }

  /// Return a placed decoration to inventory. The owned copy isn't destroyed
  /// — the user can re-place it later without re-buying.
  Future<void> unearth(String id) async {
    final index = _all.indexWhere((d) => d.id == id);
    if (index == -1) return;
    final previous = _all[index];
    if (!previous.isPlaced) return;
    _all = [..._all]..[index] = previous.copyWith(clearPlacement: true);
    notifyListeners();
    try {
      final updated = await _service.unearth(id);
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = updated;
        notifyListeners();
      }
    } catch (e) {
      final i = _all.indexWhere((d) => d.id == id);
      if (i != -1) {
        _all = [..._all]..[i] = previous;
      }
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
