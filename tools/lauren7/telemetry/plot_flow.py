#!/usr/bin/env python3
"""plot_flow.py — Flow curve Minimarket desde telemetría JSONL (Lauren 3).

Lee sesión(es) JSONL de telemetry.gd (user://telemetry/*.jsonl) y genera
flow.html autocontenido (SVG inline, cero recursos externos) + flow.svg.

Contra flow curve objetivo rondas 1-15: kills, muertes, dinero
ganado/gastado/neto y duración por ronda. Marca dónde arrastra:
  - long_no_kills : ronda larga con casi sin kills (pace muerto)
  - death_spike   : pico de muertes sobre lo esperado (muro)

Uso:
  python3 plot_flow.py session.jsonl [-o flow.html] [--svg flow.svg]
  python3 plot_flow.py ~/.local/share/godot/.../telemetry/   # dir = todas
  python3 plot_flow.py a.jsonl b.jsonl --json summary.json
Stdlib solamente.
"""
from __future__ import annotations

import argparse
import html
import json
import math
import sys
from pathlib import Path

ROUNDS = list(range(1, 16))
GREED_KINDS = ("mystery_box", "door", "perk")

# Flow curve objetivo: tensión sube, pace se mantiene, economía aprieta.
# kills/duración = lo que una ronda sana debería rendir; deaths = techo sano.
TARGET = {
    r: {
        "kills": round(8 + 3.2 * (r - 1)),          # 8 -> 53
        "deaths": 0 if r <= 4 else (1 if r <= 9 else 2),
        "duration_sec": 75 + 9 * (r - 1),           # 75s -> 201s
        "money_earned": round(600 + 260 * (r - 1)),
    }
    for r in ROUNDS
}


def load_events(paths: list[Path]) -> tuple[list[dict], int]:
    events, bad = [], 0
    files: list[Path] = []
    for p in paths:
        if p.is_dir():
            files += sorted(p.glob("*.jsonl"))
        elif p.is_file():
            files.append(p)
        else:
            print(f"aviso: no existe {p}", file=sys.stderr)
    for f in files:
        for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                ev = json.loads(line)
            except json.JSONDecodeError:
                bad += 1
                continue
            if isinstance(ev, dict):
                events.append(ev)
            else:
                bad += 1
    return events, bad


def _num(v, default=0.0) -> float:
    try:
        n = float(v)
    except (TypeError, ValueError):
        return default
    return n if math.isfinite(n) else default


def aggregate(events: list[dict]) -> dict[int, dict]:
    """Por ronda. Eventos sueltos mandan; round_end aporta duración y
    rellena solo si la ronda no tuvo eventos sueltos (sin doble conteo)."""
    rounds = {
        r: {"round": r, "kills": 0, "deaths": 0, "money_earned": 0,
            "money_spent": 0, "purchases": 0, "duration_sec": 0.0,
            "greed": {k: 0 for k in GREED_KINDS}, "phases": {},
            "_loose": False}
        for r in ROUNDS
    }

    def slot(r: int) -> dict:
        if r not in rounds:  # rondas >15 también se grafican
            rounds[r] = {"round": r, "kills": 0, "deaths": 0, "money_earned": 0,
                         "money_spent": 0, "purchases": 0, "duration_sec": 0.0,
                         "greed": {k: 0 for k in GREED_KINDS}, "phases": {},
                         "_loose": False}
        return rounds[r]

    for ev in events:
        r = int(_num(ev.get("round"), 0))
        if r < 1:
            continue
        s, t = slot(r), str(ev.get("type", ""))
        if t == "kill":
            s["kills"] += 1
            s["money_earned"] += int(_num(ev.get("money_earned")))
            s["_loose"] = True
        elif t == "death":
            s["deaths"] += 1
            s["_loose"] = True
        elif t == "purchase":
            cost = int(_num(ev.get("cost", ev.get("money_spent"))))
            s["purchases"] += 1
            s["money_spent"] += cost
            if ev.get("kind") in GREED_KINDS:
                s["greed"][ev["kind"]] += 1
            s["_loose"] = True
        elif t == "money_earned":
            s["money_earned"] += int(_num(ev.get("amount")))
            s["_loose"] = True
        elif t == "phase_end":
            name = str(ev.get("phase") or "combat")[:32]
            s["phases"][name] = s["phases"].get(name, 0.0) + _num(ev.get("duration_sec"))
        elif t == "round_end":
            s["duration_sec"] = max(s["duration_sec"], _num(ev.get("duration_sec")))
            if not s["_loose"]:  # sesión que solo guardó resúmenes
                s["kills"] = max(s["kills"], int(_num(ev.get("kills"))))
                s["deaths"] = max(s["deaths"], int(_num(ev.get("deaths"))))
                s["money_earned"] = max(s["money_earned"], int(_num(ev.get("money_earned"))))
                s["money_spent"] = max(s["money_spent"], int(_num(ev.get("money_spent"))))
                s["purchases"] = max(s["purchases"], int(_num(ev.get("purchases"))))
                for k, v in (ev.get("greed_choices") or {}).items():
                    if k in GREED_KINDS:
                        s["greed"][k] = max(s["greed"][k], int(_num(v)))
    for s in rounds.values():
        s.pop("_loose", None)
        s["money_net"] = s["money_earned"] - s["money_spent"]
        s["kills_per_min"] = round(s["kills"] / (s["duration_sec"] / 60), 2) \
            if s["duration_sec"] > 0 else 0.0
    return dict(sorted(rounds.items()))


