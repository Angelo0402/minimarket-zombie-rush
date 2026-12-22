import bpy, os, math, sys
from mathutils import Quaternion, Vector, Matrix

OUT='/tmp/z10/out'; os.makedirs(OUT,exist_ok=True)
MAP={
 'hips':'pelvis','spine':'spine','chest':'chest','neck':'neck','head':'head','jaw':'jaw','lip':'jaw',
 'L_eye':'head','R_eye':'head','tip':'head',
 'L_shoulder':'clavicle_L','L_arm':'upper_arm_L','L_elbow':'forearm_L','L_wrist':'hand_L',
 'R_shoulder':'clavicle_R','R_arm':'upper_arm_R','R_elbow':'forearm_R','R_wrist':'hand_R',
 'L_leg':'thigh_L','L_knee':'shin_L','L_ankle':'foot_L','L_foot':'foot_L','L_toes':'toe_L',
 'R_leg':'thigh_R','R_knee':'shin_R','R_ankle':'foot_R','R_foot':'foot_R','R_toes':'toe_R',
}
for s in 'LR':
    for f in ('thumb','point','middle','ring','pink'):
        for i in range(1,5): MAP[f'{s}_{f}{i}']=f'hand_{s}'
KEEP_SRC=['hips','spine','chest','neck','head','jaw','L_shoulder','L_arm','L_elbow','L_wrist','R_shoulder','R_arm','R_elbow','R_wrist','L_leg','L_knee','L_foot','L_toes','R_leg','R_knee','R_foot','R_toes']
CONTRACT=['root','pelvis','spine','chest','neck','head','jaw','clavicle_L','upper_arm_L','forearm_L','hand_L','clavicle_R','upper_arm_R','forearm_R','hand_R','thigh_L','shin_L','foot_L','toe_L','thigh_R','shin_R','foot_R','toe_R']

def capture(arm, frames):
    out=[]
    for f in frames:
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        pose={}
        for src in KEEP_SRC:
            pb=arm.pose.bones[src]
            # FBX action locations are cm even after applying armature scale
            pose[MAP[src]]=(tuple(x/100.0 for x in pb.location),tuple(pb.rotation_quaternion),tuple(pb.scale))
        out.append(pose)
    return out

