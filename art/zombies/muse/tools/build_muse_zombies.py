"""Original Minimarket zombies by Muse (Blender procedural, no external assets).

CoD/PvZ were mood references only: no model, texture, rig, logo or design copy.
Run: blender --background --python build_muse_zombies.py -- <out_dir>
Exports cajero_nocturno.glb + repartidora_freezer.glb (+ .blend sources).
23 bones, clips: Idle Walk Run Attack Hit Death. Faces +Y in Blender
(glTF/Godot -Z after Y-up export), feet at z=0, in-place locomotion.
"""
import bpy, math, os, sys
OUT = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)
bpy.context.scene.render.fps = 24

def srgb(h):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple(v/12.92 if v <= 0.04045 else ((v+0.055)/1.055)**2.4 for v in c) + (1,)

def mat(name, hexcol, rough=0.85, emit=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(hexcol)
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = srgb(emit)
        b.inputs["Emission Strength"].default_value = 0.9
    m["muse_hex"] = hexcol; m["muse_emit"] = bool(emit)
    return m

_BODY_MATS = {}
def body_mat(key):
    # One vertex-coloured material for every non-emissive part: the whole
    # zombie exports as body + emissive-eyes = 2 meshes / 2 draw calls.
    if key not in _BODY_MATS:
        m = bpy.data.materials.new(key + "_body_vcol"); m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.82
        vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        m.node_tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
        _BODY_MATS[key] = m
    return _BODY_MATS[key]

def clean():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    for act in list(bpy.data.actions): bpy.data.actions.remove(act)

# 23-bone skeleton, base height ~1.60 m before per-zombie scale.
def bones(sx, sz, arm_len=1.0):
    B = [("root", None, (0, 0, 0), (0, 0, 0.12)),
         ("pelvis", "root", (0, 0, 0.78), (0, 0, 0.92)),
         ("spine", "pelvis", (0, 0, 0.92), (0, 0, 1.04)),
         ("chest", "spine", (0, 0, 1.04), (0, 0, 1.20)),
         ("neck", "chest", (0, 0, 1.20), (0, 0, 1.28)),
         ("head", "neck", (0, 0, 1.28), (0, 0, 1.54)),
         ("jaw", "head", (0, 0.04, 1.30), (0, 0.12, 1.22))]
    for s, x in (("L", 1), ("R", -1)):
        ey = 0.06; ez = 1.18 - 0.30*arm_len; wy = 0.06 + 0.26*arm_len; wz = ez - 0.22*arm_len
        B += [(f"clavicle_{s}", "chest", (0.06*x, 0, 1.18), (0.28*x, 0, 1.18)),
              (f"upper_arm_{s}", f"clavicle_{s}", (0.28*x, 0, 1.18), (0.38*x, ey, ez)),
              (f"forearm_{s}", f"upper_arm_{s}", (0.38*x, ey, ez), (0.40*x, wy, wz)),
              (f"hand_{s}", f"forearm_{s}", (0.40*x, wy, wz), (0.40*x, wy+0.14, wz-0.04)),
              (f"thigh_{s}", "pelvis", (0.15*x, 0, 0.80), (0.16*x, 0, 0.44)),
              (f"shin_{s}", f"thigh_{s}", (0.16*x, 0, 0.44), (0.16*x, 0, 0.13)),
              (f"foot_{s}", f"shin_{s}", (0.16*x, 0, 0.13), (0.16*x, 0.12, 0.04)),
              (f"toe_{s}", f"foot_{s}", (0.16*x, 0.12, 0.04), (0.16*x, 0.22, 0.03))]
    assert len(B) == 23
    return [(n, p, (h[0]*sx, h[1], h[2]*sz), (t[0]*sx, t[1], t[2]*sz)) for n, p, h, t in B]

class Builder:
    def __init__(self, key, sx, sz, arm_len=1.0):
        self.key, self.sx, self.sz, self.arm_len = key, sx, sz, arm_len
        clean()
        data = bpy.data.armatures.new(key+"_rig")
        self.arm = bpy.data.objects.new(key+"_rig", data)
        bpy.context.collection.objects.link(self.arm)
        bpy.context.view_layer.objects.active = self.arm
        bpy.ops.object.mode_set(mode='EDIT')
        for name, parent, head, tail in bones(sx, sz, arm_len):
            b = data.edit_bones.new(name); b.head = head; b.tail = tail
            if parent: b.parent = data.edit_bones[parent]; b.use_connect = False
        bpy.ops.object.mode_set(mode='OBJECT')
        self.data = data
    def P(self, loc): return (loc[0]*self.sx, loc[1], loc[2]*self.sz)
    def S(self, size): return (size[0]*self.sx, size[1], size[2]*self.sz)
    def finish(self, o, material, bone):
        attr = o.data.color_attributes.new(name="Color", type='FLOAT_COLOR', domain='POINT')
        for d in attr.data: d.color = srgb(material["muse_hex"])
        o.data.materials.append(material if material["muse_emit"] else body_mat(self.key))
        for pg in o.data.polygons: pg.use_smooth = True
        vg = o.vertex_groups.new(name=bone)
        vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
        mod = o.modifiers.new("arm", "ARMATURE"); mod.object = self.arm
        o.parent = self.arm
        return o
    def box(self, name, loc, size, material, bone, bevel=0.04, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_cube_add(location=self.P(loc), rotation=rot)
        o = bpy.context.object; o.name = name; o.dimensions = self.S(size)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        if bevel > 0:
            mod = o.modifiers.new("bev", "BEVEL")
            mod.width = min(bevel, min(self.S(size))*0.45); mod.segments = 1
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=mod.name)
        return self.finish(o, material, bone)
    def sph(self, name, loc, size, material, bone):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, location=self.P(loc))
        o = bpy.context.object; o.name = name; o.dimensions = self.S(size)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return self.finish(o, material, bone)
    def cyl(self, name, loc, radius, depth, material, bone, rot=(0, 0, 0), scale=(1, 1, 1)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=depth,
                                            location=self.P(loc), rotation=rot)
        o = bpy.context.object; o.name = name
        o.scale = (scale[0]*self.sx, scale[1], scale[2]*self.sz)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return self.finish(o, material, bone)
    def cone(self, name, loc, r1, depth, material, bone, rot=(math.pi, 0, 0)):
        bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=r1, radius2=0.001, depth=depth,
                                        location=self.P(loc), rotation=rot)
        o = bpy.context.object; o.name = name
        o.scale = (self.sx, 1, self.sz)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return self.finish(o, material, bone)

