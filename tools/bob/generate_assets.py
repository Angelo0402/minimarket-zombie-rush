#!/usr/bin/env python3
"""Generate Night District open-world GLBs with the vendored Bob binary."""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BOB = Path(__file__).resolve().parent / "bob-linux-x86_64"
SCENES = Path(__file__).resolve().parent / "scenes"
OUT = ROOT / "assets" / "open_world"


def write(name: str, body: str) -> Path:
    SCENES.mkdir(parents=True, exist_ok=True)
    path = SCENES / name
    path.write_text(body.strip() + "\n", encoding="utf-8")
    return path


def building_lod0(kind: str, w: float, d: float, floors: int, wall: str, trim: str, glow: str) -> str:
    h = 3.2 * floors
    win_rows = []
    for floor in range(floors):
        z = 1.15 + floor * 3.2
        xs = [-w * 0.32, -w * 0.10, w * 0.10, w * 0.32]
        for x in xs:
            win_rows.append(f"box(1.15, 0.08, 1.35, z0={z:.2f}, at=({x:.2f}, {-d/2 - 0.03:.2f}, 0))")
            win_rows.append(f"box(1.15, 0.08, 1.35, z0={z:.2f}, at=({x:.2f}, {d/2 + 0.03:.2f}, 0))")
        zs_side = [-d * 0.28, 0.0, d * 0.28]
        for y in zs_side:
            win_rows.append(f"box(0.08, 1.05, 1.35, z0={z:.2f}, at=({-w/2 - 0.03:.2f}, {y:.2f}, 0))")
            win_rows.append(f"box(0.08, 1.05, 1.35, z0={z:.2f}, at=({w/2 + 0.03:.2f}, {y:.2f}, 0))")
    windows = "join([" + ", ".join(win_rows) + "])"
    return f"""
walls = box({w}, {d}, {h:.2f}, z0=0) | mat("brick", color="{wall}", grime=.7)
roof = box({w + 0.35}, {d + 0.35}, 0.28, z0={h:.2f}) | mat("concrete", color="{trim}")
cornice = box({w + 0.18}, {d + 0.18}, 0.16, z0={h - 0.16:.2f}) | mat("steel", color="{trim}")
door = box(1.35, 0.10, 2.25, z0=0, at=(0, {-d/2 - 0.04:.2f}, 0)) | mat("plastic", color="#1a2228")
windows = {windows} | mat("plastic", color="#1b2a33", emissive="{glow}", emission=0.42)
sill = box({w - 0.4}, 0.12, 0.10, z0=1.05, at=(0, {-d/2 - 0.05:.2f}, 0)) | mat("concrete", color="{trim}")
ac = box(1.1, 0.7, 0.55, z0={h + 0.28:.2f}, at=({w * 0.22:.2f}, {d * 0.18:.2f}, 0)) | mat("steel", color="#6b7380")
"""


def building_lod1(w: float, d: float, floors: int, wall: str, trim: str, glow: str) -> str:
    h = 3.2 * floors
    bands = []
    for floor in range(floors):
        z = 1.25 + floor * 3.2
        bands.append(f"box({w - 0.8:.2f}, 0.07, 1.15, z0={z:.2f}, at=(0, {-d/2 - 0.03:.2f}, 0))")
        bands.append(f"box({w - 0.8:.2f}, 0.07, 1.15, z0={z:.2f}, at=(0, {d/2 + 0.03:.2f}, 0))")
    return f"""
walls = box({w}, {d}, {h:.2f}, z0=0) | mat("brick", color="{wall}", grime=.55)
roof = box({w + 0.3}, {d + 0.3}, 0.26, z0={h:.2f}) | mat("concrete", color="{trim}")
windows = join([{', '.join(bands)}]) | mat("plastic", color="#1b2a33", emissive="{glow}", emission=0.28)
door = box(1.3, 0.08, 2.2, z0=0, at=(0, {-d/2 - 0.03:.2f}, 0)) | mat("plastic", color="#1a2228")
"""


def building_lod2(w: float, d: float, floors: int, wall: str, trim: str) -> str:
    h = 3.2 * floors
    return f"""
walls = box({w}, {d}, {h:.2f}, z0=0) | mat("brick", color="{wall}", grime=.4)
roof = box({w + 0.2}, {d + 0.2}, 0.22, z0={h:.2f}) | mat("concrete", color="{trim}")
"""