def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath='/tmp/z10/source/zombie1.fbx')
    arm=bpy.data.objects['Armature']; mesh=bpy.data.objects['mesh']
    for o in list(bpy.context.scene.objects):
        if o.type=='EMPTY': bpy.data.objects.remove(o,do_unlink=True)
    bpy.context.scene.render.fps=30
    # normalize cm units to meters (Godot contract expects meter bones)
    bpy.context.view_layer.objects.active=arm
    arm.select_set(True); mesh.select_set(False)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    arm.select_set(False); mesh.select_set(True)
    bpy.context.view_layer.objects.active=mesh
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    mesh.select_set(False)
    print('UNITS arm_scale',tuple(arm.scale),'mesh_scale',tuple(mesh.scale),'mesh_dim',tuple(round(x,2) for x in mesh.dimensions))
    idle=capture(arm,list(range(20,81,3)))          # 21 poses, 60f
    walk=capture(arm,list(range(172,213,2)))        # 21 poses, 40f loop
    base=capture(arm,[60])[0]
    # ---- merge vertex weights to contract groups, limit 4 ----
    vg_index={g.name:g.index for g in mesh.vertex_groups}
    weights=[]
    for v in mesh.data.vertices:
        acc={}
        for g in v.groups:
            name=mesh.vertex_groups[g.group].name
            tgt=MAP.get(name)
            if tgt: acc[tgt]=acc.get(tgt,0)+g.weight
        items=sorted(acc.items(),key=lambda kv:-kv[1])[:4]
        total=sum(w for _,w in items) or 1
        weights.append([(n,w/total) for n,w in items])
    for g in list(mesh.vertex_groups): mesh.vertex_groups.remove(g)
    groups={n:mesh.vertex_groups.new(name=n) for n in CONTRACT[1:]}
    for i,items in enumerate(weights):
        for n,w in items: groups[n].add([i],w,'REPLACE')
    # ---- prune + rename bones, add root ----
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    eb=arm.data.edit_bones
    pelvis_head=eb['hips'].head.copy()
    for src in KEEP_SRC: eb[src].name=MAP[src]
    for b in list(eb):
        if b.name not in CONTRACT: eb.remove(b)
    root=eb.new('root'); root.head=Vector((pelvis_head.x,0,pelvis_head.z)); root.tail=pelvis_head
    eb['pelvis'].parent=root; eb['pelvis'].use_connect=False
    # ankle bones were pruned: re-parent feet to shins or they detach in Death
    eb['foot_L'].parent=eb['shin_L']; eb['foot_L'].use_connect=False
    eb['foot_R'].parent=eb['shin_R']; eb['foot_R'].use_connect=False
    print('PARENTS',{b.name:(b.parent.name if b.parent else None) for b in eb})
    bpy.ops.object.mode_set(mode='POSE')
    print('BONES',len(arm.data.bones),[b.name for b in arm.data.bones])
    # clear original action
    arm.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    # rest world rotations for world-axis mods (before 180 flip; mods in pre-flip world, facing -Y)
    arm_rot=arm.matrix_world.to_quaternion()
    rest_q={b.name:(arm_rot @ b.matrix_local.to_quaternion()) for b in arm.data.bones}
    def set_pose(pose):
        for name in CONTRACT:
            pb=arm.pose.bones[name]; pb.rotation_mode='QUATERNION'
            if name in pose:
                loc,rot,scl=pose[name]; pb.location=loc; pb.rotation_quaternion=rot; pb.scale=scl
            else:
                pb.location=(0,0,0); pb.rotation_quaternion=(1,0,0,0); pb.scale=(1,1,1)
    def rot_world(name,axis,deg):
        pb=arm.pose.bones[name]; m=rest_q[name]
        q_local=m.inverted() @ Quaternion(Vector(axis),math.radians(deg)) @ m
        pb.rotation_quaternion=q_local @ pb.rotation_quaternion
    def move_world(name,off):
        pb=arm.pose.bones[name]
        local=rest_q[name].inverted() @ Vector(off)
        pb.location=Vector(pb.location)+local  # armature units are meters now
    def key_all(frame):
        for name in CONTRACT:
            pb=arm.pose.bones[name]
            pb.keyframe_insert('location',frame=frame)
            pb.keyframe_insert('rotation_quaternion',frame=frame)
    def make_action(name,keys):
        # keys: list of (frame, pose, mods) mods=(rots, moves)
        act=bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action=act
        for frame,pose,(rots,moves) in keys:
            set_pose(pose)
            for bone,axis,deg in rots: rot_world(bone,axis,deg)
            for bone,off in moves: move_world(bone,off)
            key_all(frame)
        act.use_fake_user=True
        return act
    X=(1,0,0); Z=(0,0,1)
    reach=[('upper_arm_L',X,-38),('upper_arm_R',X,-38),('forearm_L',X,-12),('forearm_R',X,-12)]
    actions=[]
    actions.append(make_action('Idle',[(1+i*3,p,(reach,[])) for i,p in enumerate(idle)]+[(61,idle[0],(reach,[]))]))
    actions.append(make_action('Walk',[(1+i*2,p,(reach,[])) for i,p in enumerate(walk)]))
    run_keys=[]
    for i in range(13):
        p=walk[(i*20//12)%20]
        run_keys.append((1+i*2,p,(reach+[('chest',X,16),('head',X,-10),('upper_arm_L',X,-14),('upper_arm_R',X,-14)],[('pelvis',(0,0,0.03))])))
    actions.append(make_action('Run',run_keys))
    atk_wind=(reach+[('upper_arm_L',X,34),('upper_arm_R',X,34),('chest',X,-12),('head',X,-8)],[('pelvis',(0,0.06,0.02))])
    atk_hit=(reach+[('upper_arm_L',X,-42),('upper_arm_R',X,-42),('forearm_L',X,-20),('forearm_R',X,-20),('chest',X,26),('head',X,12),('jaw',X,18)],[('pelvis',(0,-0.16,-0.04))])
    atk_mid=(reach+[('chest',X,10)],[('pelvis',(0,-0.05,0))])
    actions.append(make_action('Attack',[(1,base,(reach,[])),(9,base,atk_wind),(17,base,atk_hit),(21,base,atk_hit),(30,base,(reach,[]))]))
    hit=(reach+[('chest',X,-26),('head',X,-22),('upper_arm_L',X,36),('upper_arm_R',X,36),('spine',Z,10)],[('pelvis',(0,0.10,0.02))])
    actions.append(make_action('Hit',[(1,base,(reach,[])),(5,base,hit),(9,base,hit),(18,base,(reach,[]))]))
    def death(t):
        rots=reach+[('pelvis',X,-88*t),('chest',X,-10*t),('head',X,-14*t),('thigh_L',X,-8*t),('thigh_R',X,-4*t),('shin_L',X,10*t),('shin_R',X,6*t),('upper_arm_L',Z,40*t),('upper_arm_R',Z,-40*t)]
        moves=[('pelvis',(0,0.28*t,-0.68*t))]
        return (rots,moves)
    actions.append(make_action('Death',[(1,base,(reach,[])),(10,base,death(0.35)),(20,base,death(0.85)),(26,base,death(1.0)),(34,base,death(0.97)),(45,base,death(0.97))]))
    # NLA tracks so glTF exports all actions
    arm.animation_data.action=None
    for act in actions:
        tr=arm.animation_data.nla_tracks.new(); tr.name=act.name
        strip=tr.strips.new(act.name,1,act)
    # ---- material: 512 textures, roughness, no specular wet look ----
    def load_img(path,noncolor=False):
        img=bpy.data.images.load(path,check_existing=False)
        if noncolor: img.colorspace_settings.name='Non-Color'
        img.pack()
        return img
    color=load_img('/tmp/z10/zombie1Color_512.jpg')
    normal=load_img('/tmp/z10/zombie1Normal_512.jpg',True)
    def build_material(tint):
        mat=bpy.data.materials.new('zombie10'); mat.use_nodes=True
        nt=mat.node_tree; nt.nodes.clear()
        out=nt.nodes.new('ShaderNodeOutputMaterial')
        bsdf=nt.nodes.new('ShaderNodeBsdfPrincipled')
        bsdf.inputs['Roughness'].default_value=0.92
        bsdf.inputs['Specular IOR Level'].default_value=0.15
        tex=nt.nodes.new('ShaderNodeTexImage'); tex.image=color
        mix=nt.nodes.new('ShaderNodeMixRGB'); mix.blend_type='MULTIPLY'; mix.inputs[0].default_value=1.0
        mix.inputs[2].default_value=(*tint,1.0)
        ntex=nt.nodes.new('ShaderNodeTexImage'); ntex.image=normal
        nmap=nt.nodes.new('ShaderNodeNormalMap'); nmap.inputs['Strength'].default_value=0.7
        nt.links.new(tex.outputs['Color'],mix.inputs[1])
        nt.links.new(mix.outputs['Color'],bsdf.inputs['Base Color'])
        nt.links.new(ntex.outputs['Color'],nmap.inputs['Color'])
        nt.links.new(nmap.outputs['Normal'],bsdf.inputs['Normal'])
        nt.links.new(bsdf.outputs['BSDF'],out.inputs['Surface'])
        return mat
    # NO yaw flip: candidate faces -Y in Blender, which exports to +Z in
    # glTF/Godot -- the actor forward (main.gd atan2(step.x,step.z)) and the
    # old Quaternius slots' facing. A pi flip here ("face +Y") put the
    # zombie back-first in game (fixed 2026-12-22, see
    # tools/fix_zombie10_forward.py).
    arm.scale=(0.85,0.85,0.85)  # 1.94 m raw -> ~1.65 m, smaller than player, fits doors
    mesh.name='zombie10'
    variants=[('cajero_nocturno',(0.92,1.0,0.88)),('repartidora_freezer',(0.72,0.95,0.92))]
    bpy.ops.object.mode_set(mode='OBJECT')
    # bake 0.85 height scale into bones/mesh so Godot sees true meters
    bpy.context.view_layer.objects.active=arm
    arm.select_set(True); mesh.select_set(False)
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    arm.select_set(False); mesh.select_set(True)
    bpy.context.view_layer.objects.active=mesh
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    mesh.select_set(False)
    print('FINAL arm_scale',tuple(arm.scale),'arm_rot',tuple(round(x,2) for x in arm.rotation_euler),'mesh_dim',tuple(round(x,2) for x in mesh.dimensions))
    for name,tint in variants:
        mesh.data.materials.clear(); mesh.data.materials.append(build_material(tint))
        bpy.ops.object.select_all(action='DESELECT')
        arm.select_set(True); mesh.select_set(True)
        bpy.context.view_layer.objects.active=arm
        path=os.path.join(OUT,name+'.glb')
        bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,
            export_animations=True,export_animation_mode='NLA_TRACKS',export_frame_range=False,
            export_yup=True,export_apply=False,export_skins=True,export_morph=False)
        print('EXPORTED',path,os.path.getsize(path))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'zombie10.blend'))

main()
