#!/usr/bin/env python3
"""Art review board Lauren7: modelo vs referencia, thumbs + comentario.

Lee assets.json (12 assets del inventario), genera board.html de una página.
Angelo marca thumbs up/down + comentario; Exportar baja notes.json.
route_notes.py agrupa esas notas por modelador/asiento.
"""
import json, html, pathlib, sys

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]

def load_assets(path=None):
    p = pathlib.Path(path) if path else HERE / "assets.json"
    data = json.loads(p.read_text())
    assert isinstance(data, list) and data, "assets.json vacío"
    for a in data:
        for k in ("id", "name", "model", "reference", "owner", "status"):
            assert a.get(k), f"asset sin {k}: {a}"
    return data

def render(assets):
    cards = []
    for a in assets:
        ref = a["reference"]
        ref_html = (f'<img src="../../../{html.escape(ref)}" alt="referencia">'
                    if ref.lower().endswith((".png", ".jpg", ".jpeg", ".gif", ".webp"))
                    else f'<p class="ref">Ref: {html.escape(ref)}</p>')
        cards.append(f"""
<article class="card" data-id="{html.escape(a['id'])}">
 <h2>{html.escape(a['name'])}</h2>
 <p class="meta">{html.escape(a['status'])} · dueño: {html.escape(a['owner'])}</p>
 <div class="pair"><div><h3>Modelo</h3><p class="ref">{html.escape(a['model'])}</p></div>
 <div><h3>Referencia real</h3>{ref_html}</div></div>
 <button data-vote="up">👍</button><button data-vote="down">👎</button>
 <input placeholder="comentario pa'l modelador">
</article>""")
    return """<!doctype html><meta charset=utf-8><title>Art Review Board PRUEBA</title>
<style>body{font-family:sans-serif;background:#111;color:#eee}.card{border:1px solid #444;margin:12px;padding:12px}
.pair{display:grid;grid-template-columns:1fr 1fr;gap:12px}img{max-width:100%}button{font-size:24px}
.sel{outline:3px solid #4caf50}input{width:60%}</style>
<h1>Art Review Board — PRUEBA</h1><button id=exp>Exportar notes.json</button>
""" + "\n".join(cards) + """
<script>
document.querySelectorAll('.card').forEach(c=>{
 c.querySelectorAll('button[data-vote]').forEach(b=>b.onclick=()=>{
  c.dataset.vote=b.dataset.vote;
  c.querySelectorAll('button').forEach(x=>x.classList.toggle('sel',x===b));});});
document.getElementById('exp').onclick=()=>{
 const notes=[...document.querySelectorAll('.card')].map(c=>({
  id:c.dataset.id, vote:c.dataset.vote||null,
  comment:c.querySelector('input').value}));
 const a=document.createElement('a');
 a.href=URL.createObjectURL(new Blob([JSON.stringify(notes,null,2)],{type:'application/json'}));
 a.download='notes.json'; a.click();};
</script>"""

def main():
    assets = load_assets(sys.argv[1] if len(sys.argv) > 1 else None)
    out = HERE / "board.html"
    out.write_text(render(assets))
    print(f"board: {out} assets={len(assets)}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
