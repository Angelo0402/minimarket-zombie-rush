extends RefCounted
const B=preload("res://levels/interior_detail_batch.gd")

static func apply(art:Node3D)->void:
	var wall:Array=[]
	var edge:Array=[]
	var frame:=Color("#3f4943")
	var chalk:=Color("#e4dfbd")
	var yellow:=Color("#d2ac53")
	var jade:=Color("#49695d")
	var gray:=Color("#8e9989")
	var oil:=Color("#484a3f")
	# Repeated utility boxes and small paper timetables mark the non-playable wall.
	for i in range(5):
		var z:=-4.66+5.14*float(i)
		B.add(wall,Vector3(7.249,0.48,z),Vector3(0.18,0.61,0.87),frame)
		B.add(wall,Vector3(7.146,0.49,z),Vector3(0.047,0.49,0.76),gray)
		B.add(wall,Vector3(7.108,0.58,z-0.26),Vector3(0.023,0.073,0.14),yellow)
		for strip in range(4):
			B.add(wall,Vector3(7.111,0.36+0.054*float(strip),z+0.15),Vector3(0.022,0.031,0.29),frame)
		if i%2==0:
			B.add(wall,Vector3(7.258,1.54,z+1.05),Vector3(0.12,0.72,1.12),frame)
			B.add(wall,Vector3(7.187,1.54,z+1.05),Vector3(0.04,0.65,1.01),chalk)
			B.add(wall,Vector3(7.158,1.75,z+1.05),Vector3(0.018,0.103,0.915),jade)
			B.caption(art,Vector3(7.140,1.75,z+1.05),-90.0,"TIMETABLE",0.0028,chalk)
			for n in range(4):
				for col in range(3):
					B.add(wall,Vector3(7.155,1.59-0.093*float(n),z+0.75+float(col)*0.30),Vector3(0.013,0.019,0.213),frame)
	# Safety paint, scuffed dirty tile edges, carriage serials and door warnings.
	for i in range(38):
		var z:=-6.57+0.667*float(i)
		var x:=-5.74+float((i*19)%11)*1.05
		if absi(i%6-3)>1:
			B.add(edge,Vector3(x,0.001,z),Vector3(0.27+float(i%3)*0.12,0.003,0.016),oil)
			B.add(edge,Vector3(x+0.131,0.002,z+0.033),Vector3(0.093,0.003,0.034),oil)
	for z:float in [-5.35,0.32,7.63,13.32]:
		for s:float in [-1.0,1.0]:
			B.add(edge,Vector3(-6.50,0.010,z+s*0.51),Vector3(0.22,0.012,0.07),yellow)
			B.add(wall,Vector3(-7.412,1.28,z+s*0.60),Vector3(0.026,0.17,0.105),yellow)
		B.caption(art,Vector3(-7.408,1.15,z),90.0,"KEEP CLEAR",0.0025,chalk)
	for z:float in [-4.18,8.83]:
		B.add(wall,Vector3(-7.406,1.082,z),Vector3(0.028,0.19,0.44),frame)
		B.caption(art,Vector3(-7.385,1.087,z),90.0,"02-B",0.00365,chalk)
	B.caption(art,Vector3(3.84,1.64,-7.287),0.0,"EXIT  /  PLATFORM  02",0.0041,chalk)
	B.finish(art,wall,"StationMountedMaintenance")
	B.finish(art,edge,"StationFloorWear")
