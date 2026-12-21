extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	create_timer(25.0).timeout.connect(func(): push_error("Hero articulation timed out"); quit(1))
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g = current_scene
	for i in 240:
		if not g.intro_playing and is_instance_valid(g.player):
			break
		await physics_frame
	var rig: Skeleton3D = g.player.get_node_or_null("CharacterSkeleton")
	if not is_instance_valid(rig):
		push_error("No gameplay hero skeleton")
		quit(1)
		return
	var ok:=true
	var covered:={}
	var blended:={}
	var samples:={}
	var target_pairs:={}
	for key in ["Forearm_L","Forearm_R","Shin_L","Shin_R"]:
		var child:=rig.find_bone(key)
		if child>=0: target_pairs[child]=rig.get_bone_parent(child)
	var total:=0
	for node in g.player.find_children("*","MeshInstance3D",true,false):
		var m:=node as MeshInstance3D
		if not m.is_visible_in_tree() or not m.skin or m.get_node_or_null(m.skeleton)!=rig: continue
		for surface in m.mesh.get_surface_count():
			var a:=m.mesh.surface_get_arrays(surface)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var b:PackedInt32Array=a[Mesh.ARRAY_BONES]
			if n.size()!=v.size() or uv.size()!=v.size() or w.size()!=4*v.size() or b.size()!=w.size(): ok=false;continue
			total+=v.size()
			for i in v.size():
				ok=ok and v[i].is_finite() and n[i].is_finite() and n[i].length()>0.9 and uv[i].is_finite()
				var ids:=[]
				var sum:=0.0
				for j in range(i*4,i*4+4):
					ok=ok and is_finite(w[j]) and w[j]>=0.0
					sum+=w[j]
					if w[j]<=0: continue
					if b[j]<0 or b[j]>=m.skin.get_bind_count():ok=false;continue
					var id:=m.skin.get_bind_bone(b[j])
					if id<0:id=rig.find_bone(m.skin.get_bind_name(b[j]))
					if id<0 or id>=rig.get_bone_count():ok=false;continue
					var bind:=m.skin.get_bind_pose(b[j])
					ok=ok and bind.is_finite() and absf(bind.basis.determinant())>0.001
					covered[id]=true
					ids.append([id,w[j],bind*v[i]])
				ok=ok and absf(sum-1.0)<0.003
				if ids.size()>1:
					var influences:Array=ids.map(func(entry):return entry[0])
					for child in target_pairs:
						if not influences.has(child) or not influences.has(target_pairs[child]): continue
						var key:=String(rig.get_bone_name(child))
						if not samples.has(key):samples[key]=ids
	var start:={}
	var before:Vector3=g.player.position
	for key in samples:start[key]=posed(rig,samples[key])
	g.stick=Vector2(0,-1)
	for step in 26:
		if step==10:g.fire()
		await physics_frame
		for key in samples:
			var p:=posed(rig,samples[key])
			ok=ok and p.is_finite() and p.length()<5
			if p.distance_to(start[key])>0.001:blended[key]=true
	g.stick=Vector2.ZERO
	for key in ["Forearm_L","Forearm_R","Shin_L","Shin_R"]:ok=ok and blended.has(key)
	ok=ok and covered.size()==rig.get_bone_count()  and total>0 and before.distance_to(g.player.position)>0.2
	print("HERO_SKIN vertices=",total," supported=",covered.size(),"/",rig.get_bone_count()," moved_blends=",blended.keys()," pass=",ok)
	quit(0 if ok else 1)

func posed(rig:Skeleton3D,entries:Array)->Vector3:
	var point:=Vector3.ZERO
	for e in entries:point+=(rig.get_bone_global_pose(e[0])*Vector3(e[2]))*float(e[1])
	return point
