extends SceneTree

func machine(clips:Array)->AnimationNodeStateMachine:
 var sm := AnimationNodeStateMachine.new()
 var i := 0
 for name in clips:
  var item := AnimationNodeAnimation.new()
  item.animation=name
  sm.add_node(name,item,Vector2(260+(i%4)*240,60+floor(i/4.0)*94))
  i+=1
 return sm

func _initialize():
 call_deferred("run")

func run():
 var args=OS.get_cmdline_user_args()
 var state=GLTFState.new()
 var doc=GLTFDocument.new()
 if doc.append_from_file(args[0],state)!=OK:
  quit(1)
  return
 var model=doc.generate_scene(state)
 root.add_child(model)
 var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 var skel:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var tree=AnimationTree.new()
 model.add_child(tree)
 tree.anim_player=tree.get_path_to(player)
 tree.root_node=tree.get_path_to(model)
 tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var base=[]
 var top=[]
 for n in player.get_animation_list():
  if n.begins_with("shoot_") or n.begins_with("reload_") or n.begins_with("aim_") or n.begins_with("hit_") or n in ["flinch_back","throw_grenade","melee"]:
   top.append(n)
  else:
   base.append(n)
  if n.begins_with("run_") or n.begins_with("walk_") or n in ["idle","aim_idle","downed_idle","lobby_idle"]:player.get_animation(n).loop_mode=Animation.LOOP_LINEAR
 var mix=AnimationNodeBlendTree.new()
 mix.add_node("Body",machine(base),Vector2(-400,0))
 mix.add_node("Upper",machine(top),Vector2(-400,250))
 var layer=AnimationNodeBlend2.new()
 layer.filter_enabled=true
 var count=0
 var paths={}
 for name in player.get_animation_list():
  var reference=player.get_animation(name)
  for i in reference.get_track_count():
   var p:NodePath=reference.track_get_path(i)
   if paths.has(p) or p.get_subname_count()==0:continue
   var bone=skel.find_bone(p.get_subname(0))
   while bone>=0 and bone!=skel.find_bone("spine"):
    bone=skel.get_bone_parent(bone)
   if bone>=0:
    paths[p]=true
    layer.set_filter_path(p,true)
    count+=1
 mix.add_node("Mask",layer,Vector2(0,100))
 mix.connect_node("Mask",0,"Body")
 mix.connect_node("Mask",1,"Upper")
 mix.connect_node("output",0,"Mask")
 tree.tree_root=mix
 player.stop()
 tree.active=true
 var legs=tree.get("parameters/Body/playback")
 var upper=tree.get("parameters/Upper/playback")
 legs.start("run_forward")
 upper.start("shoot_pistol")
 tree.set("parameters/Mask/blend_amount",1.0)
 tree.advance(0.0)
 var leg=skel.find_bone("thigh_l")
 var arm=skel.find_bone("upper_arm_r")
 var a=skel.get_bone_pose_rotation(leg)
 var b=skel.get_bone_pose_rotation(arm)
 tree.advance(.08)
 var d=a.angle_to(skel.get_bone_pose_rotation(leg))
 var r=b.angle_to(skel.get_bone_pose_rotation(arm))
 var saved=ResourceSaver.save(mix,args[1])
 print("BODY=",base.size()," UPPER=",top.size()," MASK=",count," RUN_DELTA=",d," SHOOT_DELTA=",r," SAVE=",saved)
 var ok=d>.01 and r>.001 and count>0 and saved==OK and legs.get_current_node()=="run_forward" and upper.get_current_node()=="shoot_pistol"
 print("LAYERS ", "PASS" if ok else "FAIL")
 quit(0 if ok else 1)
