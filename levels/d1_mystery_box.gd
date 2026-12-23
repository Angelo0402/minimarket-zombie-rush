extends Node3D
## Original in-run arcade box: no real money, checkpoint, or UI-driven payout.
const PRICE := 30
const ROLL_SECONDS := 4.5
const HERE := Vector3(-2.40,0.0,-8.35)
const SOLID := AABB(Vector3(-3.04,0.0,-8.79),Vector3(1.28,0.77,0.91))
const TIERS := ["Common","Uncommon","Rare","Ultra","Epic"]
const KEYS := ["pistol","rifle","smg","burst_rifle","heavy_rifle","sniper"] # Angelo: solo pack aprobado, sin ray/echo viejos
const UPPER := [4500,7500,9200,9850,10000]
const TINTS := [Color("#f0f1f5"),Color("#72ea88"),Color("#63b8ff"),Color("#c481ff"),Color("#ffcf61")]
const ArsenalModels := preload("res://levels/arsenal_models.gd")
const BoxArt := preload("res://levels/d1_mystery_box_art.gd")

var game:Node3D
var state:=&"closed"
var roll_elapsed:=0.0
var pressed_offer:=&""
var pressed_roll:=-1
var roll_count:=0
var claim_count:=0
var reward_key:=""
var rarity:=""
var reward_index:=-1
var roll_rng:=RandomNumberGenerator.new()
var display_index:=-1
var remaining:=0.0
var visual_age:=0.0
var lid:Node3D
var rim:MeshInstance3D
var previews:Array[Node3D]=[]
var display_root:Node3D
var lamp:OmniLight3D
var button:Button
var open_audio:AudioStreamPlayer3D
var music_audio:AudioStreamPlayer3D
var reveal_audio:AudioStreamPlayer3D
var finger:=-1
var mouse_held:=false
var pad_owner:=-1

static func tier_index(ticket:int)->int:
	for i in UPPER.size():
		if clampi(ticket,1,10000)<=UPPER[i]:
			return i
	return 0

# Draw once: Ultra splits burst/heavy, Epic is sniper. All six are pack GLBs.
static func reward_slot(ticket:int)->int:
	var tier:=tier_index(ticket)
	if tier==3:
		return 3 if ticket<=9525 else 4
	return 5 if tier==4 else tier

func setup(host:Node3D)->void:
	name="MysteryBox"
	game=host
	position=HERE
	host.add_child(self)
	Input.joy_connection_changed.connect(_pad_connection_changed)
	var art:Dictionary=BoxArt.build(game,self)
	lid=art.lid
	rim=art.rim
	game.map_boxes.append(SOLID)
	display_root=Node3D.new()
	display_root.name="FloatingReward"
	display_root.position=Vector3(0,1.28,0.19)
	add_child(display_root)
	for key in KEYS:
		var mount:=Node3D.new()
		display_root.add_child(mount)
		# Every preview instantiates the same approved pack GLB and grip
		# transform as the held model. No legacy ray/echo previews.
		mount.name="RewardMount_"+key
		ArsenalModels.build(game,mount,key)
		mount.hide()
		previews.append(mount)
	lamp=OmniLight3D.new()
	lamp.position=Vector3(0,0.93,0.23)
	lamp.omni_range=2.9
	lamp.light_energy=0.0
	lamp.shadow_enabled=false
	add_child(lamp)
	button=Button.new()
	button.text="OPEN BOX  $%d" % PRICE
	button.focus_mode=Control.FOCUS_NONE
	game.ui.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	button.offset_left=-95
	button.offset_right=95
	button.offset_top=-125
	button.offset_bottom=-77
	button.mouse_filter=Control.MOUSE_FILTER_IGNORE # Raw input owns the complete gesture.
	button.hide()
	open_audio=_player(_audio(0,0.36))
	music_audio=_player(_audio(1,ROLL_SECONDS))
	reveal_audio=_player(_audio(2,0.47))

