extends RefCounted
const B=preload("res://levels/interior_detail_batch.gd")

static func apply(art:Node3D)->void:
	var fixture:Array=[]
	var face:Array=[]
	var ink:=Color("#232138")
	var matt:=Color("#474257")
	var nickel:=Color("#958d98")
	var pale:=Color("#e0d4eb")
	var names:=["METEOR","TURBO","STAR GRID","BUBBLE"]
	for s:float in [-1.0,1.0]:
		var hue:=Color("#58ccda") if s<0 else Color("#d561a3")
		for k in range(4):
			var z:=-3.55+float(k)*3.30
			var x:=3.88*s
			# Real controls, sticker wear and glowing original pixel thumbnails.
			B.add(fixture,Vector3(x-0.394*s,1.232,z-0.23),Vector3(0.039,0.084,0.046),nickel)
			B.add(fixture,Vector3(x-0.397*s,1.285,z-0.23),Vector3(0.073,0.052,0.071),hue)
			for btn in range(3):
				B.add(fixture,Vector3(x-0.415*s,1.232,z+0.081*float(btn)),Vector3(0.071,0.030,0.057),pale if btn==0 else hue)
			B.add(fixture,Vector3(x-0.487*s,0.83,z+0.13),Vector3(0.018,0.22,0.21),nickel)
			B.add(fixture,Vector3(x-0.498*s,0.88,z+0.13),Vector3(0.014,0.027,0.110),ink)
			B.add(fixture,Vector3(x-0.498*s,0.75,z+0.13),Vector3(0.013,0.046,0.093),ink)
			for hit in range(3):
				B.add(fixture,Vector3(x-0.49*s,0.35+0.08*float(hit),z-0.41+0.025*float(hit)),Vector3(0.012,0.023,0.096-0.012*float(hit)),matt)
			for px in range(11):
				for py in range(5):
					if (px*7+k*3+py*11)%9<3:
						B.add(face,Vector3(x-0.322*s,1.394+0.051*float(py),z-0.28+float(px)*0.055),Vector3(0.011,0.030,0.033),hue if (px+py)%3!=0 else Color("#ffcb71"))
			B.caption(art,Vector3(x-0.319*s,1.823,z),-90.0*s,names[k],0.0028,Color("#f4effb"))
			# Worn thin footprint marker; central route remains open.
			B.add(fixture,Vector3(x-0.69*s,0.002,z),Vector3(0.057,0.006,0.87),matt)
		# Actual wall-mounted placards; no implication of usable buttons.
		for post in range(2):
			var z:=1.11+5.6*float(post)
			B.add(fixture,Vector3(7.25*s,1.88,z),Vector3(0.055,0.67,1.93),nickel)
			B.add(fixture,Vector3(7.205*s,1.88,z),Vector3(0.042,0.58,1.83),ink)
			B.add(face,Vector3(7.18*s,2.065,z),Vector3(0.011,0.060,1.64),hue)
			B.caption(art,Vector3(7.171*s,1.87,z),-90.0*s,"CABINETS 01-04" if s<0 else "HIGH SCORES",0.0044,pale)
	B.finish(art,fixture,"ArcadeWearAndControls")
	B.finish(art,face,"ArcadePixelsAndMarkers",true)
