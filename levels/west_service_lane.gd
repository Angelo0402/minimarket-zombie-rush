extends RefCounted
const DIVIDER_X:=-15.10
const WEST_LIMIT:=-23.2
const GATES:=[14.7,28.2]
const WALLS:=[Vector2(10.35,13.0),Vector2(16.4,26.5),Vector2(29.9,32.2)]
const RADIUS:=0.25

static func build(g:Node3D)->void:
	var tarmac:Material=g.mat(Color("#344754"),0.79)
	var tile:Material=g.mat(Color("#576b74"),0.76)
	var brick:Material=g.mat(Color("#4b405d"),0.82)
	var trim:Material=g.mat(Color("#62536e"),0.69)
	var steel:Material=g.mat(Color("#20333d"),0.62)
	var mint:Material=g.mat(Color("#72e7bf"),0.65,0.60)
	var amber:Material=g.mat(Color("#ffd990"),0.55,0.66)
	var crate:Material=g.mat(Color("#7e5a4b"),0.73)
	g.box(g,Vector3(-19.21,-0.19,21.35),Vector3(8.63,0.23,22.3),tarmac)
	g.box(g,Vector3(-19.15,-0.041,21.35),Vector3(2.28,0.076,21.65),tile)
	for segment in WALLS:
		var middle:float=(segment.x+segment.y)*0.5
		var width:float=segment.y-segment.x
		g.box(g,Vector3(DIVIDER_X,1.32,middle),Vector3(0.46,2.64,width),brick)
		g.box(g,Vector3(DIVIDER_X,2.7,middle),Vector3(0.55,0.13,width),trim)
	for z in GATES:
		var gate_z:float=z
		g.box(g,Vector3(-16.50,0.002,gate_z),Vector3(3.24,0.017,2.72),tile)
		for dz in [-1.77,1.77]:
			g.box(g,Vector3(DIVIDER_X,1.40,gate_z+dz),Vector3(0.51,2.80,0.23),steel)
			g.box(g,Vector3(DIVIDER_X,2.46,gate_z+dz),Vector3(0.57,0.15,0.24),mint)
			g.box(g,Vector3(-17.07,0.017,gate_z+dz*0.72),Vector3(3.75,0.015,0.08),mint)
		g.box(g,Vector3(DIVIDER_X,2.88,gate_z),Vector3(0.55,0.23,3.68),steel)
		g.lamp(Vector3(-16.28,2.55,gate_z),Color("#72ffd5"),2.9,6.3)
		var sign:=Label3D.new()
		sign.text="SERVICE LANE" if gate_z<20.0 else "RETURN TO STREET"
		sign.font_size=42
		sign.pixel_size=0.007
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sign.modulate=Color("#a5fce0")
		g.add_child(sign)
		sign.position=Vector3(DIVIDER_X,3.21,gate_z)
	# Gap at z 22.2-26.0 opens the west service lane into the expanded district.
	g.box(g,Vector3(-23.55,1.58,16.2),Vector3(0.47,3.16,12.0),brick)
	g.box(g,Vector3(-23.55,1.58,29.2),Vector3(0.47,3.16,6.4),brick)
	for z in [10.52,32.02]:
		g.box(g,Vector3(-19.38,1.18,z),Vector3(8.41,2.36,0.43),brick)
	for i in range(5):
		var z:=12.7+4.30*float(i)
		g.box(g,Vector3(-23.28,1.83,z),Vector3(0.10,0.96,2.38),trim)
		g.box(g,Vector3(-23.18,1.83,z),Vector3(0.07,0.65,1.90),steel)
		g.box(g,Vector3(-23.09,2.18,z),Vector3(0.20,0.13,1.41),amber)
		g.box(g,Vector3(-19.15,0.013,z),Vector3(0.085,0.015,1.61),amber)
	for z in [16.9,29.4]:
		g.box(g,Vector3(-22.66,0.49,z),Vector3(1.27,0.97,1.38),crate)
		g.box(g,Vector3(-22.66,0.94,z),Vector3(1.34,0.14,1.45),trim)
	g.lamp(Vector3(-21.5,2.63,20.75),Color("#ffbf78"),3.7,9.0)
	g.block_sign("LAUNDRY LOADING",Vector3(-19.29,1.88,10.79),Color("#ffdc9d"))

static func placement(old:Vector3,target:Vector3)->Vector3:
	var p:=target
	# Night open world continues west into the expanded district.
	p.x=maxf(-55.0,p.x)
	if p.x<DIVIDER_X and old.x>=DIVIDER_X and (p.z<10.99 or p.z>31.53):
		p.x=old.x
	# Keep the old service-lane clamp only inside that lane. The expanded
	# west district continues past x=-23.2 and along the full night street.
	if p.x<DIVIDER_X and p.x>=-23.2:
		p.z=clampf(p.z,10.99,31.53)
	if blocked(old,p):
		var slide_z:=Vector3(old.x,p.y,p.z)
		var slide_x:=Vector3(p.x,p.y,old.z)
		if not blocked(old,slide_z):
			return slide_z
		if not blocked(old,slide_x):
			return slide_x
		return old
	return p

static func blocked(a:Vector3,b:Vector3)->bool:
	if is_equal_approx(a.x,b.x) and is_equal_approx(a.z,b.z):
		return false
	var aa:=Vector3(a.x,0.55,a.z)
	var bb:=Vector3(b.x,0.55,b.z)
	for seg in WALLS:
		var wall:=AABB(Vector3(DIVIDER_X-0.23,0,seg.x),Vector3(0.46,2.64,seg.y-seg.x)).grow(RADIUS)
		if wall.intersects_segment(aa,bb)!=null:
			return true
	for z in [16.9,29.4]:
		var crate:=AABB(Vector3(-23.33,0,z-0.73),Vector3(1.34,0.96,1.46)).grow(RADIUS)
		if crate.intersects_segment(aa,bb)!=null:
			return true
	return false

static func needs_connection(a:Vector3,b:Vector3)->bool:
	return (a.x<DIVIDER_X)!=(b.x<DIVIDER_X)

static func connection(a:Vector3,b:Vector3)->Vector3:
	var z:float=GATES[0] if absf(a.z-GATES[0])+absf(b.z-GATES[0])<=absf(a.z-GATES[1])+absf(b.z-GATES[1]) else GATES[1]
	var west:=a.x<DIVIDER_X
	if absf(a.z-z)>0.72:
		return Vector3(DIVIDER_X+(-0.86 if west else 0.86),0,z)
	return Vector3(DIVIDER_X+(0.86 if west else -0.86),0,z)
