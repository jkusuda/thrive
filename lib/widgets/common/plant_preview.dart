// 2D model preview for a `PlantSpecies` — the widget shown anywhere a flat
// `TierMarker` square used to live (inventory cards, plant info sheet,
// journal entries). Each species' `.glb` is rendered once per app session
// into a `ui.Image` via an offscreen flutter_scene render; the cached image
// then paints cheaply on every card.
//
// Why cache to image (rather than render live per card):
//   - Long scrolls (inventory) repaint every card every frame; an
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

import '../../core/plants/plant_species.dart';
import '../../core/scoring/tier.dart';
import 'tier_marker.dart';

/// Render-once-per-session cache. Keys by species id; values are
/// independent `ui.Image` snapshots (pure pixel data, no GPU dependency
/// on the garden's Scene).
class PlantPreviewCache extends ChangeNotifier {
  /// Source resolution. Picked larger than the biggest 2D consumer (64 dp
  /// inventory card) so the smaller call sites (36, 40) still look crisp
  /// when `BoxFit.contain` downscales the image.
  static const double _renderSize = 192.0;

  final Map<String, ui.Image> _ready = {};
  final Map<String, Future<ui.Image?>> _inFlight = {};
  final Set<String> _failed = {};

  /// Synchronously returns the cached image, or null if not yet rendered.
  ui.Image? peek(String speciesId) => _ready[speciesId];

  /// Kicks off a render for [species] if one isn't already in flight or
  /// cached. The returned Future resolves to the image (or null if the
  /// render failed). Listeners are notified when the image lands so a
  /// `Consumer<PlantPreviewCache>` rebuild can pick it up.
  Future<ui.Image?> ensure(BuildContext context, PlantSpecies species) {
    final modelPath = species.modelPath;
    if (modelPath == null) return Future.value(null);
    // Once a species' render fails, stop retrying — the consumer keeps
    // showing the TierMarker fallback for the rest of the session.
    if (_failed.contains(species.id)) return Future.value(null);
    final cached = _ready[species.id];
    if (cached != null) return Future.value(cached);
    final inFlight = _inFlight[species.id];
    if (inFlight != null) return inFlight;

    final overlay = Overlay.of(context, rootOverlay: true);
    final future = _renderToImage(overlay, modelPath).then((image) {
      _inFlight.remove(species.id);
      if (image != null) {
        _ready[species.id] = image;
        notifyListeners();
      } else {
        _failed.add(species.id);
      }
      return image;
    });
    _inFlight[species.id] = future;
    return future;
  }

  Future<ui.Image?> _renderToImage(
    OverlayState overlay,
    String modelPath,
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
      localTransform: _previewTransform(bounds.min.clone(), bounds.max.clone()),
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

  static scene3d.Mesh? _findFirstMesh(scene3d.Node node) {
    if (node.mesh != null) return node.mesh;
    for (final child in node.children) {
      final found = _findFirstMesh(child);
      if (found != null) return found;
    }
    return null;
  }
}

/// Renders the preview Scene with a fixed iso camera. Stateless from the
/// painter's perspective — the Scene is constructed once and never mutated
/// after the first paint.
class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.scene);
  final scene3d.Scene scene;

  // Iso pose: matches the garden's pitch so the silhouette reads the same.
  // Distance + FOV picked so an 0.85-unit cube fills ~80% of the frame.
  static final double _pitch = math.atan(0.5);
  static const double _yaw = math.pi / 4; // 45°, the "south" facing
  static const double _distance = 1.6;
  static const double _fovDegreesY = 35;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cosP = math.cos(_pitch);
    final sinP = math.sin(_pitch);
    final cx = _distance * cosP * math.sin(_yaw);
    final cy = _distance * sinP;
    final cz = _distance * cosP * math.cos(_yaw);
    final camera = scene3d.PerspectiveCamera(
      position: vm.Vector3(cx, cy, cz),
      target: vm.Vector3(0, 0, 0),
      up: vm.Vector3(0, 1, 0),
      fovRadiansY: _fovDegreesY * math.pi / 180,
    );
    scene.render(
      camera,
      canvas,
      viewport: Rect.fromLTWH(0, 0, size.width, size.height),
    );
  }

  @override
  bool shouldRepaint(covariant _PreviewPainter old) => old.scene != scene;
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
    if (s == null || s.modelPath == null) {
      return TierMarker.forTier(fallbackTier, size: size);
    }

    final cache = context.watch<PlantPreviewCache>();
    final image = cache.peek(s.id);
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

    // Kick off the render (idempotent) and show the fallback square in the
    // meantime. The Consumer will rebuild when the image lands.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      cache.ensure(context, s);
    });
    return TierMarker.forTier(s.tier, size: size);
  }
}

