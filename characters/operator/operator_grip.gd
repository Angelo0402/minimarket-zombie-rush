extends BoneAttachment3D
## Only installed for the optional 42-bone operator. All lengths are metres.
const SIDEARM = preload("res://characters/operator/sidearm.glb")
# Source grip centre, uniform held scale, foregrip target in right grip space.
const FIT = {
 "pistol":[Vector3(-.005,-.054,0),1.0,Vector3(-.058,-.016,.008)],
 "rifle":[Vector3(.011,-.147,.011),.84,Vector3(0,.065,-.210)],
 "smg":[Vector3(-.015,-.144,0),.66,Vector3(0,.047,-.143)],
 "heavy_rifle":[Vector3(-.079,-.151,0),.82,Vector3(0,.061,-.219)],
 "burst_rifle":[Vector3(-.022,-.145,0),.84,Vector3(0,.058,-.206)],
 "sniper":[Vector3(-.019,-.107,0),.91,Vector3(0,.035,-.210)]
}
const AXES = Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
const REST_MAG = Vector3(.0,-.026,.002)
var rig:Skeleton3D
var anim:AnimationPlayer
var grip:Node3D
var mounts:Dictionary
var kind := "pistol"
var slide:Node3D
var slide_home:Vector3
var mag:Node3D
var spare:Node3D
var kick:=1.0
var pitch:=0.0
# Visual bore exits in original GLB space. Keep projectile collision independent.
const TIP = {
 "pistol":Vector3(-.184,.021,0), "rifle":Vector3(-.601,.001,.011),
 "smg":Vector3(-.252,.026,0), "heavy_rifle":Vector3(-.667,.005,0),
 "burst_rifle":Vector3(-.545,.002,0), "sniper":Vector3(-.959,-.03,0)
}
var phase:=-1.0
var bones:Dictionary={}
var support_goal:Vector3
var active_mag:Node3D

func install(s:Skeleton3D,a:AnimationPlayer,pistol:Node3D,rifle:Node3D,special:Dictionary)->void:
 rig=s
 anim=a
 name="OperatorRightHand"
 for i in rig.get_bone_count():
  bones[String(rig.get_bone_name(i))]=i
 rig.add_child(self)
 bone_name="weapon_socket_r"
 grip=Node3D.new()
 grip.name="Grip"
 add_child(grip)
 grip.basis=AXES.inverse()
 mounts=special.duplicate()
 mounts["pistol"]=pistol
 mounts["rifle"]=rifle
 for key in mounts:
  var mount:Node3D=mounts[key]
  mount.reparent(grip,false)
  mount.transform=Transform3D.IDENTITY
  if not FIT.has(key):
   mount.position=Vector3(0,.116,-.072)
   continue
  var model:=mount.get_node("PackWeapon_"+key) as Node3D
  if key=="pistol":
   mount.remove_child(model)
   model.queue_free()
   model=SIDEARM.instantiate()
   model.name="PackWeapon_pistol"
   mount.add_child(model)
   slide=model.find_child("Slide",true,false)
   slide_home=slide.position
  model.rotation=Vector3(0,-PI*.5,0)
  model.scale=Vector3.ONE*float(FIT[key][1])
  model.position=-(model.basis*Vector3(FIT[key][0]))
 mag=_magazine(pistol,"Magazine")
 spare=_magazine(pistol,"Spare")
 anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 step(0.0,0.0)

func _magazine(parent:Node3D,label:String)->Node3D:
 var holder:=Node3D.new()
 holder.name=label
 parent.add_child(holder)
 for end in [false,true]:
  var part:=MeshInstance3D.new()
  var shape:=BoxMesh.new()
  shape.size=Vector3(.034,.009,.046) if end else Vector3(.024,.086,.033)
  part.mesh=shape
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color("#272c31") if end else Color("#707985")
  mat.metallic=.52
  part.material_override=mat
  part.position.y=-.043 if end else 0.0
  holder.add_child(part)
 return holder

func select(key:String)->void:
 if key!=kind:
  kick=1.0
  kind=key
  step(0.0,0.0)

func muzzle()->Vector3:
 var model:Node3D=mounts[kind].get_node("PackWeapon_"+kind)
 return model.to_global(TIP[kind])

