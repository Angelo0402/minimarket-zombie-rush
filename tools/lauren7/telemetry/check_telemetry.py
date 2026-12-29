#!/usr/bin/env python3
"""Check ejecutable telemetría Lauren 3: fixture -> plot -> drag detectado.

Sesión fixture rondas 1-15 sanas salvo:
  R7  = 420s con 1 kill            -> long_no_kills
  R11 = 6 muertes                  -> death_spike
Falla (exit 1) si: no genera flow.html/svg, no detecta ambos arrastres,
marca una ronda sana, doble-cuenta round_end, o el HTML trae recursos
externos. También verifica que telemetry.gd expone la API pedida.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import plot_flow  # noqa: E402


def fixture() -> list[dict]:
    ev = [{"type": "session_start", "v": 1, "meta": {"fixture": True}}]
    t = 0.0
    for r in range(1, 16):
        tgt = plot_flow.target_for(r)
        kills, deaths, dur = tgt["kills"], min(tgt["deaths"], 1), tgt["duration_sec"] + 10
        if r == 7:
            kills, deaths, dur = 1, 0, 420
        if r == 11:
            deaths = 6
        earned = spent = 0
        for i in range(kills):
            money = 60 + 10 * r
            earned += money
            ev.append({"type": "kill", "round": r, "phase": "combat",
                       "enemy": "hellhound" if r % 5 == 0 else "zombie",
                       "money_earned": money, "t_sec": t + i})
        for _ in range(deaths):
            ev.append({"type": "death", "round": r, "phase": "combat", "cause": "zombie"})
        # Greed choices repartidas: puerta R2, mystery box R5/R9, perk R8.
        buys = {2: ("door", "puerta_norte", 750), 5: ("mystery_box", "box", 950),
                8: ("perk", "jugger", 2500), 9: ("mystery_box", "box", 950)}
        if r in buys:
            kind, item, cost = buys[r]
            spent += cost
            ev.append({"type": "purchase", "round": r, "kind": kind, "item": item,
                       "cost": cost, "greed": True})
        ev.append({"type": "phase_end", "round": r, "phase": "combat",
                   "duration_sec": dur - 15})
        # round_end con los MISMOS totales: no debe doble-contar.
        ev.append({"type": "round_end", "round": r, "phase": "combat",
                   "duration_sec": dur, "kills": kills, "deaths": deaths,
                   "money_earned": earned, "money_spent": spent})
        t += dur
    ev.append({"type": "session_end", "duration_sec": t})
    return ev


def main() -> int:
    fails = []

    def check(name, ok, detail=""):
        print(f"{'PASS' if ok else 'FAIL'} {name}" + (f" — {detail}" if detail else ""))
        if not ok:
            fails.append(name)

    # API GDScript presente y sin registrar autoload (no tocar project.godot).
    gd = (HERE / "telemetry.gd").read_text(encoding="utf-8")
    for fn in ("record_kill", "record_death", "record_purchase", "record_round_end",
               "record_greed_choice", "start_session", "end_session"):
        check(f"telemetry.gd API {fn}", f"func {fn}(" in gd)
    check("telemetry.gd user://telemetry JSONL",
          'user://telemetry' in gd and "JSON.stringify" in gd and "store_line" in gd)
    check("greed kinds mystery_box/door/perk",
          all(k in gd for k in ("mystery_box", "door", "perk")))

    with tempfile.TemporaryDirectory(prefix="telemetry-check-") as tmp:
        tmp = Path(tmp)
        session = tmp / "session_fixture.jsonl"
        lines = [json.dumps(e) for e in fixture()] + ["{línea rota", ""]
        session.write_text("\n".join(lines), encoding="utf-8")
        out_html, out_svg, out_json = tmp / "flow.html", tmp / "flow.svg", tmp / "summary.json"
        proc = subprocess.run(
            [sys.executable, str(HERE / "plot_flow.py"), str(session),
             "-o", str(out_html), "--svg", str(out_svg), "--json", str(out_json)],
            capture_output=True, text=True)
        print(proc.stdout.strip())
        check("plot_flow exit 0", proc.returncode == 0, proc.stderr.strip()[:200])
        check("flow.html generado", out_html.is_file() and out_html.stat().st_size > 2000,
              f"{out_html.stat().st_size if out_html.exists() else 0} B")
        check("flow.svg generado", out_svg.is_file() and "<svg" in out_svg.read_text(encoding="utf-8"),
              f"{out_svg.stat().st_size if out_svg.exists() else 0} B")

        html_text = out_html.read_text(encoding="utf-8") if out_html.exists() else ""
        check("html autocontenido (sin src/href externo)",
              "src=" not in html_text and "href=" not in html_text)
        check("html marca arrastra + objetivo",
              "arrastra" in html_text and "objetivo" in html_text)

        summary = json.loads(out_json.read_text(encoding="utf-8")) if out_json.exists() else {}
        drag = {(d["round"], d["kind"]) for d in summary.get("drag", [])}
        check("drag R7 long_no_kills", (7, "long_no_kills") in drag, str(sorted(drag)))
        check("drag R11 death_spike", (11, "death_spike") in drag)
        check("sin falsos arrastres", drag == {(7, "long_no_kills"), (11, "death_spike")},
              str(sorted(drag)))
        rounds = {s["round"]: s for s in summary.get("rounds", [])}
        check("rondas 1-15 completas", sorted(rounds) == list(range(1, 16)))
        check("sin doble conteo round_end R5",
              rounds.get(5, {}).get("kills") == plot_flow.target_for(5)["kills"],
              f"kills={rounds.get(5, {}).get('kills')}")
        check("greed choices contadas",
              rounds.get(2, {}).get("greed", {}).get("door") == 1
              and rounds.get(5, {}).get("greed", {}).get("mystery_box") == 1
              and rounds.get(8, {}).get("greed", {}).get("perk") == 1)
        check("dinero neto R8 = ganado-gastado",
              rounds.get(8, {}).get("money_net")
              == rounds.get(8, {}).get("money_earned", 0) - 2500)
        check("línea rota ignorada, no crashea", summary.get("bad_lines") == 1)

    print("RESULT:", "PASS" if not fails else f"FAIL {fails}")
    return 0 if not fails else 1


if __name__ == "__main__":
    raise SystemExit(main())
