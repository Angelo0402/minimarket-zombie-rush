# Minimarket street props built in Blender on Angelo's PC.
# Run: blender --background --python build_blender_street_assets.py -- <out_dir>
# Exports car_sedan.glb, car_pickup.glb, streetlight.glb (original, low-poly).
import bpy, math, os, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else os.path.expanduser("~/Downloads/minimarket-blender-assets")
os.makedirs(OUT, exist_ok=True)

def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.cameras, bpy.data.lights):
        for item in list(block):
            if item.users == 0:
                block.remove(item)

def mat(name, rgb, rough=0.5, metal=0.0, emit=None, emit_strength=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return m

PAINT = mat("paint", (0.10, 0.32, 0.34), 0.35, 0.15)
GLASS = mat("glass", (0.03, 0.07, 0.11), 0.08, 0.1)
TYRE = mat("tyre", (0.02, 0.02, 0.03), 0.9)
TRIM = mat("trim", (0.05, 0.06, 0.08), 0.7)
CHROME = mat("chrome", (0.55, 0.60, 0.65), 0.25, 0.9)
HEAD = mat("headlight", (1.0, 0.85, 0.55), 0.3, 0, (1.0, 0.78, 0.45), 1.6)
TAIL = mat("taillight", (0.55, 0.03, 0.05), 0.3, 0, (0.8, 0.05, 0.08), 1.2)
HAZARD = mat("hazard", (1.0, 0.55, 0.08), 0.3, 0, (1.0, 0.55, 0.08), 2.5)
POLE = mat("pole", (0.10, 0.12, 0.15), 0.55, 0.6)
LED = mat("led", (1.0, 0.88, 0.65), 0.3, 0, (1.0, 0.85, 0.60), 3.0)
CRATE = mat("crate", (0.45, 0.32, 0.18), 0.85)
CRATE2 = mat("crate2", (0.16, 0.38, 0.40), 0.8)

def box(name, loc, scale, material, bevel=0.03, rot=(0, 0, 0), parent=None):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        mod = o.modifiers.new("bev", 'BEVEL')
        mod.width = min(bevel, min(scale) * 0.45)
        mod.segments = 2
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.materials.append(material)
    if parent:
        o.parent = parent
    return o

def cyl(name, loc, radius, depth, material, rot=(0, 0, 0), verts=16, parent=None, radius2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius,
        radius2=radius if radius2 is None else radius2, depth=depth,
        location=loc, rotation=rot)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(material)
    if parent:
        o.parent = parent
    return o

def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(o)
    o.location = loc
    if parent:
        o.parent = parent
    return o

def wheel(name, x, y, parent, steer=0.0):
    pivot = empty(name, (x, y, 0.32), parent)
    pivot.rotation_euler.z = steer
    cyl(name + "_tyre", (0, 0, 0), 0.32, 0.24, TYRE, rot=(0, math.radians(90), 0), verts=18, parent=pivot)
    cyl(name + "_rim", (0.10 if x > 0 else -0.10, 0, 0), 0.17, 0.05, CHROME,
        rot=(0, math.radians(90), 0), verts=12, parent=pivot)
    return pivot

def car_common(root, body, length, width, cab_y, cab_len, cab_h, pickup=False):
    # Lower body with sloped nose/tail pieces; length along Y, front = +Y.
    box("body_main", (0, 0, 0.52), (width, length, 0.55), PAINT, 0.09, parent=body)
    box("nose", (0, length/2 - 0.28, 0.62), (width*0.94, 0.75, 0.34), PAINT, 0.08,
        rot=(math.radians(-9), 0, 0), parent=body)
    box("tail_deck", (0, -length/2 + 0.30, 0.66), (width*0.96, 0.70, 0.30), PAINT, 0.07,
        rot=(math.radians(6), 0, 0), parent=body)
    # Cabin: glasshouse + roof + pillars
    box("cabin_glass", (0, cab_y, 0.80 + cab_h/2), (width*0.86, cab_len, cab_h), GLASS, 0.10, parent=body)
    box("roof", (0, cab_y - 0.05, 0.86 + cab_h), (width*0.82, cab_len*0.82, 0.09), PAINT, 0.04, parent=body)
    for sx in (-1, 1):
        box("mirror", (sx*(width/2 + 0.07), cab_y + cab_len/2 - 0.15, 1.02),
            (0.16, 0.09, 0.13), TRIM, 0.03, parent=body)
        box("handle_f", (sx*(width/2 + 0.012), cab_y + 0.28, 0.78), (0.03, 0.22, 0.05), CHROME, 0.01, parent=body)
        box("handle_r", (sx*(width/2 + 0.012), cab_y - 0.62, 0.78), (0.03, 0.22, 0.05), CHROME, 0.01, parent=body)
        box("side_trim", (sx*(width/2 + 0.008), 0, 0.40), (0.025, length*0.86, 0.09), TRIM, 0.01, parent=body)
    # Bumpers, grille, lights
    box("bumper_f", (0, length/2 + 0.03, 0.38), (width*0.98, 0.16, 0.24), TRIM, 0.05, parent=body)
    box("bumper_r", (0, -length/2 - 0.03, 0.40), (width*0.98, 0.16, 0.24), TRIM, 0.05, parent=body)
    box("grille", (0, length/2 + 0.055, 0.62), (width*0.52, 0.05, 0.20), TRIM, 0.02, parent=body)
    for sx in (-1, 1):
        box("headlight", (sx*width*0.34, length/2 + 0.05, 0.66), (0.42, 0.06, 0.17), HEAD, 0.03, parent=body)
        box("taillight", (sx*width*0.34, -length/2 - 0.05, 0.68), (0.40, 0.06, 0.15), TAIL, 0.03, parent=body)
        box("hazard_f", (sx*width*0.47, length/2 + 0.04, 0.55), (0.14, 0.06, 0.13), HAZARD, 0.02, parent=body)
        box("hazard_r", (sx*width*0.47, -length/2 - 0.04, 0.57), (0.14, 0.06, 0.13), HAZARD, 0.02, parent=body)
    # Wheels (front steered, parked look)
    wy = length/2 - 0.85
    wheel("wheel_FL", -width/2 + 0.05, wy, root, steer=math.radians(20))
    wheel("wheel_FR", width/2 - 0.05, wy, root, steer=math.radians(20))
    wheel("wheel_RL", -width/2 + 0.05, -wy, root)
    wheel("wheel_RR", width/2 - 0.05, -wy, root)
    if pickup:
        # Open bed walls + delivery crates
        bed_y = -length/2 + 0.95
        for sx in (-1, 1):
            box("bed_wall", (sx*(width/2 - 0.06), bed_y, 0.92), (0.10, 1.85, 0.42), PAINT, 0.03, parent=body)
        box("bed_gate", (0, -length/2 + 0.06, 0.92), (width*0.94, 0.09, 0.42), PAINT, 0.03, parent=body)
        box("crate_a", (-0.42, bed_y + 0.35, 1.02), (0.72, 0.72, 0.55), CRATE, 0.03,
            rot=(0, 0, math.radians(8)), parent=body)
        box("crate_b", (0.45, bed_y - 0.30, 0.98), (0.66, 0.66, 0.48), CRATE2, 0.03,
            rot=(0, 0, math.radians(-6)), parent=body)
        box("crate_c", (0.05, bed_y + 0.55, 1.42), (0.58, 0.58, 0.42), CRATE, 0.03,
            rot=(0, 0, math.radians(18)), parent=body)

def animate_sway(body, door=None):
    # Alarm sway: body rocks on suspension, wheels stay planted.
    body.animation_data_create()
    act = bpy.data.actions.new("alarm_sway")
    body.animation_data.action = act
    keys = [(1, 0.0, 0.0), (7, 0.018, 0.010), (13, -0.015, -0.008),
            (19, 0.010, 0.006), (25, -0.006, -0.004), (31, 0.0, 0.0)]
    for frame, roll, pitch in keys:
        body.rotation_euler = (pitch, roll, 0)
        body.keyframe_insert("rotation_euler", frame=frame)
    body.rotation_euler = (0, 0, 0)
    if door:
        door.animation_data_create()
        dact = bpy.data.actions.new("door_creak")
        door.animation_data.action = dact
        for frame, ang in [(1, 0.20), (45, 0.24), (90, 0.20)]:
            door.rotation_euler = (0, 0, ang)
            door.keyframe_insert("rotation_euler", frame=frame)
        door.rotation_euler = (0, 0, 0.20)

def export(name):
    path = os.path.join(OUT, name)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB',
        export_apply=True, export_animations=True)
    tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    print("EXPORTED", path, os.path.getsize(path), "polys", tris)