func near()->bool:
	return game.health > 0 and is_instance_valid(game.player) and not game.changing_map and not game.intro_playing and not game.resetting_run and not game.day_chapter_active and not get_tree().paused and game.player.position.z>HERE.z+0.52 and game.player.position.distance_to(HERE)<2.10

func handle(e:InputEvent)->bool:
	# Own only a contextual Y press and its release, never a global controller binding.
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_Y:
		if pad_owner==e.device:
			if not e.pressed:
				pad_owner=-1
			return true
		if not e.pressed or pad_owner>=0:
			return false
		if not button.visible or not near() or game.health<=0 or (is_instance_valid(game.upgrade_kiosk) and game.upgrade_kiosk.opened):
			return false
		if state!=&"closed" and state!=&"reveal":
			return false
		pad_owner=e.device
		interact()
		return true
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		var over:=button.visible and button.get_global_rect().has_point(e.position)
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return over or finger>=0
		if e.pressed and over:
			if not mouse_held and finger<0:
				mouse_held=true
				pressed_offer=state
				pressed_roll=roll_count
			return true
		if not e.pressed and mouse_held:
			mouse_held=false
			if not e.canceled and over and state==pressed_offer and pressed_roll==roll_count:
				interact()
			return true
	if e is InputEventScreenDrag and e.index==finger:
		return true
	if e is InputEventScreenTouch:
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return mouse_held or (button.visible and button.get_global_rect().has_point(e.position))
		if (not e.pressed or e.canceled) and e.index==finger:
			finger=-1
			if not e.canceled and pressed_offer==state and pressed_roll==roll_count and button.visible and button.get_global_rect().has_point(e.position):
				interact()
			return true
		if e.pressed and not e.canceled and button.visible and button.get_global_rect().has_point(e.position):
			if finger<0 and not mouse_held:
				finger=e.index
				pressed_offer=state
				pressed_roll=roll_count
			return true
	return false

func _pad_connection_changed(device:int,connected:bool)->void:
	if not connected and pad_owner==device:
		pad_owner=-1

func cancel_pointer()->void:
	pad_owner=-1
	finger=-1
	mouse_held=false
	pressed_offer=&""
	pressed_roll=-1

func mouse_over(e:InputEvent)->bool:
	return e is InputEventMouseButton and button.visible and button.get_global_rect().has_point(e.position)

func interact()->bool:
	if game.has_method("coop_is_guest") and game.coop_is_guest():
		if near(): game.coop_request("mystery:d1")
		return true
	if not near():
		return false
	if state==&"reveal":
		# Mark consumed before touching inventory to prevent any event replay.
		state=&"closing"
		remaining=0.40
		if game.claim_mystery_weapon(reward_key,rarity):
			claim_count+=1
		else:
			game.money+=PRICE
			game.announce("BOX REFUNDED",1.2)
		_hide_result()
		game.refresh()
		return true
	if state!=&"closed":
		return false
	if int(game.money)<PRICE:
		game.announce("NEED $%d" % PRICE,1.2)
		return false
	var ticket:=roll_rng.randi_range(1,10000)
	var picked:=reward_slot(ticket)
	var key:String=KEYS[picked]
	if not game.can_claim_mystery_weapon(key):
		return false
	state=&"rolling"
	reward_key=key
	rarity=TIERS[tier_index(ticket)]
	reward_index=picked
	roll_elapsed=0.0
	roll_count+=1
	game.money-=PRICE
	_show_result(0)
	open_audio.play()
	music_audio.play()
	game.refresh()
	return true

func coop_apply_state(s:String,key:String,tier:String,idx:int) -> void:
	state=StringName(s); reward_key=key; rarity=tier; reward_index=idx
	if state==&"rolling": roll_elapsed=0.0; _show_result(0); open_audio.play(); music_audio.play()
	elif state==&"reveal": _show_result(maxi(0,idx)); music_audio.stop()
	elif state==&"closed": _hide_result(); lid.rotation.x=0.0
	elif state==&"closing": remaining=0.40; _hide_result()
