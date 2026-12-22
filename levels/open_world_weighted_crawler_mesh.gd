extends RefCounted
## Preserve surface order (and thus per-instance clothing overrides). Source stays immutable.
static var cache:Dictionary={}
static func cut(mesh:MeshInstance3D,rig:Skeleton3D)->ArrayMesh:
	var src:=mesh.mesh as ArrayMesh
	if not src or not mesh.skin or rig.get_bone_count()!=23 or src.get_blend_shape_count(): return null
	if cache.has(src): return cache[src]
	var muse:=rig.find_bone("thigh_L")>=0
	var names:=["thigh_L","thigh_R","shin_L","shin_R","foot_L","foot_R","toe_L","toe_R"] if muse else ["UpperLeg.L","UpperLeg.R","LowerLeg.L","LowerLeg.R","Foot.L","Foot.R"]
	var legs:Dictionary={}
	for i in mesh.skin.get_bind_count():
		var b:=mesh.skin.get_bind_bone(i)
		if b<0: b=rig.find_bone(mesh.skin.get_bind_name(i))
		if b<0: return null
		if rig.get_bone_name(b) in names: legs[i]=true
	if legs.size()!=names.size(): return null
	var out:=ArrayMesh.new()
	var removed:=0
	var ids:Dictionary={}
	var reps:Array=[]
	var edges:Dictionary={}
	for s in src.get_surface_count():
		var a:=src.surface_get_arrays(s)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		if v.is_empty() or w.size()!=j.size():return null
		var stride:=j.size()/v.size()
		if stride not in [4,8]:return null
		var dropped:=PackedByteArray()
		dropped.resize(v.size())
		for n in v.size():
			var sum:=0.
			for k in stride:
				if legs.has(j[n*stride+k]): sum+=w[n*stride+k]
			dropped[n]=int(sum>.5)
		var vi:=PackedInt32Array()
		for n in v.size():
			var key:=Vector3i((v[n]*100000.).round())
			if not ids.has(key):
				ids[key]=reps.size()
				reps.append([v[n],j.slice(n*stride,(n+1)*stride),w.slice(n*stride,(n+1)*stride)])
			vi.append(ids[key])
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var kept:=PackedInt32Array()
		for t in range(0,idx.size(),3):
			var drop:=bool(dropped[idx[t]] or dropped[idx[t+1]] or dropped[idx[t+2]])
			for k in 3:
				var u:=vi[idx[t+k]]
				var q:=vi[idx[t+((k+1)%3)]]
				if u!=q:
					var edge:=Vector2i(mini(u,q),maxi(u,q))
					edges[edge]=int(edges.get(edge,0))|(2 if drop else 1)
			if drop:removed+=1
			else:kept.append_array(idx.slice(t,t+3))
		# Keep an all-leg surface slot as an invisible degenerate triangle.
		if kept.is_empty(): kept=PackedInt32Array([0,0,0])
		a[Mesh.ARRAY_INDEX]=kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},src.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s,src.surface_get_material(s))
		out.surface_set_name(s,src.surface_get_name(s))
	if not removed:return null
	if not muse: _close_cuts(out,edges,reps)
	cache[src]=out
	return out

## Cap only closed loops separating kept and removed triangles, not existing mesh seams.
static func _close_cuts(out:ArrayMesh,edges:Dictionary,reps:Array)->void:
	var graph:Dictionary={}
	for e:Vector2i in edges:
		if edges[e]!=3:continue
		if not graph.has(e.x):graph[e.x]=[]
		if not graph.has(e.y):graph[e.y]=[]
		graph[e.x].append(e.y)
		graph[e.y].append(e.x)
	for g:Array in graph.values():
		if g.size()!=2:return
	var pos:=PackedVector3Array()
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var idx:=PackedInt32Array()
	while not graph.is_empty():
		var start:int=graph.keys()[0]
		var cur:=start
		var prev:=-1
		var loop:=PackedInt32Array()
		while true:
			if not graph.has(cur):return
			loop.append(cur)
			var adj:Array=graph[cur]
			var next:int=adj[0] if adj[0]!=prev else adj[1]
			graph.erase(cur)
			prev=cur
			cur=next
			if cur==start:break
		if loop.size()<3:return
		var normal:=Vector3.ZERO
		for i in loop.size():
			var a:Vector3=reps[loop[i]][0]
			var b:Vector3=reps[loop[(i+1)%loop.size()]][0]
			normal+=a.cross(b)
		var axis:=normal.abs().max_axis_index()
		var flat:=PackedVector2Array()
		for id in loop:
			var p:Vector3=reps[id][0]
			flat.append(Vector2(p[(axis+1)%3],p[(axis+2)%3]))
		var tri:=Geometry2D.triangulate_polygon(flat)
		if tri.size()!=(loop.size()-2)*3:return
		var base:=pos.size()
		for id in loop:
			pos.append(reps[id][0])
			bones.append_array(reps[id][1])
			weights.append_array(reps[id][2])
		for i in tri:idx.append(base+i)
	if idx.is_empty():return
	var arr:Array=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=pos
	arr[Mesh.ARRAY_BONES]=bones
	arr[Mesh.ARRAY_WEIGHTS]=weights
	arr[Mesh.ARRAY_INDEX]=idx
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(0.14,0.11,0.13)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bones.size()==pos.size()*8 else 0)
	var surface:=out.get_surface_count()-1
	out.surface_set_name(surface,"WornClothHem")
	out.surface_set_material(surface,mat)
