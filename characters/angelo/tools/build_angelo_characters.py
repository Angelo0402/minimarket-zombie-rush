"""Build Angelo's exact 5 chibi characters from his front/back photo, Blender GLB.
Photo: tactical / orange rescue / police / medic / military tanks.
Head ~31% of height, clay-rounded, arms crossed in idle bind pose, 36 bones.
Run: blender --background --python build_angelo_characters.py -- <out_dir>
"""
import bpy, math, os, sys
OUT = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)

# 36 bones, chibi proportions (total ~1.58, head 1.08-1.58)
BONES = [
 ("root",None,(0,0,0),(0,0,0.10)),
 ("pelvis","root",(0,0,0.68),(0,0,0.80)),
 ("spine_01","pelvis",(0,0,0.80),(0,0,0.88)),
 ("spine_02","spine_01",(0,0,0.88),(0,0,0.96)),
 ("chest","spine_02",(0,0,0.96),(0,0,1.10)),
 ("neck","chest",(0,0,1.10),(0,0,1.16)),
 ("head","neck",(0,0,1.16),(0,0,1.48)),
 ("jaw","head",(0,0.03,1.20),(0,0.08,1.14)),
]
for s,x in (("L",1),("R",-1)):
    hx = -0.05*x  # hands cross center, overlap low front (photo idle)
    BONES += [
     (f"clavicle_{s}","chest",(0.05*x,0,1.08),(0.30*x,0,1.08)),
     (f"upper_arm_{s}",f"clavicle_{s}",(0.30*x,0,1.08),(0.37*x,0.03,0.84)),
     (f"forearm_{s}",f"upper_arm_{s}",(0.37*x,0.03,0.84),(hx,0.21,0.68 if s=="L" else 0.64)),
     (f"hand_{s}",f"forearm_{s}",(hx,0.21,0.68 if s=="L" else 0.64),(hx-0.04*x,0.24,0.60)),
     (f"thumb_01_{s}",f"hand_{s}",(hx,0.22,0.64),(hx+0.05*x,0.25,0.59)),
     (f"index_01_{s}",f"hand_{s}",(hx-0.03*x,0.23,0.62),(hx-0.05*x,0.26,0.55)),
     (f"thumb_02_{s}",f"thumb_01_{s}",(hx+0.05*x,0.25,0.59),(hx+0.08*x,0.26,0.55)),
     (f"index_02_{s}",f"index_01_{s}",(hx-0.05*x,0.26,0.55),(hx-0.06*x,0.27,0.50)),
     (f"fingers_01_{s}",f"hand_{s}",(hx+0.02*x,0.22,0.62),(hx+0.03*x,0.25,0.54)),
     (f"fingers_02_{s}",f"fingers_01_{s}",(hx+0.03*x,0.25,0.54),(hx+0.04*x,0.26,0.48)),
     (f"thigh_{s}","pelvis",(0.14*x,0,0.70),(0.14*x,0,0.42)),
     (f"shin_{s}",f"thigh_{s}",(0.14*x,0,0.42),(0.14*x,0,0.14)),
     (f"foot_{s}",f"shin_{s}",(0.14*x,0,0.14),(0.14*x,0.10,0.04)),
     (f"toe_{s}",f"foot_{s}",(0.14*x,0.10,0.04),(0.14*x,0.20,0.03)),
    ]
assert len(BONES)==36, len(BONES)

CHARS = {
 "tactical": dict(skin="#C58D68",hair="#171B24",torso="#232E42",pants="#46536B",accent="#B7E33A",sleeve="#B7E33A",pack=None),
 "rescue":   dict(skin="#8A5638",hair="#4A2E2A",torso="#F07A3A",pants="#202633",accent="#E9C84A",sleeve="#F4EFE4",pack="#A9714B"),
 "police":   dict(skin="#5C3A2E",hair="#4F9FE0",torso="#4F9FE0",pants="#232D42",accent="#F2D06B",sleeve="#F2D06B",pack="#EFC95E"),
 "medic":    dict(skin="#E8BFA6",hair="#7A3542",torso="#249B96",pants="#263248",accent="#F4EFE4",sleeve="#F4EFE4",pack="#E4574D"),
 "military": dict(skin="#C68A5E",hair="#E67E45",torso="#55603C",pants="#424E30",accent="#E67E45",sleeve="#E67E45",pack="#E3B84E"),
}
def srgb(h):
    h=h.lstrip("#"); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v/12.92 if v<=0.04045 else ((v+0.055)/1.055)**2.4 for v in c)+(1,)