func _arm(side:String,goal:Vector3,rot:Basis)->void:
 var upper:int=bones["upper_arm"+side]
 var lower:int=bones["forearm"+side]
 var hand:int=bones["hand"+side]
 var shoulder:=rig.get_bone_global_pose(upper).origin
 var wrist:=goal-rot.y*.065
 var axis:=(wrist-shoulder).normalized()
 var reach:=clampf(wrist.distance_to(shoulder),.05,.53799)
 var pole:=Vector3(.75 if side=="_r" else -.75,-1,.56)
 var along:=(reach*reach+.283*.283-.255*.255)/(2*reach)
 var elbow:=shoulder+axis*along+pole.slide(axis).normalized()*sqrt(maxf(0,.283*.283-along*along))
 wrist=shoulder+axis*reach
 _segment(upper,shoulder,elbow)
 _segment(lower,elbow,wrist)
 rig.set_bone_global_pose(hand,Transform3D(rot,wrist))

func _segment(index:int,start:Vector3,finish:Vector3)->void:
 var z:=(start-finish).normalized()
 var y:=z.cross(Vector3.RIGHT).normalized()
 rig.set_bone_global_pose(index,Transform3D(Basis(y.cross(z),y,z),start))

func step(dt:float,reload_left:float)->void:
 anim.advance(dt)
 var host:=rig.get_parent()
 while host!=null and not host.has_meta("character_id"):
  host=host.get_parent()
 if host!=null:
  # Locomotion clip owns the legs; keep a little chest follow so the
  # weapon hold is not a frozen mannequin while the feet move.
  var chest:=int(bones.get("chest",-1))
  if chest>=0:
   var bob:=float(host.get_meta("loco_bob",0.0))
   var pose:=rig.get_bone_pose_rotation(chest)
   rig.set_bone_pose_rotation(chest,pose*Quaternion(Vector3.RIGHT,bob*5.2))
 kick+=dt
 phase=clampf(1.0-reload_left/.32,0,1) if kind=="pistol" and reload_left>0 else -1.0
 var t:=phase
 var lift:=smoothstep(0,.16,t)*(1-smoothstep(.85,1,t))
 var recoil:=sin(PI*minf(1.0,kick/.17)) if t<0 else 0.0
 var short:=kind in ["pistol","ray_pistol"]
 var shoulder:Vector3=rig.get_bone_global_pose(bones["upper_arm_r"]).origin
 var elevation:=clampf(pitch,-.27,.26)*(1.0-lift)
 var aim:=Basis(Vector3.RIGHT,elevation+.12*lift+.086*recoil)
 var right:=shoulder+Basis(Vector3.RIGHT,elevation)*Vector3(-.155 if short else -.088,-.018-.082*lift+.009*recoil,(-.451 if short else -.271)+.055*lift+.018*recoil)
 _arm("_r",right,aim*AXES)
 var socket:Transform3D=rig.get_bone_global_pose(bones["weapon_socket_r"])
 var space:=Transform3D(socket.basis*AXES.inverse(),socket.origin)
 var hold:Vector3=FIT[kind][2] if FIT.has(kind) else Vector3(0,.018,-.19)
 var target:=hold
 var pull:=.047*smoothstep(.79,.865,t)*(1-smoothstep(.865,.915,t))
 slide.position=slide_home+Vector3.RIGHT*pull
 var bottom:=Vector3(0,-.096,.006)
 var out:=bottom+Vector3(0,-.118,.014)
 var pocket:=space.affine_inverse()*Vector3(-.234,.94,-.195)
 var latch:=Vector3(-.041,.077,-.012+pull)
 if t>=0.0:
  var times:=[0.0,.085,.15,.30,.425,.47,.56,.68,.74,.79,.865,.93,1.0]
  var pts:=[hold,bottom+Vector3(-.06,0,0),bottom,out,pocket,pocket,out,bottom,Vector3(-.122,-.035,.012),latch,latch,latch+Vector3(-.064,0,0),hold]
  for i in range(1,times.size()):
   if t<=times[i]:
    target=Vector3(pts[i-1]).lerp(pts[i],smoothstep(times[i-1],times[i],t))
    break
 support_goal=space*target
 _arm("_l",support_goal,aim*AXES)
 mag.visible=t<.425
 spare.visible=t>=.45
 active_mag=mag if t<.425 else spare
 mag.position=REST_MAG
 spare.position=REST_MAG
 if t>=.15 and t<=.68:
  var support:=rig.get_bone_global_pose(bones["weapon_support_l"])
  active_mag.position=space.affine_inverse()*support.origin+REST_MAG-bottom
 # Force the attachment into the same evaluation as the arms, including frame zero.
 transform=socket
