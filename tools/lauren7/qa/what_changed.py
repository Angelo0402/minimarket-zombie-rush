#!/usr/bin/env python3
"""what_changed.py — lista plana de cambios desde la última sesión (Lauren nota 5).

Uso:
  python3 tools/lauren7/qa/what_changed.py                 # desde ref guardada
  python3 tools/lauren7/qa/what_changed.py --since 8063b35 # desde una ref
  python3 tools/lauren7/qa/what_changed.py --save          # lista y guarda HEAD
  python3 tools/lauren7/qa/what_changed.py --format txt --out /tmp/cambios.txt

La ref de la última sesión se guarda por defecto en
<git-dir>/lauren7-what-changed.json (no se commitea). Sin ref guardada ni
--since, se muestran los últimos 10 commits y se avisa.
Solo lee git (log/status); nunca toca archivos del juego.
"""
from __future__ import annotations

import argparse
import datetime
import json
import re
import subprocess
import sys
from pathlib import Path

# Heurística path -> qué testear. Primera regla que matchea por archivo;
# se juntan sin duplicar. Orden: lo específico antes que lo genérico.
RULES: list[tuple[re.Pattern, str]] = [
    (re.compile(r"(^|/)main\.gd$"), "arranque Title->Play, ronda 1 completa, sin errores en consola"),
    (re.compile(r"hud|combat_feedback|pause_panel", re.I), "HUD legible en gameplay real, sin letras grandes flotantes"),
    (re.compile(r"lighting|atmosphere|night", re.I), "noche: visibilidad, linterna/luces, zombies distinguibles"),
    (re.compile(r"mystery|box", re.I), "Mystery Box: costo, luz, arma al azar, recoger arma"),
    (re.compile(r"shop|perk|arsenal|weapon", re.I), "compra de arma/perk: dinero descuenta, efecto aplica"),
    (re.compile(r"coop|multiplayer|network|lobby|menu", re.I), "Title->Lobby->Play; co-op 2 jugadores: join, revive, ronda compartida"),
    (re.compile(r"levels?/|district|world|map", re.I), "mapa jugable: colisiones, puertas, ventanas/tablas, sin huecos"),
    (re.compile(r"operator|player|character|wardrobe", re.I), "jugador humano: caminar/correr/strafe, mismo en lobby y juego"),
    (re.compile(r"zombie|dog|boss|hellhound", re.I), "spawn, persecución, daño y muerte del enemigo; ronda avanza"),
    (re.compile(r"audio/|\.(wav|mp3|ogg)$", re.I), "sonido en gameplay: volumen, sin cortes ni loops rotos"),
    (re.compile(r"\.(glb|gltf|png|jpg|jpeg|webp|tscn|tres)$", re.I), "ver el asset en gameplay real (360 si es modelo), escala y textura"),
    (re.compile(r"project\.godot$|export_presets"), "arranque del proyecto y settings de export intactos"),
    (re.compile(r"tests?/|tools/|check_.*\.py$"), "correr el check relacionado (bot_regression.py)"),
    (re.compile(r"\.md$|^docs/"), "solo lectura: nada que testear en juego"),
    (re.compile(r"\.gd$|\.gdshader$"), "parse GDScript + gameplay del sistema tocado"),
]
FALLBACK = "smoke test: Title->Play, ronda 1, sin errores"


def git(repo: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["git", "-C", str(repo), "-c", "core.fsmonitor=false", *args],
        capture_output=True, text=True, timeout=30,
    )


def hints_for(paths: list[str]) -> list[str]:
    out: list[str] = []
    for p in paths:
        for rx, hint in RULES:
            if rx.search(p):
                if hint not in out:
                    out.append(hint)
                break
    return out or [FALLBACK]


def default_state(repo: Path) -> Path:
    r = git(repo, "rev-parse", "--git-dir")
    git_dir = Path(r.stdout.strip()) if r.returncode == 0 else repo / ".git"
    if not git_dir.is_absolute():
        git_dir = repo / git_dir
    return git_dir / "lauren7-what-changed.json"


def read_state(path: Path) -> str | None:
    if not path.is_file():
        return None
    raw = path.read_text(encoding="utf-8", errors="replace").strip()
    try:
        return json.loads(raw).get("ref") or None
    except (json.JSONDecodeError, AttributeError):
        return raw.split()[0] if raw else None


def save_state(path: Path, repo: Path) -> str:
    head = git(repo, "rev-parse", "HEAD").stdout.strip()
    branch = git(repo, "branch", "--show-current").stdout.strip()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({
        "ref": head, "branch": branch,
        "saved_at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
    }, indent=2) + "\n", encoding="utf-8")
    return head