def mat(name,hexcol,rough=0.75):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=srgb(hexcol)
    b.inputs["Roughness"].default_value=rough; return m
def clean():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
def finish(o,material,bone,arm):
    o.data.materials.append(material)
    for pg in o.data.polygons: pg.use_smooth=True
    vg=o.vertex_groups.new(name=bone); vg.add(list(range(len(o.data.vertices))),1.0,'REPLACE')
    mod=o.modifiers.new("arm","ARMATURE"); mod.object=arm; o.parent=arm
    return o
def box(name,loc,size,material,bone,arm,bevel=0.05,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rot)
    o=bpy.context.object; o.name=name; o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel>0:
        mod=o.modifiers.new("bev","BEVEL"); mod.width=min(bevel,min(size)*0.48); mod.segments=3
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=mod.name)
    return finish(o,material,bone,arm)
def cyl(name,loc,radius,depth,material,bone,arm,rot=(0,0,0),scale=(1,1,1)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=20,radius=radius,depth=depth,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,material,bone,arm)
def sph(name,loc,size,material,bone,arm):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=14,location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,material,bone,arm)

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
    dark=mat(key+"_dark","#141922"); white=mat(key+"_white","#F4EFE4"); black=mat(key+"_black","#1D222B",0.35)
    pad=mat(key+"_pad","#5B6B82"); sole=mat(key+"_sole","#6E7B8C")
    # HEAD chibi: wide, clay rounded, no neck
    box("head",(0,0,1.33),(0.60,0.52,0.50),M['skin'],"head",arm,0.16)
    # hair/cap covers top+sides+back down to neck (photo back view), face open
    box("hair_back",(0,-0.10,1.42),(0.62,0.36,0.42),M['hair'],"head",arm,0.15)
    box("hair_top",(0,-0.02,1.56),(0.62,0.54,0.18),M['hair'],"head",arm,0.08)
    for s,x in (("L",0.13),("R",-0.13)):
        sph(f"eye_{s}",(x,0.26,1.34),(0.045,0.03,0.055),black,"head",arm)
        box(f"brow_{s}",(x,0.26,1.43),(0.12,0.02,0.03),black,"head",arm,0.01,rot=(0,0,0.28 if s=="L" else -0.28))
        box(f"ear_{s}",(x*2.25,0,1.32),(0.07,0.10,0.13),M['skin'],"head",arm,0.03)
    box("mouth",(0,0.26,1.20),(0.07,0.02,0.02),black,"jaw",arm,0.008)
    # TORSO trapezoid belly, wide shoulders
    box("torso",(0,0,0.94),(0.62,0.42,0.44),M['torso'],"chest",arm,0.13)
    box("pelvis_mesh",(0,0,0.70),(0.52,0.38,0.24),M['pants'],"pelvis",arm,0.09)
    box("belt",(0,0,0.80),(0.54,0.40,0.08),dark,"pelvis",arm,0.03)
    for s,x in (("L",0.15),("R",-0.15)):
        box(f"thigh_{s}_mesh",(x,0,0.54),(0.25,0.30,0.34),M['pants'],f"thigh_{s}",arm,0.09)
        box(f"shin_{s}_mesh",(x,0,0.28),(0.23,0.27,0.30),M['pants'],f"shin_{s}",arm,0.08)
        box(f"kneepad_{s}",(x,0.15,0.42),(0.18,0.06,0.18),pad,f"shin_{s}",arm,0.04)
        box(f"boot_{s}",(x,0.04,0.09),(0.25,0.40,0.18),dark,f"foot_{s}",arm,0.06)
        box(f"sole_{s}",(x,0.04,0.02),(0.26,0.42,0.05),sole,f"foot_{s}",arm,0.02)
        box(f"ankle_stripe_{s}",(x,0,0.19),(0.25,0.29,0.045),M['accent'],f"shin_{s}",arm,0.015)
        box(f"pocket_{s}",(x*1.85,0,0.56),(0.09,0.24,0.26),dark,f"thigh_{s}",arm,0.04)
        # arms: upper down-out, forearm crosses belly, gloves overlap center
        box(f"upper_arm_{s}_mesh",(x*2.15,0.01,0.96),(0.23,0.27,0.36),M['torso'],f"upper_arm_{s}",arm,0.10,rot=(0,0.22 if s=="L" else -0.22,0))
        fore_mat = M['skin'] if key in ("rescue","medic") else M['torso']
        box(f"forearm_{s}_mesh",(x*0.75,0.17,0.74),(0.42,0.20,0.20),fore_mat,f"forearm_{s}",arm,0.09,rot=(0,0,-0.38 if s=="L" else 0.38))
        gx = -0.05 if s=="L" else 0.07
        gz = 0.66 if s=="L" else 0.62
        box(f"glove_{s}",(gx,0.24,gz),(0.20,0.20,0.19),dark,f"hand_{s}",arm,0.08)
        box(f"glove_tick_{s}",(gx,0.35,gz+0.03),(0.035,0.02,0.10),M['accent'],f"hand_{s}",arm,0.008)
        box(f"sleeve_stripe_{s}",(x*2.18,0.01,1.04),(0.25,0.29,0.06),M['sleeve'],f"upper_arm_{s}",arm,0.02,rot=(0,0.22 if s=="L" else -0.22,0))
    # IDENTITY front+back, exact photo
    if key=="tactical":
        for x in (0.10,-0.10): box("chest_line",(x,0.22,1.00),(0.035,0.02,0.24),M['accent'],"chest",arm,0.008)
        box("chev_l",(0.09,-0.22,1.06),(0.22,0.02,0.055),M['accent'],"chest",arm,0.01,rot=(0,0,0.6))
        box("chev_r",(-0.09,-0.22,1.06),(0.22,0.02,0.055),M['accent'],"chest",arm,0.01,rot=(0,0,-0.6))
        box("hood_back",(0,-0.24,1.02),(0.52,0.14,0.34),M['torso'],"chest",arm,0.10)
        for x in (0.18,-0.18,0.0): sph("hair_wave",(x,0.20,1.60),(0.24,0.20,0.16),M['hair'],"head",arm)
    elif key=="rescue":
        sph("bun",(0,-0.30,1.48),(0.28,0.20,0.28),M['hair'],"head",arm)
        box("goggle_strap",(0,-0.02,1.52),(0.64,0.56,0.11),mat("strap","#D94F43"),"head",arm,0.05)
        for x in (0.14,-0.14):
            box("lens_frame",(x,0.27,1.52),(0.22,0.04,0.15),black,"head",arm,0.03)
            box("lens",(x,0.29,1.52),(0.17,0.03,0.10),mat("lens","#BFE8E8",0.2),"head",arm,0.02)
            sph("earring",(x*2.25,0,1.22),(0.045,0.045,0.045),mat("gold","#E9C84A",0.3),"head",arm)
            box("harness_v",(x,0.22,0.96),(0.07,0.02,0.42),white,"chest",arm,0.01)
        box("harness_h1",(0,0.22,1.04),(0.46,0.02,0.07),white,"chest",arm,0.01)
        box("harness_h2",(0,0.22,0.86),(0.46,0.02,0.07),white,"chest",arm,0.01)
        box("back_stripe",(0,-0.22,1.00),(0.50,0.02,0.07),white,"chest",arm,0.01)
        box("back_pouch",(0,-0.27,0.76),(0.38,0.16,0.22),M['pack'],"pelvis",arm,0.06)
        for x in (0.12,0.0,-0.12): box("pouch_sq",(x,-0.36,0.76),(0.08,0.02,0.08),M['accent'],"pelvis",arm,0.01)
    elif key=="police":
        box("cap",(0,-0.02,1.58),(0.64,0.56,0.20),M['hair'],"head",arm,0.09)
        box("cap_band_front",(0,0.27,1.50),(0.56,0.04,0.08),M['accent'],"head",arm,0.015)
        box("cap_band_back",(0,-0.27,1.44),(0.56,0.04,0.12),black,"head",arm,0.015)
        box("cap_badge",(0,0.28,1.60),(0.16,0.03,0.09),white,"head",arm,0.015)
        for x in (0.15,-0.15): box("suspender",(x,0.22,0.96),(0.07,0.02,0.44),dark,"chest",arm,0.01)
        box("backpack",(0,-0.34,0.96),(0.50,0.22,0.56),M['pack'],"chest",arm,0.10)
        box("pack_band",(0,-0.46,1.18),(0.50,0.03,0.12),black,"chest",arm,0.015)
        box("pack_top_blue",(0,-0.34,1.26),(0.50,0.22,0.08),M['torso'],"chest",arm,0.03)
        for x in (0.10,-0.10): box("pack_slash",(x,-0.46,0.92),(0.07,0.03,0.22),white,"chest",arm,0.01,rot=(0,0,0.6))
    elif key=="medic":
        box("hair_white_top",(0,0.02,1.58),(0.60,0.52,0.16),white,"head",arm,0.08)
        box("cross_v",(0,0.28,1.58),(0.055,0.02,0.16),M['torso'],"head",arm,0.008)
        box("cross_h",(0,0.28,1.58),(0.16,0.02,0.055),M['torso'],"head",arm,0.008)
        for x in (0.15,-0.15): box("strap",(x,0.22,0.96),(0.07,0.02,0.44),dark,"chest",arm,0.01)
        box("badge",(0.15,0.22,1.04),(0.15,0.02,0.17),white,"chest",arm,0.015)
        box("badge_cv",(0.15,0.24,1.04),(0.04,0.02,0.12),M['torso'],"chest",arm,0.005)
        box("badge_ch",(0.15,0.24,1.04),(0.12,0.02,0.04),M['torso'],"chest",arm,0.005)
        sph("ponytail",(0,-0.34,1.30),(0.34,0.18,0.44),M['hair'],"head",arm)
        box("medpack_frame",(0,-0.33,0.96),(0.54,0.20,0.60),white,"chest",arm,0.10)
        box("medpack",(0,-0.38,0.96),(0.46,0.16,0.52),M['pack'],"chest",arm,0.08)
        box("medcross_v",(0,-0.47,0.96),(0.10,0.02,0.34),M['torso'],"chest",arm,0.01)
        box("medcross_h",(0,-0.47,0.96),(0.34,0.02,0.10),M['torso'],"chest",arm,0.01)
    elif key=="military":
        cyl("helmet_brim",(0,0,1.54),0.40,0.09,M['hair'],"head",arm,scale=(1,0.92,1))
        sph("helmet_dome",(0,-0.02,1.60),(0.62,0.56,0.30),M['hair'],"head",arm)
        cyl("helmet_strap",(0,0,1.50),0.34,0.07,black,"head",arm,scale=(1,0.92,1))
        box("lamp_frame",(0,0.34,1.58),(0.20,0.07,0.13),black,"head",arm,0.02)
        box("lamp",(0,0.38,1.58),(0.14,0.03,0.09),white,"head",arm,0.015)
        box("mask",(0,0.20,1.18),(0.44,0.20,0.26),dark,"jaw",arm,0.09)
        cyl("mask_filter",(0,0.32,1.18),0.09,0.08,black,"jaw",arm,rot=(math.radians(90),0,0))
        for x in (0.15,-0.15):
            box("vest_strap",(x,0.20,1.08),(0.10,0.06,0.20),dark,"chest",arm,0.02)
            box("vest_pouch",(x,0.23,0.94),(0.20,0.09,0.26),dark,"chest",arm,0.05)
            cyl("tank",(x,-0.34,0.98),0.12,0.56,M['pack'],"chest",arm)
            for z in (1.12,0.86): cyl("tank_band",(x,-0.34,z),0.125,0.07,black,"chest",arm)
    groups={}
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        bone=o.vertex_groups[0].name if o.vertex_groups else "root"
        mn=o.data.materials[0].name if o.data.materials else ""
        groups.setdefault((bone,mn),[]).append(o)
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
    actions=[]
    def swing(a,b,arm_a=0.55,leg_a=0.6,bob=0.035,lean=0.08):
        # arms uncross into swing: forearm straightens (z rot opens cross)
        return [(a,{"thigh_L":(leg_a,0,0),"thigh_R":(-leg_a,0,0),"shin_L":(0.3,0,0),"shin_R":(0.8,0,0),
                    "upper_arm_L":(-arm_a,0,0.25),"upper_arm_R":(arm_a,0,-0.25),
                    "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55),"chest":(lean,0,0.05)},{"root":(0,0,bob)}),
                ((a+b)//2,{"thigh_L":(0,0,0),"thigh_R":(0,0,0),"shin_L":(0.55,0,0),"shin_R":(0.55,0,0),
                    "upper_arm_L":(0,0,0.25),"upper_arm_R":(0,0,-0.25),
                    "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55),"chest":(lean,0,0)},{"root":(0,0,0)}),
                (b,{"thigh_L":(-leg_a,0,0),"thigh_R":(leg_a,0,0),"shin_L":(0.8,0,0),"shin_R":(0.3,0,0),
                    "upper_arm_L":(arm_a,0,0.25),"upper_arm_R":(-arm_a,0,-0.25),
                    "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55),"chest":(lean,0,-0.05)},{"root":(0,0,bob)})]
    # idle = photo pose: arms crossed, only breathing/head
    actions.append(make_action(arm,"idle",[(1,{"chest":(0.02,0,0),"head":(0,0.06,0)},{"root":(0,0,0)}),
        (30,{"chest":(0.05,0,0),"head":(0,-0.06,0)},{"root":(0,0,0.015)}),
        (60,{"chest":(0.02,0,0),"head":(0,0.06,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"walk",swing(1,25)))
    actions.append(make_action(arm,"run",swing(1,17,0.95,1.0,0.06,0.20)))
    actions.append(make_action(arm,"strafe",[(1,{"thigh_L":(0,0,0.45),"thigh_R":(0,0,0.15),"chest":(0.08,0,0.12),
        "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55)},{"root":(0,0,0.02)}),
        (12,{"thigh_L":(0,0,0.1),"thigh_R":(0,0,-0.4),"chest":(0.08,0,-0.05),
        "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55)},{"root":(0,0,0)}),
        (24,{"thigh_L":(0,0,0.45),"thigh_R":(0,0,0.15),"chest":(0.08,0,0.12),
        "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55)},{"root":(0,0,0.02)})]))
    actions.append(make_action(arm,"dash",[(1,{"chest":(0.45,0,0),"thigh_L":(0.9,0,0),"thigh_R":(-0.7,0,0),
        "upper_arm_L":(-1.1,0,0.25),"upper_arm_R":(0.8,0,-0.25),
        "forearm_L":(-0.3,0,0.55),"forearm_R":(-0.3,0,-0.55)},{"root":(0,0,-0.06)}),
        (10,{"chest":(0.15,0,0),"thigh_L":(-0.4,0,0),"thigh_R":(0.6,0,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"shoot",[(1,{"upper_arm_R":(-1.35,0,-0.15),"forearm_R":(-0.15,0,-0.55),
        "upper_arm_L":(-1.1,0,0.45),"forearm_L":(-0.5,0,0.55),"chest":(0.05,-0.18,0)},{"root":(0,0,0)}),
        (4,{"upper_arm_R":(-1.22,0,-0.15),"forearm_R":(-0.30,0,-0.55),"head":(-0.10,0,0),"chest":(-0.04,-0.18,0)},{"root":(0,-0.02,0.01)}),
        (9,{"upper_arm_R":(-1.35,0,-0.15),"forearm_R":(-0.15,0,-0.55),"chest":(0.05,-0.18,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"reload",[(1,{"upper_arm_R":(-0.9,0,-0.2),"forearm_R":(-0.9,0,-0.55),
        "upper_arm_L":(-0.7,0,0.4),"forearm_L":(-1.2,0,0.55),"head":(0.35,0,0)},{"root":(0,0,0)}),
        (14,{"upper_arm_L":(-0.4,0,0.2),"forearm_L":(-1.7,0,0.55),"head":(0.4,0,0.1)},{"root":(0,0,-0.02)}),
        (28,{"upper_arm_R":(-1.35,0,-0.15),"upper_arm_L":(-1.1,0,0.45),"head":(0,0,0)},{"root":(0,0,0)})]))
    actions.append(make_action(arm,"flinch",[(1,{"chest":(0,0,0),"head":(0,0,0)},{"root":(0,0,0)}),
        (5,{"chest":(-0.38,0,0.18),"head":(-0.42,0,0.22),"upper_arm_L":(-0.9,0,0.5),"upper_arm_R":(-0.7,0,-0.5)},{"root":(0,-0.10,0.03)}),
        (16,{"chest":(0,0,0),"head":(0,0,0)},{"root":(0,0,0)})]))
    arm.animation_data.action=None
    for act in actions:
        track=arm.animation_data.nla_tracks.new(); track.name=act.name
        strip=track.strips.new(act.name,1,act); strip.action_frame_start=1

for k,p in CHARS.items(): build(k,p)
print("DONE 5 chibi characters from Angelo photo, 36 bones each")
