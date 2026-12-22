extends SceneTree

func _initialize():
 var errors := 0
 for file in OS.get_cmdline_user_args():
  var state := GLTFState.new()
  var doc := GLTFDocument.new()
  if doc.append_from_file(file,state)!=OK:
   errors+=1
   continue
  var root_node := doc.generate_scene(state)
  get_root().add_child(root_node)
  var skeleton: Skeleton3D = root_node.find_children("*","Skeleton3D",true,false)[0]
  var mesh: MeshInstance3D = root_node.find_children("*","MeshInstance3D",true,false)[0]
  var ok := skeleton.get_bone_count()==42 and skeleton.find_bone("weapon_socket_r")>=0 and skeleton.find_bone("weapon_support_l")>=0 and mesh.mesh.get_surface_count()==1
  var bounds := mesh.mesh.get_aabb()
  ok = ok and abs(bounds.size.y-1.63)<0.00001 and abs(bounds.position.y)<0.00001
  var clips := 0
  if file.ends_with("_motion.glb"):
   var player: AnimationPlayer = root_node.find_children("*","AnimationPlayer",true,false)[0]
   clips = player.get_animation_list().size()
   ok = ok and clips==60
   for anim in player.get_animation_list():
    player.play(anim)
    for t in [0.0,0.25,0.5,0.75,1.0]:
     player.seek(player.get_animation(anim).length*t,true)
     for i in skeleton.get_bone_count():
      if not skeleton.get_bone_global_pose(i).is_finite():ok=false
    if anim in ["reload_pistol","reload_rifle","revive_receive","repair_window"]:
     print(anim," seconds=",player.get_animation(anim).length)
  print(file.get_file()," ",bounds," bones=",skeleton.get_bone_count()," clips=",clips," ok=",ok)
  if not ok:errors+=1
  root_node.free()
 print("PROOF errors=",errors)
 quit(1 if errors else 0)