def face(b, M, eye_hex, big_eye=True, fang=False, milky_side=None):
    # v3 reference read (CoD AW Host/Oz + PvZ Browncoat, original design):
    # oversized bald head, sunken dark sockets, glowing uneven eyes, slack
    # jaw with chunky teeth, pale grey-green skin. Readable at distance.
    skin, dark = M['skin'], M['dark']
    b.sph("head", (0, 0, 1.43), (0.47, 0.44, 0.50), skin, "head")
    b.sph("skull_back", (0, -0.06, 1.50), (0.42, 0.38, 0.42), skin, "head")
    # sunken cheeks: dark patches low on both sides of the face
    for s, x in (("L", 0.16), ("R", -0.16)):
        b.sph(f"cheek_hollow_{s}", (x, 0.15, 1.34), (0.14, 0.10, 0.17), M['skin_dark'], "head")
    b.box("jaw_mesh", (0.02, 0.11, 1.23), (0.30, 0.24, 0.15), M['skin_dark'], "jaw", 0.05)
    b.box("mouth", (0.02, 0.225, 1.285), (0.25, 0.035, 0.09), dark, "jaw", 0.012)
    # chunky irregular teeth, gaps; lower teeth point up
    xs = (-0.095, -0.04, 0.045, 0.10) if big_eye else (-0.09, -0.03, 0.035, 0.095)
    for x in xs:
        b.cone("tooth", (x, 0.235, 1.285), 0.022, 0.08, M['teeth'], "jaw")
    for x in (-0.06, 0.02, 0.085):
        b.cone("tooth_low", (x, 0.23, 1.225), 0.018, 0.06, M['teeth'], "jaw", rot=(0, 0, 0))
    if fang:
        b.cone("fang", (-0.105, 0.235, 1.21), 0.026, 0.11, M['teeth'], "jaw", rot=(0, 0, 0))
    b.sph("nose", (0, 0.225, 1.40), (0.10, 0.10, 0.14), M['skin_dark'], "head")
    b.box("nose_bridge", (0, 0.21, 1.48), (0.07, 0.05, 0.10), skin, "head", 0.02)
    eye = mat(b.key+"_eyes", eye_hex, 0.3, emit=eye_hex)
    for s, x in (("L", 0.12), ("R", -0.12)):
        r = 0.095 if (big_eye and s == "L") else (0.058 if big_eye else 0.062)
        ez = 1.49 if s == "L" else 1.465  # uneven eye line, PvZ mad-eye
        b.sph(f"socket_{s}", (x, 0.185, ez), (r*1.7, 0.055, r*1.9), dark, "head")
        em = M['teeth'] if s == milky_side else eye  # milky dead eye, no glow
        b.sph(f"eye_{s}", (x, 0.205, ez), (r, 0.05, r*1.15), em, "head")
        b.sph(f"pupil_{s}", (x, 0.235, ez), (0.026, 0.02, 0.036), dark, "head")
        tilt = 0.5 if s == "L" else -0.2
        if not big_eye: tilt = 0.6 if s == "L" else -0.6
        b.box(f"brow_{s}", (x, 0.22, ez+0.085),
              (0.16, 0.035, 0.045), dark, "head", 0.012, rot=(0, 0, tilt))
        b.box(f"ear_{s}", (x*1.95, 0, 1.41 if s == "L" else 1.46),
              (0.07, 0.10, 0.16), skin, "head", 0.025)
    # sparse scalp hairs, bald dome
    for i, (hx, hy, tilt) in enumerate(((-0.10, 0.02, 0.4), (0.03, -0.04, -0.15), (0.14, 0.03, -0.5))):
        b.box(f"scalp_hair_{i}", (hx, hy, 1.69), (0.03, 0.05, 0.13), dark, "head", 0.008,
              rot=(0.25, 0, tilt))
    b.cyl("neck_mesh", (0, 0, 1.23), 0.075, 0.18, M['skin_dark'], "neck")

