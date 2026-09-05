// 2D model preview for `PlacedSpecies` (plants or decorations) — the widget
// shown anywhere a flat sprite stands in for a 3D model (inventory cards,
// plant info sheet, journal entries, shop tiles, featured carousel).
//
// Each model's `.glb` is rendered once per app session into a `ui.Image` via
// an offscreen flutter_scene render; the cached image then paints cheaply on
// every card. Cache is keyed by `modelPath` (NOT species id) so plants and
// decorations share the same render path — and so an authored model that
// gets reused across multiple shop tiles only renders once.
//
// Why cache to image (rather than render live per card):
//   - Long scrolls (inventory, shop) repaint every card every frame; an
//     `Image` widget is essentially free, a live `Scene.render` is not.
//   - Each preview's offscreen Scene + Mesh are disposed immediately after
//     capture so they can't race the garden's GPU buffers. (See the recent
//     ghost-vs-placement crash for why mesh-sharing across Scenes is
//     dangerous.)

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_scene/scene.dart' as scene3d;
import 'package:provider/provider.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../core/decorations/decoration_species.dart';
import '../../core/plants/plant_species.dart';
import '../../core/scoring/tier.dart';
import 'tier_marker.dart';

/// Render-once-per-session cache. Keys by `modelPath`; values are
/// independent `ui.Image` snapshots (pure pixel data, no GPU dependency
/// on the garden's Scene).
class ModelPreviewCache extends ChangeNotifier {
  /// Source resolution. Picked larger than the biggest 2D consumer (~64 dp
  /// inventory card) so the smaller call sites (36, 40) still look crisp
  /// when `BoxFit.contain` downscales the image.
  static const double _renderSize = 192.0;

  final Map<String, ui.Image> _ready = {};
  final Map<String, Future<ui.Image?>> _inFlight = {};
  final Set<String> _failed = {};

  /// Cache key. Decoration previews fit the iso-projected silhouette
  /// ([projectionFit]); plant previews use the legacy single-axis fit. The two
  /// produce different images for the same `.glb`, so the flag is part of the
  /// key. (Plant/decoration model paths are disjoint today — this keeps it
  /// correct even if that ever changes.)
  static String _key(String modelPath, bool projectionFit) =>
      projectionFit ? '$modelPath|fit' : modelPath;

  /// Synchronously returns the cached image, or null if not yet rendered.
  ui.Image? peek(String modelPath, {bool projectionFit = false}) =>
      _ready[_key(modelPath, projectionFit)];

  /// Kicks off a render for [modelPath] if one isn't already in flight or
  /// cached. The returned Future resolves to the image (or null if the
  /// render failed). Listeners are notified when the image lands so a
  /// `Consumer<ModelPreviewCache>` rebuild can pick it up.
  Future<ui.Image?> ensure(
    BuildContext context,
    String modelPath, {
    bool projectionFit = false,
  }) {
    final key = _key(modelPath, projectionFit);
    if (_failed.contains(key)) return Future.value(null);
    final cached = _ready[key];
    if (cached != null) return Future.value(cached);
    final inFlight = _inFlight[key];
    if (inFlight != null) return inFlight;

    final overlay = Overlay.of(context, rootOverlay: true);
    final future = _renderToImage(overlay, modelPath, projectionFit).then((image) {
      _inFlight.remove(key);
      if (image != null) {
        _ready[key] = image;
        notifyListeners();
      } else {
        _failed.add(key);
      }
      return image;
    });
    _inFlight[key] = future;
    return future;
  }

