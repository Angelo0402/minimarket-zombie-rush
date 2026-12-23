extends SceneTree
const FX:=preload("res://levels/organic_blood_fx.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var material:=StandardMaterial3D.new()
	var drops:Dictionary={}
	var splats:Dictionary={}
	var max_d:=0
	var max_s:=0
	var ok:=true
	for i in 35:
		var drop:=FX.droplet(holder,Vector3.ZERO,Vector3.ONE,material,i)
		var splat:=FX.splat(holder,Vector3.ZERO,Vector2.ONE,material,i,i%2==0)
		var d:=drop.mesh.get_faces().size()/3
		var s:=splat.mesh.get_faces().size()/3
		max_d=maxi(max_d,d)
		max_s=maxi(max_s,s)
		drops[drop.mesh.get_instance_id()]=true
		splats[splat.mesh.get_instance_id()]=true
		ok=ok and d>0 and d<=100 and s>0 and s<=28 and drop.material_override==material and splat.material_override==material
	ok=ok and drops.size()==4 and splats.size()==4
	print("BLOOD mesh triangles ",max_d,"/",max_s," unique mesh resources ",drops.size(),"/",splats.size()," reuse/material budget ",ok)
	holder.free()
	quit(0 if ok else 1)