# --- Sedan (abandoned, driver door ajar) ---
clear()
root = empty("car_sedan")
body = empty("body_pivot", (0, 0, 0), root)
car_common(root, body, 4.4, 1.78, 0.05, 1.95, 0.52)
door = empty("door_driver", (-0.89, 0.95, 0.72), body)
box("door_panel", (0, -0.48, 0), (0.06, 0.96, 0.62), PAINT, 0.03, parent=door)
box("door_glass", (0, -0.48, 0.42), (0.05, 0.80, 0.34), GLASS, 0.03, parent=door)
door.rotation_euler.z = 0.20
animate_sway(body, door)
export("car_sedan.glb")

# --- Pickup (delivery) ---
clear()
root = empty("car_pickup")
body = empty("body_pivot", (0, 0, 0), root)
car_common(root, body, 4.9, 1.90, 1.05, 1.55, 0.72, pickup=True)
animate_sway(body)
export("car_pickup.glb")

# --- Streetlight (cobra arm) ---
clear()
root = empty("streetlight")
cyl("base", (0, 0, 0.28), 0.30, 0.56, POLE, verts=14, parent=root, radius2=0.20)
cyl("pole", (0, 0, 3.25), 0.11, 6.0, POLE, verts=12, parent=root, radius2=0.07)
box("access_box", (0, -0.13, 0.85), (0.24, 0.07, 0.42), TRIM, 0.02, parent=root)
# Curved arm: three angled segments reaching +Y over the street
seg = [(0, 0.35, 6.28, -38), (0, 0.95, 6.52, -14), (0, 1.55, 6.58, 0)]
for i, (x, y, z, tilt) in enumerate(seg):
    cyl("arm_%d" % i, (x, y, z), 0.055, 0.85, POLE,
        rot=(math.radians(90 + tilt), 0, 0), verts=10, parent=root)
head = empty("lamp_head", (0, 1.95, 6.52), root)
box("head_shell", (0, 0, 0), (0.34, 0.95, 0.13), POLE, 0.04, parent=head)
box("led_panel", (0, 0.05, -0.075), (0.26, 0.78, 0.03), LED, 0.01, parent=head)
export("streetlight.glb")
print("DONE", OUT)
