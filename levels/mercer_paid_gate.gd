extends Node3D
## Campaign D1, local in-run wallet only. No round event connects to the purchase.
const PRICE := 40
const CENTER := Vector3(10.45,0.0,33.48)
const HALF_WIDTH := 1.42
const WALL_Z := 33.48
const WALL_THICKNESS := 0.32
const H := 2.80
const GAP := AABB(Vector3(9.03,0.0,33.32),Vector3(2.84,2.60,0.32))
var game:Node3D
var purchased := false
var is_open := false
var bars:Node3D
var prompt:Button
var light:MeshInstance3D
var wallet_sound:AudioStreamPlayer
var static_spans:Array[Vector2] = [Vector2(-15.18,-7.40),Vector2(7.40,9.03),Vector2(11.87,15.18)]

func setup(host:Node3D) -> void:
	game=host
	name="MercerPaidGate"
	game.add_child(self)
	var metal:Material=game.mat(Color("#3c525a"),0.54,0.0,0.35)
	var concrete:Material=game.mat(Color("#414952"),0.83)
	var orange:Material=game.mat(Color("#ffb962"),0.49,0.64)
	var dark:Material=game.mat(Color("#222b37"),0.54)
	for span in static_spans:
		game.box(game,Vector3((span.x+span.y)*0.5,H*0.5,WALL_Z),Vector3(span.y-span.x,H,WALL_THICKNESS),concrete)
	for side in [-1.0,1.0]:
		game.box(game,CENTER+Vector3(side*(HALF_WIDTH+0.10),H*0.50,0),Vector3(0.20,H,0.48),metal)
	game.box(game,CENTER+Vector3(0,2.72,0),Vector3(3.25,0.20,0.49),metal)
	light=game.box(self,CENTER+Vector3(1.57,1.43,-0.24),Vector3(0.09,0.12,0.05),orange)
	bars=Node3D.new()
	bars.position=CENTER
	add_child(bars)
	for i in range(9):
		game.box(bars,Vector3(-1.29+float(i)*0.3225,1.30,0),Vector3(0.078,2.54,0.15),metal)
	for y in [0.13,1.04,2.53]:
		game.box(bars,Vector3(0,y,0),Vector3(2.84,0.14,0.19),dark)
	game.map_boxes.append(GAP)
	wallet_sound=AudioStreamPlayer.new()
	wallet_sound.stream=load("res://audio/cashin_coins.ogg")
	add_child(wallet_sound)

func setup_input() -> void:
	var overlay:=CanvasLayer.new()
	overlay.layer=5
	add_child(overlay)
	prompt=Button.new()
	prompt.text="OPEN GATE  $%d" % PRICE
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-94
	prompt.offset_right=94
	prompt.offset_top=-140
	prompt.offset_bottom=-92
	prompt.focus_mode=Control.FOCUS_NONE
	prompt.hide()
	prompt.pressed.connect(try_purchase)

func _process(_dt:float) -> void:
	if is_instance_valid(prompt):
		prompt.visible=in_range() and not purchased

func in_range() -> bool:
	return is_instance_valid(game.player) and not game.changing_map and not game.resetting_run and not game.intro_playing and not game.day_chapter_active and game.player.position.distance_to(CENTER)<2.1

func pointer_blocks(point:Vector2) -> bool:
	return is_instance_valid(prompt) and prompt.visible and prompt.get_global_rect().has_point(point)

func try_purchase() -> bool:
	if purchased or not in_range():
		return false
	if int(game.money)<PRICE:
		game.announce("NEED $%d" % PRICE,1.4)
		return false
	purchased=true
	game.money-=PRICE
	game.refresh()
	wallet_sound.play()
	_start_lift()
	return true

## Apply the separately authorized dev-session purchase to this held map.
func open_developer_replica() -> bool:
	if not is_instance_valid(game) or not game.dev_entry_built or purchased or is_open:
		return false
	purchased=true
	_start_lift()
	return true

func _start_lift() -> void:
	var lift:=create_tween().bind_node(self).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	lift.tween_property(bars,"position:y",2.58,0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift.parallel().tween_property(bars,"scale:y",0.07,0.50).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lift.tween_callback(_finish_open)

func _finish_open() -> void:
	is_open=true
	game.map_boxes.erase(GAP)
	light.material_override=game.mat(Color("#83efaf"),0.49,0.8)

## Approach from the correct side before committing to the central opening.
## There is never an alternate portal across the fenced west service route.
func pursuit_waypoint(from:Vector3, goal:Vector3) -> Vector3:
	var north := from.z >= WALL_Z
	if north == (goal.z >= WALL_Z):
		return Vector3.INF
	var side := 1.0 if north else -1.0
	if not is_open or absf(from.x-CENTER.x)>0.64:
		return Vector3(CENTER.x,from.y,WALL_Z + side * 1.64)
	return Vector3(CENTER.x,from.y,WALL_Z - side * 1.64)

func in_pursuit_aperture(at:Vector3) -> bool:
	return is_open and absf(at.x-CENTER.x)<=0.68 and absf(at.z-WALL_Z)<2.10

func constrain(old:Vector3, to:Vector3) -> Vector3:
	var intervals:Array[Vector2]=static_spans.duplicate()
	if not is_open:
		intervals.append(Vector2(CENTER.x-HALF_WIDTH,CENTER.x+HALF_WIDTH))
	for span in intervals:
		var hitbox:=AABB(Vector3(span.x,0.0,WALL_Z-WALL_THICKNESS*0.5),Vector3(span.y-span.x,H,WALL_THICKNESS)).grow(0.28)
		var a:=old+Vector3.UP*0.7
		var b:=to+Vector3.UP*0.7
		if hitbox.has_point(a):
			if absf(to.z-WALL_Z)<absf(old.z-WALL_Z) and hitbox.has_point(b):
				return Vector3(to.x,to.y,old.z)
		elif hitbox.has_point(b) or hitbox.intersects_segment(a,b)!=null:
			var same_side:=Vector3(to.x,to.y,old.z)
			if not hitbox.has_point(same_side+Vector3.UP*0.7):
				return same_side
			return old
	return to
