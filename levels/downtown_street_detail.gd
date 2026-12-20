extends RefCounted
## Additive daytime art. Uses Downtown's shared material batches.
const A:=preload("res://levels/day_arcadia.gd")

static func dress(r:Node3D,b:Dictionary)->void:
	_shelter(r,b)
	_storefronts(r,b)
	for i in range(48):
		var side:float=-1.0 if i%2==0 else 1.0
		var p:=Vector3(side*(6.1+absf(sin(i*3.54))*1.46),0.077,174.0+absf(cos(i*2.21))*3.3)
		var color:String=["gold","bark_light","leaf2","brown"][i%4]
		A.slab(b,color,p,Vector3(0.063+(i%5)*0.017,0.008,0.052),i*0.81)
	# Overlapping boughs strengthen the existing directional tree shade.
	for center in [Vector3(7.8,3.4,161.9),Vector3(8.8,3.38,170),Vector3(9.4,3.42,177.6),Vector3(-8.9,3.52,178.6)]:
		for i in range(9):
			var angle:=i*TAU/9.0
			var p:Vector3=center+Vector3(cos(angle)*1.02,sin(i*2.4)*0.30,sin(angle)*1.23)
			var shade:String=["leaf1","leaf2","leaf3"][i%3]
			A.form(b,shade,p,Vector3(1.10,0.32,0.82),Basis.from_euler(Vector3(0.13,angle,0.19)))

static func _shelter(r:Node3D,b:Dictionary)->void:
	# Existing bench remains the only seating in the walk-through.
	for z in [177.47,179.02]:
		A.slab(b,"metal",Vector3(-8.73,0.29,z),Vector3(0.075,0.47,0.075))
	for j in range(4):
		A.slab(b,"bark_light",Vector3(-8.68,0.63+j*0.082,178.25),Vector3(0.051,0.055,2.07))
	var p:=Vector3(-8.78,1.38,176.72)
	A.slab(b,"metal",p,Vector3(0.66,1.43,0.07))
	A.slab(b,"navy",p+Vector3(0,0,-0.041),Vector3(0.57,1.33,0.02))
	A.slab(b,"aqua",p+Vector3(0,0.37,-0.055),Vector3(0.45,0.32,0.012))
	A.slab(b,"ivory",p+Vector3(0,-0.30,-0.056),Vector3(0.45,0.50,0.012))
	A.label(r,p+Vector3(0,0.42,-0.07),"RIDE 02",0.0028)
	# Transit-map landmark: an original blue ribbon leads toward Riverfront.
	A.label(r,p+Vector3(0,0.32,-0.075),"RIVERFRONT",0.0016)
	for i in range(4):
		A.slab(b,"blue",p+Vector3(-0.14+i*0.08,0.023+sin(i)*0.047,-0.069),Vector3(0.10,0.043,0.015),0.0)
	for i in range(5):
		A.slab(b,"navy",p+Vector3(0,-0.154-i*0.071,-0.067),Vector3(0.34-i*0.018,0.022,0.011))
	# Glass-look rear panel highlights aren't opaque across the entry.
	for s in [-1,1]:
		A.slab(b,"silver",Vector3(-9.103,1.42,178.25+s*0.69),Vector3(0.025,1.27,0.037))
		A.form(b,"aqua",Vector3(-9.083,1.44,178.25+s*0.48),Vector3(0.013,0.053,1.0),Basis(Vector3.RIGHT,0.65))

static func _storefronts(r:Node3D,b:Dictionary)->void:
	for row in [
		[16.2,173.4,"MORNING MARKET","FRESH PRODUCE","rust"],
		[-14.3,176.85,"RIVERA TRANSIT","DOWNTOWN  /  ROUTE 02","navy"]
	]:
		var x:float=row[0]
		var z:float=row[1]
		var color:String=row[4]
		# Flush retail panels on the existing collision, not in the sidewalk.
		for j in range(3):
			var xp:=x-2.72+j*2.72
			A.slab(b,"metal",Vector3(xp,1.17,z-0.085),Vector3(2.33,1.68,0.047))
			A.slab(b,"glass",Vector3(xp,1.18,z-0.112),Vector3(2.14,1.51,0.018))
			A.slab(b,"glass_hi",Vector3(xp,1.6,z-0.125),Vector3(2.12,0.39,0.014))
			A.slab(b,"silver",Vector3(xp,1.17,z-0.136),Vector3(0.042,1.54,0.016))
			for k in range(3):
				A.slab(b,"stain",Vector3(xp,0.18+k*0.052,z-0.102),Vector3(2.12,0.022,0.021))
		A.slab(b,color,Vector3(x,2.17,z-0.145),Vector3(3.86,0.18,0.052))
		A.label(r,Vector3(x,2.17,z-0.179),row[3],0.0034)
