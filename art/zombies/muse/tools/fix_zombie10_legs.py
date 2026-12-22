#!/usr/bin/env python3
"""Zombie10 legs fix: feet buried under the floor in Walk/Run.

Measured 2026-12-22 on 24ed46b (FK over skinned foot vertices, GLB space):
Idle foot minY -0.070 (the skin calibrates ground from Idle, so Idle sits
on the floor in game), Walk -0.116, Run -0.079, Attack -0.083. Walk buries
up to 85% of the 0.136 m foot for ~70% of the cycle: pelvis retargeted too
low for the 0.823 m leg. Angelo: "Y las piernas".

Fix: raise the pelvis translation track Y per clip so the stance foot
lands on the Idle ground line. Walk +0.055, Run +0.035, Attack +0.020.
Idle/Hit/Death untouched (Idle is the ground reference; Hit minY -0.051
already clears it; Death must settle on the floor). Bones, rotations,
mesh and skins untouched: knee articulation is unchanged, only hip height.
Idempotent via animation extras marker.
"""
import json, struct, sys

OFFSETS = {"Walk": 0.055, "Run": 0.035, "Attack": 0.020}
MARKER = "legs_fix_20261222"


def fix(path):
    data = bytearray(open(path, 'rb').read())
    assert data[:4] == b'glTF', path
    json_len = struct.unpack('<I', data[12:16])[0]
    gltf = json.loads(bytes(data[20:20 + json_len]))
    bin_off = 20 + json_len + 8  # BIN chunk header
    assert data[20 + json_len + 4:20 + json_len + 8] == b'BIN\x00', path
    pelvis = next(i for i, n in enumerate(gltf['nodes'])
                  if n.get('name') == 'pelvis')
    changed = []
    for anim in gltf['animations']:
        name = anim.get('name')
        if name not in OFFSETS:
            continue
        extras = anim.setdefault('extras', {})
        if extras.get(MARKER):
            print(f"{path}: {name} already fixed, unchanged")
            continue
        chan = next(c for c in anim['channels']
                    if c['target']['node'] == pelvis
                    and c['target']['path'] == 'translation')
        acc = gltf['accessors'][anim['samplers'][chan['sampler']]['output']]
        assert acc['type'] == 'VEC3' and acc['componentType'] == 5126, acc
        view = gltf['bufferViews'][acc['bufferView']]
        stride = view.get('byteStride', 12)
        base = bin_off + view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        ys = []
        for k in range(acc['count']):
            off = base + k * stride + 4  # Y component
            y = struct.unpack('<f', data[off:off + 4])[0] + OFFSETS[name]
            struct.pack_into('<f', data, off, y)
            ys.append(y)
        if 'min' in acc:
            acc['min'][1] = min(ys)
            acc['max'][1] = max(ys)
        extras[MARKER] = OFFSETS[name]
        changed.append(name)
        print(f"{path}: {name} pelvis Y +{OFFSETS[name]} "
              f"-> [{min(ys):.3f}, {max(ys):.3f}] ({acc['count']} keys)")
    if not changed:
        return False
    chunk = json.dumps(gltf, separators=(',', ':')).encode()
    chunk += b' ' * (-len(chunk) % 4)
    rest = bytes(data[20 + json_len:])
    out = (b'glTF' + struct.pack('<II', 2, 12 + 8 + len(chunk) + len(rest))
           + struct.pack('<I', len(chunk)) + b'JSON' + chunk + rest)
    open(path, 'wb').write(out)
    print(f"{path}: {len(data)} -> {len(out)} bytes, clips {changed}")
    return True


if __name__ == '__main__':
    for p in sys.argv[1:]:
        fix(p)