def limbs(b, M, sleeve, pants, shoe_l, shoe_r, glove=None, bare_forearm=True):
    for s, x in (("L", 0.16), ("R", -0.16)):
        b.box(f"thigh_{s}_mesh", (x, 0, 0.62), (0.22, 0.26, 0.40), pants, f"thigh_{s}", 0.08)
        b.box(f"shin_{s}_mesh", (x, -0.01, 0.29), (0.19, 0.22, 0.34), pants, f"shin_{s}", 0.07)
        shoe = shoe_l if s == "L" else shoe_r
        b.box(f"shoe_{s}", (x, 0.06, 0.065), (0.21, 0.38, 0.13), shoe, f"foot_{s}", 0.05)
        b.box(f"sole_{s}", (x, 0.06, 0.02), (0.22, 0.40, 0.045), M['dark'], f"foot_{s}", 0.015)
    al = b.arm_len
    for s, x in (("L", 1), ("R", -1)):
        drop = 0.05 if s == "R" else 0.0  # one arm drags lower
        b.box(f"upper_arm_{s}_mesh", (0.335*x, 0.03, 1.18-0.15*al-drop),
              (0.19, 0.21, 0.36*al), sleeve, f"upper_arm_{s}", 0.08, rot=(-0.22, 0.10*x, 0))
        fm = M['skin'] if bare_forearm else sleeve
        b.box(f"forearm_{s}_mesh", (0.39*x, 0.06+0.13*al, 1.18-0.41*al-drop),
              (0.15, 0.17, 0.36*al), fm, f"forearm_{s}", 0.065, rot=(-0.95, 0, 0))
        hm = glove or M['skin_dark']
        hy, hz = 0.06+0.30*al, 1.14-0.63*al-drop
        # oversized claw hands: threat reads at distance
        b.box(f"hand_{s}_mesh", (0.40*x, hy, hz), (0.19, 0.23, 0.11), hm, f"hand_{s}", 0.04, rot=(-0.5, 0, 0))
        for i, fx in enumerate((-0.07, -0.025, 0.025, 0.07)):
            b.box(f"finger_{s}_{i}", (0.40*x+fx, hy+0.16, hz-0.05), (0.038, 0.19, 0.038),
                  hm, f"hand_{s}", 0.012, rot=(-0.85, 0, fx*2.2))
            b.cone(f"claw_{s}_{i}", (0.40*x+fx*1.15, hy+0.26, hz-0.11), 0.016, 0.07,
                   M['teeth'], f"hand_{s}", rot=(-2.2, 0, 0))