def target_for(r: int) -> dict:
    if r in TARGET:
        return TARGET[r]
    last = TARGET[15]
    return {"kills": last["kills"] + 3 * (r - 15), "deaths": 2,
            "duration_sec": last["duration_sec"] + 9 * (r - 15),
            "money_earned": last["money_earned"] + 260 * (r - 15)}


def detect_drag(rounds: dict[int, dict]) -> list[dict]:
    """Dónde arrastra: ronda larga sin kills, o pico de muertes."""
    drag = []
    for r, s in rounds.items():
        if s["duration_sec"] <= 0 and s["kills"] == 0 and s["deaths"] == 0:
            continue  # ronda no jugada
        tgt = target_for(r)
        long_round = s["duration_sec"] >= max(150.0, 1.8 * tgt["duration_sec"])
        few_kills = s["kills"] <= max(2, 0.35 * tgt["kills"]) or \
            (s["duration_sec"] >= 150 and s["kills_per_min"] < 1.0)
        if long_round and few_kills:
            drag.append({"round": r, "kind": "long_no_kills",
                         "detail": f"{s['duration_sec']:.0f}s (objetivo "
                                   f"{tgt['duration_sec']}s) con {s['kills']} kills "
                                   f"(objetivo {tgt['kills']}, {s['kills_per_min']}/min)"})
        if s["deaths"] >= 3 and s["deaths"] > tgt["deaths"] + 2:
            drag.append({"round": r, "kind": "death_spike",
                         "detail": f"{s['deaths']} muertes (techo sano "
                                   f"{tgt['deaths']}) en {s['duration_sec']:.0f}s, "
                                   f"{s['kills']} kills"})
    return drag


# ------------------------------------------------------------------ SVG

