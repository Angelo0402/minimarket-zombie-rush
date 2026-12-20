extends RefCounted
## Original night-shift courier. Meshes are authored in the existing gameplay
## skeleton's mount space; no bone, sight, recoil, hitbox or camera rewrites.
const ANCHORS := ["Head","Spine","Arm_L","Arm_R","Forearm_L","Forearm_R","Hand_L","Hand_R","Leg_L","Leg_R","Shin_L","Shin_R","Foot_L","Foot_R"]
const SKIN := "#ba815e"
const SKIN_SHADE := "#935d45"
const CLOTH := "#355966"
const CLOTH_LIT := "#4b7480"
const SHOULDER := "#293f47"
const CANVAS := "#ad794e"
const STRIPE := "#bbc0a2"
const WORK_PANTS := "#404d57"
const PANT_SHADE := "#303b43"
const BOOT := "#302b2b"
const SOLE := "#615046"
static var _cache: Dictionary = {}
static var _mat: StandardMaterial3D

static func install(actor:Node3D,rig:Skeleton3D)->bool:
	if rig.get_parent()!=actor or rig.get_bone_count()<15:
		return false
	var mounts: Array[Node3D]=[]
	for slot in ANCHORS:
		var mount:=rig.get_node_or_null("Visual_"+slot) as Node3D
		if mount==null:
			return false
		mounts.append(mount)
	for i in mounts.size():
		var mount:=mounts[i]
		var slot:String=ANCHORS[i]
		if mount.has_node("Courier_"+slot):
			continue
		for node in mount.get_children():
			if node is GeometryInstance3D and not node.has_meta("held_item"):
				node.set_meta(&"courier_original_visibility",node.visible)
				node.hide()
		if not _cache.has(slot):
			_cache[slot]=_mesh_for(slot)
		var display:=MeshInstance3D.new()
		display.name="Courier_"+slot
		display.set_meta(&"hero_original_group",true)
		display.mesh=_cache[slot]
		mount.add_child(display)
	return true

## Call true before WardrobeFit captures or applies the manual preset;
## call false only after WardrobeFit clears/reverts the manual preset.
static func set_manual(actor:Node3D, enabled:bool)->void:
	var rig:=actor.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig==null:
		return
	for slot in ANCHORS:
		var mount:=rig.get_node_or_null("Visual_"+slot) as Node3D
		if mount==null:
			continue
		for node in mount.get_children():
			if node.has_meta(&"hero_original_group") and node is GeometryInstance3D:
				node.visible=not enabled
			elif node.has_meta(&"courier_original_visibility") and node is GeometryInstance3D and not node.has_meta(&"held_item"):
				node.visible=enabled and bool(node.get_meta(&"courier_original_visibility"))