def cajero():
    # v3: Host deformity + PvZ readability, original minimarket cashier.
    # Gaunt, hunched, one shoulder high, boils on jaw/neck, one amber eye,
    # one milky eye, torn teal polo, crooked dark apron, bare foot.
    b = Builder("cajero_nocturno", sx=0.80, sz=0.96, arm_len=1.28)
    M = dict(skin=mat("caj_skin", "#B4C198"), skin_dark=mat("caj_skin_dark", "#77875F"),
             dark=mat("caj_dark", "#141812", 0.6), teeth=mat("caj_teeth", "#D9CBA6", 0.5),
             shirt=mat("caj_shirt", "#1B6B70"), apron=mat("caj_apron", "#31413A"),
             cap=mat("caj_cap", "#4A2E28"), pants=mat("caj_pants", "#2B2E33"),
             shoe=mat("caj_shoe", "#3A332C", 0.55), paper=mat("caj_paper", "#CFC6AE"),
             boil=mat("caj_boil", "#7A8A4E"), stain=mat("caj_stain", "#3E4A34"))
    face(b, M, "#FFB52E", big_eye=True, milky_side="R")
    # infection boils clustered on left jaw/neck (original placement)
    for i, (bx, by, bz, br) in enumerate(((0.20, 0.10, 1.30, 0.075), (0.23, 0.04, 1.22, 0.06),
                                          (0.17, 0.14, 1.20, 0.05), (0.13, 0.08, 1.13, 0.055),
                                          (0.21, -0.02, 1.34, 0.045))):
        b.sph(f"boil_{i}", (bx, by, bz), (br*2, br*2, br*2), M['boil'], "head" if bz > 1.18 else "neck")
    for i, (hx, hz, tilt) in enumerate(((-0.22, 1.48, 0.5), (-0.23, 1.38, 0.25), (0.22, 1.44, -0.45))):
        b.box(f"hair_tuft_{i}", (hx, 0.02, hz), (0.05, 0.10, 0.20), M['dark'], "head", 0.015, rot=(0.15, 0, tilt))
    # gaunt torso: exposed stained chest panel, ribs showing through tear
    b.box("torso", (0, 0, 1.04), (0.50, 0.32, 0.48), M['shirt'], "chest", 0.10)
    b.box("chest_skin", (0.10, 0.155, 1.08), (0.26, 0.05, 0.34), M['skin'], "chest", 0.02, rot=(0, 0, 0.12))
    for i, z in enumerate((1.18, 1.09, 1.00)):
        b.box(f"rib_{i}", (0.10, 0.185, z), (0.22, 0.025, 0.035), M['teeth'], "chest", 0.008, rot=(0, 0, 0.12))
    b.box("pelvis_mesh", (0, 0, 0.79), (0.44, 0.30, 0.26), M['pants'], "pelvis", 0.09)
    # crooked dark apron hanging to one side, torn hem strips
    b.box("apron_top", (-0.08, 0.175, 1.02), (0.34, 0.045, 0.38), M['apron'], "chest", 0.02, rot=(0, 0, 0.14))
    b.box("apron_skirt", (-0.10, 0.175, 0.66), (0.38, 0.045, 0.40), M['apron'], "pelvis", 0.02, rot=(0.06, 0, 0.10))
    for i, dx in enumerate((-0.22, -0.10, 0.02)):
        b.box(f"apron_hem_{i}", (dx, 0.18, 0.43), (0.09, 0.03, 0.10), M['apron'], "pelvis", 0.008,
              rot=(0.1, 0, dx))
    b.box("name_tag_blank", (-0.16, 0.205, 1.14), (0.13, 0.02, 0.07), M['paper'], "chest", 0.008, rot=(0, 0, 0.3))
    b.box("shirt_stain", (0.18, 0.165, 0.92), (0.16, 0.03, 0.20), M['stain'], "chest", 0.01, rot=(0, 0, -0.2))
    limbs(b, M, M['shirt'], M['pants'], M['skin_dark'], M['shoe'])  # left foot bare
    # right sleeve ripped off: bare upper arm; left shin bare, foot bare
    b.box("bare_upper_arm_R", (-0.335, 0.03, 0.99), (0.20, 0.22, 0.34), M['skin'], "upper_arm_R", 0.08, rot=(-0.22, -0.10, 0))
    b.box("sleeve_shred_R", (-0.335, 0.05, 1.14), (0.21, 0.23, 0.10), M['shirt'], "upper_arm_R", 0.03, rot=(-0.22, -0.10, 0.2))
    b.box("bare_shin_L", (0.16, -0.01, 0.24), (0.20, 0.23, 0.26), M['skin'], "shin_L", 0.07)
    for i, fx in enumerate((-0.06, 0.0, 0.06)):
        b.box(f"toe_bare_{i}", (0.16+fx, 0.24, 0.045), (0.045, 0.11, 0.05), M['skin_dark'], "foot_L", 0.015)
    return b

