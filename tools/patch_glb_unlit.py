"""
Patch one or more .glb files so every material carries KHR_materials_unlit.

drububu.com exports standard PBR materials (metallicFactor 0.25, roughness 1).
When rendered by Impeller's PBR pipeline those palette colors mix with the
warm default IBL and come out washed-out / tan.  Adding KHR_materials_unlit
tells the renderer to use the base-color texture as-is (no lighting math).

Usage:
    py tools/patch_glb_unlit.py assets/models/ground/grass.glb ...
    py tools/patch_glb_unlit.py assets/models/**/*.glb   (PowerShell glob)

Safe to run repeatedly — already-patched files are left unchanged.
"""

import json
import struct
import sys

_UNLIT_EXT = "KHR_materials_unlit"
_MAGIC_GLTF = 0x46546C67
_CHUNK_JSON = 0x4E4F534A
_CHUNK_BIN  = 0x004E4942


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
    materials = doc.get("materials", [])
    if not materials:
        print(f"  skip {path}: no materials")
        return

    # Check if already patched.
    if all(_UNLIT_EXT in m.get("extensions", {}) for m in materials):
        print(f"  ok     {path}: already unlit")
        return

    for mat in materials:
        mat.setdefault("extensions", {})[_UNLIT_EXT] = {}

    for key in ("extensionsUsed", "extensionsRequired"):
        lst = doc.setdefault(key, [])
        if _UNLIT_EXT not in lst:
            lst.append(_UNLIT_EXT)

    # Re-encode JSON padded to a 4-byte boundary (GLB spec requirement).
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
        print("usage: py tools/patch_glb_unlit.py <file.glb> [...]")
        sys.exit(1)
    for p in sys.argv[1:]:
        patch(p)
