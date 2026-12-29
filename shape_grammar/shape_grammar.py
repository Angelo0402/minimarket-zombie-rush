"""Shape grammar PRUEBA: cajas -> edificios distrito noche Minimarket.
Determinista por seed. Sin dependencias. Espejo de shape_grammar.gd.
Reglas: pisos, fachada, ventanas encendidas, tienda planta baja, techo+AC,
letrero pequeño (sin letras grandes flotantes), LOD, colision AABB.
"""
import hashlib, json, random
from dataclasses import dataclass, asdict

@dataclass
class Building:
    x: float; z: float; w: float; d: float; floors: int; h: float
    facade: int; windows: int; windows_lit: int; shop: bool
    roof_ac: int; sign: bool; lod: int; meshes: int; collision: list

def generate(seed=42, blocks=4, per_block=6):
    rng = random.Random(seed)
    out = []
    for b in range(blocks):
        for i in range(per_block):
            # grid con calle: sin overlap por construccion
            gx = (b % 2) * 60 + (i % 3) * 18
            gz = (b // 2) * 60 + (i // 3) * 24
            w = rng.choice([10, 12, 14]); d = rng.choice([10, 12])
            floors = rng.randint(2, 7); h = floors * 3.1
            cols = max(2, int(w // 3)); rows = floors - 1
            windows = cols * rows * 2  # frente+atras
            lit = sum(1 for _ in range(windows) if rng.random() < 0.38)
            shop = rng.random() < 0.55
            ac = rng.randint(0, 3)
            # meshes: cuerpo+techo+tienda+letrero+AC; ventanas instanciadas (1 draw)
            meshes = 2 + (1 if shop else 0) + (1 if shop else 0) + ac + 1
            lod = 0 if floors >= 5 else 1
            out.append(Building(gx, gz, w, d, floors, round(h,2),
                rng.randint(0,5), windows, lit, shop, ac, shop, lod, meshes,
                [gx-w/2, 0, gz-d/2, gx+w/2, round(h,2), gz+d/2]))
    return out

def digest(buildings):
    return hashlib.sha256(json.dumps([asdict(b) for b in buildings],
        sort_keys=True).encode()).hexdigest()[:16]

if __name__ == "__main__":
    bs = generate()
    print(f"edificios={len(bs)} meshes={sum(b.meshes for b in bs)} "
          f"ventanas={sum(b.windows for b in bs)} encendidas={sum(b.windows_lit for b in bs)} "
          f"digest={digest(bs)}")
