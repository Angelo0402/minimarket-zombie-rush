"""Build Angelo's 5 stylized characters in Blender, 36 bones each, GLB for Godot 4.
Run: blender --background --python build_angelo_characters.py -- <out_dir>
One base body, 5 palettes/accessories. Rigid weights (stylized blocky look).
Animations: idle walk run strafe dash shoot reload flinch (baked pose keys).
"""
import bpy, math, os, sys
from mathutils import Vector

OUT = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)

# 36 bones: root pelvis spine chest neck head jaw(6) + per side clavicle upperarm forearm hand
# thumb index middle ring pinky thigh shin foot toe (15x2=30) = 36
BONES = [
 ("root",None,(0,0,0),(0,0,0.12)),
 ("pelvis","root",(0,0,0.86),(0,0,1.02)),
 ("spine_01","pelvis",(0,0,1.02),(0,0,1.10)),
 ("spine_02","spine_01",(0,0,1.10),(0,0,1.18)),
 ("chest","spine_02",(0,0,1.18),(0,0,1.36)),
 ("neck","chest",(0,0,1.36),(0,0,1.46)),
 ("head","neck",(0,0,1.46),(0,0,1.72)),
 ("jaw","head",(0,0.02,1.50),(0,0.06,1.44)),
]
for s,x in (("L",0.10),("R",-0.10)):
    BONES += [
     (f"clavicle_{s}","chest",(x*0.4,0,1.34),(x*2.6,0,1.34)),
     (f"upper_arm_{s}",f"clavicle_{s}",(x*2.6,0,1.34),(x*3.4,0,1.08)),
     (f"forearm_{s}",f"upper_arm_{s}",(x*3.4,0,1.08),(x*2.2,0.10,0.88)),
     (f"hand_{s}",f"forearm_{s}",(x*2.2,0.10,0.88),(x*1.4,0.16,0.80)),
     (f"thumb_01_{s}",f"hand_{s}",(x*1.4,0.16,0.80),(x*0.8,0.20,0.76)),
     (f"index_01_{s}",f"hand_{s}",(x*1.4,0.16,0.80),(x*1.2,0.22,0.72)),
     (f"thumb_02_{s}",f"thumb_01_{s}",(x*0.8,0.20,0.76),(x*0.5,0.23,0.72)),
     (f"index_02_{s}",f"index_01_{s}",(x*1.2,0.22,0.72),(x*1.1,0.25,0.66)),
     (f"fingers_01_{s}",f"hand_{s}",(x*1.6,0.16,0.80),(x*1.7,0.22,0.71)),
     (f"fingers_02_{s}",f"fingers_01_{s}",(x*1.7,0.22,0.71),(x*1.8,0.25,0.65)),
     (f"thigh_{s}","pelvis",(x*1.5,0,0.88),(x*1.5,0,0.50)),
     (f"shin_{s}",f"thigh_{s}",(x*1.5,0,0.50),(x*1.5,0,0.14)),
     (f"foot_{s}",f"shin_{s}",(x*1.5,0,0.14),(x*1.5,0.10,0.04)),
     (f"toe_{s}",f"foot_{s}",(x*1.5,0.10,0.04),(x*1.5,0.20,0.03)),
    ]
assert len(BONES)==36, len(BONES)

CHARS = {
 "tactical": dict(skin="#C58D68",hair="#171B24",torso="#263143",pants="#2B3548",accent="#B7E33A",pack=None),
 "rescue":   dict(skin="#8A5638",hair="#4A2E2A",torso="#F07A3A",pants="#202633",accent="#E9C84A",pack="#A9714B"),
 "police":   dict(skin="#5C3A2E",hair="#4F9FE0",torso="#4F9FE0",pants="#232D42",accent="#F2D06B",pack="#EFC95E"),
 "medic":    dict(skin="#E8BFA6",hair="#F1EDE4",torso="#249B96",pants="#263248",accent="#F4EFE4",pack="#E4574D"),
 "military": dict(skin="#C68A5E",hair="#E67E45",torso="#55603C",pants="#424E30",accent="#E67E45",pack="#E3B84E"),
}
def srgb(h):
    h=h.lstrip("#"); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v/12.92 if v<=0.04045 else ((v+0.055)/1.055)**2.4 for v in c)+(1,)
