#!/usr/bin/env python3
"""Extract selected cars from Comrade1280 Pack3 (CC-BY-4.0) into game GLBs.
Bakes world transform, meters, ground y=0, length along Z, textures <=512.
Usage: extract_pack3_cars.py <pack3_dir> <out_dir>
"""
import json, struct, sys, io, os
import numpy as np
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
g = json.load(open(os.path.join(src, 'scene.gltf')))
blob = open(os.path.join(src, 'scene.bin'), 'rb').read()

def acc_data(i):
    a = g['accessors'][i]; bv = g['bufferViews'][a['bufferView']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    dt = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    arr = np.frombuffer(blob, dtype=dt, count=a['count'] * n, offset=off).reshape(-1, n)
    return arr.copy()

def node_mat(n):
    if 'matrix' in n:
        return np.array(n['matrix'], dtype=np.float64).reshape(4, 4).T
    m = np.eye(4)
    if 'scale' in n: m[:3, :3] *= np.array(n['scale'])
    if 'rotation' in n:
        x, y, z, w = n['rotation']
        m[:3, :3] = np.array([
            [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
            [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
            [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]]) @ m[:3, :3]
    if 'translation' in n: m[:3, 3] = n['translation']
    return m

world = {}
def walk(i, parent):
    m = parent @ node_mat(g['nodes'][i]); world[i] = m
    for c in g['nodes'][i].get('children', []): walk(c, m)
walk(g['scenes'][0]['nodes'][0], np.eye(4))

# mesh world AABB centers
mesh_nodes = [(i, n) for i, n in enumerate(g['nodes']) if 'mesh' in n]
def mesh_bounds(ni):
    n = g['nodes'][ni]; prim = g['meshes'][n['mesh']]['primitives'][0]
    pos = acc_data(prim['attributes']['POSITION']).astype(np.float64)
    wp = (world[ni][:3, :3] @ pos.T).T + world[ni][:3, 3]
    return wp.min(0), wp.max(0)

bodies = [(i, n['name']) for i, n in enumerate(g['nodes']) if 'body' in n.get('name', '').lower() and 'mesh' not in n]
print('bodies:', bodies)
body_center = {}
for bi, name in bodies:
    pts = [mesh_bounds(c) for c in g['nodes'][bi]['children']]
    lo = np.min([p[0] for p in pts], 0); hi = np.max([p[1] for p in pts], 0)
    body_center[bi] = (lo + hi) / 2
    print(name, 'dims', np.round(hi - lo, 2), 'center', np.round(body_center[bi], 2))

# assign wheel mesh nodes to nearest body
wheels = {bi: [] for bi, _ in bodies}
for ni, n in mesh_nodes:
    if 'Wheel' in n['name'] or 'Wheek' in n['name']:
        lo, hi = mesh_bounds(ni); c = (lo + hi) / 2
        bi = min(body_center, key=lambda b: np.linalg.norm(body_center[b] - c))
        wheels[bi].append(ni)

SELECT = {  # body name -> (out file, target length m)
    'Sedan Body': ('car_pack3_sedan.glb', 4.40),
    'Hatchback Body': ('car_pack3_hatchback.glb', 4.40),
    'Wagon Body': ('car_pack3_wagon.glb', 4.40),
    'Pickup Body': ('car_pack3_pickup.glb', 4.90),
}

def build_glb(bi, name, fname, target_len):
    part_nodes = list(g['nodes'][bi]['children']) + wheels[bi]
    # bounds
    pts = [mesh_bounds(c) for c in part_nodes]
    lo = np.min([p[0] for p in pts], 0); hi = np.max([p[1] for p in pts], 0)
    dims = hi - lo; center = (lo + hi) / 2
    # PCA on body vertices XZ: cars sit diagonal in the pack scene.
    bpos = []
    for c in g['nodes'][bi]['children']:
        prim = g['meshes'][g['nodes'][c]['mesh']]['primitives'][0]
        pp = acc_data(prim['attributes']['POSITION']).astype(np.float64)
        bpos.append((world[c][:3, :3] @ pp.T).T + world[c][:3, 3])
    bp = np.vstack(bpos); xz = bp[:, [0, 2]] - bp[:, [0, 2]].mean(0)
    cov = xz.T @ xz; evals, evecs = np.linalg.eigh(cov)
    axis = evecs[:, int(np.argmax(evals))]  # length direction in XZ
    proj = xz @ axis; length = float(proj.max() - proj.min())
    scale = target_len / length
    yaw = np.arctan2(axis[0], axis[1])  # rotate length axis onto +Z
    cy, sy = np.cos(-yaw), np.sin(-yaw)
    rot = np.eye(4)
    rot[:3, :3] = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    fix = np.eye(4); fix[:3, :3] *= scale
    fix = rot @ fix
    # recenter: apply fix to center, offset xz to 0, y ground
    c2 = fix[:3, :3] @ center; lo2 = fix[:3, :3] @ lo; hi2 = fix[:3, :3] @ hi
    fix[:3, 3] = [-c2[0], -min(lo2[1], hi2[1]), -c2[2]]

    out_bin = bytearray(); buffer_views = []; accessors = []
    def add_view(data, target=None):
        while len(out_bin) % 4: out_bin.append(0)
        off = len(out_bin); out_bin.extend(data)
        bv = {'buffer': 0, 'byteOffset': off, 'byteLength': len(data)}
        if target: bv['target'] = target
        buffer_views.append(bv); return len(buffer_views) - 1
    def add_acc(data, typ, comp, target):
        bv = add_view(data.tobytes(), target)
        a = {'bufferView': bv, 'componentType': comp, 'count': len(data), 'type': typ}
        if typ == 'VEC3':
            a['min'] = [float(x) for x in data.min(0)]; a['max'] = [float(x) for x in data.max(0)]
        accessors.append(a); return len(accessors) - 1

    meshes = []; nodes = []; used_mats = []
    for ni in part_nodes:
        n = g['nodes'][ni]; prim = g['meshes'][n['mesh']]['primitives'][0]
        m = fix @ world[ni]
        pos = acc_data(prim['attributes']['POSITION']).astype(np.float64)
        wp = ((m[:3, :3] @ pos.T).T + m[:3, 3]).astype(np.float32)
        attrs = {'POSITION': add_acc(wp, 'VEC3', 5126, 34962)}
        if 'NORMAL' in prim['attributes']:
            nor = acc_data(prim['attributes']['NORMAL']).astype(np.float64)
            wn = (m[:3, :3] @ nor.T).T
            wn /= (np.linalg.norm(wn, axis=1, keepdims=True) + 1e-9)
            attrs['NORMAL'] = add_acc(wn.astype(np.float32), 'VEC3', 5126, 34962)
        if 'TEXCOORD_0' in prim['attributes']:
            uv = acc_data(prim['attributes']['TEXCOORD_0']).astype(np.float32)
            attrs['TEXCOORD_0'] = add_acc(uv, 'VEC2', 5126, 34962)
        idx = acc_data(prim['indices']).reshape(-1)
        # flip winding if fix determinant negative (rotation above is proper, det +1)
        idx_acc = add_acc(idx.astype(np.uint32).reshape(-1, 1), 'SCALAR', 5125, 34963)
        mat = prim.get('material')
        if mat not in used_mats: used_mats.append(mat)
        meshes.append({'name': n['name'], 'primitives': [
            {'attributes': attrs, 'indices': idx_acc, 'material': used_mats.index(mat)}]})
        nodes.append({'name': n['name'], 'mesh': len(meshes) - 1})

    # materials + textures (<=512)
    images = []; textures = []; materials = []; tex_map = {}
    def map_tex(ti):
        if ti in tex_map: return tex_map[ti]
        img_i = g['textures'][ti]['source']; uri = g['images'][img_i]['uri']
        im = Image.open(os.path.join(src, uri)).convert('RGB')
        im.thumbnail((512, 512))
        buf = io.BytesIO(); im.save(buf, 'JPEG', quality=82)
        bv = add_view(buf.getvalue())
        images.append({'bufferView': bv, 'mimeType': 'image/jpeg', 'name': os.path.basename(uri)})
        textures.append({'source': len(images) - 1})
        tex_map[ti] = len(textures) - 1; return tex_map[ti]
    for mi in used_mats:
        src_m = g['materials'][mi]; pbr = src_m.get('pbrMetallicRoughness', {})
        nm = {'name': src_m.get('name', 'mat'), 'pbrMetallicRoughness': {
            'metallicFactor': pbr.get('metallicFactor', 0.0),
            'roughnessFactor': pbr.get('roughnessFactor', 0.8)}}
        if 'baseColorFactor' in pbr: nm['pbrMetallicRoughness']['baseColorFactor'] = pbr['baseColorFactor']
        if 'baseColorTexture' in pbr:
            nm['pbrMetallicRoughness']['baseColorTexture'] = {'index': map_tex(pbr['baseColorTexture']['index'])}
        if src_m.get('alphaMode'): nm['alphaMode'] = src_m['alphaMode']
        if src_m.get('doubleSided'): nm['doubleSided'] = True
        materials.append(nm)

    doc = {'asset': {'version': '2.0', 'generator': 'extract_pack3_cars (Comrade1280 CC-BY-4.0)'},
           'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}],
           'nodes': nodes, 'meshes': meshes, 'materials': materials,
           'textures': textures, 'images': images,
           'accessors': accessors, 'bufferViews': buffer_views,
           'buffers': [{'byteLength': len(out_bin)}]}
    js = json.dumps(doc).encode()
    while len(js) % 4: js += b' '
    while len(out_bin) % 4: out_bin.append(0)
    glb = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out_bin))
    glb += struct.pack('<II', len(js), 0x4E4F534A) + js
    glb += struct.pack('<II', len(out_bin), 0x004E4942) + bytes(out_bin)
    path = os.path.join(out, fname); open(path, 'wb').write(glb)
    tris = sum(g['accessors'][g['meshes'][g['nodes'][c]['mesh']]['primitives'][0]['indices']]['count'] // 3 for c in part_nodes)
    print(fname, name, 'parts', len(part_nodes), 'tris', tris, 'MB', round(len(glb) / 1048576, 2),
          'dims_m', np.round(dims * scale, 2))

os.makedirs(out, exist_ok=True)
for bi, name in bodies:
    if name in SELECT:
        fname, tl = SELECT[name]; build_glb(bi, name, fname, tl)
