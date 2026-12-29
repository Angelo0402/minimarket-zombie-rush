#!/usr/bin/env python3
"""bot_regression.py — checks headless rápidos con presupuesto ~11s (Lauren nota 4).

Corre, en orden:
  1. Todo tools/lauren7/*/check_*.py que exista (cwd = repo, timeout por presupuesto).
  2. Parse GDScript básico con Godot headless si el binario existe:
       godot --headless --path <repo> --check-only --script <main.gd>
     Si la versión de Godot != la del proyecto (ej. binario 4.3, proyecto 4.8)
     y el parse falla, se reporta WARN con ambas versiones — no se esconde y
     no bloquea, porque el fallo puede ser solo de versión. Con versiones
     iguales, un parse roto es FAIL. Godot ausente = WARN skip visible.

Salida: líneas [PASS]/[FAIL]/[WARN]/[SKIP] + resumen. Exit 0 solo si no hay FAIL.
Uso: python3 tools/lauren7/qa/bot_regression.py [--budget 11] [--no-godot]
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

GODOT_RESERVE_S = 3.0  # tiempo guardado del presupuesto para el parse


class Results:
    def __init__(self) -> None:
        self.rows: list[dict] = []

    def add(self, status: str, name: str, secs: float, detail: str = "") -> None:
        self.rows.append({"status": status, "name": name,
                          "secs": round(secs, 2), "detail": detail})
        print(f"[{status}] {name} ({secs:.1f}s)" + (f" — {detail}" if detail else ""))

    @property
    def failed(self) -> bool:
        return any(r["status"] in ("FAIL", "SKIP") for r in self.rows)


def run(cmd: list[str], cwd: Path, timeout: float) -> tuple[int, str, float]:
    t0 = time.monotonic()
    env = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}
    try:
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                           timeout=max(timeout, 0.1), env=env)
        return r.returncode, (r.stdout + r.stderr).strip(), time.monotonic() - t0
    except subprocess.TimeoutExpired as e:
        out = ((e.stdout or b"").decode(errors="replace") if isinstance(e.stdout, bytes)
               else (e.stdout or ""))
        return 124, f"timeout tras {timeout:.1f}s\n{out}".strip(), time.monotonic() - t0


def tail(text: str, n: int = 6) -> str:
    lines = [l for l in text.splitlines() if l.strip()]
    return " | ".join(lines[-n:])[:500]


def run_checks(repo: Path, checks_root: Path, deadline: float,
               reserve: float, res: Results, exclude: set[str]) -> None:
    checks = sorted(p for p in checks_root.glob("*/check_*.py")
                    if p.name not in exclude)
    if not checks:
        res.add("FAIL", "checks", 0.0,
                f"ningún check_*.py en {checks_root}/*/ (sin checks no hay PASS)")
        return
    for check in checks:
        name = f"{check.parent.name}/{check.name}"
        remaining = deadline - time.monotonic() - reserve
        if remaining <= 0.2:
            res.add("SKIP", name, 0.0, "presupuesto agotado antes de correr")
            continue
        code, out, secs = run([sys.executable, str(check)], repo, remaining)
        if code == 0:
            res.add("PASS", name, secs, tail(out, 1))
        else:
            res.add("FAIL", name, secs, f"exit {code}: {tail(out)}")


def version_of(text: str) -> tuple[int, int] | None:
    m = re.search(r"(\d+)\.(\d+)", text or "")
    return (int(m.group(1)), int(m.group(2))) if m else None


def run_godot(repo: Path, godot: Path, gdscript: str,
              deadline: float, res: Results) -> None:
    if not godot.is_file():
        res.add("WARN", "godot-parse", 0.0, f"skip: no existe {godot}")
        return
    script = repo / gdscript
    if not script.is_file():
        res.add("WARN", "godot-parse", 0.0, f"skip: no existe {gdscript} en el repo")
        return
    _, ver_out, _ = run([str(godot), "--version"], repo, 5)
    bin_ver = version_of(ver_out)
    proj = repo / "project.godot"
    proj_ver = None
    if proj.is_file():
        m = re.search(r'config/features=PackedStringArray\("(\d+)\.(\d+)"',
                      proj.read_text(encoding="utf-8", errors="replace"))
        proj_ver = (int(m.group(1)), int(m.group(2))) if m else None
    mismatch = bool(bin_ver and proj_ver and bin_ver != proj_ver)
    ver_txt = (f"godot {'.'.join(map(str, bin_ver)) if bin_ver else '?'}"
               f" vs proyecto {'.'.join(map(str, proj_ver)) if proj_ver else '?'}")
    remaining = deadline - time.monotonic()
    if remaining <= 0.2:
        res.add("SKIP", "godot-parse", 0.0, f"presupuesto agotado ({ver_txt})")
        return
    code, out, secs = run(
        [str(godot), "--headless", "--path", str(repo),
         "--check-only", "--script", str(script)], repo, remaining)
    if code == 0:
        res.add("PASS", "godot-parse", secs,
                f"{gdscript} parsea ({ver_txt})" + ("; ojo versión distinta" if mismatch else ""))
    elif mismatch:
        # Visible, no escondido: puede ser solo la versión, no una regresión.
        res.add("WARN", "godot-parse", secs,
                f"parse falló con versión distinta ({ver_txt}), exit {code}: {tail(out)}")
    else:
        res.add("FAIL", "godot-parse", secs,
                f"{gdscript} no parsea ({ver_txt}), exit {code}: {tail(out)}")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--repo", default=str(Path(__file__).resolve().parents[3]))
    ap.add_argument("--checks-root", help="default: <repo>/tools/lauren7")
    ap.add_argument("--budget", type=float, default=11.0, help="presupuesto total en segundos")
    ap.add_argument("--godot", default=str(Path.home() / "workspace/godot/godot"))
    ap.add_argument("--gdscript", default="main.gd", help="script a parsear (relativo al repo)")
    ap.add_argument("--no-godot", action="store_true")
    ap.add_argument("--exclude", action="append", default=[],
                    help="nombre de check a excluir (repetible)")
    ap.add_argument("--json-out", help="escribir resultados JSON a este archivo")
    a = ap.parse_args(argv)

    repo = Path(a.repo).resolve()
    checks_root = Path(a.checks_root).resolve() if a.checks_root else repo / "tools/lauren7"
    deadline = time.monotonic() + a.budget
    t0 = time.monotonic()
    res = Results()
    print(f"bot_regression: repo={repo} presupuesto={a.budget:.0f}s")
    run_checks(repo, checks_root, deadline,
               0.0 if a.no_godot else GODOT_RESERVE_S, res, set(a.exclude))
    if not a.no_godot:
        run_godot(repo, Path(a.godot).expanduser(), a.gdscript, deadline, res)
    total = time.monotonic() - t0
    n = {s: sum(r["status"] == s for r in res.rows)
         for s in ("PASS", "FAIL", "WARN", "SKIP")}
    verdict = "FAIL" if res.failed else "PASS"
    print(f"[{verdict}] bot_regression: {n['PASS']} pass, {n['FAIL']} fail, "
          f"{n['WARN']} warn, {n['SKIP']} skip, {total:.1f}s de {a.budget:.0f}s")
    if a.json_out:
        Path(a.json_out).write_text(json.dumps(
            {"verdict": verdict, "secs": round(total, 2), "results": res.rows},
            indent=2) + "\n", encoding="utf-8")
    return 1 if res.failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
