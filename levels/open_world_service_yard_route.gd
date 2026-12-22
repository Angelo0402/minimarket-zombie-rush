extends RefCounted
## A local chase guide only, not a new director or a movement authority.
static func region(p:Vector3)->int:
	if p.z<=129.0 or p.z>=144.0: return 0
	return 2 if p.x>=15.9 else (1 if p.x>=8.5 else 0)

static func portal(p:Vector3,target:Vector3)->Vector3:
	var a:=region(p)
	var b:=region(target)
	if a==b or p.z<111.8 or maxf(p.z,target.z)<129.0: return Vector3.INF
	var inward:=b>a
	var wall:=8.5 if (a==0 or (a==1 and not inward)) else 15.9
	var side:=1.0 if inward else -1.0
	# Approach from well inside the current space; turn only inside the clear aisle.
	var x:=wall+side*.92
	if absf(p.z-135.)>.8:
		x=wall-side*.92
		if a==0: x=minf(x,p.x)
	return Vector3(x,p.y,135.)