SCENES_SPEC = {
    "minimarket_lod0.pipe": """
walls = box(16.0, 11.0, 4.6, z0=0) | mat("brick", color="#3a4552", grime=.65)
roof = box(16.4, 11.4, 0.32, z0=4.6) | mat("concrete", color="#2a333c")
awning = box(10.5, 1.6, 0.12, z0=3.35, at=(0, -6.1, 0)) | mat("fabric", color="#7a2430")
sign = box(8.4, 0.16, 1.05, z0=3.55, at=(0, -5.62, 0)) | mat("neon", color="#ffcd72", emissive="#ffcd72", emission=1.1)
glass_l = box(4.4, 0.08, 2.3, z0=0.7, at=(-3.5, -5.54, 0)) | mat("glass", color="#87cbe4", emissive="#87cbe4", emission=0.35)
glass_r = box(4.4, 0.08, 2.3, z0=0.7, at=(3.5, -5.54, 0)) | mat("glass", color="#87cbe4", emissive="#87cbe4", emission=0.35)
door = box(2.2, 0.10, 2.6, z0=0, at=(0, -5.55, 0)) | mat("plastic", color="#1d4f78", emissive="#5bdaff", emission=0.25)
stripe = box(16.1, 0.12, 0.18, z0=3.15, at=(0, -5.52, 0)) | mat("steel", color="#ffcd72")
crate = box(1.1, 0.8, 0.9, z0=0, at=(6.4, -6.3, 0)) | mat("wood", color="#695246")
""",
    "minimarket_lod1.pipe": """
walls = box(16.0, 11.0, 4.6, z0=0) | mat("brick", color="#3a4552", grime=.5)
roof = box(16.4, 11.4, 0.3, z0=4.6) | mat("concrete", color="#2a333c")
sign = box(8.4, 0.14, 1.0, z0=3.55, at=(0, -5.6, 0)) | mat("neon", color="#ffcd72", emissive="#ffcd72", emission=0.8)
door = box(2.2, 0.08, 2.6, z0=0, at=(0, -5.54, 0)) | mat("plastic", color="#1d4f78")
""",
    "minimarket_lod2.pipe": """
walls = box(16.0, 11.0, 4.6, z0=0) | mat("brick", color="#3a4552")
roof = box(16.3, 11.3, 0.28, z0=4.6) | mat("concrete", color="#2a333c")
sign = box(8.0, 0.12, 0.9, z0=3.6, at=(0, -5.58, 0)) | mat("neon", color="#c9a15a")
""",
    "car_lod0.pipe": """
body = box(1.72, 4.15, 0.62, z0=0.28) | mat("paint", color="#3d5265", metallic=.25, roughness=.4)
cabin = box(1.52, 2.05, 0.58, z0=0.88, at=(0, -0.15, 0)) | mat("glass", color="#1b2a33", roughness=.12)
hood = box(1.62, 1.15, 0.18, z0=0.86, at=(0, 1.35, 0)) | mat("paint", color="#35485a")
bumper_f = box(1.74, 0.16, 0.22, z0=0.28, at=(0, 2.12, 0)) | mat("steel", color="#596774")
bumper_b = box(1.74, 0.16, 0.22, z0=0.28, at=(0, -2.12, 0)) | mat("steel", color="#596774")
lamp_l = box(0.28, 0.08, 0.12, z0=0.52, at=(-0.58, 2.10, 0)) | mat("neon", color="#ffc874", emissive="#ffc874", emission=0.6)
lamp_r = box(0.28, 0.08, 0.12, z0=0.52, at=(0.58, 2.10, 0)) | mat("neon", color="#ffc874", emissive="#ffc874", emission=0.6)
wheel_fl = cyl(0.32, 0.22, axis=x, at=(-0.86, 1.28, 0.32), segs=16) | mat("rubber", color="#191e22")
wheel_fr = cyl(0.32, 0.22, axis=x, at=(0.86, 1.28, 0.32), segs=16) | mat("rubber", color="#191e22")
wheel_bl = cyl(0.32, 0.22, axis=x, at=(-0.86, -1.28, 0.32), segs=16) | mat("rubber", color="#191e22")
wheel_br = cyl(0.32, 0.22, axis=x, at=(0.86, -1.28, 0.32), segs=16) | mat("rubber", color="#191e22")
""",
    "car_lod1.pipe": """
body = box(1.72, 4.15, 0.70, z0=0.22) | mat("paint", color="#3d5265")
cabin = box(1.50, 1.95, 0.52, z0=0.90, at=(0, -0.12, 0)) | mat("glass", color="#1b2a33")
wheel_l = box(0.22, 3.0, 0.42, z0=0.08, at=(-0.86, 0, 0)) | mat("rubber", color="#191e22")
wheel_r = box(0.22, 3.0, 0.42, z0=0.08, at=(0.86, 0, 0)) | mat("rubber", color="#191e22")
""",
    "car_lod2.pipe": """
body = box(1.7, 4.1, 1.15, z0=0.08) | mat("paint", color="#314454")
""",
    "lamp_lod0.pipe": """
pole = cyl(0.07, 4.4, z0=0, segs=12) | mat("steel", color="#303a42")
arm = box(0.08, 0.85, 0.08, z0=4.28, at=(0, -0.38, 0)) | mat("steel", color="#303a42")
head = box(0.28, 0.55, 0.14, z0=4.18, at=(0, -0.78, 0)) | mat("neon", color="#ffc874", emissive="#ffc874", emission=1.3)
base = cyl(0.16, 0.18, z0=0, segs=12) | mat("steel", color="#232a32")
""",
    "lamp_lod1.pipe": """
pole = cyl(0.08, 4.4, z0=0, segs=8) | mat("steel", color="#303a42")
head = box(0.26, 0.4, 0.16, z0=4.22) | mat("neon", color="#ffc874", emissive="#ffc874", emission=0.9)
""",
    "lamp_lod2.pipe": """
pole = box(0.12, 0.12, 4.5, z0=0) | mat("steel", color="#303a42")
head = box(0.28, 0.28, 0.18, z0=4.4) | mat("neon", color="#c9a15a")
""",
    "trash_lod0.pipe": """
bin = cyl(0.32, 0.78, z0=0, segs=14) | mat("steel", color="#3a4440")
lid = cyl(0.34, 0.07, z0=0.78, segs=14) | mat("steel", color="#566154")
bag = sphere(0.22, at=(0.28, 0.18, 0.18), segs=10) | mat("plastic", color="#2a3130")
""",
    "trash_lod1.pipe": """
bin = cyl(0.32, 0.82, z0=0, segs=8) | mat("steel", color="#3a4440")
""",
    "fence_lod0.pipe": """
rail_a = box(2.4, 0.06, 0.06, z0=0.42) | mat("steel", color="#596774")
rail_b = box(2.4, 0.06, 0.06, z0=1.05) | mat("steel", color="#596774")
post_l = box(0.08, 0.08, 1.35, z0=0, at=(-1.16, 0, 0)) | mat("steel", color="#415057")
post_r = box(0.08, 0.08, 1.35, z0=0, at=(1.16, 0, 0)) | mat("steel", color="#415057")
picket = join([box(0.04, 0.04, 1.22, z0=0.08, at=(x, 0, 0)) for x in (-0.9,-0.6,-0.3,0,0.3,0.6,0.9)]) | mat("steel", color="#4a5560")
""",
    "fence_lod1.pipe": """
rail = box(2.4, 0.07, 1.2, z0=0.1) | mat("steel", color="#4a5560")
""",
}