func _process(dt:float)->void:
	if not is_instance_valid(button):
		return
	button.visible=near() and (state==&"closed" or state==&"reveal")
	button.text="TAKE WEAPON" if state==&"reveal" else "OPEN BOX  $%d" % PRICE
	visual_age+=dt
	match state:
		&"rolling":
			roll_elapsed=minf(ROLL_SECONDS,roll_elapsed+dt)
			lid.rotation.x=-1.20*smoothstep(0.0,0.32,roll_elapsed)
			display_root.rotation.y=visual_age*5.6
			display_root.position.y=1.28+0.09*sin(visual_age*7.0)
			if roll_elapsed>=ROLL_SECONDS:
				state=&"reveal"
				_show_result(reward_index)
				music_audio.stop()
				reveal_audio.play()
			else:
				_show_result(int(floor(roll_elapsed/0.18))%KEYS.size())
		&"reveal":
			display_root.rotation.y+=dt*1.55
			display_root.position.y=1.33+0.085*sin(visual_age*3.6)
		&"closing":
			remaining=maxf(0.0,remaining-dt)
			lid.rotation.x=-1.20*smoothstep(0.0,0.40,remaining)
			if remaining<=0.0:
				state=&"closed"

func _show_result(index:int)->void:
	if index==display_index:
		return
	if display_index>=0:
		previews[display_index].hide()
	display_index=index
	previews[index].show()
	var tint:Color=TINTS[[0,1,2,3,3,4][index]]
	lamp.light_color=tint
	lamp.light_energy=1.12
	BoxArt.paint_rim(rim,tint,0.45)

func _hide_result()->void:
	if display_index>=0:
		previews[display_index].hide()
	display_index=-1
	lamp.light_energy=0.0
	BoxArt.paint_rim(rim,Color("#263446"),0.0)

func constrain(old:Vector3,to:Vector3)->Vector3:
	var bounds:=SOLID.grow(0.26)
	var a:=old+Vector3.UP*0.52
	var b:=to+Vector3.UP*0.52
	if bounds.has_point(a):
		return old if bounds.has_point(b) and b.distance_squared_to(bounds.get_center())<a.distance_squared_to(bounds.get_center()) else to
	if bounds.has_point(b) or bounds.intersects_segment(a,b)!=null:
		var slide:=Vector3(to.x,to.y,old.z)
		if not bounds.has_point(slide+Vector3.UP*0.52):
			return slide
		return old
	return to

func _player(stream:AudioStreamWAV)->AudioStreamPlayer3D:
	var voice:=AudioStreamPlayer3D.new()
	voice.stream=stream
	voice.max_distance=8.0
	voice.volume_db=-12.0
	voice.position.y=0.75
	add_child(voice)
	return voice

static func _audio(mode:int,sec:float)->AudioStreamWAV:
	# Original synthesized percussion, roulette notes and reveal chime.
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=12000
	var count:=roundi(sec*float(clip.mix_rate))
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var phase:=0.0
	var notes:=[143.0,190.0,170.0,226.0,213.0,285.0]
	for i in count:
		var t:=float(i)/float(clip.mix_rate)
		var f:=t/sec
		var rate:=lerpf(126.0,56.0,f)
		var envelope:=exp(-f*6.0)*smoothstep(0.0,0.018,t)
		if mode==1:
			var slot:=int(floor(t/0.21))
			rate=notes[slot%notes.size()]
			envelope=exp(-fposmod(t,0.21)*12.0)*(1.0-smoothstep(sec-0.25,sec,t))*0.49
		elif mode==2:
			rate=374.0 if f<0.38 else 502.0
			envelope=(1.0-smoothstep(0.45,1.0,f))*smoothstep(0.0,0.014,t)
		phase+=TAU*rate/float(clip.mix_rate)
		var s:=(sin(phase)*0.70+sin(phase*2.02)*0.14+sin(phase*3.96)*0.08)*envelope
		bytes.encode_s16(i*2,roundi(s*13500.0))
	clip.data=bytes
	return clip
