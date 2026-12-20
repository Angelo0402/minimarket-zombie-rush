extends RefCounted
## Original legless crawl on the native bone-mounted visual. The downloaded
## meshes have no isolated leg surface or native crawl; neither GLB is modified.
static var seam_mesh: SphereMesh
static var seam_material: StandardMaterial3D

static func install(actor: Node3D) -> bool:
	var rig := actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig==null or not actor.has_node("Body/Head"):
		return false
	if not actor.has_meta("crawler_visual_ready"):
		var overlay := actor.get_node_or_null("QuaterniusZombieVisual") as Node3D
		if overlay!=null:
			overlay.hide()
			overlay.set_process(false)
		rig.show()
		for side in ["L","R"]:
			var leg := rig.get_node_or_null("Visual_Leg_"+side) as Node3D
			if leg!=null:
				leg.hide()
		var spine := rig.get_node_or_null("Visual_Spine") as Node3D
		if spine!=null:
			_torn_hem(spine)
		for side in ["L","R"]:
			var mount:=rig.get_node_or_null("Visual_Arm_"+side) as Node3D
			if mount!=null:
				_split_native_arm(mount)
		actor.set_meta("crawler_visual_ready",true)
	animate(actor,0.0,-1.0)
	return true

## stride: traveled-distance phase in radians; attack <0 means inactive.
static func animate(actor:Node3D,stride:float,attack:float,recoil:=0.0,_dt:=0.0)->void:
	if not actor.has_meta("crawler_visual_ready") or String(actor.get_meta("combat_pose",""))=="dead":
		return
	var body := actor.get_node("Body") as Node3D
	var head := body.get_node("Head") as Node3D
	var left := body.get_node("ArmL") as Node3D
	var right := body.get_node("ArmR") as Node3D
	var lunge := sin(clampf(attack,0.0,1.0)*PI)
	var stroke := sin(stride)
	var roll := 0.055*stroke
	# +Y of the standing torso lays forward along +Z; keep the chest and
	# planted hands at different heights so they do not read as a floating head.
	body.position=Vector3(0.024*stroke,0.20+0.019*cos(stride*2.0)+0.034*lunge,-0.71-0.07*recoil)
	body.rotation=Vector3(1.51-0.055*lunge-0.16*recoil,0.0,roll)
	head.rotation=Vector3(-1.09-0.13*lunge,0.035*stroke,-roll*0.72)
	var rig:=actor.get_node("CharacterSkeleton") as Skeleton3D
	_arm_pull(body,left,rig.get_node("Visual_Arm_L"),-1.0,stride,lunge)
	_arm_pull(body,right,rig.get_node("Visual_Arm_R"),1.0,stride+PI,lunge)

static func _split_native_arm(mount:Node3D)->void:
	# Keep the three original shoulder/arm/hand meshes; the standing skin's
	# single decorative strip spans all three, so don't drag it off the bend.
	var sleeve:=mount.get_node_or_null("ZombieVoxelDetails") as Node3D
	for mesh in mount.get_children():
		if not mesh is MeshInstance3D or not mesh.mesh is BoxMesh:
			continue
		if mesh.position.y<-.40:
			mount.set_meta("crawler_palm_mesh",mesh)
		elif mesh.position.y<-.20:
			mount.set_meta("crawler_lower_mesh",mesh)
	if mount.has_meta("crawler_palm_mesh") and mount.has_meta("crawler_lower_mesh") and sleeve!=null:
		sleeve.hide()

static func _arm_pull(body:Node3D,arm:Node3D,mount:Node3D,side:float,phase:float,lunge:float)->void:
	if not (mount.has_meta("crawler_palm_mesh") and mount.has_meta("crawler_lower_mesh")):
		arm.rotation=Vector3(-1.63-.60*sin(phase)-.52*lunge,-side*.09,-side*.66)
		return
	var palm:MeshInstance3D=mount.get_meta("crawler_palm_mesh")
	var lower_mesh:MeshInstance3D=mount.get_meta("crawler_lower_mesh")
	# Main gives 13 radians/m of actual planar travel. During the plant
	# phase the local hand retracts the same distance the actor advances.
	const PLANTED:=.58
	var cycle:=fposmod(phase,TAU)/TAU
	var recovering:=clampf((cycle-PLANTED)/(1.0-PLANTED),0.0,1.0)
	var stride_length:=TAU/13.0
	var plant_run:=stride_length*PLANTED
	var forward:=.651-stride_length*minf(cycle,PLANTED)+plant_run*smoothstep(0.0,1.0,recovering)
	var up:float=palm.mesh.size.y*.5+.012+.106*sin(recovering*PI)
	var wrist:=Vector3(side*.48,up,forward+.053*lunge)
	var shoulder:=body.transform*arm.position
	const UPPER:=.205
	const LOWER:=.243
	var aim:=wrist-shoulder
	var length:=clampf(aim.length(),.09,UPPER+LOWER-.006)
	var direction:=aim.normalized()
	wrist=shoulder+direction*length
	# The outward/up pole creates a visible bend without elevating the palm.
	var pole:=Vector3(side*.65,.71,-.12)
	pole=(pole-direction*pole.dot(direction)).normalized()
	var along:=(UPPER*UPPER-LOWER*LOWER+length*length)/(2.0*length)
	var elbow:=shoulder+direction*along+pole*sqrt(maxf(0.0,UPPER*UPPER-along*along))
	var aimed:=body.transform.basis.inverse()*(elbow-shoulder).normalized()
	arm.basis=Basis(Quaternion(Vector3.DOWN,aimed))
	var arm_space:Transform3D=(body.transform*arm.transform).affine_inverse()
	var lower_basis:=Basis(Quaternion(Vector3.DOWN,(wrist-elbow).normalized()))
	var lower_scale:=Vector3(1.0,(LOWER+.042)/lower_mesh.mesh.size.y,1.0)
	lower_mesh.transform=arm_space*Transform3D(lower_basis.scaled_local(lower_scale),(elbow+wrist)*.5)
	palm.transform=arm_space*Transform3D(Basis(Vector3.UP,side*.08),wrist)

static func _torn_hem(spine:Node3D)->void:
	if seam_mesh==null:
		seam_mesh=SphereMesh.new()
		seam_mesh.radial_segments=7
		seam_mesh.rings=3
		seam_material=StandardMaterial3D.new()
		seam_material.albedo_color=Color("#523439")
		seam_material.roughness=0.9
	var hem:=MeshInstance3D.new()
	hem.name="CrawlerTornHem"
	hem.mesh=seam_mesh
	hem.material_override=seam_material
	hem.position=Vector3(0,0.64,0.026)
	hem.scale=Vector3(0.44,0.14,0.27)
	hem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spine.add_child(hem)
