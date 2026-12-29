#!/usr/bin/env python3
"""Rutea notes.json del art board por dueño/modelador."""
import json, pathlib, sys, collections
HERE = pathlib.Path(__file__).resolve().parent

def route(notes, assets):
    by_id = {a["id"]: a for a in assets}
    out = collections.defaultdict(list)
    for n in notes:
        a = by_id.get(n.get("id"))
        if not a:
            out["Chief/QA (id desconocido)"].append(n)
        elif n.get("vote") or n.get("comment"):
            out[a["owner"]].append({**n, "name": a["name"]})
    return dict(out)

def main():
    notes = json.loads(pathlib.Path(sys.argv[1]).read_text())
    assets = json.loads((HERE / "assets.json").read_text())
    print(json.dumps(route(notes, assets), indent=2, ensure_ascii=False))
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