def _panel(x, y, w, h, title, series, drag_rounds, rounds_list):
    """series: [(label, color, [values], kind)] kind=bar|line|target."""
    vals = [v for _, _, vs, _ in series for v in vs] or [0]
    lo, hi = min(0.0, min(vals)), max(vals) * 1.15 or 1.0
    if hi == lo:
        hi = lo + 1
    px, py, pw, ph = x + 44, y + 26, w - 56, h - 52
    n = max(1, len(rounds_list))
    step = pw / n

    def Y(v):
        return py + ph - (v - lo) / (hi - lo) * ph

    out = [f'<text x="{x}" y="{y + 14}" class="t">{html.escape(title)}</text>']
    for frac in (0.0, 0.5, 1.0):
        v = lo + (hi - lo) * frac
        out.append(f'<line x1="{px}" y1="{Y(v):.1f}" x2="{px + pw}" y2="{Y(v):.1f}" class="grid"/>'
                   f'<text x="{px - 4}" y="{Y(v) + 3:.1f}" class="ax" text-anchor="end">{v:.0f}</text>')
    if lo < 0:
        out.append(f'<line x1="{px}" y1="{Y(0):.1f}" x2="{px + pw}" y2="{Y(0):.1f}" class="zero"/>')
    for i, r in enumerate(rounds_list):
        cx = px + step * (i + 0.5)
        if r in drag_rounds:
            out.append(f'<rect x="{px + step * i:.1f}" y="{py}" width="{step:.1f}" '
                       f'height="{ph}" class="drag"/>'
                       f'<text x="{cx:.1f}" y="{py + 11}" class="dragt" text-anchor="middle">arrastra</text>')
        out.append(f'<text x="{cx:.1f}" y="{py + ph + 14}" class="ax" text-anchor="middle">{r}</text>')
    bars = [s for s in series if s[3] == "bar"]
    for bi, (label, color, vs, _) in enumerate(bars):
        bw = min(14.0, step * 0.72 / max(1, len(bars)))
        for i, v in enumerate(vs):
            cx = px + step * (i + 0.5) + (bi - (len(bars) - 1) / 2) * bw
            top, bot = Y(max(v, 0.0)), Y(min(v, 0.0))
            out.append(f'<rect x="{cx - bw / 2:.1f}" y="{top:.1f}" width="{bw:.1f}" '
                       f'height="{max(1.0, bot - top):.1f}" fill="{color}"><title>'
                       f'R{rounds_list[i]} {html.escape(label)}: {v:.0f}</title></rect>')
    for label, color, vs, kind in series:
        if kind == "bar":
            continue
        pts = " ".join(f"{px + step * (i + 0.5):.1f},{Y(v):.1f}" for i, v in enumerate(vs))
        dash = ' stroke-dasharray="5 4"' if kind == "target" else ""
        out.append(f'<polyline points="{pts}" fill="none" stroke="{color}" '
                   f'stroke-width="2"{dash}><title>{html.escape(label)}</title></polyline>')
        for i, v in enumerate(vs):
            out.append(f'<circle cx="{px + step * (i + 0.5):.1f}" cy="{Y(v):.1f}" r="2.6" '
                       f'fill="{color}"><title>R{rounds_list[i]} {html.escape(label)}: {v:.0f}</title></circle>')
    lx = px
    for label, color, _, kind in series:
        out.append(f'<rect x="{lx}" y="{y + 4}" width="10" height="10" fill="{color}"/>'
                   f'<text x="{lx + 14}" y="{y + 13}" class="ax">{html.escape(label)}</text>')
        lx += 14 + 7.2 * len(label) + 16
    return "\n".join(out)


