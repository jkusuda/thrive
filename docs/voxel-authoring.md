# Voxel authoring workflow

The shortest possible pipeline that gets a voxel asset from MagicaVoxel into
the in-app 3D garden. Three real assets currently ship under this convention
(`grass`, `dandelion_stage_4`, `mushroom_stage_4`) — adding a new one is
"author, convert, drop, wire."

## Layout

```
assets/
  vox/        ← source .vox files (committed; NOT bundled into the app)
  models/     ← converted .glb files (runtime assets, bundled)
  sprites/    ← pre-baked PNG fallbacks (runtime assets, bundled)
```

Each layer has `plants/`, `decor/`, `ground/` subfolders matching the shop
taxonomy in `lib/screens/shop_screen.dart`. `pubspec.yaml` declares
`assets/models/<category>/` so any `.glb` you drop into the right folder is
automatically bundled — no pubspec edit needed.

## Authoring rules

- **Canvas X/Z**: `(16 × cellWidth) × N × (16 × cellDepth)` voxels. A
  default 1×1 plant uses a `16 × N × 16` canvas; a 4×4 tree uses
  `64 × N × 64`. Pick `cellWidth` / `cellDepth` to match the species'
  footprint declaration in `lib/core/plants/plant_species.dart`.
- **Canvas Y (N)**: model's height in voxels — anything you want.
  Typical: `N = 8` for short plants, `N = 16` for cell-tall, `N = 32`+
  for tall trees. The renderer derives uniform scale from the model's
  XZ AABB and the species' footprint, so Y is artistic.
- **Y placement**: model's lowest voxel must sit on canvas `Y = 0`. The
  bottom of what you author becomes the bottom of what you see in-game.
- **X / Z placement**: doesn't matter. The renderer auto-centers the
  model's bounding box on the footprint, so wherever you put the model
  in the canvas's X/Z plane is fine.
- **Single mesh per file**. The runtime extracts the first mesh it finds
  in the loaded subtree; nested meshes or multi-material primitives are
  not yet handled.

## Naming

Plants: `<species>_stage_<N>.vox` →  `<species>_stage_<N>.glb` where
`N ∈ {1..4}` maps to `sprout / bud / … / bloom`. Only `_stage_4` is
required today — Phase A renders the bloom stage on every placement;
stages 1–3 ship when the growth-stage swap lands.

Ground / decor: bare `<name>.vox` → `<name>.glb`.

Examples:
- `ground/grass.vox`
- `ground/grass_half.vox`  (future)
- `plants/dandelion_stage_4.vox`
- `plants/mushroom_stage_4.vox`
- `plants/oak_tree_stage_4.vox`  (future, 4×4 footprint)

The filename does **not** encode the voxel canvas size — the renderer
derives scale from the model's AABB and the species' footprint
declaration, so the canvas height (`N` voxels) is invisible to code.

## Convert .vox → .glb

Use **[drububu.com voxelizer](https://drububu.com/miscellaneous/voxelizer/)**
(browser-based, no install). It emits `.glb` files following the convention
the renderer expects:

- `1 voxel = 1 unit` in glb coordinates
- voxel `(x, y, z)` centered at glb `(x, y, z)` (corner at `(-0.5, -0.5, -0.5)`)
- bounding box cropped to the authored model (empty canvas regions removed)
- palette materials embedded — no separate texture files

After converting, **patch the `.glb` to use unlit materials** — drububu
exports standard PBR materials, which Impeller's IBL environment tints
toward tan/warm. The patch strips the lighting model so palette colors
render as authored:

```powershell
py tools/patch_glb_unlit.py assets/models/<category>/<name>.glb
```

Safe to run multiple times (already-patched files are left unchanged). Then
drop the patched `.glb` into the matching `assets/models/<category>/` folder
and commit the `.vox` source, the `.glb` artifact, and nothing else.

Other converters work too. The renderer derives uniform scale from the
model's XZ AABB and the species' footprint declaration — any glTF where
"1 unit ≈ 1 voxel" (or any consistent unit) renders correctly. For
non-voxel imports (e.g. FBX→glTF from a marketplace asset), drop the
file in, set the species footprint, and the loader logs the AABB +
derived scale on first load so you can confirm it fits.

If a new converter outputs a glb whose final scale looks wildly off,
dump its POSITION accessor min/max (see "Sanity-check a new asset"
below) and compare against the debug log to figure out what's going on.

## Sanity-check a new asset

Quick Python one-liner to read a `.glb`'s mesh extents — useful when a
new file doesn't render as expected:

```powershell
py -c "
import struct, json
with open('assets/models/<category>/<name>.glb', 'rb') as f:
    d = f.read()
clen, _ = struct.unpack('<II', d[12:20])
doc = json.loads(d[20:20+clen].decode('utf-8'))
print(doc.get('asset',{}).get('generator'))
for m in doc['meshes']:
    for p in m['primitives']:
        a = doc['accessors'][p['attributes']['POSITION']]
        print('min', a['min'], 'max', a['max'])
"
```

Expected for a 16-voxel-tall full-canvas block exported by drububu:
- generator: `drububu.com`
- min: `[-0.5, -0.5, -0.5]`
- max: `[15.5, 15.5, 15.5]`

Expected for a model that doesn't fill the canvas (e.g. dandelion):
- min: `[-0.5, -0.5, -0.5]`
- max: `[W-0.5, H-0.5, D-0.5]` where W/H/D are the **model's bounding
  box** in voxels — NOT the canvas size.

For non-drububu sources (FBX→glTF, third-party assets, etc.), just
check the in-app debug log on first load — it prints the AABB extent
and the derived uniform scale for the species' declared footprint.

## Wire a plant species to its model

The renderer auto-loads the `.glb` referenced by a species'
[`modelPath`](../lib/core/plants/plant_species.dart) field. Two-place
update for new species:

1. **Dart catalog** (`lib/core/plants/plant_species.dart`): add a
   `PlantSpecies(id: '<tier>_<name>', displayName: '<Name>', tier:
   QualityTier.<tier>, modelPath: 'assets/models/plants/<file>.glb')`
   entry. For multi-cell plants (trees, etc.), add `cellWidth` and
   `cellDepth` — both default to `1`. Decrement the matching
   `_placeholderRange(... count: N)` by one so the tier pool size
   stays constant (20 common / 20 uncommon / 10 rare / 5 exotic).
2. **TypeScript catalog**
   (`supabase/functions/_shared/plants/plant_species.ts`): mirror the
   same id and tier in the literal entries; decrement the matching
   `placeholderRange("<prefix>", ..., N)` count.

The parity test at `test/plants/catalog_parity_test.dart` enforces id-set
equality and runs as part of `flutter test`.

For ground tiles, decoration props, etc. (anything that isn't a
roll-from-a-tier species), wire them directly in the renderer for now —
there's no catalog plumbing yet.

## Build step

There is no build step. The CLI conversion path (`tools/export_vox.ps1`)
is still a stub; convert via drububu and commit the artifact directly.
When the asset count crosses ~10 and round-tripping through the browser
gets annoying, wire the script to a local CLI (`vox2gltf`, Goxel CLI, or
similar — any tool that produces drububu-compatible output).