static func _mesh_for(slot:String)->ArrayMesh:
	var buf:=SurfaceTool.new()
	buf.begin(Mesh.PRIMITIVE_TRIANGLES)
	match slot:
		"Head":
			_form(buf,Vector3(-.004,.158,.009),Vector3(.462,.459,.401),SKIN,false)
			_form(buf,Vector3(-.009,.046,-.034),Vector3(.372,.248,.342),SKIN_SHADE,false)
			_form(buf,Vector3(-.021,.233,.059),Vector3(.464,.371,.346),"#33282a",false)
			_form(buf,Vector3(-.038,.332,-.032),Vector3(.414,.179,.353),"#473031",true,0.19)
			_form(buf,Vector3(-.126,.353,-.109),Vector3(.198,.115,.256),"#593a36",true,0.25)
			for sign in [-1.0,1.0]:
				var side:=float(sign)
				_form(buf,Vector3(side*.226,.123,-.019),Vector3(.071,.137,.088),SKIN_SHADE,false)
				_form(buf,Vector3(side*.088,.155+side*.004,-.183),Vector3(.104,.037,.041),"#ead0b4",false)
				_form(buf,Vector3(side*.087,.155+side*.004,-.205),Vector3(.041,.036,.026),"#382e2b",false)
				_form(buf,Vector3(side*.087,.188+side*.006,-.184),Vector3(.116,.028,.042),"#453032",true,side*.17)
			_form(buf,Vector3(.006,.107,-.185),Vector3(.084,.109,.107),SKIN,false,0.10)
			_form(buf,Vector3(.008,.067,-.200),Vector3(.129,.028,.040),"#694146",false,-.07)
			_form(buf,Vector3(-.207,.089,.026),Vector3(.071,.108,.100),"#514b4a",true)
		"Spine":
			_form(buf,Vector3(.004,.923,.008),Vector3(.624,.567,.403),CLOTH,false)
			_form(buf,Vector3(0,.697,.017),Vector3(.494,.254,.359),SHOULDER,true)
			_form(buf,Vector3(0,1.147,-.002),Vector3(.39,.136,.384),SHOULDER,false)
			_form(buf,Vector3(.006,1.178,-.040),Vector3(.245,.157,.234),SKIN_SHADE,false)
			_form(buf,Vector3(.03,.943,-.204),Vector3(.081,.379,.062),CLOTH_LIT,true,-.07)
			_form(buf,Vector3(-.167,1.066,.149),Vector3(.230,.136,.161),CLOTH_LIT,false,.19)
			_form(buf,Vector3(.153,1.056,.150),Vector3(.219,.139,.157),SHOULDER,false,-.21)
			_form(buf,Vector3(-.073,.801,-.185),Vector3(.254,.115,.073),SHOULDER,false,.17)
			_form(buf,Vector3(-.034,.912,.210),Vector3(.102,.451,.081),CANVAS,true,-.51)
			_form(buf,Vector3(.148,.803,.219),Vector3(.337,.242,.177),"#8a634e",false,-.16)
			_form(buf,Vector3(.154,.858,.291),Vector3(.294,.133,.071),CANVAS,false,-.16)
			_form(buf,Vector3(.211,.824,.330),Vector3(.065,.067,.034),"#685944",true,-.16)
			_form(buf,Vector3(-.16,1.031,.161),Vector3(.167,.079,.081),STRIPE,true,-.13)
			_form(buf,Vector3(.196,.967,-.181),Vector3(.152,.126,.059),CLOTH_LIT,true,.08)
		"Arm_L","Arm_R":
			var sign:=1.0 if slot.ends_with("R") else -1.0
			_form(buf,Vector3(-sign*.071,.094,.105),Vector3(.321,.286,.301),CLOTH,false,sign*.34)
			_form(buf,Vector3(-sign*.043,.069,.152),Vector3(.266,.159,.209),CLOTH_LIT,false,sign*.35)
			_form(buf,Vector3(0,.02,.026),Vector3(.222,.226,.210),SHOULDER,false)
			_form(buf,Vector3(sign*.126,.093,.098),Vector3(.055,.094,.139),STRIPE,true,sign*.34)
		"Forearm_L","Forearm_R":
			_form(buf,Vector3(0,-.006,-.059),Vector3(.170,.177,.202),CLOTH,false)
			_form(buf,Vector3(0,-.003,-.125),Vector3(.172,.164,.076),SHOULDER,false)
		"Hand_L","Hand_R":
			var sign:=1.0 if slot.ends_with("R") else -1.0
			_form(buf,Vector3(0,-.005,-.037),Vector3(.145,.132,.146),SKIN,false)
			_form(buf,Vector3(sign*.056,-.023,-.087),Vector3(.058,.082,.100),SKIN_SHADE,false)
		"Leg_L","Leg_R":
			var sign:=1.0 if slot.ends_with("R") else -1.0
			_form(buf,Vector3(0,-.097,.008),Vector3(.266,.295,.283),WORK_PANTS,false)
			_form(buf,Vector3(sign*.108,-.111,.055),Vector3(.077,.160,.134),PANT_SHADE,true)
		"Shin_L","Shin_R":
			_form(buf,Vector3(0,-.096,.011),Vector3(.225,.280,.237),PANT_SHADE,false)
			_form(buf,Vector3(0,-.025,-.097),Vector3(.183,.129,.080),WORK_PANTS,true)
		"Foot_L","Foot_R":
			_form(buf,Vector3(0,-.071,-.055),Vector3(.250,.163,.375),BOOT,true)
			_form(buf,Vector3(0,-.132,-.059),Vector3(.257,.054,.367),SOLE,true)
			_form(buf,Vector3(0,-.047,-.171),Vector3(.211,.080,.136),"#705246",false)
			_form(buf,Vector3(0,-.012,-.064),Vector3(.124,.033,.111),STRIPE,true)
	if _mat==null:
		_mat=StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo=true
		_mat.roughness=0.84
		_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	buf.set_material(_mat)
	return buf.commit()

static func _form(buf:SurfaceTool,origin:Vector3,full:Vector3,hex:String,faceted:bool,tilt:=0.0)->void:
	var color:=Color(hex)
	var basis:=Basis(Vector3.BACK,tilt)
	var count:=8 if faceted else 10
	for r in range(5):
		for k in range(count):
			var a:=_ring(r,k,count,faceted)
			var b:=_ring(r+1,k,count,faceted)
			var c:=_ring(r+1,k+1,count,faceted)
			var d:=_ring(r,k+1,count,faceted)
			var size:=full*0.5
			if r>0:
				_tri(buf,basis*(a*size),basis*(d*size),basis*(c*size),origin,color)
			if r<4:
				_tri(buf,basis*(a*size),basis*(c*size),basis*(b*size),origin,color)

static func _ring(r:int,k:int,count:int,faceted:bool)->Vector3:
	var p:=PI*float(r)/5.0
	var t:=TAU*float(k)/float(count)
	var v:=Vector3(sin(p)*cos(t),cos(p),sin(p)*sin(t))
	if faceted:
		v=Vector3(signf(v.x)*pow(absf(v.x),0.53),signf(v.y)*pow(absf(v.y),0.58),signf(v.z)*pow(absf(v.z),0.53))
	return v

static func _tri(buf:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,origin:Vector3,color:Color)->void:
	var n:=(b-a).cross(c-a).normalized()
	if n.dot(a+b+c)<0.0:
		n=-n
	for p in [a,b,c]:
		buf.set_normal(n)
		buf.set_color(color)
		buf.add_vertex(origin+p)
