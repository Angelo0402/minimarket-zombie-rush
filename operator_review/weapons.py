import bpy,zipfile,json
from pathlib import Path
from mathutils import Vector,Matrix
home=Path.home()/'Downloads'
out=Path('box_proof');out.mkdir(exist_ok=True)
d=home/'weapons-pack-extract'
with zipfile.ZipFile(home/'weapons-pack-lowpoly-pro.zip') as z:
 for name in z.namelist():assert z.read(name)==(d/name).read_bytes()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(d/'source/Weapons Pack.fbx'))
report=[]
for i,key in enumerate(['M9','G18','DesertEagle','M1917']):
 src=bpy.data.objects['ThirdPerson'+key]
 me=src.data.copy();me.transform(src.matrix_world)
 low=Vector(min(v.co[j] for v in me.vertices) for j in range(3));high=Vector(max(v.co[j] for v in me.vertices) for j in range(3))
 me.transform(Matrix.Translation(-(low+high)/2))
 me.calc_loop_triangles()
 name='sidearm_%02d'%i;me.name=name
 m=bpy.data.materials.new(name);m.use_nodes=True
 graph=m.node_tree;bs=next(n for n in graph.nodes if n.type=='BSDF_PRINCIPLED')
 tex=graph.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(d/'textures'/(key+'.png')))
 tex.image.name=name+'_color';assert max(tex.image.size)<=512
 graph.links.new(tex.outputs['Color'],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.52;bs.inputs['Metallic'].default_value=.19
 me.materials.clear();me.materials.append(m)
 for p in me.polygons:p.material_index=0
 obj=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(obj)
 bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
 bpy.ops.export_scene.gltf(filepath=str((out/(name+'.glb')).absolute()),export_format='GLB',use_selection=True,export_yup=True)
 report.append(dict(slot=i,source=key,triangles=len(me.loop_triangles),bounds=list(high-low),texture=list(tex.image.size)))
json.dump(report,open(out/'sidearms.json','w'),indent=2)