def render_svg(rounds: dict[int, dict], drag: list[dict]) -> str:
    rl = list(rounds.keys())
    drag_rounds = {d["round"] for d in drag}
    W, H = 980, 760
    panels = [
        _panel(16, 44, W - 32, 168, "Kills por ronda vs objetivo",
               [("kills", "#e8b33d", [rounds[r]["kills"] for r in rl], "bar"),
                ("objetivo kills", "#8a93a6", [target_for(r)["kills"] for r in rl], "target")],
               drag_rounds, rl),
        _panel(16, 224, W - 32, 168, "Muertes por ronda vs techo sano",
               [("muertes", "#e5484d", [rounds[r]["deaths"] for r in rl], "bar"),
                ("techo sano", "#8a93a6", [target_for(r)["deaths"] for r in rl], "target")],
               drag_rounds, rl),
        _panel(16, 404, W - 32, 168, "Dinero por ronda ($ ganado / gastado / neto)",
               [("ganado", "#46a758", [rounds[r]["money_earned"] for r in rl], "bar"),
                ("gastado", "#f76b15", [-rounds[r]["money_spent"] for r in rl], "bar"),
                ("neto", "#e8e8e8", [rounds[r]["money_net"] for r in rl], "line")],
               drag_rounds, rl),
        _panel(16, 584, W - 32, 168, "Duración por ronda (s) vs objetivo",
               [("duración", "#3e9bdc", [rounds[r]["duration_sec"] for r in rl], "bar"),
                ("objetivo s", "#8a93a6", [target_for(r)["duration_sec"] for r in rl], "target")],
               drag_rounds, rl),
    ]
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" role="img" aria-label="Flow curve Minimarket">
<style>
 .t{{font:600 14px system-ui,sans-serif;fill:#f2f2f2}}
 .ax{{font:11px system-ui,sans-serif;fill:#b8bec9}}
 .grid{{stroke:#333a47;stroke-width:1}} .zero{{stroke:#6b7280;stroke-width:1}}
 .drag{{fill:#e5484d;opacity:.16}}
 .dragt{{font:700 10px system-ui,sans-serif;fill:#ff8589}}
</style>
<rect width="{W}" height="{H}" fill="#14171d"/>
<text x="16" y="26" class="t">Minimarket — flow curve (rondas {rl[0]}-{rl[-1]}) · franja roja = arrastra</text>
{chr(10).join(panels)}
</svg>'''


def render_html(rounds, drag, meta: dict) -> str:
    svg = render_svg(rounds, drag)
    drag_by_round: dict[int, list[str]] = {}
    for d in drag:
        drag_by_round.setdefault(d["round"], []).append(f"{d['kind']}: {d['detail']}")
    rows = []
    for r, s in rounds.items():
        tgt = target_for(r)
        greed = " · ".join(f"{k}:{v}" for k, v in s["greed"].items() if v) or "—"
        mark = "<br>".join(html.escape(x) for x in drag_by_round.get(r, [])) or "—"
        cls = ' class="drag-row"' if r in drag_by_round else ""
        rows.append(
            f"<tr{cls}><td>{r}</td><td>{s['kills']}/{tgt['kills']}</td>"
            f"<td>{s['deaths']}/{tgt['deaths']}</td>"
            f"<td>{s['duration_sec']:.0f}/{tgt['duration_sec']}s</td>"
            f"<td>{s['kills_per_min']}</td>"
            f"<td>${s['money_earned']}</td><td>${s['money_spent']}</td>"
            f"<td>${s['money_net']}</td><td>{html.escape(greed)}</td><td>{mark}</td></tr>")
    drag_list = "".join(
        f"<li><b>Ronda {d['round']}</b> — {html.escape(d['kind'])}: {html.escape(d['detail'])}</li>"
        for d in drag) or "<li>Sin arrastre detectado: el flow aguanta 1-15.</li>"
    return f'''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Minimarket — flow curve</title>
<style>
 body{{background:#14171d;color:#f2f2f2;font:15px/1.5 system-ui,sans-serif;margin:24px}}
 h1{{font-size:20px}} .sub{{color:#b8bec9}}
 table{{border-collapse:collapse;margin-top:16px;font-size:13px}}
 th,td{{border:1px solid #333a47;padding:5px 8px;text-align:right}}
 th:first-child,td:last-child{{text-align:left}}
 .drag-row{{background:rgba(229,72,77,.16)}}
 svg{{max-width:100%;height:auto}}
</style></head><body>
<h1>Minimarket — flow curve vs objetivo</h1>
<p class="sub">{meta['events']} eventos · {meta['bad_lines']} líneas inválidas ignoradas ·
objetivo: kills 8→53, duración 75→201s, techo muertes 0/1/2 (R1-4/5-9/10-15).
Arrastra = ronda ≥1.8× objetivo (mín 150s) con ≤35% kills objetivo, o muertes ≥3 y &gt;techo+2.</p>
{svg}
<h2>Dónde arrastra</h2><ul>{drag_list}</ul>
<table><tr><th>Ronda</th><th>Kills/obj</th><th>Muertes/techo</th><th>Duración/obj</th>
<th>Kills/min</th><th>Ganado</th><th>Gastado</th><th>Neto</th><th>Greed choices</th><th>Arrastre</th></tr>
{''.join(rows)}</table>
</body></html>'''


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("inputs", nargs="+", help="JSONL de sesión o directorio con *.jsonl")
    ap.add_argument("-o", "--out", default="flow.html")
    ap.add_argument("--svg", default=None, help="ruta flow.svg (defecto: junto al html)")
    ap.add_argument("--json", default=None, help="resumen JSON (rondas + drag)")
    args = ap.parse_args(argv)

    events, bad = load_events([Path(p) for p in args.inputs])
    if not events:
        print("error: cero eventos válidos", file=sys.stderr)
        return 2
    rounds = aggregate(events)
    drag = detect_drag(rounds)
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(render_html(rounds, drag, {"events": len(events), "bad_lines": bad}),
                   encoding="utf-8")
    svg_path = Path(args.svg) if args.svg else out.with_suffix(".svg")
    svg_path.write_text(render_svg(rounds, drag), encoding="utf-8")
    if args.json:
        Path(args.json).write_text(json.dumps(
            {"rounds": [rounds[r] for r in sorted(rounds)], "drag": drag,
             "events": len(events), "bad_lines": bad}, indent=2, ensure_ascii=False),
            encoding="utf-8")
    print(f"eventos={len(events)} inválidas={bad} rondas={min(rounds)}-{max(rounds)} "
          f"arrastra={[d['round'] for d in drag]}")
    for d in drag:
        print(f"  ARRASTRA R{d['round']} {d['kind']}: {d['detail']}")
    print(f"html={out} ({out.stat().st_size} B) svg={svg_path} ({svg_path.stat().st_size} B)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
