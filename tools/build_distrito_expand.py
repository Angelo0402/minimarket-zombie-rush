#!/usr/bin/env python3
"""Author expansion-block LOD meshes with the Bob already used for Distrito v3.

Does not vendor Bob. Looks for BOB, then `bob` on PATH, then the reviewed
1.2.1 binary left by the earlier local install.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art" / "props" / "distrito_expand"
SCENES = ROOT / "tools" / "distrito_expand_scenes"


def bob_bin() -> str:
    env = os.environ.get("BOB")
    if env and Path(env).exists():
        return env
    found = shutil.which("bob")
    if found:
        return found
    for candidate in (
        Path("/tmp/bob-review/bob"),
        Path("/tmp/bob-review/dist/bob-linux-x86_64"),
        Path.home() / ".local/bin/bob",
    ):
        if candidate.exists():
            return str(candidate)
    raise SystemExit("Bob is not installed. Set BOB to the existing Bob binary.")


STYLES = {
    "ladrillo": ("#5a4250", "#8b97a5", "#ffc874", "MARKET"),
    "concreto": ("#4a5568", "#8aa0b0", "#9ad7ea", "OFFICE"),
    "teal": ("#2e5a5e", "#7aa0a0", "#87cbe4", "CLINIC"),
    "arena": ("#7a6a58", "#c9a15a", "#ffc874", "DEPOT"),
}


def lod0(wall: str, trim: str, glow: str, sign: str) -> str:
    return f"""
walls = box(12, 10, 12.8, z0=0) | mat("brick", color="{wall}", grime=.7)
roof = box(12.4, 10.4, 0.28, z0=12.8) | mat("concrete", color="{trim}")
frames = join([box(1.22, 0.10, 1.40, z0=1.07+f*3.2, at=(x, -5.02, 0)) for f in range(4) for x in (-3.8,-1.2,1.2,3.8)]) | mat("steel", color="{trim}")
windows = join([box(1.05, 0.07, 1.22, z0=1.15+f*3.2, at=(x, -5.06, 0)) for f in range(4) for x in (-3.8,-1.2,1.2,3.8)]) | mat("plastic", color="#1b2a33", emissive="{glow}", emission=0.4)
door = box(1.3, 0.10, 2.2, z0=0, at=(0, -5.06, 0)) | mat("plastic", color="#1a2228")
doorframe = box(1.55, 0.12, 2.4, z0=0, at=(0, -5.02, 0)) | mat("steel", color="{trim}")
sign = text3d("{sign}", size=0.4, depth=0.08) | rot(90, 0, 0) | move(0, -5.12, 3.2) | mat("neon", color="#ffcd72", emissive="#ffcd72", emission=0.7)
ac = box(1.1, 0.7, 0.55, z0=13.08, at=(2.4, 1.6, 0)) | mat("steel", color="#6b7380")
vent = cyl(0.28, 0.7, z0=13.08, at=(-2.2, -1.4, 0), segs=10) | mat("steel", color="#596774")
escape = box(0.12, 0.7, 9.4, z0=2.2, at=(6.4, 0, 0)) | mat("steel", color="#596774")
awning = box(6.4, 1.2, 0.1, z0=2.8, at=(0, -5.7, 0)) | mat("fabric", color="#7a2430")
"""


def lod1(wall: str, trim: str, glow: str, sign: str) -> str:
    return f"""
walls = box(12, 10, 12.8, z0=0) | mat("brick", color="{wall}", grime=.5)
roof = box(12.3, 10.3, 0.26, z0=12.8) | mat("concrete", color="{trim}")
windows = join([box(10.4, 0.07, 1.15, z0=1.25+f*3.2, at=(0, -5.04, 0)) for f in range(4)]) | mat("plastic", color="#1b2a33", emissive="{glow}", emission=0.28)
frames = join([box(10.8, 0.09, 1.28, z0=1.18+f*3.2, at=(0, -5.02, 0)) for f in range(4)]) | mat("steel", color="{trim}")
door = box(1.3, 0.08, 2.2, z0=0, at=(0, -5.04, 0)) | mat("plastic", color="#1a2228")
sign = text3d("{sign}", size=0.36, depth=0.07) | rot(90, 0, 0) | move(0, -5.1, 3.15) | mat("neon", color="#ffcd72", emissive="#ffcd72", emission=0.45)
ac = box(1.0, 0.65, 0.5, z0=13.06, at=(2.2, 1.4, 0)) | mat("steel", color="#6b7380")
"""


def lod2(wall: str, trim: str) -> str:
    return f"""
walls = box(12, 10, 12.8, z0=0) | mat("brick", color="{wall}", grime=.35)
roof = box(12.2, 10.2, 0.22, z0=12.8) | mat("concrete", color="{trim}")
"""


def main() -> None:
    bob = bob_bin()
    OUT.mkdir(parents=True, exist_ok=True)
    SCENES.mkdir(parents=True, exist_ok=True)
    for name, (wall, trim, glow, sign) in STYLES.items():
        for lod, body in (("lod0", lod0(wall, trim, glow, sign)), ("lod1", lod1(wall, trim, glow, sign)), ("lod2", lod2(wall, trim))):
            script = SCENES / f"{name}_{lod}.pipe"
            script.write_text(body.strip() + "\n", encoding="utf-8")
            glb = OUT / f"{name}_{lod}.glb"
            proc = subprocess.run([bob, "eval", "-q", "--scene", "--out", str(glb), str(script)], capture_output=True, text=True)
            if proc.returncode != 0:
                sys.stderr.write(proc.stdout + proc.stderr)
                raise SystemExit(f"bob failed for {script.name}")
            print("wrote", glb.relative_to(ROOT))


if __name__ == "__main__":
    main()
