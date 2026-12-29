#!/usr/bin/env python3
"""check_qa.py — check ejecutable rojo/verde de tools/lauren7/qa/.

Prueba con repos fixture temporales (nunca toca el juego real):
  1. what_changed --since lista commits + qué testear por path (md y txt).
  2. what_changed --save guarda la ref; la corrida siguiente la usa sola.
  3. what_changed lista archivos sin commitear.
  4. bot_regression detecta un check roto (FAIL + exit != 0) y pasa en verde.
  5. bot_regression reporta WARN visible si Godot 4.3 parsea proyecto 4.8 y
     falla (no lo esconde, no bloquea); con versión igual, FAIL + exit != 0.
Exit 0 = todo PASS. Rápido: sin Godot real, con binarios fake en el fixture.
"""
from __future__ import annotations

import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ENV = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1",
       "GIT_AUTHOR_NAME": "qa", "GIT_AUTHOR_EMAIL": "qa@test",
       "GIT_COMMITTER_NAME": "qa", "GIT_COMMITTER_EMAIL": "qa@test"}
N = 0


def ok(cond: bool, label: str, extra: str = "") -> None:
    global N
    N += 1
    if not cond:
        print(f"[FAIL] {label}\n{extra}")
        raise SystemExit(1)
    print(f"[PASS] {label}")


def sh(cmd: list[str], cwd: Path) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, env=ENV)


def git(repo: Path, *args: str) -> str:
    r = sh(["git", "-C", str(repo), "-c", "core.hooksPath=/dev/null", *args], repo)
    assert r.returncode == 0, r.stderr
    return r.stdout.strip()


def commit(repo: Path, files: dict[str, str], msg: str) -> str:
    for rel, content in files.items():
        p = repo / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content, encoding="utf-8")
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", msg)
    return git(repo, "rev-parse", "HEAD")


def py(script: str, *args: str, cwd: Path) -> subprocess.CompletedProcess:
    return sh([sys.executable, str(HERE / script), *args], cwd)


def fake_godot(path: Path, version: str) -> Path:
    path.write_text(
        "#!/usr/bin/env python3\nimport sys\n"
        f"print('{version}.stable.official.fake') if '--version' in sys.argv "
        "else (print('SCRIPT ERROR: parse fake', file=sys.stderr) or sys.exit(1))\n",
        encoding="utf-8")
    path.chmod(0o755)
    return path


