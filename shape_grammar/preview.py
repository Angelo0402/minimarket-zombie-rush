"""Preview isometrico noche. NO gameplay: render etiquetado PRUEBA."""
import sys, random
sys.path.insert(0, __file__.rsplit('/',1)[0])
from shape_grammar import generate
from PIL import Image, ImageDraw

bs = sorted(generate(42), key=lambda b: b.x + b.z)
img = Image.new("RGB", (960, 600), (8, 10, 24)); dr = ImageDraw.Draw(img)
rng = random.Random(1)
for _ in range(120):  # estrellas
    x, y = rng.randrange(960), rng.randrange(220)
    dr.point((x, y), fill=(180, 190, 220))
dr.ellipse([820, 40, 870, 90], fill=(230, 232, 210))  # luna
FAC = [(52,48,58),(62,52,46),(46,54,60),(58,50,52),(50,56,50),(64,58,48)]
def iso(x, z, y): return (480 + (x - z) * 3.2, 330 + (x + z) * 1.35 - y * 7)
for b in bs:
    c = FAC[b.facade]; dark = tuple(v*2//3 for v in c); top = tuple(min(255,v+22) for v in c)
    x0, x1, z0, z1 = b.x-b.w/2, b.x+b.w/2, b.z-b.d/2, b.z+b.d/2
    dr.polygon([iso(x0,z1,0), iso(x1,z1,0), iso(x1,z1,b.h), iso(x0,z1,b.h)], fill=c)
    dr.polygon([iso(x1,z0,0), iso(x1,z1,0), iso(x1,z1,b.h), iso(x1,z0,b.h)], fill=dark)
    dr.polygon([iso(x0,z0,b.h), iso(x1,z0,b.h), iso(x1,z1,b.h), iso(x0,z1,b.h)], fill=top)
    r = random.Random(int(b.x*10+b.z))
    for f in range(1, b.floors):
        for col in range(max(2, int(b.w//3))):
            if r.random() < 0.38:
                wx = x0 + 1.5 + col*3
                p = iso(wx, z1, f*3.1-1)
                dr.rectangle([p[0], p[1], p[0]+4, p[1]+6], fill=(255, 196, 90))
    if b.shop:  # tienda planta baja: vitrina encendida
        p, q = iso(x0+1, z1, 0), iso(x1-1, z1, 2.6)
        dr.polygon([p, iso(x1-1,z1,0), q, iso(x0+1,z1,2.6)], fill=(120, 220, 200))
dr.text((16, 16), "PRUEBA shape grammar - preview render, NO gameplay", fill=(255,255,255))
dr.text((16, 36), "seed 42 - 24 edificios noche - Minimarket", fill=(180,200,230))
out = __file__.rsplit('/',1)[0] + "/shape-grammar-preview-PRUEBA.png"
img.save(out); print(out)
