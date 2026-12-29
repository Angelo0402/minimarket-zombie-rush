#!/usr/bin/env python3
"""Router de reportes de feedback (nota Lauren 1, asiento Sesión/Red).

Lee una carpeta de reportes feedback_*.json (los que escribe
feedback_capture.gd en user://feedback/), reclasifica cada nota por keywords
y agrupa por worker en un Markdown listo para repartir a los 6 asientos.

Uso:
    python3 feedback_router.py <carpeta_reportes> [--out salida.md]

Sin --out imprime el Markdown por stdout. La tabla de rutas es la misma que
feedback_capture.gd: si cambia una, cambia la otra (check_feedback.py lo
verifica).
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import unicodedata
from pathlib import Path

# Orden = prioridad: la primera ruta con keyword presente gana.
ROUTES: list[tuple[str, list[str]]] = [
    ("Arte/Mundo", ["arte", "modelo", "textura", "malla", "mesh", "visual", "grafico"]),
    ("Optimización", ["fps", "lag", "rendimiento", "tiron", "stutter", "frame", "optimizacion"]),
    ("Feel/Sonido", ["sonido", "audio", "musica", "volumen", "sfx"]),
    ("Sesión/Red", ["red", "coop", "multijugador", "conexion", "servidor", "ping", "lobby", "sesion", "online", "desconect"]),
    ("Gameplay", ["gameplay", "jugabilidad", "puerta", "arma", "zombie", "ronda", "perk", "ventana", "tabla", "municion", "recarga", "dano"]),
]
DEFAULT_WORKER = "Chief/QA"
WORKERS = [worker for worker, _ in ROUTES] + [DEFAULT_WORKER]


def _tokens(text: str) -> list[str]:
    normalized = unicodedata.normalize("NFKD", text.lower().replace("-", ""))
    normalized = "".join(c for c in normalized if not unicodedata.combining(c))
    return re.findall(r"[a-z0-9]+", normalized)


def classify(note: str) -> str:
    """Worker destino según keywords. Misma lógica que classify_note() en GDScript."""
    tokens = _tokens(note)
    for worker, keywords in ROUTES:
        for keyword in keywords:
            for token in tokens:
                # Keyword corta (red, lag, fps) exige token exacto: "redondo"
                # no es red. Las largas aceptan prefijo: modelos→modelo.
                if token == keyword or (len(keyword) > 3 and token.startswith(keyword)):
                    return worker
    return DEFAULT_WORKER


def load_reports(folder: Path) -> tuple[list[dict], list[str]]:
    """Devuelve (reportes válidos ordenados por timestamp, errores)."""
    reports: list[dict] = []
    errors: list[str] = []
    for path in sorted(folder.glob("*.json")):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            errors.append(f"{path.name}: JSON inválido ({exc})")
            continue
        if not isinstance(data, dict) or not str(data.get("note", "")).strip():
            errors.append(f"{path.name}: sin campo 'note'")
            continue
        data["_file"] = path.name
        # El router manda: reclasifica desde la nota, no confía en el worker
        # guardado (puede venir de una tabla de rutas vieja).
        data["worker"] = classify(str(data["note"]))
        reports.append(data)
    reports.sort(key=lambda r: (str(r.get("timestamp", "")), r["_file"]))
    return reports, errors


def group_by_worker(reports: list[dict]) -> dict[str, list[dict]]:
    grouped: dict[str, list[dict]] = {worker: [] for worker in WORKERS}
    for report in reports:
        grouped[report["worker"]].append(report)
    return grouped


def _fmt_state(report: dict) -> str:
    state = report.get("state") or {}
    parts = [
        f"{key}={state[key]}"
        for key in ("wave", "round", "money", "health")
        if state.get(key) is not None
    ]
    return ", ".join(parts) if parts else "sin estado"


def _fmt_position(report: dict) -> str:
    pos = report.get("player_position")
    if not isinstance(pos, dict):
        return "sin posición"
    return "({:.1f}, {:.1f}, {:.1f})".format(
        float(pos.get("x", 0)), float(pos.get("y", 0)), float(pos.get("z", 0))
    )


def render_markdown(reports: list[dict], errors: list[str]) -> str:
    grouped = group_by_worker(reports)
    lines = [
        "# Feedback Minimarket — por worker",
        "",
        f"Reportes: {len(reports)} · Errores: {len(errors)}",
        "",
    ]
    for worker in WORKERS:
        items = grouped[worker]
        lines.append(f"## {worker} ({len(items)})")
        lines.append("")
        if not items:
            lines.append("- (sin reportes)")
        for report in items:
            lines.append(f"- **{report.get('timestamp', '?')}** — {report['note']}")
            shot = report.get("screenshot") or "sin screenshot"
            lines.append(
                f"  - estado: {_fmt_state(report)} · jugador: {_fmt_position(report)}"
                f" · foto: {shot} · archivo: {report['_file']}"
            )
        lines.append("")
    if errors:
        lines.append("## Errores de lectura")
        lines.append("")
        lines.extend(f"- {error}" for error in errors)
        lines.append("")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="carpeta con feedback_*.json")
    parser.add_argument("--out", type=Path, help="escribir el Markdown aquí en vez de stdout")
    args = parser.parse_args(argv)

    if not args.folder.is_dir():
        print(f"FAIL: no es carpeta: {args.folder}", file=sys.stderr)
        return 1
    reports, errors = load_reports(args.folder)
    markdown = render_markdown(reports, errors)
    if args.out:
        args.out.write_text(markdown, encoding="utf-8")
        print(f"OK: {len(reports)} reportes, {len(errors)} errores → {args.out}")
    else:
        print(markdown)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