def repartidora():
    b = Builder("repartidora_freezer", sx=1.28, sz=0.88, arm_len=0.80)
    M = dict(skin=mat("rep_skin", "#AEC0A4"), skin_dark=mat("rep_skin_dark", "#6E7F63"),
             dark=mat("rep_dark", "#20241E", 0.6), teeth=mat("rep_teeth", "#EDE0C2", 0.5),
             vest=mat("rep_vest", "#8A4A26"), sweater=mat("rep_sweater", "#33383F"),
             scarf=mat("rep_scarf", "#8E968C"), glove=mat("rep_glove", "#2F3E46"),
             boot=mat("rep_boot", "#222222", 0.55), pack=mat("rep_pack", "#24343E"),
             ice=mat("rep_ice", "#9ADCF5", 0.25), pants=mat("rep_pants", "#3A3F4A"))
    face(b, M, "#9FE8FF", big_eye=False, fang=True)
    for s, x in (("L", 0.15), ("R", -0.15)):  # heavy fallen cheeks
        b.sph(f"cheek_{s}", (x, 0.13, 1.34), (0.17, 0.14, 0.18), M['skin'], "head")
    b.sph("bun", (0, -0.20, 1.58), (0.24, 0.20, 0.24), M['dark'], "head")
    for i, (hx, tilt) in enumerate(((-0.20, 0.35), (0.20, -0.3), (0.13, -0.55))):
        b.box(f"hair_strand_{i}", (hx, 0.08, 1.46), (0.045, 0.09, 0.22), M['dark'], "head", 0.012, rot=(0.2, 0, tilt))
    b.sph("frost_cheek", (-0.16, 0.17, 1.36), (0.11, 0.06, 0.13), M['ice'], "head")
    b.cyl("scarf_ring", (0, 0, 1.24), 0.21, 0.13, M['scarf'], "neck", scale=(1, 0.9, 1))
    b.box("scarf_tail", (0.14, 0.20, 1.10), (0.13, 0.05, 0.26), M['scarf'], "chest", 0.02, rot=(0.1, 0, 0.15))
    # barrel torso: sweater core + three puffy freezer-vest bands
    b.box("torso", (0, 0, 1.03), (0.56, 0.40, 0.48), M['sweater'], "chest", 0.14)
    for i, z in enumerate((1.18, 1.03, 0.88)):
        b.box(f"vest_band_{i}", (0, 0.02, z), (0.62, 0.46, 0.15), M['vest'], "chest", 0.07)
    b.box("vest_zip", (0, 0.26, 1.03), (0.05, 0.03, 0.44), M['dark'], "chest", 0.01)
    for i, z in enumerate((1.10, 0.95)):
        b.box(f"vest_reflective_{i}", (0, 0.255, z), (0.58, 0.025, 0.045), M['scarf'], "chest", 0.008)
    b.box("vest_tear", (-0.22, 0.245, 1.16), (0.14, 0.025, 0.12), M['sweater'], "chest", 0.01, rot=(0, 0, -0.3))
    b.box("pelvis_mesh", (0, 0, 0.78), (0.54, 0.38, 0.28), M['pants'], "pelvis", 0.10)
    # square thermal backpack, torn corner with ice packs spilling
    b.box("backpack", (0, -0.27, 1.02), (0.52, 0.26, 0.58), M['pack'], "chest", 0.07)
    b.box("pack_lid", (0, -0.27, 1.34), (0.54, 0.28, 0.09), M['dark'], "chest", 0.03)
    b.box("pack_tear", (0.24, -0.38, 0.82), (0.16, 0.05, 0.18), M['dark'], "chest", 0.02, rot=(0, 0, 0.4))
    for i, (dx, dz) in enumerate(((0.20, 0.78), (0.28, 0.70), (0.16, 0.66))):
        b.box(f"ice_pack_{i}", (dx, -0.39, dz), (0.13, 0.06, 0.13), M['ice'], "chest", 0.025,
              rot=(0.3*i, 0.2, 0.5*i))
    # crooked delivery cap over the bun, brim sideways
    b.sph("cap_dome", (0.05, 0.02, 1.65), (0.42, 0.40, 0.20), M['vest'], "head")
    b.box("cap_brim", (0.27, 0.15, 1.60), (0.24, 0.20, 0.035), M['vest'], "head", 0.015, rot=(0.1, 0, -0.35))
    # exposed belly through the open vest, stitched scar
    b.sph("belly", (0, 0.16, 0.92), (0.40, 0.24, 0.36), M['skin'], "chest")
    for i, dx in enumerate((-0.09, -0.03, 0.03, 0.09)):
        b.box(f"stitch_{i}", (dx, 0.285, 0.92), (0.02, 0.02, 0.09), M['dark'], "chest", 0.005,
              rot=(0, 0, 0.5 if i % 2 else -0.5))
    limbs(b, M, M['sweater'], M['pants'], M['boot'], M['skin_dark'],
          glove=M['glove'], bare_forearm=False)
    # right boot torn open: bare toes; left forearm bare (glove lost)
    for i, fx in enumerate((-0.06, 0.0, 0.06)):
        b.box(f"toe_bare_{i}", (-0.16+fx, 0.24, 0.045), (0.045, 0.11, 0.05), M['skin_dark'], "foot_R", 0.015)
    b.box("bare_forearm_L", (0.39, 0.16, 0.85), (0.16, 0.18, 0.30), M['skin'], "forearm_L", 0.065, rot=(-0.95, 0, 0))
    return b

