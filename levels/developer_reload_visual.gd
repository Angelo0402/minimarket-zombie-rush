extends RefCounted
## DEV-only cosmetic gesture from an acknowledged host phase. Call once
## after native gait has rewritten both hands and before copying bones.

## Negative or nonfinite progress leaves the fresh native pose untouched.
static func pose(actor:Node3D,progress:float)->void:
	if not is_instance_valid(actor) or not is_finite(progress) or progress<0.0:
		return
	var right:=actor.get_node_or_null("Body/ArmR/Elbow/Hand") as Node3D
	var left:=actor.get_node_or_null("Body/ArmL/Elbow/Hand") as Node3D
	if right==null or left==null:
		return
	var p:=clampf(progress,0.0,1.0)
	var dip:=smoothstep(0.0,.19,p)*(1.0-smoothstep(.61,1.0,p))
	var reach:=smoothstep(.10,.37,p)*(1.0-smoothstep(.52,.91,p))
	var return_pulse:=sin(PI*clampf((p-.36)/.43,0.0,1.0))*dip
	_offset(right,Vector3(-.032,-.045,.042)*dip,Vector3(-.26,0.0,0.0)*dip)
	_offset(left,Vector3(.24,.025,-.12)*reach,Vector3(.20,0.0,0.0)*reach)
	if return_pulse>0.0:
		_offset(right,Vector3(0.0,.014,.002)*return_pulse,Vector3(.052,-.032,.044)*return_pulse)

static func _offset(hand:Node3D,offset:Vector3,rotation:Vector3)->void:
	var base:=hand.transform
	hand.transform=Transform3D(base.basis*Basis.from_euler(rotation),base.origin+offset)
