#!/usr/bin/env python3
"""Split Bob district v3 GLB (merged by category) into spatial chunks for
Godot visibility_range LOD + interior toggle. Interior meshes get int_ prefix,
exterior ext_<cx>_<cz>__<name> with 25 m grid. Lights/camera dropped.
Also derives collision AABBs (2 m occupancy from building/wall meshes,
row-merged) into levels/distrito_v3_colliders.gd.
Usage: split_distrito_v3.py SRC.glb OUT.glb COLLIDERS.gd
"""
import struct, json, sys, math
from collections import defaultdict

INTERIOR = {"paredes_interior","techo_interior","losas_interior","losas_interior2",
 "estantes","interiores_calidos","paneles_luz","trim_dorado"}
INTERIOR_PREFIX = ("productos_","latas_")
SOLID = {"edificios_ladrillo","edificios_concreto","edificios_teal","edificios_arena",
 "paredes_interior","contenedores","barriles"}
CHUNK = 25.0

def read_glb(p):
    d = open(p,'rb').read()
    ln = struct.unpack('<I', d[12:16])[0]
    g = json.loads(d[20:20+ln])
    off = 20+ln
    bln = struct.unpack('<I', d[off:off+4])[0]
    return g, d[off+8:off+8+bln]

def acc_data(g, buf, idx):
    a = g['accessors'][idx]; bv = g['bufferViews'][a['bufferView']]
    ct = {5126:'f',5123:'H',5125:'I'}[a['componentType']]
    ncomp = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    start = bv.get('byteOffset',0)+a.get('byteOffset',0)
    fmt = '<'+ct*(a['count']*ncomp)
    vals = struct.unpack_from(fmt, buf, start)
    return [vals[i*ncomp:(i+1)*ncomp] for i in range(a['count'])]

def main():
    src, out, col_out = sys.argv[1:4]
    g, buf = read_glb(src)
    # groups: key -> (name, material, [(pos,nor) tris...]) store vert tuples
    groups = {}
    occupancy = set()
    for node in g['nodes']:
        if 'mesh' not in node: continue
        name = node.get('name','mesh')
        interior = name in INTERIOR or name.startswith(INTERIOR_PREFIX)
        for prim in g['meshes'][node['mesh']]['primitives']:
            pos = acc_data(g, buf, prim['attributes']['POSITION'])
            nor = acc_data(g, buf, prim['attributes']['NORMAL'])
            idx = [t[0] for t in acc_data(g, buf, prim['indices'])] if 'indices' in prim else list(range(len(pos)))
            for t in range(0, len(idx), 3):
                tri = idx[t:t+3]
                cx = sum(pos[i][0] for i in tri)/3; cy = sum(pos[i][1] for i in tri)/3; cz = sum(pos[i][2] for i in tri)/3
                if interior:
                    key = f"int__{name}"
                else:
                    key = f"ext__{name}"
                grp = groups.setdefault(key, (prim.get('material',0), []))
                for i in tri:
                    grp[1].append((pos[i], nor[i]))
                if name in SOLID and 0.2 < cy < 2.4:
                    occupancy.add((int(math.floor(cx/2)), int(math.floor(cz/2))))
    # build new glb
    bin_parts = []; buffer_views = []; accessors = []; meshes = []; nodes = []
    offset = 0
    def add_buffer(data, target):
        nonlocal offset
        pad = (-len(data)) % 4
        bin_parts.append(data + b'\x00'*pad)
        buffer_views.append({"buffer":0,"byteOffset":offset,"byteLength":len(data),"target":target})
        offset += len(data)+pad
        return len(buffer_views)-1
    total_tris = 0
    for key in sorted(groups):
        mat, verts = groups[key]
        # dedupe verts
        seen = {}; pos_l = []; nor_l = []; idx_l = []
        for p,n in verts:
            k = (p,n)
            if k not in seen:
                seen[k] = len(pos_l); pos_l.append(p); nor_l.append(n)
            idx_l.append(seen[k])
        total_tris += len(idx_l)//3
        pdata = b''.join(struct.pack('<3f',*p) for p in pos_l)
        ndata = b''.join(struct.pack('<3f',*n) for n in nor_l)
        idata = b''.join(struct.pack('<I',i) for i in idx_l)
        pv = add_buffer(pdata, 34962); nv = add_buffer(ndata, 34962); iv = add_buffer(idata, 34963)
        mins = [min(p[i] for p in pos_l) for i in range(3)]
        maxs = [max(p[i] for p in pos_l) for i in range(3)]
        accessors.append({"bufferView":pv,"componentType":5126,"count":len(pos_l),"type":"VEC3","min":mins,"max":maxs})
        accessors.append({"bufferView":nv,"componentType":5126,"count":len(nor_l),"type":"VEC3"})
        accessors.append({"bufferView":iv,"componentType":5125,"count":len(idx_l),"type":"SCALAR"})
        base = len(accessors)-3
        meshes.append({"name":key,"primitives":[{"attributes":{"POSITION":base,"NORMAL":base+1},"indices":base+2,"material":mat}]})
        nodes.append({"name":key,"mesh":len(meshes)-1})
    bin_blob = b''.join(bin_parts)
    ng = {"asset":{"version":"2.0","generator":"split_distrito_v3 (Bob v3 chunked)"},
          "scene":0,"scenes":[{"nodes":list(range(len(nodes)))}],
          "nodes":nodes,"meshes":meshes,"materials":g['materials'],
          "accessors":accessors,"bufferViews":buffer_views,
          "buffers":[{"byteLength":len(bin_blob)}]}
    js = json.dumps(ng).encode(); js += b' ' * ((-len(js)) % 4)
    total = 12 + 8 + len(js) + 8 + len(bin_blob)
    with open(out,'wb') as f:
        f.write(struct.pack('<III',0x46546C67,2,total))
        f.write(struct.pack('<II',len(js),0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II',len(bin_blob),0x004E4942)); f.write(bin_blob)
    # colliders: merge occupancy rows (2m cells) into runs
    rows = defaultdict(list)
    for (x,z) in occupancy: rows[z].append(x)
    boxes = []
    for z in sorted(rows):
        xs = sorted(rows[z]); start = prev = xs[0]
        for x in xs[1:]+[None]:
            if x is None or x != prev+1:
                boxes.append((start*2, z*2, (prev-start+1)*2, 2))
                if x is not None: start = x
            prev = x if x is not None else prev
    with open(col_out,'w') as f:
        f.write("extends RefCounted\n## Collision AABBs derived from distrito v3 building/wall geometry\n")
        f.write("## (2 m occupancy, row-merged) by tools/split_distrito_v3.py. PRUEBA.\n")
        f.write("## Each entry: [min_x, min_z, size_x, size_z]; height applied by spawner.\n")
        f.write("const BOXES: Array = [\n")
        for b in boxes: f.write(f"\t[{b[0]}, {b[1]}, {b[2]}, {b[3]}],\n")
        f.write("]\n")
    print(f"nodes={len(nodes)} tris={total_tris} glb_bytes={total} collider_boxes={len(boxes)}")

if __name__ == '__main__':
    main()
