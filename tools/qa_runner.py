#!/usr/bin/env python3
"""QA runner for Minimarket: Zombie Rush (PRUEBA).

Repeatable, gameplay-untouching checks:
  1. move + fire at the same time (two fingers / multitouch)
  2. camera switch mid-run + wall corners / doorframes
  3. dense Night District wave + FPS record
  4. skeleton 15 bones + walk/run locomotion (bloque c33fcd3)
  5. combat: knife/flinch, grenades, attack timeline, reload
  6. coop economy: authority, paid door, barricade, wall weapon,
     round director, session seats
  7. HUD layout + night elite/waves + gamepad + shop
  8. CC0 GLB zombie assets present + license (bloque a374e8c);
     capture scripts need a viewport, so they stay manual/GIF-only
     and are never run headless here.

It reuses the existing tests/ smoke scripts. Default is a dry run
(discovery only). Pass --run to actually invoke Godot headless.
Device FPS is never invented: without a measured Galaxy run the
report says "pendiente en dispositivo".

Usage (from repo root):
    python3 tools/qa_runner.py                 # dry run, writes report
    GODOT_BIN=/path/to/godot python3 tools/qa_runner.py --run
    python3 tools/qa_runner.py --run --timeout 120

Exit code: 0 = all executed checks passed (or dry run),
           1 = an executed check failed / timed out,
           2 = --run requested but no Godot binary found.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

# Existing smoke tests in the repo, grouped by check. Bloque 2
# (Chief/QA): groups 4-8 cover the skeleton/locomotion, combat,
# coop-economy, HUD/night and CC0 GLB blocks on top of v0.49.
CHECKS = [
    {
        "id": "move_fire_two_fingers",
        "title": "Mover y disparar a la vez (dos dedos)",
        "scripts": [
            "tests/native_multitouch_smoke.gd",
            "tests/mobile_controls_smoke.gd",
            "tests/v43_dual_input_qa.gd",
        ],
        "manual": [
            "Galaxy: pulgar izquierdo mueve, derecho apunta/dispara, 60 s sin soltar.",
            "Verificar: no se cancela el disparo al mover, no hay look invertido.",
        ],
    },
    {
        "id": "camera_switch_corners",
        "title": "Cambio de cámara en partida + esquinas/marcos",
        "scripts": [
            "tests/quick_camera_smoke.gd",
            "tests/camera_modes_settings_smoke.gd",
            "tests/camera_cutaway_smoke.gd",
            "tests/night_camera_switch_smoke.gd",
        ],
        "manual": [
            "Galaxy: cambiar cámara pegado a pared, esquina y marco de puerta.",
            "Verificar: sin clipping a través de pared, sin salto de mira.",
        ],
    },
    {
        "id": "night_dense_wave_fps",
        "title": "Oleada densa Night District + FPS",
        "scripts": [
            "tests/horde_smoke.gd",
            "tests/night_gameplay_smoke.gd",
            "tests/crowd_benchmark.tscn",
            "tests/pause_fps.gd",
        ],
        "manual": [
            "Galaxy S26 Ultra: 5-10 min de juego antes de medir, contador visible,",
            "sin grabar durante la medición. Anotar versión, cámara, ajustes,",
            "FPS sostenidos y caídas. Meta 60 sostenidos; 120 es extra.",
        ],
    },
    {
        "id": "skeleton_locomotion_bloque",
        "title": "Skeleton 15 huesos + locomoción walk/run",
        "scripts": [
            "tests/character_skeleton_smoke.gd",
            "tests/locomotion_smoke.gd",
            "tests/approved_motion_smoke.gd",
            "tests/player_dash_smoke.gd",
        ],
        "manual": [
            "Gameplay real: piernas/brazos caminan, rodilla/codo doblan,",
            "parada sin snap. GIF real antes de APK, no fixture.",
        ],
    },
    {
        "id": "combat_bloque",
        "title": "Combate: cuchillo/flinch, granadas, timeline, recarga",
        "scripts": [
            "tests/knife_smoke.gd",
            "tests/grenades_smoke.gd",
            "tests/zombie_attack_timeline_smoke.gd",
            "tests/combat_feedback_smoke.gd",
            "tests/armory_reload_smoke.gd",
        ],
        "manual": [
            "Galaxy: cuchillo inicio, granadas 2, flinch al golpear.",
            "Verificar: sin letras grandes flotantes.",
        ],
    },
    {
        "id": "coop_economy_bloque",
        "title": "Coop/economía: autoridad, puerta, tablas, pared, rondas",
        "scripts": [
            "tests/authority_smoke.gd",
            "tests/paid_door_smoke.gd",
            "tests/window_barricade_smoke.gd",
            "tests/wall_weapon_smoke.gd",
            "tests/round_director_smoke.gd",
            "tests/coop_session_smoke.gd",
        ],
        "manual": [
            "Verificar: $10/tabla una vez, puerta pagada una vez,",
            "dinero propio por jugador, lobby separado 2-4.",
        ],
    },
    {
        "id": "hud_night_bloque",
        "title": "HUD + noche: layout, élite, oleadas, gamepad, tienda",
        "scripts": [
            "tests/hud_layout_smoke.gd",
            "tests/night_elite_smoke.gd",
            "tests/waves_smoke.gd",
            "tests/gamepad_smoke.gd",
            "tests/shop_interaction_smoke.gd",
        ],
        "manual": [
            "Galaxy: barra roja sin corazones, pistola baja, HUD legible.",
            "Gamepad: sin prompts de teclado ni cursor.",
        ],
    },
    {
        "id": "cc0_glb_zombies_bloque",
        "title": "Zombies CC0 GLB: assets + licencia (a374e8c)",
        "scripts": [],
        "files": [
            "assets/zombies/zombie_grocer.glb",
            "assets/zombies/zombie_red_dress.glb",
            "assets/zombies/zombie_cop.glb",
            "assets/zombies/LICENSE-CC0.txt",
        ],
        "manual": [
            "Gameplay real (GIF): grocer/red dress/cop shamble en calle.",
            "Capture tests/cc0_zombie_capture.gd es viewport/GIF, no headless.",
            "Galaxy: FPS con GLB pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque4 unificada2: grupos 1-8 = QA35 baseline comparable;
        # este grupo suma los smokes b3 integrados (total 40).
        "id": "bloque4_unificada2",
        "title": "Bloque4: variedad 10 zombies, strafe/clock, multiplayer entry, feel wiring, GLB motion",
        "scripts": [
            "tests/zombie_variety_smoke.gd",
            "tests/strafe_backpedal_clock_smoke.gd",
            "tests/multiplayer_entry_smoke.gd",
            "tests/feel_profile_smoke.gd",
            "tests/glb_zombie_motion_smoke.gd",
        ],
        "manual": [
            "Gameplay real GIF: variedad siluetas + strafe/backpedal + muzzle feel.",
            "Multiplayer PRUEBA host lobby, Find Match entre redes aun no activo.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque5 unificada3: gameplay QA fixes + LAN join + props CC0
        # + opt ETC2 + rain duck (capture viewport, no headless).
        "id": "bloque5_unificada3",
        "title": "Bloque5: cover/alarm/recap, LAN join, props CC0, ETC2 10 zombies",
        "scripts": [
            "tests/enemy_cover_navigation_smoke.gd",
            "tests/lan_join_smoke.gd",
            "tests/cc0_props_smoke.gd",
            "tests/opt_etc2_probe.gd",
        ],
        "manual": [
            "Gameplay real GIF: props CC0 + zombies + disparo hombro.",
            "Rain duck: tests/rain_duck_capture.gd Xvfb (audio, no headless).",
            "LAN 2 instancias: tests/lan_two_instance.sh codigo+IP.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque6 unificada4: gameplay mystery/perks/trap + arte HUD
        # hombro/MIC + feel audio knife/dry/reload/limiter.
        "id": "bloque6_unificada4",
        "title": "Bloque6: mystery crate/perks/trap, HUD hombro sin top-down, feel audio",
        "scripts": [
            "tests/market_loop_smoke.gd",
            "tests/arte_b5_hud_smoke.gd",
            "tests/feel_audio_smoke.gd",
        ],
        "manual": [
            "Gameplay real GIF: crate/perk/trap + HUD limpio hombro + disparo.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque7 unificada5: gameplay boss11/dogs + opt props decimados
        # ETC2/zombie512 + feel night audio (ambient/dog/boss).
        "id": "bloque7_unificada5",
        "title": "Bloque7: boss11/perros fog+alarma, props decimados, night audio",
        "scripts": [
            "tests/bloque6_special_smoke.gd",
            "tests/bloque7_unificada5_smoke.gd",
        ],
        "manual": [
            "Gameplay real GIF: props acera + perros niebla + jefe, hombro.",
            "Oido Angelo: ambient bajo lluvia, alarma perros, sting jefe.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque7 gameplay: endless director specials + revive/down crawl.
        "id": "bloque7_gameplay",
        "title": "Bloque7: endless loop director specials, revive/down crawl",
        "scripts": [
            "tests/bloque7_endless_revive_smoke.gd",
            "tests/bloque6_special_smoke.gd",
        ],
        "manual": [
            "Gameplay real GIF: endless r4->break->dogs5 auto, down crawl, revive circle, revived half HP.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
    {
        # Bloque8 gameplay: menu ENDLESS entry + hellhound rounds/ember.
        "id": "bloque8_gameplay",
        "title": "Bloque8: boton ENDLESS menu, hellhounds 5/10/15, ember pop",
        "scripts": [
            "tests/bloque8_endless_menu_hellhound_smoke.gd",
            "tests/bloque7_endless_revive_smoke.gd",
        ],
        "manual": [
            "Gameplay real GIF: menu ENDLESS -> ronda1 -> perros5 niebla -> ember pop.",
            "Galaxy FPS pendiente en dispositivo, cero inventado.",
        ],
    },
]


def find_godot() -> str | None:
    env = os.environ.get("GODOT_BIN")
    if env and Path(env).is_file():
        return env
    for name in ("godot", "godot4", "Godot"):
        found = shutil.which(name)
        if found:
            return found
    return None


def redact(text: str, root: Path) -> str:
    # Fresh-profile runs set HOME elsewhere, so also scrub any /home/<user>
    # prefix (e.g. an absolute GODOT_BIN) or the report leaks machine paths.
    text = text.replace(str(root), "<repo>").replace(str(Path.home()), "<home>")
    return re.sub(r"/home/[^/\s\"']+", "<home>", text)

def preflight(godot: str, root: Path, timeout: int) -> dict:
    """Require Godot 4.8 + clean import before any test. Redact paths."""
    ver = subprocess.run([godot, "--version"], capture_output=True, text=True, timeout=30)
    version = (ver.stdout or ver.stderr).strip()
    ok_version = version.startswith("4.8.")
    imp = {"status": "skipped", "exit_code": None}
    if ok_version:
        proc = subprocess.run([godot, "--headless", "--path", str(root), "--editor", "--import", "--quit"],
                              capture_output=True, text=True, timeout=timeout, cwd=root)
        imp = {"status": "pass" if proc.returncode == 0 else "fail",
               "exit_code": proc.returncode,
               "stderr_tail": redact(proc.stderr[-1000:], root)}
    return {"godot_version": version, "version_ok": ok_version, "import": imp}

def run_script(godot: str, root: Path, script: str, timeout: int) -> dict:
    cmd = [godot, "--headless", "--path", str(root), "--fixed-fps", "60"] + (["--quit-after", "20000", f"res://{script}"] if script.endswith(".tscn") else ["--script", f"res://{script}"])
    started = time.monotonic()
    try:
        proc = subprocess.run(
            cmd, capture_output=True, text=True, timeout=timeout, cwd=root
        )
        return {
            "script": script,
            "command": redact(" ".join(cmd), root),
            "exit_code": proc.returncode,
            "seconds": round(time.monotonic() - started, 2),
            "stdout_tail": redact(proc.stdout[-2000:], root),
            "stderr_tail": redact(proc.stderr[-2000:], root),
            "status": "pass" if proc.returncode == 0 else "fail",
        }
    except subprocess.TimeoutExpired:
        return {
            "script": script,
            "command": redact(" ".join(cmd), root),
            "exit_code": None,
            "seconds": timeout,
            "stdout_tail": "",
            "stderr_tail": f"timeout after {timeout}s",
            "status": "timeout",
        }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--run", action="store_true", help="invoke Godot headless")
    ap.add_argument("--root", default=".", help="repo root (default: cwd)")
    ap.add_argument("--timeout", type=int, default=120)
    ap.add_argument("--out", default="qa_report.json")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    godot = find_godot() if args.run else None
    if args.run and not godot:
        print("ERROR: --run sin binario Godot (define GODOT_BIN).", file=sys.stderr)
        return 2

    report = {
        "label": "PRUEBA",
        "mode": "run" if args.run else "dry-run",
        "godot_bin": "<redacted>" if godot else None,
        "device_fps": "pendiente en dispositivo",
        "checks": [],
    }
    failed = False
    if args.run:
        report["preflight"] = preflight(godot, root, args.timeout)
        pf = report["preflight"]
        print(f"preflight: {pf['godot_version']} import={pf['import']['status']}")
        if not pf["version_ok"] or pf["import"]["status"] != "pass":
            report["checks"] = []
            (root / args.out).write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")
            print("ERROR: preflight Godot 4.8/import falló.", file=sys.stderr)
            return 1
    for check in CHECKS:
        entry = {"id": check["id"], "title": check["title"],
                 "manual": check["manual"], "results": []}
        for script in check["scripts"]:
            exists = (root / script).is_file()
            if not exists:
                entry["results"].append(
                    {"script": script, "status": "missing"})
                failed = True
                continue
            if not args.run:
                entry["results"].append(
                    {"script": script, "status": "discovered (dry-run)"})
                continue
            result = run_script(godot, root, script, args.timeout)
            entry["results"].append(result)
            if result["status"] != "pass":
                failed = True
        for rel in check.get("files", []):
            path = root / rel
            size = path.stat().st_size if path.is_file() else 0
            status = "pass" if size > 0 else "missing"
            if status != "pass":
                failed = True
            entry["results"].append(
                {"script": rel, "status": status, "bytes": size})
        report["checks"].append(entry)

    results = [r for c in report["checks"] for r in c["results"]]
    report["summary"] = {
        "total": len(results),
        "pass": sum(r["status"] == "pass" for r in results),
        "fail": sum(r["status"] not in ("pass", "discovered (dry-run)")
                    for r in results),
        "groups": len(report["checks"]),
    }
    out = root / args.out
    out.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")
    for check in report["checks"]:
        print(f"[{check['id']}] {check['title']}")
        for r in check["results"]:
            print(f"  {r['status']:>20}  {r['script']}")
    print(f"summary: {report['summary']}")
    print(f"device_fps: {report['device_fps']}")
    print(f"report: {out}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
