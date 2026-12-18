extends Node3D
## Cosmetic and D9 opt-in. No progression, input, hurt timing or camera writes.
const STAIN_COUNT:=96
const STAIN_PIXELS:=7
const BURST_COUNT:=8
const BURST_PIXELS:=6
const SCORE_LIFE:=0.84
const MONEY_LIFE:=0.92
# Design-space pixels: leave the score/wave/banner strip untouched and stay
# well above the thumb/button row in either camera.
const SCORE_HEADER_CLEAR:=180.0
const SCORE_FOOTER_CLEAR:=224.0
const SCORE_SIDE_GUTTER:=26.0
const BURST_LIFE:=0.28
const MAROON:=Color("#69253b")
const DEEP:=Color("#46182d")
const SPLASH:=Color("#db4760")
const GOLD:=Color("#ffd375")
const MINT:=Color("#a8e9cf")

var game:Node3D
var stains:MultiMesh
var spray:MultiMesh
var retained_stains:=0
var mark_cursor:=0
var burst_cursor:=0
var bursts:Array[Dictionary]=[]
var overlay:CanvasLayer
var score_label:Label
var money_label:Label
var score_gain:=0
var money_gain:=0
var score_world:=Vector3.ZERO
var score_projected:=false
var score_left:=0.0
var money_left:=0.0

func _ready()->void:
	stains=_batch("PersistentCartoonStains",STAIN_COUNT*STAIN_PIXELS,false)
	stains.visible_instance_count=0
	spray=_batch("LethalCartoonAccent",BURST_COUNT*BURST_PIXELS,true)
	for i:int in range(BURST_COUNT*BURST_PIXELS):
		spray.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ZERO),Vector3.ZERO))
	overlay=CanvasLayer.new()
	overlay.name="ArcadeEventOverlay"
	overlay.layer=4
	add_child(overlay)
	var root:=Control.new()
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(root)
	money_label=_make_label(root,"MoneyAward",.24,GOLD)
	score_label=_make_label(root,"ScoreAward",0.0,MINT)
	score_label.add_theme_font_size_override("font_size",29)

func _batch(node_name:String,count:int,flat:bool)->MultiMesh:
	var host:=MultiMeshInstance3D.new()
	host.name=node_name
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=BoxMesh.new()
	mesh.instance_count=count
	# Only the existing local D9 arena uses this decoration.
	mesh.custom_aabb=AABB(Vector3(-56,-1,-56),Vector3(112,12,112))
	host.multimesh=mesh
	host.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.89
	if flat:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	host.material_override=m
	add_child(host)
	return mesh

func _make_label(parent:Control,node_name:String,col:float,tint:Color)->Label:
	var label:=Label.new()
	label.name=node_name
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.anchor_left=col
	label.anchor_right=col
	label.offset_left=-140
	label.offset_right=140
	label.offset_top=86
	label.offset_bottom=123
	label.pivot_offset=Vector2(140,18)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",32)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_outline_color",Color("#1b202c"))
	label.add_theme_constant_override("outline_size",9)
	parent.add_child(label)
	label.hide()
	return label

func stain(loc:Vector3)->void:
	if not loc.is_finite():
		return
	var slot:=mark_cursor%STAIN_COUNT
	mark_cursor+=1
	retained_stains=mini(retained_stains+1,STAIN_COUNT)
	var ground:=Vector3(loc.x,0.037,loc.z)
	var angle:=float(slot)*2.399963
	for i:int in range(STAIN_PIXELS):
		var phi:=angle+float(i)*2.399963
		var offset:=Vector3(cos(phi)*(.21+float(i)*.065),float(i)*.001,sin(phi)*(.18+float(i)*.052)) if i>0 else Vector3.ZERO
		var dims:=Vector3(.68,.007,.46) if i==0 else Vector3(.42-float(i)*.041,.007,.33-float(i)*.032)
		var index:=slot*STAIN_PIXELS+i
		var pose:=Basis(Vector3.UP,phi)*Basis.from_scale(dims)
		stains.set_instance_transform(index,Transform3D(pose,ground+offset))
		stains.set_instance_color(index,DEEP if i%3==2 else MAROON)
	stains.visible_instance_count=retained_stains*STAIN_PIXELS

func show_kill(at:Vector3,earned_score:int)->void:
	if earned_score<=0:
		return
	score_gain=(score_gain if score_left>0.0 else 0)+earned_score
	score_left=SCORE_LIFE
	score_label.text="+%d SCORE"%score_gain
	score_projected=at.is_finite()
	if score_projected:
		score_world=at+Vector3.UP*0.83
	_place_score(0.0)
	score_label.show()
	if at.is_finite():
		_spawn_burst(at+Vector3.UP*0.54)

