extends RefCounted
## Original survivor topology. Each closed profile is a sculpted garment or
## anatomy island; no engine primitives. Islands share one rest space and skin.
const PALETTE := {"cloth":"#343a43","pants":"#3a4650","skin":"#b88468","shoe":"#3b3436","glove":"#504144","hair":"#2c2426"}
const SEGMENTS := 16

static func build(rig:Skeleton3D, materials:Dictionary = {}) -> MeshInstance3D:
	if rig == null:
		return null
	for bone in ["Pelvis","Spine","Neck","Head","Arm_L","Arm_R","Forearm_L","Forearm_R","Hand_L","Hand_R","Leg_L","Leg_R","Shin_L","Shin_R","Foot_L","Foot_R"]:
		if rig.find_bone(bone) < 0:
			return null
	var parts := {}
	for key in PALETTE:
		parts[key] = {"p":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"b":PackedInt32Array(),"w":PackedFloat32Array(),"i":PackedInt32Array()}
	# Profile values: y, lateral radius, depth radius, front/back offset.
	# -Z is forward in the playable rig. Cloth hem and cuffs overlap articulated joints.
	_loft(parts.cloth,rig,[[.59,.21,.145,.006],[.64,.252,.162,.009],[.72,.241,.152,.012],[.81,.254,.169,.008],[.94,.278,.187,-.003],[1.055,.324,.186,.008],[1.115,.310,.163,.020],[1.166,.214,.128,.022],[1.19,.129,.104,.020]],"Spine","Pelvis",[.65,.57,.34,.14,.03,0,0,0,0])
	_loft(parts.skin,rig,[[1.145,.100,.091,.01],[1.209,.109,.096,.014],[1.26,.107,.10,.007],[1.31,.111,.118,-.019]],"Neck","Head",[0,.10,.56,.85])
	_loft(parts.skin,rig,[[1.255,.080,.102,-.029],[1.277,.125,.141,-.029],[1.324,.155,.161,-.020],[1.37,.181,.169,-.013],[1.423,.202,.181,-.005],[1.482,.208,.181,.001],[1.551,.209,.177,.010],[1.604,.190,.160,.023],[1.645,.134,.132,.021],[1.658,.072,.083,.018]],"Head","Spine",[])
	_loft(parts.hair,rig,[[1.527,.207,.175,.013],[1.556,.216,.183,.016],[1.605,.205,.174,.017],[1.656,.160,.145,.018],[1.681,.103,.099,.010],[1.693,.042,.046,.006]],"Head","Spine",[])
	# Facial profile from brow to nose; tapered chin, projecting nose and ear helix.
	_loft(parts.skin,rig,[[1.365,.025,.025,-.175],[1.38,.046,.037,-.185],[1.4,.038,.039,-.196],[1.438,.027,.028,-.181],[1.477,.019,.014,-.173]],"Head","Spine",[])
	_loft(parts.glove,rig,[[1.318,.033,.009,-.168],[1.322,.057,.013,-.169],[1.327,.049,.012,-.171]],"Head","Spine",[])
	for side in ["L","R"]:
		var s := -1.0 if side == "L" else 1.0
		_loft(parts.skin,rig,[[1.36,.021,.031,.011],[1.388,.036,.049,.014],[1.431,.039,.047,.011],[1.462,.027,.039,.018],[1.472,.016,.025,.019]],"Head","Spine",[],s*.201)
		_loft(parts.hair,rig,[[1.441,.039,.012,-.173],[1.449,.051,.014,-.171],[1.458,.047,.012,-.170]],"Head","Spine",[],s*.084)
		_loft(parts.glove,rig,[[1.424,.020,.010,-.174],[1.430,.041,.014,-.177],[1.435,.036,.012,-.177]],"Head","Spine",[],s*.083)
		# A single sleeve profile traverses the bend at the elbow. Centers, unlike
		# an aligned cylinder, follow the arm pose leading into the existing grip.
		_sweep(parts.cloth,rig,[
			Vector3(s*.243,1.093,.04),Vector3(s*.292,1.083,.06),Vector3(s*.350,1.039,.07),
			Vector3(s*.385,.984,.062),Vector3(s*.404,.938,.031),Vector3(s*.418,.910,-.032),
			Vector3(s*.420,.903,-.092),Vector3(s*.424,.912,-.151),Vector3(s*.422,.923,-.208),Vector3(s*.422,.926,-.24)],
			[.086,.13,.132,.123,.109,.105,.097,.091,.081,.077],
			[.091,.124,.123,.116,.106,.104,.091,.084,.079,.077],"Arm_"+side,"Forearm_"+side,[0,0,0,0,.04,.20,.52,.83,.97,1.0],Vector3.UP)
		_sweep(parts.glove,rig,[Vector3(s*.422,.925,-.216),Vector3(s*.422,.928,-.237),Vector3(s*.422,.932,-.272),Vector3(s*.422,.934,-.30),Vector3(s*.422,.926,-.324)],[.071,.080,.075,.068,.046],[.064,.065,.06,.052,.030],"Hand_"+side,"Forearm_"+side,[.71,.50,.12,0,0],Vector3.UP)
		# Legs use an unbroken pant surface across knee; shoe tongue overlaps cuff.
		_loft(parts.pants,rig,[[.155,.083,.104,.007],[.203,.087,.111,.006],[.264,.096,.114,.019],[.300,.103,.122,.025],[.374,.098,.113,.008],[.425,.108,.124,-.005],[.480,.121,.133,.002],[.560,.132,.144,.012],[.641,.145,.146,.015],[.718,.138,.145,.013]],"Leg_"+side,"Shin_"+side,[1,1,.97,.89,.70,.49,.19,.03,0,0],s*.143)
		_loft(parts.shoe,rig,[[.036,.102,.156,-.049],[.051,.108,.165,-.051],[.078,.110,.165,-.052],[.111,.102,.151,-.040],[.139,.093,.122,-.017],[.185,.089,.101,.005],[.211,.083,.097,.004]],"Foot_"+side,"Shin_"+side,[0,0,.02,.08,.16,.28,.41],s*.143)
	# Folded hood tapers down the upper back; shoulder seam follows the spine.
	_loft(parts.cloth,rig,[[1.005,.045,.020,.186],[1.052,.15,.042,.176],[1.107,.205,.064,.157],[1.165,.193,.075,.125],[1.207,.135,.072,.085],[1.210,.108,.050,.063]],"Spine","Neck",[0,0,0,0,.05,.08])
	var tab_start:int=parts.cloth.p.size()
	_loft(parts.cloth,rig,[[1.047,.014,.008,.217],[1.064,.019,.009,.219],[1.099,.018,.009,.223],[1.11,.014,.008,.221]],"Spine","Neck",[],.043)
	var array_mesh := ArrayMesh.new()
	for key in PALETTE:
		var data:Dictionary = parts[key]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		for pair in [[Mesh.ARRAY_VERTEX,"p"],[Mesh.ARRAY_NORMAL,"n"],[Mesh.ARRAY_TEX_UV,"uv"],[Mesh.ARRAY_BONES,"b"],[Mesh.ARRAY_WEIGHTS,"w"],[Mesh.ARRAY_INDEX,"i"]]:
			arr[pair[0]]=data[pair[1]]
		if key in ["cloth","pants"] and not materials.has(key):
			var colors:=PackedColorArray()
			colors.resize(data.p.size())
			# Bake wear directly onto existing rings, so details follow skin weights.
			for i in colors.size():
				var pos:Vector3=data.p[i]
				var shade:=Color(PALETTE[key])
				if key=="cloth":
					if i>=tab_start: shade=Color("#ed8345")
					elif pos.y<0.67: shade=Color("#282f38") # ribbed hem
					elif absf(pos.x)<0.035 and pos.z< -0.10: shade=Color("#515862") # center zip
					elif pos.z>0.10 and pos.y>0.99 and pos.y<1.09: shade=Color("#444b54") # back yoke
					elif absf(pos.x)>0.34 and pos.z< -0.15: shade=Color("#424952") # worn cuffs
				else:
					var outer:=absf(pos.x)>0.21
					if outer and pos.y>0.47 and pos.y<0.59: shade=Color("#29353f") # cargo pocket welt
					elif pos.z< -0.06 and pos.y>0.28 and pos.y<0.43: shade=Color("#49545c") # knee wear
					elif pos.y<0.21: shade=Color("#303b45") # trouser cuff
				colors[i]=shade
			arr[Mesh.ARRAY_COLOR]=colors
		array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		var surface := array_mesh.get_surface_count()-1
		array_mesh.surface_set_name(surface,key)
		var mat := materials.get(key) as Material
		if not mat:
			var generated := StandardMaterial3D.new()
			generated.albedo_color=Color(PALETTE[key])
			if key in ["cloth","pants"]:
				generated.albedo_color=Color.WHITE
				generated.vertex_color_use_as_albedo=true
				generated.vertex_color_is_srgb=true
			generated.roughness=.84
			mat=generated
		array_mesh.surface_set_material(surface,mat)
	var node := MeshInstance3D.new()
	node.name="OrganicSurvivorSkin"
	node.mesh=array_mesh
	node.skeleton=NodePath("..")
	node.skin=rig.create_skin_from_rest_transforms()
	return node