def key_pose(arm, frame, rots, locs=None):
    bpy.context.scene.frame_set(frame)
    for name, (x, y, z) in rots.items():
        pb = arm.pose.bones[name]; pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (x, y, z); pb.keyframe_insert("rotation_euler", frame=frame)
    for name, loc in (locs or {}).items():
        pb = arm.pose.bones[name]; pb.location = loc
        pb.keyframe_insert("location", frame=frame)

def make_action(arm, name, frames):
    act = bpy.data.actions.new(name); arm.animation_data_create()
    arm.animation_data.action = act
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'; pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0)
    for i, (frame, rots, locs) in enumerate(frames):
        key_pose(arm, frame, rots, locs)
        if i in (0, len(frames) - 1):
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_euler", frame=frame)
                pb.keyframe_insert("location", frame=frame)
    return act

def animate(arm, hunch, sway):
    A = []
    def reach(a):  # zombie arms forward (+X rotation = toward +Y face), uneven
        return {"upper_arm_L": (0.62*a, 0, 0.16), "upper_arm_R": (0.50*a, 0, -0.20),
                "forearm_L": (0.25, 0, 0.05), "forearm_R": (0.45, 0, -0.05)}
    A.append(make_action(arm, "Idle", [
        (1, {**reach(0.15), "chest": (hunch, 0, sway), "head": (0.12, 0.22, 0.10), "jaw": (0.18, 0, 0)}, {"root": (0, 0, 0)}),
        (24, {**reach(0.25), "chest": (hunch+0.05, 0, -sway), "head": (0.05, -0.18, -0.08), "jaw": (0.42, 0, 0)}, {"root": (0, 0.012, 0)}),
        (48, {**reach(0.15), "chest": (hunch, 0, sway), "head": (0.12, 0.22, 0.10), "jaw": (0.18, 0, 0)}, {"root": (0, 0, 0)})]))
    def swing(end, leg, bob, lean):
        # Full cycle stride A -> pass -> stride B -> pass -> stride A;
        # first/last keys identical = no loop pop. Bob peaks on passing.
        q = (end - 1) // 4
        def stride(sign, reach_a, jaw):
            return {**reach(reach_a),
                    "thigh_L": (leg*sign, 0, 0), "thigh_R": (-leg*0.8*sign, 0, 0),
                    "shin_L": (0.25 if sign > 0 else 0.85, 0, 0),
                    "shin_R": (0.85 if sign > 0 else 0.25, 0, 0),
                    "foot_L": (-0.15*sign, 0, 0), "foot_R": (0.15*sign, 0, 0),
                    "pelvis": (0, 0, -0.06*sign),
                    "chest": (lean, 0.08*sign, sway*sign),
                    "head": (0.10, 0.15*sign, 0.06*sign), "jaw": (jaw, 0, 0)}
        def passing(shin_l, shin_r):
            return {**reach(0.92), "thigh_L": (0.05, 0, 0), "thigh_R": (-0.05, 0, 0),
                    "shin_L": (shin_l, 0, 0), "shin_R": (shin_r, 0, 0),
                    "foot_L": (0.1, 0, 0), "foot_R": (0.1, 0, 0),
                    "pelvis": (0, 0, 0), "chest": (lean, 0, 0),
                    "head": (0.15, 0, 0), "jaw": (0.40, 0, 0)}
        return [(1, stride(1, 1.0, 0.30), {"root": (0, 0, 0)}),
                (1 + q, passing(0.85, 0.35), {"root": (0, bob, 0)}),
                (1 + 2*q, stride(-1, 1.05, 0.34), {"root": (0, 0, 0)}),
                (1 + 3*q, passing(0.35, 0.85), {"root": (0, bob, 0)}),
                (end, stride(1, 1.0, 0.30), {"root": (0, 0, 0)})]
    A.append(make_action(arm, "Walk", swing(25, 0.80, 0.03, hunch+0.10)))
    A.append(make_action(arm, "Run", swing(17, 0.95, 0.055, hunch+0.28)))
    A.append(make_action(arm, "Attack", [
        (1, {**reach(0.7), "chest": (hunch, 0, 0), "head": (0.08, 0, 0), "jaw": (0.15, 0, 0)}, {"root": (0, 0, 0)}),
        (9, {"upper_arm_L": (-1.55, 0, 0.45), "upper_arm_R": (-1.35, 0, -0.5),
             "forearm_L": (-0.7, 0, 0), "forearm_R": (-0.8, 0, 0),
             "chest": (hunch-0.22, 0, 0), "head": (-0.18, 0, 0), "jaw": (0.65, 0, 0)}, {"root": (0, 0.03, 0.05)}),
        (14, {"upper_arm_L": (1.05, 0, 0.10), "upper_arm_R": (0.95, 0, -0.12),
              "forearm_L": (0.15, 0, 0), "forearm_R": (0.15, 0, 0),
              "chest": (hunch+0.42, 0, 0), "head": (0.30, 0, 0), "jaw": (0.08, 0, 0),
              "thigh_L": (0.45, 0, 0), "thigh_R": (-0.35, 0, 0)}, {"root": (0, -0.02, -0.16)}),
        (17, {"upper_arm_L": (1.00, 0, 0.08), "upper_arm_R": (0.90, 0, -0.10),
              "forearm_L": (0.12, 0, 0), "forearm_R": (0.12, 0, 0),
              "chest": (hunch+0.40, 0, 0), "head": (0.32, 0, 0), "jaw": (0.12, 0, 0),
              "thigh_L": (0.42, 0, 0), "thigh_R": (-0.32, 0, 0)}, {"root": (0, -0.025, -0.17)}),
        (24, {**reach(0.7), "chest": (hunch, 0, 0), "head": (0.08, 0, 0), "jaw": (0.15, 0, 0)}, {"root": (0, 0, 0)})]))
    A.append(make_action(arm, "Hit", [
        (1, {**reach(0.8), "chest": (hunch, 0, 0), "head": (0.1, 0, 0), "jaw": (0.3, 0, 0)}, {"root": (0, 0, 0)}),
        (4, {"upper_arm_L": (-1.3, 0, 0.7), "upper_arm_R": (-1.1, 0, -0.7),
             "chest": (-0.35, 0, 0.22), "head": (-0.45, 0, 0.28), "jaw": (0.7, 0, 0)}, {"root": (0, 0.03, 0.12)}),
        (7, {"upper_arm_L": (-1.22, 0, 0.66), "upper_arm_R": (-1.02, 0, -0.66),
             "chest": (-0.30, 0, 0.20), "head": (-0.40, 0, 0.25), "jaw": (0.66, 0, 0)}, {"root": (0, 0.025, 0.11)}),
        (14, {**reach(0.8), "chest": (hunch, 0, 0), "head": (0.1, 0, 0), "jaw": (0.3, 0, 0)}, {"root": (0, 0, 0)})]))
    def death_pose(root_x, arm_l, arm_r):
        return {"root": (root_x, 0, 0.06),
                "upper_arm_L": arm_l, "upper_arm_R": arm_r,
                "forearm_L": (-0.4, 0, 0), "forearm_R": (-0.9, 0, 0),
                "chest": (0.1, 0, 0.1), "head": (0.35, 0.3, 0), "jaw": (0.55, 0, 0),
                "thigh_L": (0.25, 0, 0.2), "thigh_R": (-0.15, 0, -0.25),
                "shin_L": (0.5, 0, 0), "shin_R": (0.2, 0, 0)}
    A.append(make_action(arm, "Death", [
        (1, {**reach(0.8), "chest": (hunch, 0, 0), "head": (0.1, 0, 0), "jaw": (0.3, 0, 0)}, {"root": (0, 0, 0)}),
        (7, {"upper_arm_L": (-1.5, 0, 0.9), "upper_arm_R": (-0.4, 0, -1.0),
             "chest": (-0.30, 0, 0.15), "head": (-0.5, 0, 0.2), "jaw": (0.75, 0, 0),
             "thigh_L": (-0.3, 0, 0.15), "thigh_R": (0.35, 0, -0.1)}, {"root": (0, 0.02, 0.08)}),
        # falls BACK (+X root rotation), accelerating keys, impact hold, settle
        (14, death_pose(0.55, (-2.0, 0, 0.85), (-0.3, 0, -1.2)), {"root": (0, 0.06, 0.08)}),
        (18, death_pose(1.48, (-2.4, 0, 0.8), (-0.2, 0, -1.3)), {"root": (0, 0.10, 0.10)}),
        (21, death_pose(1.48, (-2.4, 0, 0.8), (-0.2, 0, -1.3)), {"root": (0, 0.10, 0.10)}),
        (24, death_pose(1.40, (-2.45, 0, 0.82), (-0.18, 0, -1.32)), {"root": (0, 0.10, 0.10)}),
        (27, death_pose(1.50, (-2.5, 0, 0.85), (-0.15, 0, -1.35)), {"root": (0, 0.10, 0.10)}),
        (36, death_pose(1.50, (-2.5, 0, 0.85), (-0.15, 0, -1.35)), {"root": (0, 0.10, 0.10)})]))
    arm.animation_data.action = None
    for act in A:
        track = arm.animation_data.nla_tracks.new(); track.name = act.name
        strip = track.strips.new(act.name, 1, act); strip.action_frame_start = 1
    return [a.name for a in A]