def commits(repo: Path, since: str | None) -> list[dict]:
    fmt = "%H%x1f%h%x1f%ad%x1f%an%x1f%s"
    if since:
        args = ["log", "--reverse", f"--format={fmt}", "--date=short", f"{since}..HEAD"]
    else:
        args = ["log", "--reverse", "-10", f"--format={fmt}", "--date=short"]
    r = git(repo, *args)
    if r.returncode != 0:
        raise SystemExit(f"FAIL git log: {r.stderr.strip()}")
    out = []
    for line in r.stdout.splitlines():
        if not line.strip():
            continue
        full, short, date, author, subject = line.split("\x1f", 4)
        d = git(repo, "diff-tree", "--root", "--no-commit-id", "--name-only", "-r", full)
        files = [f for f in d.stdout.splitlines() if f.strip()]
        out.append({"hash": full, "short": short, "date": date,
                    "author": author, "subject": subject, "files": files})
    return out


def dirty(repo: Path) -> list[str]:
    r = git(repo, "status", "--porcelain=v1")
    paths = []
    for line in r.stdout.splitlines():
        p = line[3:].strip()
        if " -> " in p:
            p = p.split(" -> ", 1)[1]
        if p:
            paths.append(p.strip('"'))
    return paths


def render(rows: list[dict], dirty_paths: list[str], since: str | None,
           head: str, fmt: str) -> str:
    md = fmt == "md"
    lines: list[str] = []
    title = "Qué cambió desde la última sesión"
    lines.append(f"# {title}" if md else title)
    lines.append("")
    lines.append(f"Desde: {since or '(sin ref guardada: últimos 10 commits)'}  "
                 f"Hasta: {head[:12]}  Commits: {len(rows)}")
    lines.append("")
    if not rows:
        lines.append("- Sin commits nuevos." if md else "Sin commits nuevos.")
    for c in rows:
        head_line = f"`{c['short']}` {c['date']} {c['author']} — {c['subject']}" if md \
            else f"[{c['short']}] {c['date']} {c['author']} — {c['subject']}"
        lines.append(f"- {head_line}" if md else head_line)
        files = ", ".join(c["files"]) if c["files"] else "(sin archivos)"
        lines.append(f"  - archivos: {files}" if md else f"    archivos: {files}")
        for h in hints_for(c["files"]):
            lines.append(f"  - testear: {h}" if md else f"    testear: {h}")
    if dirty_paths:
        lines.append("")
        lines.append("## Sin commitear (working tree)" if md else "Sin commitear (working tree):")
        for p in dirty_paths:
            lines.append(f"- {p}" if md else f"  {p}")
        for h in hints_for(dirty_paths):
            lines.append(f"- testear: {h}" if md else f"  testear: {h}")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--repo", default=str(Path(__file__).resolve().parents[3]))
    ap.add_argument("--since", help="ref base (hash/branch/tag); default: ref guardada")
    ap.add_argument("--state", help="archivo de estado (default: <git-dir>/lauren7-what-changed.json)")
    ap.add_argument("--save", action="store_true", help="guardar HEAD como ref de sesión al terminar")
    ap.add_argument("--format", choices=["md", "txt"], default="md")
    ap.add_argument("--out", help="escribir a este archivo en vez de stdout")
    ap.add_argument("--no-dirty", action="store_true", help="no listar working tree sin commitear")
    a = ap.parse_args(argv)

    repo = Path(a.repo).resolve()
    state = Path(a.state) if a.state else default_state(repo)
    since = a.since or read_state(state)
    if since:
        v = git(repo, "rev-parse", "--verify", f"{since}^{{commit}}")
        if v.returncode != 0:
            print(f"FAIL ref no válida: {since}", file=sys.stderr)
            return 2
        since = v.stdout.strip()
    head_r = git(repo, "rev-parse", "HEAD")
    if head_r.returncode != 0:
        print(f"FAIL no es repo git o sin commits: {repo}", file=sys.stderr)
        return 2

    text = render(commits(repo, since), [] if a.no_dirty else dirty(repo),
                  since, head_r.stdout.strip(), a.format)
    if a.out:
        Path(a.out).write_text(text, encoding="utf-8")
        print(f"OK escrito: {a.out}")
    else:
        sys.stdout.write(text)
    if a.save:
        print(f"OK ref guardada: {save_state(state, repo)[:12]} en {state}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
