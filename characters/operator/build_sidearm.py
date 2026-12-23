"""Blender background, repository root. Operator-only derivative of the credited pack."""
import bpy, bmesh
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(Path('art/weapons/night_pistol.glb').resolve()))
frame=next(o for o in bpy.context.scene.objects if o.type=='MESH')
frame.data.transform(frame.matrix_world)
frame.matrix_world.identity()
frame.name='Receiver'
slide=frame.copy()
slide.data=frame.data.copy()
bpy.context.collection.objects.link(slide)
slide.name='Slide'
for ob,upper in [(frame,False),(slide,True)]:
    bm=bmesh.new()
    bm.from_mesh(ob.data)
    cut=bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
        plane_co=Vector((0,0,.008)),plane_no=Vector((0,0,1)),dist=.000001,
        clear_inner=upper,clear_outer=not upper)
    edges=[e for e in cut['geom_cut'] if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
    if edges:bmesh.ops.holes_fill(bm,edges=edges,sides=0)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
    if upper:ob.location.z=.0004
bpy.ops.export_scene.gltf(filepath=str(Path('characters/operator/sidearm.glb').resolve()),export_format='GLB',export_animations=False)
