extends SceneTree
const Models:=preload("res://levels/arsenal_models.gd")
func _initialize()->void:run.call_deferred()
func run()->void:
	change_scene_to_file("res://menu/title.tscn")
	await scene_changed
	current_scene.play.pressed.emit()
	await scene_changed
	var g=current_scene
	var b=g.find_child("MysteryBox",true,false)
	if not b:
		push_error("No MysteryBox on Title → Play")
		quit(1)
		return
	var expected_keys:=["pistol","rifle","smg","heavy_rifle","ray_pistol","echo_resonator"]
	var ok:bool=b.KEYS==expected_keys and b.previews.size()==6
	var resources:=["night_pistol","patrol_rifle","compact_smg","heavy_carbine"]
	if not ok:
		quit(1)
		return
	for i in 4:
		var key:String=b.KEYS[i]
		var mount:Node3D=b.previews[i]
		var scene:PackedScene=Models.PACK_SCENES[key]
		var expected:String="res://art/weapons/%s.glb"%resources[i]
		ok=ok and scene.resource_path==expected
		if mount.get_child_count()!=1:
			ok=false
			continue
		var model:=mount.get_child(0) as Node3D
		ok=ok and mount.get_child_count()==1 and mount.transform.is_equal_approx(Transform3D.IDENTITY)
		ok=ok and model.scene_file_path==expected and model.position.is_zero_approx() and is_equal_approx(model.rotation.y,-PI/2.) and model.scale.is_equal_approx(Vector3.ONE*float(Models.PACK_SCALE[key]))
		b._show_result(i)
		for j in b.previews.size():ok=ok and b.previews[j].visible==(i==j)
		print(key,":",model.scene_file_path)
	var counts:=[0,0,0,0,0,0]
	for ticket in range(1,10001): counts[b.reward_slot(ticket)]+=1
	ok=ok and counts==[4500,3000,1700,325,150,325]
	ok=ok and b.previews[4].has_node("PrismEmitter/PrismCore") and b.previews[4].get_child_count()==1
	ok=ok and b.previews[5].has_node("EchoCrystal") and b.previews[5].get_child_count()==3
	ok=ok and b.lid==b.get_node_or_null("MysteryBoxHinge") and b.rim==b.get_node_or_null("RevealRim")
	ok=ok and b.get_node_or_null("CaseSpotlight") is SpotLight3D and b.lid.position.is_equal_approx(Vector3(0,.59,-.38))
	for i in 4:ok=ok and b.get_node_or_null("CaseFastener%d"%i) is MeshInstance3D
	print("NATIVE_BOX_PREVIEW_IDENTITY=",ok," slot weights=",counts)
	quit(0 if ok else 1)
