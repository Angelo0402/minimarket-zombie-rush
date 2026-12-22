extends SceneTree
class Studio:
 extends Node3D
 func mat(c:Color,rough:=.68,glow:=0.0,metal:=0.0)->StandardMaterial3D:
  var m=StandardMaterial3D.new()
  m.albedo_color=c
  m.roughness=rough
  m.metallic=metal
  m.emission_enabled=glow>0
  m.emission=c
  m.emission_energy_multiplier=glow
  return m
 func box(parent:Node3D,p:Vector3,size:Vector3,m:Material)->MeshInstance3D:
  var b=MeshInstance3D.new()
  b.mesh=BoxMesh.new()
  b.mesh.size=size
  b.material_override=m
  b.position=p
  parent.add_child(b)
  return b

func _initialize():
 call_deferred("run")
func run():
 root.msaa_3d=Viewport.MSAA_4X
 var args=OS.get_cmdline_user_args()
 var base=args[0]
 var art=load(args[1])
 var index=int(args[2])
 var dest=args[3]
 var frames=int(args[4])
 var g=Studio.new()
 root.add_child(g)
 var chest=Node3D.new()
 g.add_child(chest)
 var parts=art.build(g,chest)
 var pivot=Node3D.new()
 pivot.name="FloatingReward"
 chest.add_child(pivot)
 var items=[]
 for i in 4:
  var state=GLTFState.new()
  var doc=GLTFDocument.new()
  if doc.append_from_file(base.path_join("sidearm_%02d.glb"%i),state)!=OK:
   quit(1)
   return
  var weapon=doc.generate_scene(state)
  pivot.add_child(weapon)
  weapon.hide()
  items.append(weapon)
 var camera=Camera3D.new()
 g.add_child(camera)
 camera.current=true
 camera.fov=33
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#111925")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#a5bedb")
 env.ambient_light_energy=.34
 camera.environment=env
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-40,-31,0)
 sun.light_color=Color("#fff0da")
 sun.light_energy=.74
 sun.shadow_enabled=true
 g.add_child(sun)
 var lamp=OmniLight3D.new()
 lamp.position=Vector3(0,.72,.12)
 lamp.omni_range=2.1
 lamp.light_color=Color("#63dfff")
 g.add_child(lamp)
 g.box(g,Vector3(0,-.013,0),Vector3(30,.02,30),g.mat(Color("#101826")))
 for x in range(-6,7):
  g.box(g,Vector3(x*.6,0,-2.4),Vector3(.006,.003,9),g.mat(Color("#27343d")))
  g.box(g,Vector3(0,0,x*.6),Vector3(10,.003,.006),g.mat(Color("#27343d")))
 for j in 11:
  var h=.6+fmod(j*1.63,1.65)
  g.box(g,Vector3((j-5)*.63,h*.5,-3.74),Vector3(.584,h,.7),g.mat(Color("#09111c")))
  for k in 4:
   if (k+j)%3==0:continue
   g.box(g,Vector3((j-5)*.63-.1,h-.24*k-.18,-3.38),Vector3(.14,.067,.02),g.mat(Color("#244051"),.68,.32))
 var sparks=[]
 var glow=g.mat(Color("#94f1ff"),.4,1.9)
 for j in 27:
  var s=g.box(g,Vector3.ZERO,Vector3(.005,.011,.005),glow)
  sparks.append(s)
 var shown=-1
 var checks=0
 for frame in frames:
  var t=frame/20.0-.35
  var age=maxf(t,0)
  var lift=smoothstep(.13,.83,age)
  var k=-1 if t<.13 else int(age/.18)%4 if age<4.5 else index
  if k!=shown:
   if shown>=0:items[shown].hide()
   if k>=0:items[k].show()
   shown=k
  var visible_count=0
  for item in items:
   if item.visible:visible_count+=1
  if visible_count!=(0 if k<0 else 1):
   quit(2)
   return
  checks+=1
  parts.lid.rotation.x=-1.2*smoothstep(0,.32,age)
  var finish=smoothstep(4.45,5.28,age)
  var y=lerpf(1.28+.09*sin(age*7),1.33+.085*sin(age*3.6),finish)
  pivot.position=Vector3(0,lerpf(.29,y,lift),.19)
  pivot.rotation.y=minf(age,4.5)*5.6+maxf(0,age-4.5)*1.55
  for z in sparks.size():
   var rise=fmod(age*.49+.318*z,1.0)
   var spark=sparks[z]
   spark.position=Vector3(sin(5.17*z+.4*age)*(.43-.25*rise),.45+rise*1.04,cos(z*2.7)*.18)
   spark.scale=Vector3.ONE*maxf(.001,sin(PI*rise)*lift)
  lamp.light_energy=lift*(1.35+.24*sin(5*age))
  art.paint_rim(parts.rim,lamp.light_color,2*lift)
  var zoom=smoothstep(4.4,5.42,age)
  camera.position=Vector3(.81-.68*zoom,1.56+.06*sin(age),3.11-2.08*zoom)
  camera.look_at(Vector3(0,.78+.535*zoom,.07))
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  if im==null or im.save_png(dest.path_join("%03d.png"%frame))!=OK:
   quit(3)
   return
 print("SIDEARM ",index," frames=",checks," last=",shown," one_visible=PASS")
 quit(0)

