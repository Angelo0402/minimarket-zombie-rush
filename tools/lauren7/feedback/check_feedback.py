#!/usr/bin/env python3
"""Check ejecutable del feedback (nota Lauren 1).

Prueba real, no log: crea 6 notas fixture (una por worker) en una carpeta
temporal, corre feedback_router.py como subproceso y verifica que cada nota
cae en su worker en el Markdown, que los JSON son válidos y que la tabla de
rutas del .gd coincide con la del router. También verifica que el autoload SÍ está registrado en project.godot
(ok Angelo 2026-12-29: activar todo).

Uso: python3 check_feedback.py   (exit 0 = PASS, 1 = FAIL)
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import feedback_router  # noqa: E402

FIXTURES = [
    ("El modelo del zombie se ve feo, la textura está rota", "Arte/Mundo"),
    ("Mucho lag en la calle, los fps caen a 20", "Optimización"),
    ("El sonido del disparo no se escucha", "Feel/Sonido"),
    ("En coop la red se cae y el otro no conecta", "Sesión/Red"),
    ("Gameplay: la puerta no abre aunque tengo dinero", "Gameplay"),
    ("Esto se siente raro, no sé qué es", "Chief/QA"),
]

failures: list[str] = []


def check(name: str, ok: bool, detail: str = "") -> None:
    print(f"{'PASS' if ok else 'FAIL'}  {name}" + (f" — {detail}" if detail else ""))
    if not ok:
        failures.append(name)


def main() -> int:
    # 1. Clasificación directa de las 6 fixtures.
    for note, expected in FIXTURES:
        got = feedback_router.classify(note)
        check(f"classify → {expected}", got == expected, f"{note!r} dio {got!r}")

    # 2. Extremo a extremo: JSON fixture en disco → router CLI → Markdown.
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        for i, (note, _expected) in enumerate(FIXTURES):
            report = {
                "version": 1,
                "note": note,
                "worker": "Chief/QA",  # a propósito: el router debe reclasificar
                "timestamp": f"2026-12-29T10:0{i}:00",
                "unix_time": 0,
                "screenshot": f"feedback_fixture{i}.png",
                "player_position": {"x": 1.0, "y": 0.0, "z": 16.1},
                "state": {"wave": 3, "round": 3, "money": 500, "health": 80},
                "scene": "res://main.tscn",
            }
            path = folder / f"feedback_fixture{i}.json"
            path.write_text(json.dumps(report, ensure_ascii=False), encoding="utf-8")
            json.loads(path.read_text(encoding="utf-8"))  # JSON válido o explota
        check("6 JSON fixture válidos", True)

        out = folder / "salida.md"
        proc = subprocess.run(
            [sys.executable, str(HERE / "feedback_router.py"), str(folder), "--out", str(out)],
            capture_output=True, text=True,
        )
        check("router CLI exit 0", proc.returncode == 0, proc.stdout.strip() + proc.stderr.strip())
        markdown = out.read_text(encoding="utf-8") if out.exists() else ""

        # Cada nota aparece bajo el encabezado de su worker (1 por sección).
        sections = {}
        current = None
        for line in markdown.splitlines():
            if line.startswith("## "):
                current = line[3:].rsplit(" (", 1)[0]
                sections[current] = []
            elif current:
                sections[current].append(line)
        for note, expected in FIXTURES:
            body = "\n".join(sections.get(expected, []))
            check(f"Markdown: nota en {expected}", note in body)
        check(
            "Markdown: 6 secciones, 1 reporte cada una",
            all(f"## {w} (1)" in markdown for _n, w in FIXTURES),
        )

    # 3. La tabla de rutas del .gd coincide con la del router.
    gd = (HERE / "feedback_capture.gd").read_text(encoding="utf-8")
    for worker, keywords in feedback_router.ROUTES:
        check(f".gd ruta {worker}", f'"{worker}"' in gd)
        missing = [k for k in keywords if f'"{k}"' not in gd]
        check(f".gd keywords {worker}", not missing, f"faltan {missing}")
    for needle in ("KEY_F2", "user://feedback", "get_viewport().get_texture().get_image()"):
        check(f".gd contiene {needle}", needle in gd)

    # 4. Autoload registrado (ok Angelo 2026-12-29).
    project = HERE.parents[2] / "project.godot"
    registered = project.exists() and "feedback_capture" in project.read_text(encoding="utf-8")
    check("project.godot con autoload de feedback (activado)", registered)

    print(f"\n{'PASS' if not failures else 'FAIL'}: {len(failures)} fallos")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
