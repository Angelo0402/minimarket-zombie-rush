extends RefCounted
## Original walker sculpt. Head attachment coordinates, forward +Z.
static var cache:Dictionary={}

static func build(r11:bool=false,variant:int=0,detail:int=0) -> ArrayMesh:
	var look:=clampi(variant,0,4) if r11 else 0
	var face:=clampi(detail,0,3) if r11 else 0
	var key:=look+1+5*face if r11 else 0
	if cache.has(key):
		return cache[key]
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin:Color=[Color("#748354"), Color("#86915d"), Color("#68784e"), Color("#908557")][face]
	var rings:=[[ -.19,.105,.12,.09],[-.13,.18,.18,.07],[-.02,.226,.22,.04],[.10,.267,.248,.04],[.20,.26,.24,.025],[.32,.24,.219,.005],[.396,.16,.17,-.005],[.425,.035,.04,-.012]]
	# Re-shape existing jaw and temple rings; no extra geometry.
	match face:
		1:
			rings[1][1]=.205
			rings[2][1]=.251
		2:
			rings[1][1]=.148
			rings[2][1]=.194
			rings[4][1]=.275
		3:
			rings[2][2]=.243
			rings[3][1]=.249
			rings[4][1]=.244
	var dark:=Color("#3a4433")
	var crown:Color=[skin,Color("#8c251e"),Color("#302337"),Color("#412c1d"),Color("#30312a")][look]
	for j in range(rings.size()-1):
		for k in 16:
			var a:=point(rings[j],k)
			var b:=point(rings[j],k+1)
			var c:=point(rings[j+1],k)
			var d:=point(rings[j+1],k+1)
			# Sunken cheek on one side, keeping the original silhouette and triangle count.
			var tint:=Color("#616e48") if r11 and j in [2,3] and k in [2,3,13] else skin
			if look != 0 and (j >= 5 or (look == 2 and j >= 3 and k >= 2 and k <= 13)):
				tint=crown
			tri(s,a,c,b,tint)
			tri(s,b,c,d,tint)
	for k in 16:
		tri(s,point(rings[0],k),point(rings[0],k+1),Vector3(0,-.192,.09),skin)
		tri(s,point(rings[-1],k+1),point(rings[-1],k),Vector3(0,.427,-.012),crown)
	if look == 1:
		# Cap brim, two-sided, in the same vertex-colored surface.
		var inner_l:=Vector3(-.17,.32,.16)
		var inner_r:=Vector3(.17,.32,.16)
		var outer_l:=Vector3(-.105,.292,.35)
		var outer_r:=Vector3(.105,.292,.35)
		tri(s,inner_l,inner_r,outer_l,crown)
		tri(s,inner_r,outer_r,outer_l,crown)
		tri(s,inner_l,outer_l,inner_r,crown.darkened(.28))
		tri(s,inner_r,outer_l,outer_r,crown.darkened(.28))
	for side in [-1,1]:
		var x:=float(side)
		var lid:float=[0.0,.007*x,-.009*x,.004][face]
		oval(s,Vector3(.112*x,.155,.252),Vector3(.083,.057,.031),dark)
		oval(s,Vector3(.112*x,.151+lid+(.008*x if r11 else 0.0),.277),Vector3(.048,.024+.006*x if r11 else .025,.016),Color("#ead868"))
		oval(s,Vector3(.112*x,.198+.009*x if r11 else .202,.261),Vector3(.096,.027,.03),skin if look < 3 else skin.lerp(crown,.34),.23*x+.06 if r11 else -.15*x)
		oval(s,Vector3(.25*x,.091,.008),Vector3(.037,.077,.044),skin)
	oval(s,Vector3(.009+[0.0,-.022,.015,-.013][face],.084,.267),Vector3(.042,.08,.059),skin)
	oval(s,Vector3(.001,-.042,.24),Vector3(.111,.039,.026),dark,.075)
	for i in 4:
		oval(s,Vector3(-.062+.036*i,-.026+(.006*(i%2) if r11 else 0.0),.263),Vector3(.014,.010+.003*i if r11 else .013,.009),Color("#beae89"))
	s.generate_normals()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.91
	s.set_material(m)
	s.index()
	cache[key]=s.commit()
	return cache[key]

static func point(r:Array,k:int)->Vector3:
	var t:=TAU*k/16.
	return Vector3(r[1]*sin(t),r[0],r[3]+r[2]*cos(t))

static func tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	for v:Vector3 in [a,b,c]:
		s.set_color(col)
		s.add_vertex(v)

static func oval(s:SurfaceTool,p:Vector3,r:Vector3,col:Color,tilt:=0.)->void:
	for j in 6:
		for k in 12:
			var q:Array[Vector3]=[]
			for ij:Vector2i in [Vector2i(k,j),Vector2i(k+1,j),Vector2i(k,j+1),Vector2i(k+1,j+1)]:
				var t:=TAU*(ij.x%12)/12.
				var h:=PI*(ij.y/6.-.5)
				q.append(p+(r*Vector3(cos(h)*sin(t),sin(h),cos(h)*cos(t))).rotated(Vector3.BACK,tilt))
			if j>0: tri(s,q[0],q[2],q[1],col)
			if j<5: tri(s,q[1],q[2],q[3],col)