def mat(name,hexcol,rough=0.65):
    m=bpy.data.materials.new(name); m.use_nodes=True
    bsdf=m.node_tree.nodes["Principled BSDF"]; bsdf.inputs["Base Color"].default_value=srgb(hexcol)
    bsdf.inputs["Roughness"].default_value=rough; return m

def clean():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    for d in (bpy.data.meshes,bpy.data.armatures,bpy.data.actions,bpy.data.materials):
        pass

def box(name,loc,size,material,bone,arm,bevel=0.03,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o=bpy.context.object; o.name=name; o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel>0:
        mod=o.modifiers.new("bev","BEVEL"); mod.width=min(bevel,min(size)*0.45); mod.segments=1
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.materials.append(material)
    vg=o.vertex_groups.new(name=bone); vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
    mod=o.modifiers.new("arm","ARMATURE"); mod.object=arm; o.parent=arm
    return o

def cyl(name,loc,radius,depth,material,bone,arm,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=14,radius=radius,depth=depth,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    vg=o.vertex_groups.new(name=bone); vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
    mod=o.modifiers.new("arm","ARMATURE"); mod.object=arm; o.parent=arm
    return o

def build(key,p):
    clean()
    arm_data=bpy.data.armatures.new(key+"_rig"); arm=bpy.data.objects.new(key+"_rig",arm_data)
    bpy.context.collection.objects.link(arm); bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    for name,parent,head,tail in BONES:
        b=arm_data.edit_bones.new(name); b.head=head; b.tail=tail
        if parent: b.parent=arm_data.edit_bones[parent]; b.use_connect=False
    bpy.ops.object.mode_set(mode='OBJECT')
    M={k:mat(key+"_"+k,v) for k,v in p.items() if v}
    dark=mat(key+"_dark","#141922"); white=mat(key+"_white","#F4EFE4"); black=mat(key+"_black","#1D222B",0.3)
    # body
    box("head",(0,0,1.58),(0.46,0.42,0.44),M['skin'],"head",arm,0.09)
    box("hair",(0,-0.02,1.80),(0.48,0.44,0.14),M['hair'],"head",arm,0.06)
    for s,x in (("L",0.11),("R",-0.11)):
        box(f"eye_{s}",(x,0.215,1.60),(0.05,0.02,0.09),black,"head",arm,0.01)
        box(f"brow_{s}",(x,0.215,1.70),(0.11,0.02,0.03),black,"head",arm,0.005,rot=(0,0,0.25 if s=="L" else -0.25))
        box(f"ear_{s}",(x*2.2,0,1.58),(0.06,0.10,0.12),M['skin'],"head",arm,0.03)
    box("mouth",(0,0.215,1.48),(0.10,0.02,0.025),black,"jaw",arm,0.005)
    box("torso",(0,0,1.16),(0.54,0.36,0.46),M['torso'],"chest",arm,0.08)
    box("pelvis_mesh",(0,0,0.90),(0.46,0.34,0.22),M['pants'],"pelvis",arm,0.06)
    box("belt",(0,0,1.00),(0.48,0.36,0.07),dark,"pelvis",arm,0.02)
    for s,x in (("L",0.15),("R",-0.15)):
        box(f"thigh_{s}_mesh",(x,0,0.68),(0.22,0.28,0.42),M['pants'],f"thigh_{s}",arm,0.06)
        box(f"shin_{s}_mesh",(x,0,0.32),(0.20,0.25,0.36),M['pants'],f"shin_{s}",arm,0.05)
        box(f"kneepad_{s}",(x,0.14,0.50),(0.17,0.05,0.17),dark,f"shin_{s}",arm,0.03)
        box(f"boot_{s}",(x,0.05,0.08),(0.22,0.38,0.16),dark,f"foot_{s}",arm,0.04)
        box(f"ankle_stripe_{s}",(x,0,0.18),(0.23,0.28,0.05),M['accent'],f"shin_{s}",arm,0.01)
        box(f"pocket_{s}",(x*1.75,0,0.72),(0.08,0.22,0.24),M['pants'],f"thigh_{s}",arm,0.03)
        # arms angled to center front
        box(f"upper_arm_{s}_mesh",(x*2.05,0.02,1.20),(0.20,0.24,0.38),M['torso'],f"upper_arm_{s}",arm,0.07,rot=(0,0.35 if s=="L" else -0.35,0))
        box(f"forearm_{s}_mesh",(x*1.55,0.10,0.97),(0.18,0.21,0.34),M['torso'] if key in("tactical","police","military") else M['skin'],f"forearm_{s}",arm,0.06,rot=(0.5,0.5 if s=="L" else -0.5,0))
        box(f"glove_{s}",(x*0.85,0.18,0.84),(0.17,0.18,0.17),dark,f"hand_{s}",arm,0.06)
        box(f"sleeve_stripe_{s}",(x*2.12,0.02,1.28),(0.22,0.26,0.06),M['accent'],f"upper_arm_{s}",arm,0.01,rot=(0,0.35 if s=="L" else -0.35,0))
    # per-character identity
    if key=="tactical":
        for x in (0.09,-0.09): box("chest_line",(x,0.19,1.24),(0.035,0.02,0.22),M['accent'],"chest",arm,0.005)
        box("back_chevron_l",(0.08,-0.19,1.30),(0.20,0.02,0.05),M['accent'],"chest",arm,0.005,rot=(0,0,0.6))
        box("back_chevron_r",(-0.08,-0.19,1.30),(0.20,0.02,0.05),M['accent'],"chest",arm,0.005,rot=(0,0,-0.6))
    elif key=="rescue":
        cyl("bun",(0,-0.24,1.72),0.13,0.16,M['hair'],"head",arm,rot=(math.radians(90),0,0))
        box("goggle_strap",(0,0.10,1.78),(0.50,0.30,0.09),mat("strap","#D94F43"),"head",arm,0.03)
        for x in (0.12,-0.12): box("lens",(x,0.24,1.78),(0.18,0.03,0.11),mat("lens","#BFE8E8",0.2),"head",arm,0.02)
        for x in (0.13,-0.13): box("harness_v",(x,0.19,1.18),(0.07,0.02,0.40),white,"chest",arm,0.005)
        box("harness_h",(0,0.19,1.22),(0.40,0.02,0.07),white,"chest",arm,0.005)
        box("back_pouch",(0,-0.24,0.98),(0.34,0.14,0.20),M['pack'],"pelvis",arm,0.04)
    elif key=="police":
        box("cap",(0,0,1.84),(0.50,0.46,0.16),M['hair'],"head",arm,0.06)
        box("cap_band",(0,0.22,1.78),(0.48,0.04,0.08),M['accent'],"head",arm,0.01)
        box("cap_badge",(0,0.24,1.86),(0.14,0.02,0.08),white,"head",arm,0.01)
        for x in (0.14,-0.14): box("suspender",(x,0.19,1.18),(0.07,0.02,0.42),dark,"chest",arm,0.005)
        box("backpack",(0,-0.30,1.16),(0.44,0.20,0.52),M['pack'],"chest",arm,0.07)
    elif key=="medic":
        for x in (0.24,-0.24): box("side_hair",(x,0,1.62),(0.10,0.40,0.36),mat("burg","#7A3542"),"head",arm,0.05)
        box("cross_v",(0,0.23,1.76),(0.05,0.02,0.15),M['torso'],"head",arm,0.005)
        box("cross_h",(0,0.23,1.76),(0.15,0.02,0.05),M['torso'],"head",arm,0.005)
        box("badge",(0.14,0.19,1.26),(0.13,0.02,0.15),white,"chest",arm,0.01)
        box("medpack",(0,-0.30,1.16),(0.46,0.20,0.54),M['pack'],"chest",arm,0.07)
        box("medcross_v",(0,-0.41,1.16),(0.09,0.02,0.32),M['torso'],"chest",arm,0.005)
        box("medcross_h",(0,-0.41,1.16),(0.32,0.02,0.09),M['torso'],"chest",arm,0.005)
    elif key=="military":
        cyl("helmet",(0,0,1.82),0.30,0.16,M['hair'],"head",arm)
        box("lamp",(0,0.28,1.84),(0.16,0.06,0.10),white,"head",arm,0.02)
        box("mask",(0,0.16,1.50),(0.36,0.16,0.22),dark,"jaw",arm,0.05)
        for x in (0.13,-0.13):
            box("vest_pouch",(x,0.20,1.16),(0.18,0.08,0.24),dark,"chest",arm,0.03)
            cyl("tank",(x,-0.28,1.18),0.11,0.52,M['pack'],"chest",arm)
    # join meshes sharing bone+material: fewer primitives, smaller GLB, 60fps budget
    groups={}
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        bone=o.vertex_groups[0].name if o.vertex_groups else "root"
        mat=o.data.materials[0].name if o.data.materials else ""
        groups.setdefault((bone,mat),[]).append(o)
    for objs in groups.values():
        if len(objs)<2: continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs: o.select_set(True)
        bpy.context.view_layer.objects.active=objs[0]
        bpy.ops.object.join()
    animate(arm)
    path=os.path.join(OUT,key+".glb")
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_animations=True,
        export_animation_mode='ACTIONS',export_yup=True,export_apply=True)
    print("EXPORTED",path,"bones",len(arm_data.bones))
    return path

def key_pose(arm,frame,rots,locs=None):
    bpy.context.scene.frame_set(frame)
    for name,(x,y,z) in rots.items():
        pb=arm.pose.bones[name]; pb.rotation_mode='XYZ'; pb.rotation_euler=(x,y,z)
        pb.keyframe_insert("rotation_euler",frame=frame)
    for name,loc in (locs or {}).items():
        pb=arm.pose.bones[name]; pb.location=loc; pb.keyframe_insert("location",frame=frame)

def make_action(arm,name,frames):
    act=bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action=act
    for pb in arm.pose.bones:
        pb.rotation_mode='XYZ'; pb.rotation_euler=(0,0,0); pb.location=(0,0,0)
    for frame,rots,locs in frames: key_pose(arm,frame,rots,locs)
    return act

def animate(arm):
    D=math.radians; actions=[]
    def swing(a,b,arm_a=0.5,leg_a=0.55,bob=0.03,lean=0.06):
        return [(a,{"thigh_L":(leg_a,0,0),"thigh_R":(-leg_a,0,0),"shin_L":(0.25,0,0),"shin_R":(0.7,0,0),
                    "upper_arm_L":(-arm_a,0,0),"upper_arm_R":(arm_a,0,0),"chest":(lean,0,0)},{"root":(0,0,bob)}),
                ((a+b)//2,{"thigh_L":(0,0,0),"thigh_R":(0,0,0),"shin_L":(0.5,0,0),"shin_R":(0.5,0,0),
                    "upper_arm_L":(0,0,0),"upper_arm_R":(0,0,0),"chest":(lean,0,0)},{"root":(0,0,0)}),
                (b,{"thigh_L":(-leg_a,0,0),"thigh_R":(leg_a,0,0),"shin_L":(0.7,0,0),"shin_R":(0.25,0,0),
                    "upper_arm_L":(arm_a,0,0),"upper_arm_R":(-arm_a,0,0),"chest":(lean,0,0)},{"root":(0,0,bob)})]
    actions.append(make_action(arm,"idle",[(1,{"chest":(0.02,0,0),"head":(0,0.08,0)},{"root":(0,0,0)}),
        (30,{"chest":(0.05,0,0),"head":(0,-0.08,0),"upper_arm_L":(0.06,0,0),"upper_arm_R":(0.06,0,0)},{"root":(0,0,0.015)}),
        (60,{"chest":(0.02,0,0),"head":(0,0.08,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"walk",swing(1,25)))
    actions.append(make_action(arm,"run",swing(1,17,0.9,0.95,0.06,0.18)))
    actions.append(make_action(arm,"strafe",[(1,{"thigh_L":(0,0,0.45),"thigh_R":(0,0,0.15),"chest":(0.08,0,0.12)},{"root":(0,0,0.02)}),
        (12,{"thigh_L":(0,0,0.1),"thigh_R":(0,0,-0.4),"chest":(0.08,0,-0.05)},{"root":(0,0,0)}),
        (24,{"thigh_L":(0,0,0.45),"thigh_R":(0,0,0.15),"chest":(0.08,0,0.12)},{"root":(0,0,0.02)})]))
    actions.append(make_action(arm,"dash",[(1,{"chest":(0.45,0,0),"thigh_L":(0.9,0,0),"thigh_R":(-0.7,0,0),
        "upper_arm_L":(-1.1,0,0),"upper_arm_R":(0.8,0,0)},{"root":(0,0,-0.06)}),
        (10,{"chest":(0.15,0,0),"thigh_L":(-0.4,0,0),"thigh_R":(0.6,0,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"shoot",[(1,{"upper_arm_R":(-1.35,0,-0.15),"forearm_R":(-0.15,0,0),
        "upper_arm_L":(-1.1,0,0.45),"forearm_L":(-0.5,0,0),"chest":(0.05,-0.18,0)},{"root":(0,0,0)}),
        (4,{"upper_arm_R":(-1.22,0,-0.15),"forearm_R":(-0.30,0,0),"head":(-0.10,0,0),"chest":(-0.04,-0.18,0)},{"root":(0,-0.02,0.01)}),
        (9,{"upper_arm_R":(-1.35,0,-0.15),"forearm_R":(-0.15,0,0),"chest":(0.05,-0.18,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"reload",[(1,{"upper_arm_R":(-0.9,0,-0.2),"forearm_R":(-0.9,0,0),
        "upper_arm_L":(-0.7,0,0.4),"forearm_L":(-1.2,0,0),"head":(0.35,0,0)},{"root":(0,0,0)}),
        (14,{"upper_arm_L":(-0.4,0,0.2),"forearm_L":(-1.7,0,0),"head":(0.4,0,0.1)},{"root":(0,0,-0.02)}),
        (28,{"upper_arm_R":(-1.35,0,-0.15),"upper_arm_L":(-1.1,0,0.45),"head":(0,0,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"flinch",[(1,{"chest":(0,0,0),"head":(0,0,0)},{"root":(0,0,0)}),
        (5,{"chest":(-0.38,0,0.18),"head":(-0.42,0,0.22),"upper_arm_L":(-0.9,0,0.5),"upper_arm_R":(-0.7,0,-0.5)},{"root":(0,-0.10,0.03)}),
        (16,{"chest":(0,0,0),"head":(0,0,0)},{"root":(0,0,0)})]))
    # NLA tracks so glTF exporter emits every action
    arm.animation_data.action=None
    for i,act in enumerate(actions):
        track=arm.animation_data.nla_tracks.new(); track.name=act.name
        strip=track.strips.new(act.name,1,act); strip.action_frame_start=1

for k,p in CHARS.items(): build(k,p)
print("DONE 5 characters, 36 bones each")
