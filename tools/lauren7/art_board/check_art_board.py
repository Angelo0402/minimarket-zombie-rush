#!/usr/bin/env python3
"""Check art board: 12 assets, board con thumbs/comentario, ruteo notas."""
import json, pathlib, sys
HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from art_board import load_assets, render
from route_notes import route

assets = load_assets()
assert len(assets) == 12, len(assets)
html = render(assets)
for token in ("data-vote=\"up\"", "data-vote=\"down\"", "notes.json", "Referencia real"):
    assert token in html, token
assert html.count('class="card"') == 12
notes = [{"id": "operator", "vote": "down", "comment": "grip mal"},
         {"id": "mystery-chest", "vote": "up", "comment": ""},
         {"id": "car-pack3", "vote": None, "comment": ""}]
routed = route(notes, assets)
assert routed["Arte/Mundo"][0]["comment"] == "grip mal", routed
assert "Dot (Mystery Box lane)" in routed, routed
assert sum(len(v) for v in routed.values()) == 2, routed
print("check_art_board PASS 12 assets, thumbs+comentario, ruteo por dueño")
