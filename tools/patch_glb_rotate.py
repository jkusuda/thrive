"""
Patch one or more .glb files to fix Z-up → Y-up axis orientation.

Models exported from Blender without the standard axis-conversion option land
with their logical "up" pointing along glTF +X instead of +Y, so they render
sideways in the garden.  This script composes a −90° rotation around X onto
each root node's existing rotation so the model stands upright.

Quaternion (−90° around X):
    qx = −sin(45°) ≈ −0.7071,  qy = 0,  qz = 0,  qw = cos(45°) ≈ 0.7071

Composition order: q_final = R_existing * q_fix  (fix applied first in local
space, existing rotation on top) — standard left-multiply convention.

Usage:
    py tools/patch_glb_rotate.py assets/models/plants/common/*.glb
    py tools/patch_glb_rotate.py assets/models/plants/**/*.glb  (PowerShell glob)

Safe to run repeatedly — already-patched files are skipped (extras flag).
drububu-exported models (already Y-up) are also skipped automatically.
"""

import json
import struct
import sys

_MAGIC_GLTF = 0x46546C67
_CHUNK_JSON  = 0x4E4F534A
_CHUNK_BIN   = 0x004E4942

# Standard Blender Z-up → glTF Y-up fix: −90° around X.
_FIX_X = -0.7071067811865476
_FIX_Y =  0.0
_FIX_Z =  0.0
_FIX_W =  0.7071067811865476


def _quat_mul(r: list[float], q: list[float]) -> list[float]:
    """Multiply two quaternions: result = r * q (r applied after q)."""
    rx, ry, rz, rw = r
    qx, qy, qz, qw = q
    return [
        rw * qx + rx * qw + ry * qz - rz * qy,
        rw * qy - rx * qz + ry * qw + rz * qx,
        rw * qz + rx * qy - ry * qx + rz * qw,
        rw * qw - rx * qx - ry * qy - rz * qz,
    ]


def patch(path: str) -> None:
    with open(path, "rb") as f:
        data = f.read()

    magic, _version, _total = struct.unpack_from("<III", data, 0)
    if magic != _MAGIC_GLTF:
        print(f"  skip {path}: not a GLB file")
        return

    clen, ctype = struct.unpack_from("<II", data, 12)
    if ctype != _CHUNK_JSON:
        print(f"  skip {path}: first chunk is not JSON")
        return

    doc = json.loads(data[20 : 20 + clen].decode("utf-8"))

    # Skip exporters that produce Y-up models natively.
    asset_gen = doc.get("asset", {}).get("generator", "").lower()
    if "drububu" in asset_gen or "three.js" in asset_gen or "threejs" in asset_gen:
        print(f"  skip {path}: Y-up exporter ({doc['asset'].get('generator', '?')}) — no fix needed")
        return

    nodes = doc.get("nodes", [])
    if not nodes:
        print(f"  skip {path}: no nodes")
        return

    # Find root nodes (those listed in the active scene's node list).
    scenes = doc.get("scenes", [])
    scene_idx = doc.get("scene", 0)
    if scenes and scene_idx < len(scenes):
        root_indices = scenes[scene_idx].get("nodes", [])
    else:
        root_indices = list(range(len(nodes)))

    if not root_indices:
        print(f"  skip {path}: scene has no root nodes")
        return

    # Check idempotency flag on first root node.
    first_root = nodes[root_indices[0]]
    if first_root.get("extras", {}).get("rotationPatched"):
        print(f"  ok     {path}: already patched")
        return

    fix = [_FIX_X, _FIX_Y, _FIX_Z, _FIX_W]

    for idx in root_indices:
        node = nodes[idx]
        existing = node.get("rotation")
        if existing:
            # q_final = existing * fix  (fix applied first in local space)
            node["rotation"] = _quat_mul(existing, fix)
        else:
            node["rotation"] = fix[:]
        node.setdefault("extras", {})["rotationPatched"] = True

    # Re-encode JSON padded to 4-byte boundary (GLB spec requirement).
    new_json = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    pad = (4 - len(new_json) % 4) % 4
    new_json += b" " * pad

    # Preserve the BIN chunk (and anything after) verbatim.
    tail = data[20 + clen :]

    json_chunk = struct.pack("<II", len(new_json), _CHUNK_JSON) + new_json
    new_total  = 12 + len(json_chunk) + len(tail)
    header     = struct.pack("<III", _MAGIC_GLTF, 2, new_total)

    with open(path, "wb") as f:
        f.write(header + json_chunk + tail)

    print(f"  patched {path}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("usage: py tools/patch_glb_rotate.py <file.glb> [...]")
        sys.exit(1)
    for p in sys.argv[1:]:
        patch(p)