def export(b, hunch, sway):
    # Join every part sharing a material. Vertex colours carry the palette,
    # so this leaves body + emissive eyes: 2 meshes, 2 draw calls, same rig.
    groups = {}
    for o in list(bpy.data.objects):
        if o.type != 'MESH': continue
        mn = o.data.materials[0].name if o.data.materials else ""
        groups.setdefault(mn, []).append(o)
    for mn, objs in groups.items():
        if len(objs) >= 2:
            bpy.ops.object.select_all(action='DESELECT')
            for o in objs: o.select_set(True)
            bpy.context.view_layer.objects.active = objs[0]
            bpy.ops.object.join()
        joined = bpy.context.view_layer.objects.active if len(objs) >= 2 else objs[0]
        joined.name = b.key + ("_eyes" if "eyes" in mn else "_body")
        joined.data.name = joined.name + "_mesh"
    clips = animate(b.arm, hunch, sway)
    tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, b.key + ".blend"))
    path = os.path.join(OUT, b.key + ".glb")
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_animations=True,
        export_animation_mode='ACTIONS', export_yup=True, export_apply=True)
    print("EXPORTED", path, "bones", len(b.data.bones), "clips", clips,
          "mesh_objects", sum(1 for o in bpy.data.objects if o.type == 'MESH'),
          "polygons", tris, "bytes", os.path.getsize(path))

export(cajero(), hunch=0.38, sway=0.13)
export(repartidora(), hunch=0.22, sway=0.09)
print("DONE 2 original Muse zombies, 23 bones each, 6 clips each")
