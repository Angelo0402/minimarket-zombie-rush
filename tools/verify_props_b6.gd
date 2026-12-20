extends SceneTree
func _init():
	var names=["cardboard_box_01","plastic_crate_01","metal_trash_can","korean_fire_extinguisher_01","wooden_crate_01","trashbag","Barrel_01"]
	for n in names:
		var ps=load("res://assets/props/"+n+"/"+n+".gltf")
		if ps==null: print(n," LOAD_FAIL"); continue
		var inst=ps.instantiate(); var tris=0; var surfs=0; var aabb=AABB()
		var stack=[inst]
		while stack.size()>0:
			var node=stack.pop_back()
			for c in node.get_children(): stack.append(c)
			if node is MeshInstance3D:
				var m=node.mesh
				for s in m.get_surface_count():
					surfs+=1
					var arr=m.surface_get_arrays(s)
					tris+=arr[Mesh.ARRAY_INDEX].size()/3
				aabb=aabb.merge(node.get_aabb())
		print(n," tris=",tris," surfaces=",surfs," aabb_size=",aabb.size)
	quit()