static func _loft(d:Dictionary,rig:Skeleton3D,rows:Array,b1:String,b2:String,weights:Array,x:float=0.0)->void:
	var centers:=[]; var width:=[]; var depth:=[]
	for row in rows:
		centers.append(Vector3(x,row[0],row[3])); width.append(row[1]); depth.append(row[2])
	_sweep(d,rig,centers,width,depth,b1,b2,weights,Vector3.RIGHT)

static func _sweep(d:Dictionary,rig:Skeleton3D,centers:Array,width:Array,depth:Array,bone_a:String,bone_b:String,blend:Array,reference:Vector3)->void:
	var a:=rig.find_bone(bone_a); var b:=rig.find_bone(bone_b)
	var points:Array[PackedVector3Array]=[]
	for k in centers.size():
		var direction:Vector3=(centers[mini(k+1,centers.size()-1)]-centers[maxi(0,k-1)]).normalized()
		var u:Vector3=(reference-direction*direction.dot(reference)).normalized()
		var v:=u.cross(direction)
		var ring:=PackedVector3Array()
		for j in SEGMENTS:
			var phi:=TAU*float(j)/SEGMENTS
			ring.append(centers[k]+u*float(width[k])*cos(phi)+v*float(depth[k])*sin(phi))
		points.append(ring)
	var start:int=d.p.size()
	for k in centers.size():
		for j in SEGMENTS+1:
			var h:=j%SEGMENTS
			var around:Vector3=points[k][(h+1)%SEGMENTS]-points[k][posmod(h-1,SEGMENTS)]
			var along:Vector3=points[mini(k+1,centers.size()-1)][h]-points[maxi(0,k-1)][h]
			var n:=along.cross(around).normalized()
			if n.dot(points[k][h]-centers[k])<0:n=-n
			_vertex(d,points[k][h],n,Vector2(float(j)/SEGMENTS,float(k)/(centers.size()-1)),a,b,0.0 if blend.is_empty() else float(blend[k]))
			if j<SEGMENTS and k>0:
				var lower:=start+(k-1)*(SEGMENTS+1)+j
				# Canonical sweep advances u -> v around direction; outside triangles
				# use Godot's clockwise convention (cross product points inward).
				d.i.append_array(PackedInt32Array([lower,lower+1,lower+SEGMENTS+1,lower+1,lower+SEGMENTS+2,lower+SEGMENTS+1]))
	for end_idx in [0,centers.size()-1]:
		var tip:int=d.p.size()
		var inner:int=1 if end_idx==0 else end_idx-1
		var normal:Vector3=(centers[end_idx]-centers[inner]).normalized()
		var w:=0.0 if blend.is_empty() else float(blend[end_idx])
		_vertex(d,centers[end_idx],normal,Vector2(.5,.5),a,b,w)
		for j in SEGMENTS:
			var phi:=TAU*float(j)/SEGMENTS
			_vertex(d,points[end_idx][j],normal,.5*Vector2(1+cos(phi),1+sin(phi)),a,b,w)
		for j in SEGMENTS:
			var j1:=tip+1+j;var j2:=tip+1+(j+1)%SEGMENTS
			var cr:Vector3=(d.p[j1]-d.p[tip]).cross(d.p[j2]-d.p[tip])
			if cr.dot(normal)>0:d.i.append_array(PackedInt32Array([tip,j2,j1]))
			else:d.i.append_array(PackedInt32Array([tip,j1,j2]))

static func _vertex(d:Dictionary,p:Vector3,n:Vector3,uv:Vector2,a:int,b:int,w:float)->void:
	d.p.append(p); d.n.append(n); d.uv.append(uv)
	d.b.append_array(PackedInt32Array([a,b,0,0]))
	d.w.append_array(PackedFloat32Array([1.0-w,w,0,0]))
