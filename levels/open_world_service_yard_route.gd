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

# Advance through two full-width clearance bands, retaining the center line until
# the trailing edge has passed. Approach from the street's clear center lane.
static func boss_portal(p:Vector3,target:Vector3)->Vector3:
	if p.z<111.8 or maxf(p.z,target.z)<129.: return Vector3.INF
	var b:=region(target)
	if region(p)==b and absf(p.z-135.)>1.: return Vector3.INF
	if region(p)==b and (b==0 and p.x<=6.72 or b==2 and p.x>=17.68 or b==1 and p.x>=10.28 and p.x<=14.12): return Vector3.INF
	for wall:float in [8.50,15.90] if b>region(p) or (b==2 or (b==1 and p.x<10.25)) else [15.90,8.50]:
		var target_inside:=b >= (1 if wall<10 else 2)
		var sign_x:=1. if target_inside else -1.
		if (p.x-wall)*sign_x>=1.78: continue
		if (target.x-wall)*sign_x<0.0: continue
		if target_inside and p.x<wall-1.78 or not target_inside and p.x>wall+1.78:
			if absf(p.z-135.)>.35:
				var approach:=p.x
				if wall<10 and p.x<wall and p.z<132.: approach=minf(p.x,3.95)
				return Vector3(approach,p.y,135.)
		return Vector3(wall+sign_x*1.82,p.y,135.)
	return Vector3.INF

static func clear_sweep(boxes:Array,old:Vector3,to:Vector3)->bool:
	var low:=Vector3(1.55,-.08,1.55)
	var start:=AABB(old-low,Vector3(3.10,3.82,3.10))
	var finish:=AABB(to-low,start.size)
	var hull:=start.merge(finish)
	for wall:AABB in boxes:
		if not hull.intersects(wall): continue
		# A native street step can leave the wider guard overlapping a lamp before
		# the yard guide owns motion. Permit only a strictly separating step.
		if not start.intersects(wall): return false
		var pad:=Vector3(1.55,0,1.55)
		var lo:=wall.position-pad
		var hi:=wall.end+pad
		var was:=minf(minf(old.x-lo.x,hi.x-old.x),minf(old.z-lo.z,hi.z-old.z))
		var now:=minf(minf(to.x-lo.x,hi.x-to.x),minf(to.z-lo.z,hi.z-to.z))
		if now>=was: return false
	return true