  Future<ui.Image?> _renderToImage(
    OverlayState overlay,
    String modelPath,
    bool projectionFit,
  ) async {
    // Each preview parses its OWN copy of the glb so the resulting
    // GPU resources are independent of the garden Scene's. When we
    // dispose the offscreen Scene below, the garden's identically-
    // pathed mesh stays alive.
    final scene3d.Node root;
    try {
      root = await scene3d.Node.fromGlbAsset(modelPath);
    } catch (e, st) {
      debugPrint('preview load failed ($modelPath): $e\n$st');
      return null;
    }
    final mesh = _findFirstMesh(root);
    final bounds = mesh?.localBounds;
    if (mesh == null || bounds == null) {
      debugPrint('preview model has no mesh/bounds ($modelPath)');
      return null;
    }

    final scene = scene3d.Scene();
    final node = scene3d.Node(
      name: 'preview',
      mesh: mesh,
      localTransform: projectionFit
          ? _projectionFitTransform(bounds.min.clone(), bounds.max.clone())
          : _previewTransform(bounds.min.clone(), bounds.max.clone()),
    );
    scene.add(node);

    final completer = Completer<ui.Image?>();
    final key = GlobalKey();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        // Mount well off-screen so the boundary still lays out + paints
        // (necessary for `toImage`) without ever being visible.
        left: -10000,
        top: -10000,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: _renderSize,
            height: _renderSize,
            child: CustomPaint(painter: _PreviewPainter(scene)),
          ),
        ),
      ),
    );
    overlay.insert(entry);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // One extra frame after the post-frame callback gives the
        // RepaintBoundary time to actually paint with the freshly-
        // mounted CustomPaint (a single post-frame can fire before the
        // first paint completes).
        await Future<void>.delayed(Duration.zero);
        final boundary =
            key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
        if (boundary == null) {
          completer.complete(null);
        } else {
          final image = await boundary.toImage(pixelRatio: 1.0);
          completer.complete(image);
        }
      } catch (e, st) {
        debugPrint('preview capture failed ($modelPath): $e\n$st');
        completer.complete(null);
      } finally {
        entry.remove();
        // No explicit Scene/Mesh dispose call exists on flutter_scene 0.13.
        // Letting the references drop is enough — the underlying GPU
        // buffers are reclaimed when the engine garbage-collects.
      }
    });

    return completer.future;
  }

  /// Transform that centers [bboxMin]–[bboxMax] on the world origin and
  /// scales it uniformly so its largest dimension is `_kFitExtent` world
  /// units. Y-up, Z-flipped to match flutter_scene's glTF convention.
  vm.Matrix4 _previewTransform(vm.Vector3 bboxMin, vm.Vector3 bboxMax) {
    const fitExtent = 0.85;
    final extentX = (bboxMax.x - bboxMin.x).abs();
    final extentY = (bboxMax.y - bboxMin.y).abs();
    final extentZ = (bboxMax.z - bboxMin.z).abs();
    final maxExtent = [extentX, extentY, extentZ].reduce((a, b) => a > b ? a : b);
    final scale = maxExtent <= 0 ? 1.0 : fitExtent / maxExtent;
    final centerX = (bboxMin.x + bboxMax.x) * 0.5;
    final centerY = (bboxMin.y + bboxMax.y) * 0.5;
    final centerZ = (bboxMin.z + bboxMax.z) * 0.5;
    return vm.Matrix4.identity()
      ..scaleByVector3(vm.Vector3(scale, scale, -scale))
      ..translateByDouble(-centerX, -centerY, -centerZ, 1);
  }

  /// Like [_previewTransform], but fits the model's *iso-projected silhouette*
  /// into the frame instead of normalizing its largest single axis. The
  /// single-axis fit cuts off wide-footprint models (their iso diagonal spills
  /// past the frame) and leaves tall/thin models reading small; projecting the
  /// bounding box under the same camera the painter uses ([_IsoCamera]) and
  /// scaling so that projection fills [targetHalf] of the frame fixes both.
  vm.Matrix4 _projectionFitTransform(vm.Vector3 bboxMin, vm.Vector3 bboxMax) {
    // Fraction of the half-frame (NDC is [-1, 1]) the projected silhouette
    // should fill. 1.0 touches the frame edge; slightly under leaves a hair of
    // anti-alias margin. This is the single global knob for preview framing.
    const targetHalf = 0.95;
    final centerX = (bboxMin.x + bboxMax.x) * 0.5;
    final centerY = (bboxMin.y + bboxMax.y) * 0.5;
    final centerZ = (bboxMin.z + bboxMax.z) * 0.5;

    // The 8 bbox corners, centered on the origin and Z-flipped to match the
    // final transform's `-scale` Z (glTF → flutter_scene). Scaling these by `s`
    // and projecting reproduces exactly what the rendered node projects to.
    final corners = <vm.Vector3>[
      for (final x in [bboxMin.x, bboxMax.x])
        for (final y in [bboxMin.y, bboxMax.y])
          for (final z in [bboxMin.z, bboxMax.z])
            vm.Vector3(x - centerX, y - centerY, -(z - centerZ)),
    ];

    final vp = _IsoCamera.viewProjection();
    // Largest |NDC| half-extent (x or y) across all corners at object scale `s`.
    double maxHalfAt(double s) {
      var maxHalf = 1e-9;
      for (final c in corners) {
        final v = vm.Vector4(c.x * s, c.y * s, c.z * s, 1.0);
        vp.transform(v);
        if (v.w.abs() < 1e-6) continue;
        final nx = (v.x / v.w).abs();
        final ny = (v.y / v.w).abs();
        final h = nx > ny ? nx : ny;
        if (h > maxHalf) maxHalf = h;
      }
      return maxHalf;
    }

    // Perspective makes the projected silhouette grow super-linearly with
    // object scale, so a linear estimate (or a one-pass refine) over-shrinks
    // larger/deeper models — the bigger the bbox, the worse. `maxHalfAt` is
    // monotonic in `s` over the bracket below (every corner stays in front of
    // the near plane), so binary-search the scale that fills `targetHalf`
    // exactly under the real render camera.
    var lo = 0.0, hi = 1.0;
    var guard = 0;
    while (maxHalfAt(hi) < targetHalf && guard++ < 48) {
      hi *= 2;
    }
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) * 0.5;
      if (maxHalfAt(mid) < targetHalf) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final scale = (lo + hi) * 0.5;

    return vm.Matrix4.identity()
      ..scaleByVector3(vm.Vector3(scale, scale, -scale))
      ..translateByDouble(-centerX, -centerY, -centerZ, 1);
  }

  static scene3d.Mesh? _findFirstMesh(scene3d.Node node) {
    if (node.mesh != null) return node.mesh;
    for (final child in node.children) {
      final found = _findFirstMesh(child);
      if (found != null) return found;
    }
    return null;
  }
}

