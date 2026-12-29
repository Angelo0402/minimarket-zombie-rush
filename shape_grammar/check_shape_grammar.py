import sys; sys.path.insert(0, __file__.rsplit('/',1)[0])
from shape_grammar import generate, digest

def overlap(a, b):
    return not (a.collision[3] <= b.collision[0] or b.collision[3] <= a.collision[0]
                or a.collision[5] <= b.collision[2] or b.collision[5] <= a.collision[2])

bs = generate(42); bs2 = generate(42); bs3 = generate(7)
checks = []
checks.append(("seed mismo = misma ciudad", digest(bs) == digest(bs2)))
checks.append(("seed distinto = ciudad distinta", digest(bs) != digest(bs3)))
checks.append(("24 edificios", len(bs) == 24))
checks.append(("sin overlap", not any(overlap(bs[i], bs[j])
    for i in range(len(bs)) for j in range(i+1, len(bs)))))
checks.append(("pisos 2-7", all(2 <= b.floors <= 7 for b in bs)))
w = sum(b.windows for b in bs); lit = sum(b.windows_lit for b in bs)
checks.append((f"ventanas encendidas {lit}/{w}={lit/w:.0%} en 25-50%", 0.25 <= lit/w <= 0.50))
meshes = sum(b.meshes for b in bs)
checks.append((f"meshes {meshes} <= 200 presupuesto Galaxy", meshes <= 200))
checks.append(("LOD asignado", all(b.lod in (0,1) for b in bs)))
checks.append(("colision AABB valida", all(
    b.collision[3]-b.collision[0] == b.w and b.collision[4] == b.h for b in bs)))
checks.append(("tiendas planta baja presentes", sum(b.shop for b in bs) >= 5))
checks.append(("letrero solo con tienda, sin flotante", all(b.sign == b.shop for b in bs)))
# negativo: overlap forzado debe detectarse
bad = generate(42); bad[1].collision = list(bad[0].collision)
checks.append(("negativo overlap detectado", overlap(bad[0], bad[1])))

for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
print(f"digest seed42={digest(bs)} meshes={meshes} tiendas={sum(b.shop for b in bs)}")
sys.exit(0 if all(ok for _, ok in checks) else 1)
