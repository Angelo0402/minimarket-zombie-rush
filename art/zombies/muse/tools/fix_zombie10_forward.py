#!/usr/bin/env python3
"""Zombie10 forward fix: model faced -Z, game actors move with +Z forward.

Measured 2026-12-22 (cajero_nocturno/repartidora_freezer, e77f162):
toes -0.106 z from feet, Attack hands reach -0.52 z from chest, mesh front
z=-0.362 vs back z=+0.084. Actor heading is +Z (main.gd atan2(step.x,step.z),
window route rotation.y=PI while moving -Z, death fall rotation.x=-PI*0.49
= on its back face-up only for a +Z model, crawler mount pitch +1.36 =
prone face-down head-forward only for a +Z model). The old Quaternius slots
this replaced faced +Z (knees +0.138 z). Root cause: build_zombie10.py
added a Blender Z pi flip ("face +Y like existing zombies"); +Y in Blender
exports to -Z in glTF, so the flip put the zombie back-first in game.

Fix: yaw pi on the GLB scene root node only. Clips, bones, mesh, skins and
the BIN chunk are untouched, so loose/knee articulation is unchanged.
Idempotent: a root already at yaw pi is left alone.
"""
import json, struct, sys

YAW_PI = [0.0, 1.0, 0.0, 0.0]  # quaternion xyzw, 180 deg about Y

def fix(path):
    data = open(path, 'rb').read()
    assert data[:4] == b'glTF', path
    json_len = struct.unpack('<I', data[12:16])[0]
    gltf = json.loads(data[20:20 + json_len])
    rest = data[20 + json_len:]  # BIN chunk, preserved byte for byte
    roots = gltf['scenes'][gltf.get('scene', 0)]['nodes']
    assert len(roots) == 1, (path, roots)
    root = gltf['nodes'][roots[0]]
    before = root.get('rotation')
    if before == YAW_PI:
        print(f"{path}: root {root.get('name')} already yaw-pi, unchanged")
        return False
    assert before is None, (path, before)
    root['rotation'] = YAW_PI
    chunk = json.dumps(gltf, separators=(',', ':')).encode()
    chunk += b' ' * (-len(chunk) % 4)
    out = (b'glTF' + struct.pack('<II', 2, 12 + 8 + len(chunk) + len(rest))
           + struct.pack('<I', len(chunk)) + b'JSON' + chunk + rest)
    open(path, 'wb').write(out)
    print(f"{path}: root {root.get('name')} rotation {before} -> {YAW_PI}, "
          f"{len(data)} -> {len(out)} bytes")
    return True

if __name__ == '__main__':
    for p in sys.argv[1:]:
        fix(p)
