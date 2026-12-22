import bpy,sys,os
from pathlib import Path
sys.path.insert(0,os.getcwd())
from motion import *
from mathutils import Matrix,Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
C=bpy.context;scene=C.scene;scene.render.fps=50
def obj(n,d):
 o=bpy.data.objects.new(n,d);scene.collection.objects.link(o);return o
arm=obj('Operator',bpy.data.armatures.new('Operator42'));arm.show_in_front=True
C.view_layer.objects.active=arm;arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
rest={}
for n,(parent,p) in bones.items():
 e=arm.data.edit_bones.new(n)
 R=I
 if parent:e.parent=arm.data.edit_bones[parent]
 if any(a in n for a in ['upper_arm','forearm','hand','thumb','index','middle','little','ring','weapon']):
  s=1 if n.endswith('_r') else -1
  a=bones['upper_arm'+n[-2:]][1]
  R=Y(-s*.64)
  p=a+R@(p-a)
 if n.startswith(('foot','thigh','calf','toes')):p=p+V(44 if n.endswith('_r') else -44,0,0)
 rest[n]=transform(p,R)
 e.head=p/1000;e.tail=e.head+Vector((0,.04,0))
 T=rest[n].copy();T[:3,3]/=1000
 e.matrix=Matrix(T);e.length=.035 if 'tip' not in n else .018
bpy.ops.object.mode_set(mode='OBJECT')
mat=bpy.data.materials.new('Woven');mat.use_nodes=True
nodes=mat.node_tree.nodes
node=nodes.new('ShaderNodeVertexColor');node.layer_name='Tint'
bs=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
bs.inputs['Roughness'].default_value=.76
mat.node_tree.links.new(node.outputs['Color'],bs.inputs['Base Color'])
looks=[]
for i,n in enumerate(['TacticalSand','NightBlack','UrbanGray','OliveOperator','StreetTactical']):
 v,f,w,c=build(i)
 geo=[]
 for p,wt in zip(v,w):
  geo.append(sum(point(rest[b],*(p-bones[b][1]))*r for b,r in (wt if isinstance(wt,dict) else {wt:1}).items())/1000)
 mesh=bpy.data.meshes.new(n);mesh.from_pydata(geo,[],f);mesh.update()
 assert not mesh.validate()
 o=obj(n,mesh);looks.append(o);o.parent=arm
 mod=o.modifiers.new('Skin','ARMATURE');mod.object=arm
 col=mesh.color_attributes.new(name='Tint',type='BYTE_COLOR',domain='POINT')
 mesh.color_attributes.active_color=col
 for j,h in enumerate(c):col.data[j].color_srgb=[a/255 for a in bytes.fromhex(h)]+[1]
 mesh.materials.append(mat)
 for b in bones:o.vertex_groups.new(name=b)
 for j,wt in enumerate(w):
  for b,r in (wt if isinstance(wt,dict) else {wt:1}).items():o.vertex_groups[b].add([j],r,'REPLACE')
 o.select_set(True)
 bpy.ops.export_scene.gltf(filepath=os.path.abspath(str(i)+'_'+n+'.glb'),use_selection=True,export_format='GLB',export_animations=False,export_yup=True,export_skins=True,export_vertex_color='MATERIAL')
 o.select_set(False);o.hide_set(i!=0);o.hide_render=i!=0
if 'baseonly' in sys.argv:
 bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('bind.blend'))
 sys.exit()
arm.animation_data_create()
for n in names[1:]:
 act=bpy.data.actions.new(n);act.use_fake_user=True;arm.animation_data.action=act
 for event,frame in events.get(n,{}).items():act.pose_markers.new(event).frame=frame
 prev={}
 count=round(duration(n)*50)
 for j in sorted(set(range(0,count,1 if count<40 or n.startswith("reload") else 2))|{count}|set(events.get(n,{}).values())):
  m,_,_=pose(n,j/count)
  for b,(parent,_) in bones.items():
   pb=arm.pose.bones[b]
   local=np.linalg.inv(rest[b])@(rest[parent]@np.linalg.inv(m[parent]) if parent else np.eye(4))@m[b]
   local[:3,3]/=1000
   pb.matrix_basis=Matrix(local)
   q=pb.rotation_quaternion.copy()
   if b in prev and prev[b].dot(q)<0:q.negate();pb.rotation_quaternion=q
   prev[b]=q
   for path in ('location','rotation_quaternion'):pb.keyframe_insert(data_path=path,frame=j,group=b)
 for layer in act.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for fc in bag.fcurves:
     for key in fc.keyframe_points:key.interpolation='LINEAR'
 print('baked',n,flush=True)
arm.animation_data.action=bpy.data.actions['idle']
scene.frame_start=0;scene.frame_end=100;scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Operator.blend'),compress=True)

for o in looks:o.select_set(o==looks[0])
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('Operator_motion.glb'),use_selection=True,export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_frame_range=False,export_yup=True,export_skins=True,export_vertex_color='MATERIAL')

