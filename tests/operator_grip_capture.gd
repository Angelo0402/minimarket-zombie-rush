extends SceneTree
## Standalone PRUEBA. A separate inspection camera follows the real player in D1.
const Chars = preload("res://characters/angelo/angelo_characters.gd")
var errors:=0
var worst:=0.0
var left_error:=0.0
var measured:=0
var previous:String
var game:Node
var out:String
var view:int
var focus:Camera3D
var samples:=PackedStringArray(["frame,state,weapon,right_mm,rotation_deg,left_mm,phase,mag_y,slide"])
func _initialize():
 call_deferred("run")

func run():
 var args=OS.get_cmdline_user_args()
 out=args[0]
 view=int(args[1])
 previous=Chars.selected_id()
 var chosen:String=Chars.OPERATOR_IDS[int(args[2])]
 Chars.select(chosen)
 var title=load("res://menu/title.tscn").instantiate()
 root.add_child(title)
 current_scene=title
 await process_frame
 title.play.pressed.emit()
 for i in 900:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.get("district")==1 and not current_scene.intro_playing:
   game=current_scene
   break
 Chars.select(previous)
 if not is_instance_valid(game) or not is_instance_valid(game.operator_grip):
  push_error("Operator did not spawn")
  quit(1)
  return
 var g=game
 var grip=g.operator_grip
 g.player.position=Vector3(-2.2,0,18.4)
 if g.player.get_meta("angelo_character_id")!=chosen:errors+=1
 print("SPAWN ",chosen," at ",g.player.position," socket ",grip.transform," slide ",grip.slide)
 if view>=0:
  focus=Camera3D.new()
  focus.near=.025
  focus.fov=38
  g.add_child(focus)
  focus.make_current()
  for n in g.find_children("*","CanvasLayer",true,false):n.visible=false
 var seen={}
 var phases={}
 var clips={}
 for j in 240:
  var state:="idle"
  g.stick=Vector2.ZERO
  if j>=18 and j<46:
   g.stick=Vector2(0,-.55)
   state="walk"
  elif j>=46 and j<72:
   g.stick=Vector2(0,-1)
   state="run"
  elif j>=72 and j<96:
   g.stick=Vector2(1,0)
   state="strafe"
  elif j>=96:state="aim"
  if j==96:g.aim(Vector2(0,-32))
  g.shoot_mouse=j>=111 and j<116
  if j==111:
   g.fire_cd=0.0
   g.fire()
  if j==141:
   g.pistol_ammo=0
   g.fire_cd=0
   g.fire()
  if j==182:
   g.rifle_ammo=20
   g.equip(true)
  if j in [201,220]:
   var k="smg" if j==201 else "heavy_rifle"
   g.upgrades[k]=true
   g.special_ammo[k]=10
   if not g.equip_special(k):errors+=1
  if j in [187,205,224]:
   g.fire_cd=0.0
   g.fire()
  if j>=111 and j<126:state="shoot"
  if j>=141 and j<161:state="reload"
  await process_frame
  if view>=0:
   var pos:Vector3=g.player.global_position
   var rot:Basis=g.player.global_basis
   var target=pos+rot*Vector3(0,1.15,-.23)
   var eye:Vector3=[Vector3(-.69,1.44,-1.91),Vector3(-1.73,1.32,-.42),Vector3(1.03,1.67,1.18),Vector3(-.71,1.36,-.93)][view]
   if view==3:target=pos+rot*Vector3(-.03,1.13,-.40)
   focus.global_position=pos+rot*eye
   focus.look_at(target)
   await RenderingServer.frame_post_draw
  clips[grip.anim.current_animation]=true
  var s:Skeleton3D=grip.rig
  var right:Transform3D=s.global_transform*s.get_bone_global_pose(s.find_bone("hand_r"))
  var expected=right*Transform3D(grip.AXES.inverse(),Vector3(0,.065,0))
  var mount:Node3D=grip.mounts[grip.kind]
  var weapon:Node3D=mount.get_node("PackWeapon_"+grip.kind)
  var p:Vector3=weapon.global_transform*Vector3(grip.FIT[grip.kind][0])
  var err:float=expected.origin.distance_to(p)*1000
  var ang:float=rad_to_deg(expected.basis.get_rotation_quaternion().angle_to((weapon.global_basis.orthonormalized()*Basis(Vector3.UP,PI/2)).get_rotation_quaternion()))
  var support:Vector3=s.get_bone_global_pose(s.find_bone("weapon_support_l")).origin
  var left:float=support.distance_to(grip.support_goal)*1000
  worst=maxf(worst,err)
  left_error=maxf(left_error,left)
  measured+=1
  if err>.05 or ang>.1 or left>.2 or not weapon.is_visible_in_tree():errors+=1
  if grip.phase>=0:
   if grip.active_mag.position.y<-.095:phases["out"]=true
   if grip.spare.visible:phases["new"]=true
   if grip.slide.position.x>grip.slide_home.x+.02:phases["slide"]=true
  seen[grip.kind]=true
  samples.append("%d,%s,%s,%.6f,%.5f,%.5f,%.4f,%.4f,%.4f"%[j,state,grip.kind,err,ang,left,grip.phase,grip.active_mag.position.y,grip.slide.position.x])
  if view>=0 and ((view==3 and j>=133 and j<=170) or (view!=3 and (j%3==0 or j in range(141,161)))):
   var im=root.get_texture().get_image()
   im.save_png(out.path_join("%03d.png"%j))
 var log=FileAccess.open(out.path_join(chosen+".csv"),FileAccess.WRITE)
 log.store_string("\n".join(samples))
 log.close()
 print("CLIPS ",clips)
 for expected_clip in ["aim_idle","walk_forward","run_forward","strafe_right","shoot_pistol","reload_pistol"]:
  if not clips.has(expected_clip):errors+=1
 if seen.size()!=4 or phases.size()!=3:errors+=1
 print("GRIP ",chosen," frames=",measured," max_mm=",worst," support_mm=",left_error," phases=",phases," seen=",seen," errors=",errors)
 quit(0 if errors==0 else 1)