/// The fixed iso camera pose shared by [_PreviewPainter] (which renders the
/// preview) and `ModelPreviewCache._projectionFitTransform` (which fits the
/// model to that same pose). Keeping a single source of truth means the fit
/// math can't drift from what's actually rendered.
///
/// Iso pose matches the garden's pitch so silhouettes read the same; distance
/// + FOV picked so a unit-ish object framed by the projection fit fills most
/// of the frame.
class _IsoCamera {
  static final double pitch = math.atan(0.5);
  static const double yaw = math.pi / 4; // 45°, the "south" facing
  static const double distance = 1.6;
  static const double fovDegreesY = 35;
  static double get fovRadiansY => fovDegreesY * math.pi / 180;

  static vm.Vector3 position() {
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);
    return vm.Vector3(
      distance * cosP * math.sin(yaw),
      distance * sinP,
      distance * cosP * math.cos(yaw),
    );
  }

  static scene3d.PerspectiveCamera camera() => scene3d.PerspectiveCamera(
        position: position(),
        target: vm.Vector3(0, 0, 0),
        up: vm.Vector3(0, 1, 0),
        fovRadiansY: fovRadiansY,
      );

  /// View-projection used by the fit math. Square viewport (aspect 1); the
  /// near/far planes only need to bracket a centered unit-ish object. Minor
  /// convention differences vs. flutter_scene's own projection don't matter —
  /// the fit only reads relative |x|/|y| extents, which are symmetric.
  static vm.Matrix4 viewProjection() {
    final view = vm.makeViewMatrix(
      position(),
      vm.Vector3(0, 0, 0),
      vm.Vector3(0, 1, 0),
    );
    final proj = vm.makePerspectiveMatrix(fovRadiansY, 1.0, 0.05, 10.0);
    return proj * view;
  }
}

/// Renders the preview Scene with the shared iso camera. Stateless from the
/// painter's perspective — the Scene is constructed once and never mutated
/// after the first paint.
class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.scene);
  final scene3d.Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    scene.render(
      _IsoCamera.camera(),
      canvas,
      viewport: Rect.fromLTWH(0, 0, size.width, size.height),
    );
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter old) => old.scene != scene;
}

/// Shared body for [PlantPreview] and [DecorationPreview]. Reads the cache,
/// kicks off a render if needed, shows [fallback] until the image lands.
class _ModelPreview extends StatelessWidget {
  const _ModelPreview({
    required this.modelPath,
    required this.size,
    required this.fallback,
    this.projectionFit = false,
  });

  final String? modelPath;
  final double size;
  final Widget fallback;

  /// When true, fit the iso-projected silhouette to the frame (decoration
  /// previews); when false, use the legacy single-axis fit (plant previews).
  final bool projectionFit;

  @override
  Widget build(BuildContext context) {
    final path = modelPath;
    if (path == null) return fallback;

    final cache = context.watch<ModelPreviewCache>();
    final image = cache.peek(path, projectionFit: projectionFit);
    if (image != null) {
      return SizedBox(
        width: size,
        height: size,
        child: RawImage(
          image: image,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      cache.ensure(context, path, projectionFit: projectionFit);
    });
    return fallback;
  }
}

/// Drop-in replacement for `TierMarker.forTier` at species-aware call sites.
/// Shows the species' rendered model when available; falls through to a
/// `TierMarker` otherwise (unauthored species, or while the cache is
/// rendering for the first time).
class PlantPreview extends StatelessWidget {
  const PlantPreview({
    super.key,
    required this.species,
    required this.fallbackTier,
    required this.size,
  });

  /// The species to preview. When null (entry has no resolved species),
  /// the [fallbackTier] is used to draw a plain `TierMarker`.
  final PlantSpecies? species;

  /// Tier to color the fallback square if [species] is null or unauthored.
  final QualityTier fallbackTier;

  /// Display size (dp). The widget paints a square of this size regardless
  /// of whether the result is the image or the fallback marker.
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = species;
    final fallback = TierMarker.forTier(s?.tier ?? fallbackTier, size: size);
    return _ModelPreview(
      modelPath: s?.modelPath,
      size: size,
      fallback: fallback,
    );
  }
}

/// Drop-in replacement for `TierMarker.decoration` at decoration call sites
/// (shop tiles, featured carousel). All decorations have authored models so
/// the fallback path only ever shows while the cache is rendering.
class DecorationPreview extends StatelessWidget {
  const DecorationPreview({
    super.key,
    required this.decoration,
    required this.size,
  });

  final DecorationSpecies decoration;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _ModelPreview(
      modelPath: decoration.modelPath,
      size: size,
      fallback: TierMarker.decoration(size: size),
      projectionFit: true,
    );
  }
}