func show_coin(amount:int)->void:
	if amount<=0:
		return
	money_gain=(money_gain if money_left>0.0 else 0)+amount
	money_left=MONEY_LIFE
	money_label.text="+$%d"%money_gain
	money_label.show()

func _spawn_burst(at:Vector3)->void:
	var slot:=burst_cursor%BURST_COUNT
	burst_cursor+=1
	for i:int in range(bursts.size()-1,-1,-1):
		if bursts[i].slot==slot:
			bursts.remove_at(i)
	bursts.append({"at":at,"slot":slot,"time":0.0})
	for k:int in range(BURST_PIXELS):
		spray.set_instance_color(slot*BURST_PIXELS+k,SPLASH if k%3==0 else MAROON)

func _step_sprays(dt:float)->void:
	for i:int in range(bursts.size()-1,-1,-1):
		var item:Dictionary=bursts[i]
		item.time+=dt
		var p:=clampf(float(item.time)/BURST_LIFE,0.0,1.0)
		var fan:float=1.0-(1.0-p)*(1.0-p)
		var base:Vector3=item.at
		var slot:int=item.slot
		for k:int in range(BURST_PIXELS):
			var a:=float(k)*2.399963+float(slot)*0.37
			var spread:=.38+float(k%3)*.13
			var at:=base+Vector3(cos(a)*spread*fan,.36*fan-.62*p*p,sin(a)*spread*fan)
			var scale:=Vector3.ONE*((.075+float(k%3)*.024)*(1.0-p))
			spray.set_instance_transform(slot*BURST_PIXELS+k,Transform3D(Basis(Vector3.UP,a+p)*Basis.from_scale(scale),at))
		if p>=1.0:
			bursts.remove_at(i)

func _pose_toast(label:Label,left:float,lifetime:float)->void:
	if left<=0.0:
		label.hide()
		return
	var elapsed:=lifetime-left
	var kick:=1.0+0.13*clampf(1.0-elapsed/.16,0.0,1.0)
	label.scale=Vector2.ONE*kick
	# Small motion in the award line only; the game screen and reticle never move.
	label.position.y=86.0-minf(1.0,elapsed/.23)*8.0
	label.modulate.a=clampf(left/.20,0.0,1.0)

func _place_score(elapsed:float)->void:
	var canvas:=score_label.get_parent() as Control
	var view:=canvas.size
	if view.x<=0.0 or view.y<=0.0:
		return
	var focus:=Vector2(view.x*0.64,view.y*0.43)
	if score_projected and is_instance_valid(game) and is_instance_valid(game.camera):
		var camera:Camera3D=game.camera
		if not camera.is_position_behind(score_world):
			var point:=camera.unproject_position(score_world)
			if point.is_finite():
				focus=point
	# Track the earned world's point with the current camera; padding accounts
	# for the full scaled label and existing outline at the peak kick.
	var padding:=score_label.size*score_label.scale*0.5+Vector2(8.0,8.0)
	var max_y:=maxf(SCORE_HEADER_CLEAR+padding.y,view.y-SCORE_FOOTER_CLEAR-padding.y)
	var y:=clampf(focus.y-26.0-minf(1.0,elapsed/0.23)*8.0,SCORE_HEADER_CLEAR+padding.y,max_y)
	var x:=focus.x
	if absf(y-view.y*0.5)<64.0 and absf(x-view.x*0.5)<padding.x+39.0:
		# Keep the award to one side of the aim point, even on a central kill.
		x=view.x*0.5+(padding.x+39.0)*(-1.0 if x<view.x*0.5 else 1.0)
	x=clampf(x,SCORE_SIDE_GUTTER+padding.x,maxf(SCORE_SIDE_GUTTER+padding.x,view.x-SCORE_SIDE_GUTTER-padding.x))
	score_label.pivot_offset=score_label.size*0.5
	score_label.position=Vector2(x,y)-score_label.pivot_offset

func _process(dt:float)->void:
	score_left=maxf(0.0,score_left-dt)
	money_left=maxf(0.0,money_left-dt)
	overlay.visible=is_instance_valid(game) and not game.intro_playing and not game.changing_map and not game.resetting_run and not get_tree().paused
	if overlay.visible and is_instance_valid(game.upgrade_kiosk) and game.upgrade_kiosk.opened:
		overlay.hide()
	_pose_toast(score_label,score_left,SCORE_LIFE)
	if score_left>0.0:
		_place_score(SCORE_LIFE-score_left)
	_pose_toast(money_label,money_left,MONEY_LIFE)
	_step_sprays(dt)