def add_buildings() -> None:
    styles = {
        "brick": (12.0, 10.0, 4, "#3c4650", "#596774", "#ffc874"),
        "flats": (11.0, 12.0, 5, "#415057", "#6a7380", "#87cbe4"),
        "warehouse": (14.0, 11.0, 2, "#38404a", "#4d5964", "#ffc874"),
        "office": (10.0, 10.0, 6, "#343e48", "#8aa0b0", "#9ad7ea"),
    }
    for name, (w, d, floors, wall, trim, glow) in styles.items():
        SCENES_SPEC[f"{name}_lod0.pipe"] = building_lod0(name, w, d, floors, wall, trim, glow)
        SCENES_SPEC[f"{name}_lod1.pipe"] = building_lod1(w, d, floors, wall, trim, glow)
        SCENES_SPEC[f"{name}_lod2.pipe"] = building_lod2(w, d, floors, wall, trim)


def run_bob(script: Path, glb: Path) -> None:
    cmd = [str(BOB), "eval", "-q", "--scene", "--out", str(glb), str(script)]
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if proc.returncode != 0:
        sys.stderr.write(proc.stdout + proc.stderr)
        raise SystemExit(f"bob failed for {script.name}")
    print(f"wrote {glb.relative_to(ROOT)}")


def main() -> None:
    if not BOB.exists():
        raise SystemExit(f"missing {BOB}")
    add_buildings()
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in SCENES_SPEC.items():
        script = write(name, body)
        glb = OUT / (script.stem + ".glb")
        run_bob(script, glb)
    print(f"{len(SCENES_SPEC)} meshes in {OUT}")


if __name__ == "__main__":
    main()
