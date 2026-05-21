import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/lighting/sun_state.dart';

/// Holds the current [SunState] and ticks it forward every minute. Also
/// supports a debug override that pins a specific day fraction (used by the
/// kDebugMode time-of-day chip row on the garden screen).
class LightingProvider extends ChangeNotifier {
  LightingProvider() {
    _state = sunStateFor(DateTime.now());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  late SunState _state;
  Timer? _timer;
  double? _override;

  SunState get state => _state;

  /// When non-null, pins the day fraction (0..1) regardless of wall time.
  /// Pass null to resume live time.
  void setOverride(double? dayFraction) {
    _override = dayFraction;
    _refresh();
  }

  double? get overrideFraction => _override;
  bool get isOverridden => _override != null;

  void _tick() {
    if (_override != null) return;
    _refresh();
  }

  void _refresh() {
    final next = _override != null
        ? sunStateForFraction(_override!)
        : sunStateFor(DateTime.now());
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