def main() -> int:
    with tempfile.TemporaryDirectory(prefix="lauren7-qa-") as td:
        repo = Path(td) / "repo"
        repo.mkdir()
        git(repo, "init", "-q", "-b", "main")
        base = commit(repo, {"main.gd": "extends Node\n"}, "base")
        commit(repo, {"levels/district.gd": "# mapa\n",
                      "coop/session.gd": "# coop\n"}, "mapa y coop nuevos")
        state = Path(td) / "state.json"

        # 1) --since, md + heurística por path
        r = py("what_changed.py", "--repo", str(repo), "--since", base,
               "--state", str(state), cwd=repo)
        ok(r.returncode == 0, "what_changed --since exit 0", r.stderr)
        ok("mapa y coop nuevos" in r.stdout and "levels/district.gd" in r.stdout,
           "what_changed lista el commit y sus archivos", r.stdout)
        ok("testear:" in r.stdout and "colisiones" in r.stdout and "co-op" in r.stdout,
           "what_changed sugiere qué testear por path", r.stdout)
        ok("base" not in r.stdout.split("Commits:")[1],
           "what_changed no incluye el commit base", r.stdout)

        # 1b) formato txt + ref inválida = FAIL visible
        r = py("what_changed.py", "--repo", str(repo), "--since", base,
               "--format", "txt", "--state", str(state), cwd=repo)
        ok(r.returncode == 0 and "testear:" in r.stdout and "#" not in r.stdout,
           "what_changed --format txt plano", r.stdout)
        r = py("what_changed.py", "--repo", str(repo), "--since", "noexiste123",
               "--state", str(state), cwd=repo)
        ok(r.returncode != 0, "what_changed ref inválida sale != 0", r.stdout + r.stderr)

        # 2) --save y corrida siguiente sin --since
        r = py("what_changed.py", "--repo", str(repo), "--since", base,
               "--state", str(state), "--save", cwd=repo)
        ok(r.returncode == 0 and state.is_file(), "what_changed --save guarda estado", r.stderr)
        commit(repo, {"night_district_hud.gd": "# hud\n"}, "hud noche")
        r = py("what_changed.py", "--repo", str(repo), "--state", str(state), cwd=repo)
        ok("hud noche" in r.stdout and "mapa y coop" not in r.stdout,
           "what_changed usa la ref guardada de la sesión anterior", r.stdout)
        ok("HUD legible" in r.stdout, "heurística HUD", r.stdout)

        # 3) sin commitear
        (repo / "zombie_motion.gd").write_text("# zombie\n", encoding="utf-8")
        r = py("what_changed.py", "--repo", str(repo), "--state", str(state), cwd=repo)
        ok("Sin commitear" in r.stdout and "zombie_motion.gd" in r.stdout,
           "what_changed lista working tree sin commitear", r.stdout)
        (repo / "zombie_motion.gd").unlink()

        # 4) bot_regression: check roto = rojo, sin el roto = verde
        qa = repo / "tools/lauren7"
        (qa / "ok").mkdir(parents=True)
        (qa / "ok/check_ok.py").write_text("print('ok')\n", encoding="utf-8")
        (qa / "bad").mkdir(parents=True)
        (qa / "bad/check_bad.py").write_text(
            "import sys; print('roto a propósito'); sys.exit(3)\n", encoding="utf-8")
        r = py("bot_regression.py", "--repo", str(repo), "--no-godot",
               "--budget", "11", cwd=repo)
        ok(r.returncode != 0, "bot_regression con check roto sale != 0", r.stdout)
        ok("[FAIL] bad/check_bad.py" in r.stdout and "[PASS] ok/check_ok.py" in r.stdout,
           "bot_regression marca FAIL el roto y PASS el bueno", r.stdout)
        (qa / "bad/check_bad.py").unlink()
        r = py("bot_regression.py", "--repo", str(repo), "--no-godot", cwd=repo)
        ok(r.returncode == 0 and "[PASS] bot_regression" in r.stdout,
           "bot_regression verde sin checks rotos", r.stdout)

        # 5) Godot fake: versión distinta que falla = WARN visible, no bloquea;
        #    versión igual que falla = FAIL que bloquea.
        (repo / "project.godot").write_text(
            'config/features=PackedStringArray("4.8", "Mobile")\n', encoding="utf-8")
        fake43 = fake_godot(Path(td) / "godot43", "4.3")
        r = py("bot_regression.py", "--repo", str(repo), "--godot", str(fake43), cwd=repo)
        ok(r.returncode == 0 and "[WARN] godot-parse" in r.stdout
           and "4.3" in r.stdout and "4.8" in r.stdout,
           "godot 4.3 vs proyecto 4.8: WARN visible, no escondido, no bloquea", r.stdout)
        fake48 = fake_godot(Path(td) / "godot48", "4.8")
        r = py("bot_regression.py", "--repo", str(repo), "--godot", str(fake48), cwd=repo)
        ok(r.returncode != 0 and "[FAIL] godot-parse" in r.stdout,
           "godot misma versión y parse roto: FAIL", r.stdout)
        r = py("bot_regression.py", "--repo", str(repo),
               "--godot", str(Path(td) / "no-existe"), cwd=repo)
        ok(r.returncode == 0 and "[WARN] godot-parse" in r.stdout,
           "godot ausente: WARN skip visible", r.stdout)

    print(f"[PASS] check_qa: {N} asserts")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
