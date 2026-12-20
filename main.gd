extends Node3D

const GamepadControls=preload("res://gamepad_controls.gd")
var gamepad:=GamepadControls.new()

@export var district:=1
@export var night_district:bool=false
const NightCombat=preload("res://levels/night_combat.gd")
const NightAtmosphere=preload("res://lighting/night_district_atmosphere.gd")
const NightHUD=preload("res://night_district_hud.gd")
var night_combat:Node3D
var night_hud:Control
const ArcadeWeaponXP=preload("res://arcade_weapon_xp.gd")
const ArcadeFeedback=preload("res://arcade_feedback.gd")
var arcade_weapon_xp:=ArcadeWeaponXP.new()
var arcade_feedback:Node3D
var arcade_frame_jolt:=0.0
var wave_mode:=true
const CombatEffects=preload("res://combat_effects.gd")
var fx: Node3D
var grenades:=2
var throw_button: Button
var grenade_sound: AudioStreamPlayer
var flame_fuel_clock:=0.0
const WestFirstAid=preload("res://levels/west_first_aid.gd")
const LostSupplyTag=preload("res://levels/lost_supply_tag.gd")
var lost_supply_tag:LostSupplyTag
const WestServiceLane=preload("res://levels/west_service_lane.gd")
const FrozenDepot=preload("res://levels/frozen_depot.gd")
const BoilerTunnels=preload("res://levels/boiler_tunnels.gd")
const Campaign=preload("res://levels/campaign_catalog.gd")
const Opening=preload("res://menu/opening.gd")
const CheckpointChest=preload("res://levels/checkpoint_chest.gd")
const WallWeapon=preload("res://levels/wall_weapon.gd")
var wall_weapon:Node3D
var flinch_tween:Tween
var flinch_visual_base:Dictionary={}
var flinch_count:=0
var opening:Node3D
var intro_playing:=false
const D1MysteryBox := preload("res://levels/d1_mystery_box.gd")
var mystery_box:Node3D
var chest:Node3D
var chest_rewards: Dictionary={}
var resetting_run:=false

const D1_SURVIVAL_ROUND_LIMIT := 100
const WAVES := [["walker","walker"],["walker","runner","runner"],["walker","runner","brute"]]
const CAMPAIGN_OPENERS := {
	5: [["walker","walker"],["walker","brute","walker"],["walker","runner","brute"]],
	6: [["walker","runner"],["runner","walker","runner"],["runner","brute","walker"]],
	7: [["walker","runner"],["walker","runner","walker"],["walker","brute","runner"]],
	8: [["walker","runner"],["runner","walker","brute"],["walker","brute","runner"]]
}
const CAMPAIGN_WAVE_CUES := {
	5: ["","  •  HEAVY CARGO","  •  FINAL HAUL"],
	6: ["  •  RUNNER","  •  RUNNER RUSH","  •  FINAL ROUND"],
	7: ["  •  PLATFORM ONE","  •  PLATFORM TWO","  •  LAST TRAIN"],
	8: ["  •  HIGH GROUND","  •  RELAY HOLD","  •  LAST STAND"]
}
const EXIT_X := 10.45
const EXIT_Z := 33.48
const ZombieVoices=preload("res://zombie_voices.gd")
var voices: Node3D
const HERO_EFFORTS := {"grunt":["real_grunt"],"pant":["real_pant"]}
const WORLD_AUDIO: StringName=&"World SFX"
const DUCK_DB:= -15.0
var hero_voice: AudioStreamPlayer
var world_bus:=0
var world_fade:Tween
var hero_clips: Dictionary={}
var hero_cooldowns: Dictionary={}
var hero_voice_until:=0.0
var hero_voice_priority:=0
var hero_indices: Dictionary={}
var hero_events: Dictionary={}

var listener: AudioListener3D
var last_chatter: Node3D
const ZombieAttackTimeline=preload("res://zombie_attack_timeline.gd")
const ZombieMotion=preload("res://zombie_motion.gd")
const ROUTE_DIVIDER:=Rect2(11.53,16.6,0.27,5.2)
const ALARM_DURATION:=7.0
const ALARM_COOLDOWN:=2.5
const ALARM_RADIUS:=14.0
var cars: Array[Dictionary]=[]
var alarm_car:=-1
var alarm_left:=0.0
var distracted_count:=0
var alarm_label: Label
const MapChange=preload("res://levels/level_transition.gd")
var wave_actors: Array[Node3D]=[]
var drops: Array[Node3D]=[]
var gate: Node3D
var gate_message: Label3D
var wave_delay:=-1.0
var wave_cleared:=false
var changing_map:=false
var stage_loader: CanvasLayer
var weapon_collected:=false
var banner: Label
var banner_left:=0.0

const PausePanel=preload("res://pause_panel.gd")
var pause_panel: CanvasLayer
var player: Node3D
var camera: Camera3D
var enemy: Node3D
var coin: Node3D
var light_flash: OmniLight3D
const ApprovedMuzzleFX=preload("res://muzzle_flash_vfx.gd")
var muzzle_sprite:ApprovedMuzzleFX
var ui: Control
var hint: Label
var reticle: Label
var fire_controls: Control
var pending_touch_shot:=false
const SPEED_BOOST_SECONDS:=30.0
const SPEED_FLOOR_SECONDS:=30.0
const SPEED_DROP_PER_1000:=50
const SpeedShoeArt := preload("res://levels/speed_shoe_art.gd")
const SPEED_BOOST_SCALE:=1.40
var speed_boost_left:=0.0
var player_dash:=preload("res://player_dash.gd").new()
var speed_pickup:Node3D
var speed_drop_rng:=RandomNumberGenerator.new()
var speed_pickup_sound:AudioStreamPlayer
var speed_label:Label
var touch_id := -1
var look_id := -1
var touch_start := Vector2.ZERO
var stick := Vector2.ZERO
var look_sensitivity := 1.0
var invert_look_x:=false
var invert_look_y:=false
var camera_extension:=-1.0
var camera_release_hold:=0.0
var rendered_aim_yaw:=INF
var rendered_aim_pitch:=INF
const CAMERA_CLEARANCE:=0.24
const CAMERA_RESTORE_SPEED:=7.6
const CAMERA_RESTORE_HOLD:=0.07
const SHOULDER_FOV:=69.0
const SHOULDER_BOOM:=Vector3(1.60,1.92,3.36)
const SHOULDER_LOOK_DOWN:=1.36
const SHOULDER_REFERENCE_ASPECT:=16.0/9.0
const SHOULDER_HIDE_NEAR:=1.02
const SHOULDER_SHOW_AFTER:=1.22
const TOUCH_RADIUS:=75.0
const SPRINT_MULTIPLIER:=1.40
const SPRINT_STICK_ON:=1.08
const SPRINT_STICK_OFF:=0.92
var keyboard_sprint:=false
var touch_sprint:=false
const TOUCH_DEAD_ZONE:=0.12
const MobileCombatHUD=preload("res://mobile_combat_hud.gd")
var mobile_combat_hud: Control
const ControlSettings=preload("res://menu/control_settings.gd")
var overhead_panels:Array[MeshInstance3D]=[]
var overhead_beams:Array[Dictionary]=[]
var yaw := 0.0
var pitch := 0.0
const UpgradeKiosk=preload("res://levels/upgrade_kiosk.gd")
var upgrade_kiosk:CanvasLayer
const ARMOR_MAX:=40
const ARMOR_PRICE:=30
const CAMPAIGN_SHOP_SECONDS:=30.0
var armor:=0
var armor_purchased:=false
const ArmorPlateArt:=preload("res://levels/armor_plate_art.gd")
const ARMOR_PLATE_RESTORE:=15
const ARMOR_PLATE_DROP_PER_1000:=70
const ARMOR_PLATE_FLOOR_SECONDS:=30.0
const ARMOR_PLATE_WAVE_CAP:=2
var armor_plate_drop_rng:=RandomNumberGenerator.new()
var armor_plate_pickup:Node3D
var armor_plate_wave:=-1
var armor_plates_generated_this_wave:=0
const SHOP_COSTS := {"minigun":30,"flame":40,"rapid":25,"extended_mag":18,"quick_reload":22,"coin_magnet":16}
const SPECIAL_CAPACITY := {"minigun":24,"flame":14}
const Arsenal=preload("res://arsenal_weapons.gd")
const ArsenalModels=preload("res://levels/arsenal_models.gd")
var burst_left:=0
var burst_delay:=0.0
var upgrades: Dictionary={}
var special_ammo: Dictionary={}
var special_weapon:=""
var special_meshes: Dictionary={}
var ammo_drops: Array[Node3D]=[]
const AMMO_DROP_CAP:=3
const AMMO_ROLL_PER_1000:=65
const AMMO_PICKUP_SECONDS:=30.0
var ammo_generated_wave:=-1
var ammo_generated_this_wave:=0
var ammo_guaranteed_generated:=false
var ammo_drop_rng:=RandomNumberGenerator.new()
const D1RoundBoss := preload("res://levels/d1_round_boss.gd")
const D1EnemyHealth := preload("res://levels/d1_enemy_health.gd")
const D1DogRound := preload("res://levels/d1_dog_round.gd")
const DogVisual := preload("res://dog_round_visual.gd")
const CrawlerVisual := preload("res://crawler_visual.gd")
const CRAWLER_HIT_BOX := AABB(Vector3(-0.41,0.04,-0.53),Vector3(0.82,0.54,1.25))
var dog_round:Node3D
var enemies_downed:=0
var flame_sound: AudioStreamPlayer
var minigun_rotor: Node3D
var shoot_touch:=-1
var shoot_mouse:=false
var switch_button: Button
const PISTOL_CAPACITY := 12
const RIFLE_CAPACITY := 9
const D1_RIFLE_MAG := 30
const D1_RIFLE_RESERVE := 30
var rifle_reserve:=0
var reload_state:=preload("res://basic_reload.gd").new()
const MARKET_WALL_POSE=preload("res://levels/market_wall_pose.gd")
const DOOR_Z := 9.03
const DOOR_HALF_WIDTH := 1.40
var ammo := PISTOL_CAPACITY
var pistol_ammo := PISTOL_CAPACITY
var rifle_ammo := 0
var using_rifle := false
var rifle_drop: Node3D
var rifle_pickup_notice_until:=-1.0
var rifle_mesh: Node3D
var pistol_mesh: Node3D
var rifle_sound: AudioStreamPlayer
var prism_sound: AudioStreamPlayer
var prism_glow: StandardMaterial3D
var health := 100
var money := 0
var wave := 1
var hits := 0
var fire_cd := 0.0
var attack_cd := 0.0
var tick := 0.0
var aim_desktop := false
var fire_sound: AudioStreamPlayer
var coin_sound: AudioStreamPlayer
var groan_cd := 0.35
var map_boxes: Array[AABB] = []
var minimarket_slice: RefCounted
const RooftopBoss=preload("res://levels/rooftop_boss.gd")
var roof_boss: Control
var shots_in_flight: Array[Dictionary] = []
var pistol_glow: StandardMaterial3D
var rifle_glow: StandardMaterial3D
var impact_glow: StandardMaterial3D
var blood_red: StandardMaterial3D
var blood_dark: StandardMaterial3D
var blood_floor: StandardMaterial3D
var blood_marks: Array[Node3D]=[]
var d1_floor_marks:MultiMeshInstance3D
var blood_hits:=0
var enemy_recoil := 0.0
var last_fallen: Node3D

func arcade_glow(color: Color) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=color
	return m

func build_audio() -> void:
	world_bus=AudioServer.get_bus_index(WORLD_AUDIO)
	if world_bus<0:
		AudioServer.add_bus()
		world_bus=AudioServer.get_bus_count()-1
		AudioServer.set_bus_name(world_bus,WORLD_AUDIO)
	AudioServer.set_bus_volume_db(world_bus,0.0)
	for car in cars:
		car.horn.bus=WORLD_AUDIO
	hero_voice=AudioStreamPlayer.new()
	hero_voice.volume_db=0.0
	add_child(hero_voice)
	for cue in HERO_EFFORTS:
		var bank: Array[AudioStream]=[]
		for clip in HERO_EFFORTS[cue]:
			bank.append(load("res://audio/hero/%s.wav" % clip) as AudioStream)
		hero_clips[cue]=bank
	hero_voice.finished.connect(end_hero_line)
	if uses_d1_speed_shoes():
		speed_pickup_sound=AudioStreamPlayer.new()
		speed_pickup_sound.name="SpeedPickupCue"
		speed_pickup_sound.volume_db=-15.0
		speed_pickup_sound.stream=_make_speed_pickup_chime()
		add_child(speed_pickup_sound)
	voices=ZombieVoices.new()
	add_child(voices)
	listener=AudioListener3D.new()
	camera.add_child(listener)
	listener.position=Vector3(0,-0.30,-1.20)
	listener.make_current()
	fire_sound=make_sound("res://audio/pistol_recorded.wav",-5.0)
	prism_sound=AudioStreamPlayer.new()
	prism_sound.name="PrismPulseCue"
	prism_sound.stream=make_prism_pulse_cue()
	prism_sound.volume_db=-11.0
	prism_sound.bus=WORLD_AUDIO
	add_child(prism_sound)
	prism_glow=arcade_glow(Color("#7affef"))
	rifle_sound=make_sound("res://audio/rifle_recorded.wav",-5.3)
	coin_sound=make_sound("res://audio/coin.wav",-2.5)
	grenade_sound=make_sound("res://audio/grenade_arcade.wav",-3.0)
	flame_sound=make_sound("res://audio/arcade_flame.wav",-9.0)
	var ambient_path:=Campaign.ambient_at(district)
	var hum:=make_sound(ambient_path,-25.0 if district>=3 else -23.0)
	hum.set_meta("ambient_source",ambient_path)
	var loop:=hum.stream.duplicate() as AudioStreamWAV
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin=0
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	hum.stream=loop
	hum.play()

func hero_react(cue: String, priority:=1) -> bool:
	if not hero_clips.has(cue) or tick<float(hero_cooldowns.get(cue,0.0)):
		return false
	if tick<hero_voice_until and priority<=hero_voice_priority:
		return false
	if is_instance_valid(world_fade):
		world_fade.kill()
	AudioServer.set_bus_volume_db(world_bus,DUCK_DB if cue=="grunt" else -7.0)
	var bank: Array=hero_clips[cue]
	var index:=int(hero_indices.get(cue,0))
	hero_voice.stream=bank[index%bank.size()]
	hero_voice.volume_db=-3.0 if cue=="grunt" else 0.0
	hero_indices[cue]=index+1
	hero_voice.play()
	hero_cooldowns[cue]=tick+(0.85 if cue=="grunt" else 5.0)
	hero_voice_until=tick+hero_voice.stream.get_length()+0.16
	hero_voice_priority=priority
	if OS.is_debug_build():
		hero_events[cue]=int(hero_events.get(cue,0))+1
	return true

func end_hero_line() -> void:
	if is_instance_valid(world_fade):
		world_fade.kill()
	world_fade=create_tween().bind_node(self)
	world_fade.tween_method(set_world_volume,AudioServer.get_bus_volume_db(world_bus),0.0,0.24)

func set_world_volume(db:float) -> void:
	AudioServer.set_bus_volume_db(world_bus,db)

func hurt_player(amount: int, attacker:=Vector3.INF) -> void:
	if amount<=0 or health<=0:
		return
	var before:=health
	var absorbed:=mini(armor,amount)
	armor-=absorbed
	health=maxi(0,health-(amount-absorbed))
	if health<before and night_district:
		arcade_frame_jolt=maxf(arcade_frame_jolt,0.19)
	if health>0 and (health<before or absorbed>0):
		flinch(attacker,amount)
		if attacker.is_finite() and is_instance_valid(combat_feedback_hud):
			combat_feedback_hud.show_hit(attacker)
		hero_react("grunt",2)
	if armor_purchased:
		refresh()

# Angelo: hit reaction, body recoils away from attacker, never absorbs silently.
func flinch(attacker:Vector3,amount:int)->void:
	if not is_instance_valid(player):
		return
	flinch_count+=1
	var body:=player.get_node_or_null("Body") as Node3D
	if body==null:
		return
	if is_instance_valid(flinch_tween):
		flinch_tween.kill()
	_apply_hero_flinch(0.0,Vector3.ZERO,0.0)
	flinch_visual_base.clear()
	var targets:Dictionary={"body":body,"head":body.get_node_or_null("Head")}
	var rig:=player.get_node_or_null("CharacterSkeleton") as Skeleton3D
	if rig!=null:
		for slot in ["Spine","Arm_L","Arm_R"]:
			targets[slot]=rig.get_node_or_null("Visual_"+slot+"/Courier_"+slot)
	for key in targets:
		var node:=targets[key] as Node3D
		if is_instance_valid(node):
			flinch_visual_base[key]={"node":node,"rest":node.transform}
	var away:=Vector3.BACK
	if attacker.is_finite():
		var flat:=player.global_position-attacker
		flat.y=0.0
		if flat.length_squared()>0.001:
			away=flat.normalized()
	var local:=away.rotated(Vector3.UP,-player.rotation.y)
	var strength:=clampf(0.35+float(amount)*0.02,0.4,0.85)
	_apply_hero_flinch(0.55,local,strength)
	flinch_tween=create_tween().bind_node(body)
	flinch_tween.tween_method(_apply_hero_flinch.bind(local,strength),0.55,1.0,0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flinch_tween.tween_method(_apply_hero_flinch.bind(local,strength),1.0,0.0,0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flinch_tween.tween_callback(func()->void: flinch_visual_base.clear())

func _apply_hero_flinch(weight:float,away:Vector3,strength:float)->void:
	var gain:=weight*strength
	var lean:=Vector3(away.z*0.38,-away.x*0.08,-away.x*0.31)*gain
	var retreat:=Vector3(away.x*0.16,0.036,away.z*0.16)*gain
	var reloading_now:=reload_state.kind!=&""
	for key in flinch_visual_base:
		var record:Dictionary=flinch_visual_base[key]
		var node:=record.node as Node3D
		if not is_instance_valid(node):
			continue
		var pose:Transform3D=record.rest
		var offset:=Vector3.ZERO
		var rotation:=Vector3.ZERO
		match key:
			"body":
				if not reloading_now:
					offset=retreat
					rotation=lean
			"Spine":
				if reloading_now:
					offset=retreat*0.52
					rotation=lean*0.40
			"head":
				rotation=Vector3(away.z*0.26,away.x*0.13,-away.x*0.23)*gain
			"Arm_L","Arm_R":
				var side:=1.0 if key=="Arm_R" else -1.0
				rotation=Vector3(-0.17-away.z*0.08,side*0.05,side*(0.10+side*away.x*0.06))*gain
		var turn:=Basis.from_euler(rotation)
		if key=="body":
			var waist:=Vector3(0,0.68,0)
			offset+=pose.basis*(waist-turn*waist)
		pose.origin+=offset
		pose.basis=pose.basis*turn
		node.transform=pose

func update_hero_breath() -> void:
	if health>0 and health<=25:
		hero_react("pant")

func make_sound(path: String, db: float) -> AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.stream=load(path) as AudioStream
	p.volume_db=db
	p.bus=WORLD_AUDIO
	add_child(p)
	return p

func groan(target: Node3D=enemy, _tone: float=1.0) -> void:
	if not is_instance_valid(target):
		return
	zombie_voice(target,"near")

func zombie_voice(actor: Node3D, event: String, delay:=0.0) -> void:
	if not is_instance_valid(actor) or not is_instance_valid(voices):
		return
	var kind:String=actor.get_meta("kind","walker")
	var anchor:=actor.global_position+Vector3.UP*1.30*actor.scale.y
	if delay<=0.0:
		voices.cue(kind,event,anchor)
	else:
		# Let the transient from the recorded gunshot clear before the voice.
		get_tree().create_timer(delay,false).timeout.connect(voices.cue.bind(kind,event,anchor))


func mat(c: Color, rough:=0.68, glow:=0.0, metal:=0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=rough
	m.metallic=metal
	if glow>0.0:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=glow
	return m

func box(parent: Node3D, pos: Vector3, dim: Vector3, material: Material) -> MeshInstance3D:
	if parent==self and dim.y>=0.12:
		map_boxes.append(AABB(pos-dim*0.5,dim))
	var b := MeshInstance3D.new()
	var geom := BoxMesh.new()
	geom.size=dim
	b.mesh=geom
	b.material_override=material
	b.position=pos
	parent.add_child(b)
	return b

func lamp(pos: Vector3, c: Color, energy:float, reach:float) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=pos
	l.light_color=c
	l.light_energy=energy
	l.omni_range=reach
	add_child(l)
	return l

## The opt-in local map barrier can construct authored D1 in a private
## viewport. It never starts a run or consumes normal title/checkpoint data.
var dev_entry_profile:Dictionary={}
var dev_entry_built:=false

func configure_developer_entry(character_id:String,preset:int)->bool:
	if not OS.is_debug_build() or is_inside_tree() or district!=1 or not wave_mode or night_district:
		return false
	var rules:=preload("res://coop/coop_session.gd")
	if not rules.valid_character(character_id) or not rules.valid_preset(preset):
		return false
	dev_entry_profile={"character":character_id,"preset":preset}
	process_mode=Node.PROCESS_MODE_DISABLED
	return true

func _ready() -> void:
	var inert:=not dev_entry_profile.is_empty()
	if not inert:
		Input.joy_connection_changed.connect(_gamepad_connection)
	var controls_config:=ConfigFile.new()
	if controls_config.load("user://settings.cfg")==OK:
		set_look_sensitivity(float(controls_config.get_value("controls","look_sensitivity",1.0)))
		invert_look_x=bool(controls_config.get_value("controls","invert_look_x",false))
		invert_look_y=bool(controls_config.get_value("controls","invert_look_y",false))
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("#1e2a60")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#96a9db")
	env.environment.ambient_light_energy=0.65
	if district==3:
		env.environment.background_color=Color("#3e6289")
		env.environment.ambient_light_color=Color("#b4dbf2")
		env.environment.ambient_light_energy=0.82
		env.environment.fog_enabled=true
		env.environment.fog_light_color=Color("#668eaa")
		env.environment.fog_density=0.022
	elif district==4:
		env.environment.background_color=Color("#14131f")
		env.environment.ambient_light_color=Color("#9d8296")
		env.environment.ambient_light_energy=0.52
		env.environment.fog_enabled=true
		env.environment.fog_light_color=Color("#32222a")
		env.environment.fog_density=0.035
	add_child(env)
	pistol_glow=arcade_glow(Color("#ffe78a"))
	rifle_glow=arcade_glow(Color("#ff9e4f"))
	impact_glow=arcade_glow(Color("#fbee91"))
	blood_red=arcade_glow(Color("#fa344c"))
	blood_dark=arcade_glow(Color("#b82640"))
	blood_floor=mat(Color("#38171e") if night_district else Color("#8c1931"),0.58,0.035 if night_district else 0.10)
	if district==1:
		if mercer_north_open():
			d1_floor_marks=preload("res://levels/d1_floor_marks.gd").new()
			add_child(d1_floor_marks)
		if wave_mode and not night_district:
			dog_round=D1DogRound.new()
			dog_round.setup(self,env.environment)
		build_room()
		build_street()
		if wave_mode:
			minimarket_slice=preload("res://levels/minimarket_slice.gd").new()
			minimarket_slice.build(self)
			build_block_extension()
			MarketBlock.build(self)
			if mercer_north_open():
				var north_street:=NorthStreet.build(self)
				preload("res://levels/mercer_north_skyline.gd").build(self,north_street)
				north_repair_window=RepairWindow.new()
				north_repair_window.setup(self,true)
			preload("res://levels/mercer_plaza_night_detail.gd").build(self)
			build_route_guides()
			WestServiceLane.build(self)
			build_exit()
			preload("res://lighting/street_wet_look.gd").apply(self, env)
			preload("res://levels/street_facade.gd").new().build(self)
	elif district==2:
		build_service_lot()
		build_local_gate()
	elif district==3:
		FrozenDepot.build(self)
		build_local_gate()
		build_snow()
	elif district==4:
		var boiler:=BoilerTunnels.new()
		add_child(boiler)
		boiler.build(self)
	elif district>=5:
		Campaign.build_geometry(district,self,env)
	if district>=4 and has_next_district():
		build_local_gate()
	if allows_legacy_day_chapter():
		chapter_world=env
		set_meta(&"chapter_id","mercer_square")
		for n in get_children():
			if n is Node3D and n!=env:
				chapter_night_nodes.append(n)
	player=Node3D.new()
	add_child(player)
	player.position=Vector3(0,0,16.1)
	character(player,false)
	# The original courier is cosmetic and must validate the existing rig
	# before it can replace legacy visuals in actual D1 gameplay.
	var courier_installed := false
	if district==1 and wave_mode and not night_district:
		var player_rig := player.get_node_or_null("CharacterSkeleton") as Skeleton3D
		if player_rig!=null:
			courier_installed=preload("res://levels/hero_original_visual.gd").install(player,player_rig)
			if courier_installed:
				player.set_meta(&"hero_original_enabled",true)
	if district==1 and wave_mode:
		# Day geometry is loaded only on the first confirmed departure. Later
		# departures remount the cached layer; ordinary walking never loads it.
		if is_instance_valid(chapter_world):
			CHAPTER_WAYFINDER.build(self,false,Vector3(-3.4,0,61.5))
			chapter_night_nodes.append(get_node("SunlineDepartureWayfinder"))
		if not courier_installed and (allows_legacy_day_chapter() or night_district):
			preload("res://levels/day_reference_outfit.gd").install(self,player)
	if district==1 and not night_district and not courier_installed:
		preload("res://levels/shop_reference_outfit.gd").install(self,player)
	var explicit_lobby_look:=false
	if courier_installed and mercer_north_open():
		var look:=dev_entry_profile if inert else preload("res://wardrobe/lobby_look_profile.gd").read()
		if not look.is_empty():
			var character_ids:=preload("res://coop/coop_session.gd").CHARACTERS
			explicit_lobby_look=preload("res://wardrobe/lobby_look_visual.gd").apply(player,character_ids.find(String(look.character)),int(look.preset))
			if explicit_lobby_look:
				player.set_meta(&"lobby_character_id",look.character)
				player.set_meta(&"lobby_preset_id",look.preset)
	preload("res://wardrobe/wardrobe_fit.gd").install(player,false,not explicit_lobby_look)
	equip(false)
	if district==1:
		place_rifle()
		wall_weapon=WallWeapon.new()
		wall_weapon.game=self
		wall_weapon.position=WallWeapon.POS
		add_child(wall_weapon)
	camera=Camera3D.new()
	camera.fov=SHOULDER_FOV
	camera.current=true
	add_child(camera)
	light_flash=lamp(Vector3.ZERO,Color("#ffb44b"),0.0,3.2)
	muzzle_sprite=ApprovedMuzzleFX.new()
	add_child(muzzle_sprite)
	muzzle_sprite.configure(self,light_flash)
	build_ui()
	if district==1 and wave_mode and not night_district:
		mystery_box=D1MysteryBox.new()
		mystery_box.setup(self)
	for window in d1_repair_windows():
		window.setup_input()
	if is_instance_valid(paid_gate):
		paid_gate.setup_input()
	if is_instance_valid(chapter_world):
		build_chapter_travel_ui()
	if district==1:
		shop_interactions=preload("res://levels/shop_interactions.gd").install(self)
	pause_panel=PausePanel.new()
	add_child(pause_panel)
	pause_panel.paused.connect(reset_controls)
	if night_district:
		night_combat=NightCombat.new()
		night_combat.name="NightCombat"
		add_child(night_combat)
		var atmosphere:=NightAtmosphere.new()
		add_child(atmosphere)
		atmosphere.configure(self,env)
		night_hud=NightHUD.attach(self)
		arcade_feedback=ArcadeFeedback.new()
		arcade_feedback.game=self
		add_child(arcade_feedback)
	if not inert:
		build_audio()
	fx=CombatEffects.new()
	fx.game=self
	add_child(fx)
	if not inert:
		if wave_mode:
			start_wave()
		else:
			spawn_enemy()
	move_camera()
	if wave_mode and (district==1 or night_district):
		upgrade_kiosk=UpgradeKiosk.new()
		upgrade_kiosk.night_intermission=night_district
		add_child(upgrade_kiosk)
	if district==1 and wave_mode:
		var aid:=WestFirstAid.new()
		aid.name="WestFirstAid"
		aid.game=self
		add_child(aid)
		var cache:=preload("res://levels/west_ammo_cache.gd").new()
		cache.name="WestAmmoCache"
		cache.game=self
		add_child(cache)
		lost_supply_tag=LostSupplyTag.new()
		lost_supply_tag.game=self
		lost_supply_tag.name="LostSupplyTag"
		add_child(lost_supply_tag)
	if inert:
		# Some standalone menus set PROCESS_MODE_ALWAYS in their ready
		# callbacks. Freeze those too before the first viewport frame.
		for child in find_children("*","Node",true,false):
			if child.process_mode!=Node.PROCESS_MODE_INHERIT:
				child.process_mode=Node.PROCESS_MODE_DISABLED
		set_process_input(false)
		set_process_unhandled_input(false)
		set_process_unhandled_key_input(false)
		refresh()
		dev_entry_built=true
		return
	if district==1 and get_tree().has_meta("play_intro"):
		get_tree().remove_meta("play_intro")
		begin_intro()
	if district>=2:
		if get_tree().has_meta("restore_checkpoint"):
			get_tree().remove_meta("restore_checkpoint")
			restore_run_checkpoint()
		call_deferred("setup_checkpoint")

func use_night_arc()->void:
	if not night_district or not is_instance_valid(night_combat) or changing_map or resetting_run or get_tree().paused:
		return
	if night_combat.discharge(self):
		refresh()

func begin_intro()->void:
	intro_playing=true
	apply_camera_projection()
	opening=Opening.new()
	add_child(opening)
	opening.begin(self)

func _attach_wall_button(b:Button)->void:
	if is_instance_valid(ui) and is_instance_valid(b) and b.get_parent()==null:
		ui.add_child(b)

func setup_checkpoint()->void:
	if resetting_run or is_instance_valid(chest):
		return
	var prior:Dictionary=get_tree().get_meta("run_checkpoint",{})
	if int(prior.get("district",0))!=district:
		get_tree().remove_meta("run_checkpoint")
		save_checkpoint(false)
	chest=CheckpointChest.new()
	chest.game=self
	chest.position=Vector3(-2.3,0,15.1)
	add_child(chest)
	if district==1 and not is_instance_valid(wall_weapon):
		wall_weapon=WallWeapon.new()
		wall_weapon.game=self
		wall_weapon.position=WallWeapon.POS
		add_child(wall_weapon)

func save_checkpoint(claimed:bool)->void:
	var existing:Dictionary=get_tree().get_meta("run_checkpoint",{}).duplicate()
	existing.merge({"district":district,"claimed":claimed, "money":money, "pistol":pistol_ammo, "rifle":rifle_ammo,
		"equipped":using_rifle,"grenades":grenades, "upgrades":upgrades.duplicate(), "special_ammo":special_ammo.duplicate(),
		"special_weapon":special_weapon,"has_rifle":weapon_collected,"rewards":chest_rewards.duplicate()},true)
	get_tree().set_meta("run_checkpoint",existing)

func restore_run_checkpoint()->void:
	var state:Dictionary=get_tree().get_meta("run_checkpoint",{})
	health=100
	grenades=int(state.get("grenades",2))
	money=int(state.get("money",0))
	pistol_ammo=int(state.get("pistol",PISTOL_CAPACITY))
	rifle_ammo=int(state.get("rifle",0))
	upgrades=state.get("upgrades",{}).duplicate()
	special_ammo=state.get("special_ammo",{}).duplicate()
	chest_rewards=state.get("rewards",{}).duplicate()
	weapon_collected=state.get("has_rifle",false)
	equip(state.get("equipped",false))
	equip_special(state.get("special_weapon",""))
	announce("CHECKPOINT RESTORED")
	refresh()

func restart_run()->void:
	if resetting_run:
		return
	resetting_run=true
	reset_controls()
	call_deferred("perform_restart")

func perform_restart()->void:
	var tree:=get_tree()
	if tree==null:
		return
	var snapshot:Dictionary=tree.get_meta("run_checkpoint",{})
	var saved:=district>=2 and int(snapshot.get("district",0))==district
	if not saved and tree.has_meta("run_checkpoint"):
		tree.remove_meta("run_checkpoint")
	if not saved:
		tree.remove_meta(&"riverfront_route_phase")
	if saved:
		tree.set_meta("restore_checkpoint",true)
	tree.change_scene_to_file(Campaign.path_at(district if saved else 1))

func arcade_weapon_key()->String:
	return special_weapon if not special_weapon.is_empty() else "rifle" if using_rifle else "pistol"

func weapon_xp_status()->Dictionary:
	return arcade_weapon_xp.status(arcade_weapon_key())

func can_claim_mystery_weapon(key:String)->bool:
	return key in ["pistol","rifle"] or (Arsenal.CATALOG.has(key) and special_meshes.has(key) and special_capacity(key)>0)

func claim_mystery_weapon(key:String,tier:String)->bool:
	if not can_claim_mystery_weapon(key):
		return false
	var old_tier:=String(chest_rewards.get(key,"Common"))
	var ranks:=D1MysteryBox.TIERS
	chest_rewards[key]=tier if ranks.find(tier)>=ranks.find(old_tier) else old_tier
	if key=="pistol":
		pistol_ammo=PISTOL_CAPACITY
		equip(false)
	elif key=="rifle":
		grant_basic_rifle()
	else:
		upgrades[key]=true
		special_ammo[key]=special_capacity(key)
		equip_special(key)
	return true

func active_weapon_rarity()->String:
	var key:=arcade_weapon_key()
	return String(chest_rewards.get(key,"Common"))

func rarity_damage()->int:
	return int({"Common":0,"Uncommon":0,"Rare":1,"Ultra":2,"Epic":3}.get(active_weapon_rarity(),0))

const MarketBlock=preload("res://levels/market_block_expansion.gd")
const NorthStreet=preload("res://levels/mercer_north_street.gd")

func mercer_north_open()->bool:
	return district==1 and wave_mode and not night_district and not allows_legacy_day_chapter()
# Archived day routes are available only to explicit development scenes,
# never to the normal PLAY preset.
@export var enable_legacy_day_chapter:=false

func allows_legacy_day_chapter()->bool:
	return enable_legacy_day_chapter and district==1 and wave_mode and not night_district

const DayExteriors=preload("res://levels/day_exteriors.gd")
# A chapter is selected by travel, never inferred from the player's coordinates.
# The return ticket retains the existing night encounter instead of restarting D1.
const CHAPTER_WAYFINDER:=preload("res://levels/day_chapter_boundary.gd")
var day_exteriors:Node3D
var chapter_world:WorldEnvironment
var day_chapter_active:=false
var chapter_transfer_active:=false
var chapter_transfer_clock:=0.0
var chapter_committed:=false
var chapter_night_fx:Node3D
var chapter_day_fx:Node3D
var chapter_saved_banner_left:=0.0
var chapter_saved_banner_text:=""
var chapter_day_nodes:Array[Node3D]=[]
var chapter_night_nodes:Array[Node3D]=[]
var chapter_night_hidden:Array[Node3D]=[]
var chapter_night_actors:Array[Node3D]=[]
var chapter_night_bounds:Array[AABB]=[]
var chapter_day_bounds:Array[AABB]=[]
var chapter_button:Button
var chapter_curtain:CanvasLayer
var chapter_title:Label
var chapter_transfer_caption:Label
var chapter_night_yaw:=0.0
var chapter_night_pitch:=0.0
var chapter_return_point:=Vector3(0,0,57.65) # clear of the plaster cornice and the plaza planter
var chapter_arrivals:=0
const ReferenceMarketArt=preload("res://levels/reference_market_art.gd")

const RepairWindow := preload("res://levels/d1_repair_window_runtime.gd")
var repair_window:Node3D
var north_repair_window:Node3D
var paid_gate:Node3D
var shop_interactions:Node3D
var riverfront_aid:Node3D
var riverfront_mission:Node3D

func build_room() -> void:
	var tile_a:=mat(Color("#58677a"),0.23,0.0,0.27)
	var tile_b:=mat(Color("#4e6075"),0.24,0.0,0.27)
	var wall:=mat(Color("#45536c"))
	var steel:=mat(Color("#172b44"),0.28,0.0,0.35)
	var glass:=mat(Color("#42e1ff"),0.28,1.05,0.0)
	var warm:=mat(Color("#ffc472"),0.66,1.0)
	var dark:=mat(Color("#1c2739"))
	var cyan_bounce:=mat(Color("#39c3df"),0.34,0.22)
	var shelf:=mat(Color("#25334c"))
	box(self,Vector3(0,-0.15,0),Vector3(14.5,0.2,18.2),dark)
	for x in range(-7,7):
		for z in range(-9,9):
			box(self,Vector3(x+0.5,-0.05,z+0.5),Vector3(0.985,0.10,0.985),tile_a if (x+z)%3==0 else tile_b)
	box(self,Vector3(-7.15,1.9,0),Vector3(0.3,3.8,18),wall)
	box(self,Vector3(7.15,1.9,0),Vector3(0.3,3.8,18),wall)
	box(self,Vector3(0,1.9,-9.03),Vector3(14.5,3.8,0.25),wall)
	for side in [-1,1]:
		var x:=float(side)*4.32
		if side == -1 and wave_mode:
			for span in [Vector2(-7.21,-4.86),Vector2(-2.94,-1.43)]:
				box(self,Vector3((span.x+span.y)*0.5,1.90,DOOR_Z),Vector3(span.y-span.x,3.80,0.25),wall)
			box(self,Vector3(-3.9,3.10,DOOR_Z),Vector3(1.92,1.40,0.25),wall)
			box(self,Vector3(-3.9,0.10,DOOR_Z),Vector3(1.92,0.20,0.25),wall)
			repair_window=RepairWindow.new()
			repair_window.setup(self)
		else:
			box(self,Vector3(x,1.9,DOOR_Z),Vector3(5.78,3.8,0.25),wall)
	box(self,Vector3(0,3.44,DOOR_Z),Vector3(2.85,0.72,0.28),steel)
	var trim:=mat(Color("#4bd8ff"),0.45,0.50)
	box(self,Vector3(0,3.12,DOOR_Z+0.18),Vector3(3.10,0.12,0.19),trim)
	for side in [-1,1]:
		box(self,Vector3(float(side)*1.46,1.54,DOOR_Z+0.15),Vector3(0.13,3.12,0.16),trim)
	overhead_panels.append(box(self,Vector3(0,3.82,0),Vector3(14.5,0.15,18.2),mat(Color("#596080"))))
	for j in range(6):
		var z:=5.2-float(j)*1.95
		box(self,Vector3(-6.05,1.29,z),Vector3(1.43,2.57,1.81),steel)
		box(self,Vector3(-5.29,1.39,z),Vector3(0.075,1.98,1.58),mat(Color("#13527a"),0.3,0.28))
		box(self,Vector3(-5.20,2.26,z),Vector3(0.13,0.10,1.58),glass)
		box(self,Vector3(-5.18,1.37,z-0.72),Vector3(0.08,1.72,0.045),glass)
		for row in range(3):
			box(self,Vector3(-5.20,0.59+row*0.54,z),Vector3(0.13,0.055,1.57),glass)
			for k in range(4):
				var c:=Color("#c1f7fa") if (k+j+row)%3==0 else Color("#2579b2")
				box(self,Vector3(-5.15,0.76+row*0.54,z-0.53+k*0.34),Vector3(0.11,0.25,0.24),mat(c,0.8,0.10))
		for band in range(4):
			var g:=float(band)
			box(self,Vector3(-4.85+g*0.47,0.003+g*0.0002,z),Vector3(0.25,0.005,1.23-g*0.18),cyan_bounce if band==0 else mat(Color(0.12,0.40-g*0.045,0.51-g*0.045),0.34,0.08))
		if j%2==0:
			lamp(Vector3(-4.65,1.5,z),Color("#39d9ff"),2.7,6.0)
	var goods: Array[StandardMaterial3D]=[mat(Color("#d65346")),mat(Color("#4f9d68")),mat(Color("#e0a34e")),mat(Color("#679cd7"))]
	for rack in range(4):
		var z:=4.8-float(rack)*3.7
		box(self,Vector3(5.6,1.17,z),Vector3(0.2,2.30,3.36),shelf)
		for row in range(4):
			box(self,Vector3(5.12,0.23+row*0.54,z),Vector3(0.98,0.08,3.36),shelf)
			for k in range(8):
				box(self,Vector3(4.91,0.42+row*0.54,z-1.39+k*0.39),Vector3(0.37,0.28+0.06*(k%2),0.31),goods[(k+row+rack)%4])
	box(self,Vector3(3,0.58,-7.54),Vector3(3.6,1.16,1.28),mat(Color("#c47445"),0.55))
	box(self,Vector3(3,1.2,-7.54),Vector3(3.75,0.15,1.42),mat(Color("#ffbc71"),0.36))
	for z in [-6.2,0.0,6.0]:
		var depth:=float(z)
		box(self,Vector3(2.30,3.51,depth),Vector3(1.9,0.10,0.36),warm)
		lamp(Vector3(2.30,3.14,depth),Color("#ffc386"),2.1,8.0)
	var probe:=ReflectionProbe.new()
	probe.position=Vector3(-2.25,1.6,-0.1)
	probe.size=Vector3(11.5,4.4,17.5)
	probe.interior=true
	probe.box_projection=true
	probe.intensity=0.87
	probe.max_distance=22.0
	probe.update_mode=ReflectionProbe.UPDATE_ONCE
	add_child(probe)
	ReferenceMarketArt.apply(self)
	preload("res://levels/shop_reference_canopy.gd").apply(self)
	preload("res://levels/shop_reference_props.gd").apply(self)
	preload("res://lighting/shop_reference_light.gd").apply(self)
	if district==1 and wave_mode and not night_district:
		preload("res://levels/minimarket_aisle_detail.gd").build(self)

func character(actor: Node3D, zombie: bool, kind: String="walker") -> void:
	var skin:=mat(Color("#85af4b") if zombie else Color("#f2af7d"))
	var cloth:=mat(Color("#ea8c48") if kind=="runner" else Color("#8d435e") if kind=="brute" else Color("#76505d") if zombie else Color("#315bb4"))
	var trousers:=mat(Color("#43364d") if zombie else Color("#263555"))
	var dark:=mat(Color("#292130"))
	var red:=mat(Color("#e32937"))
	var body:=Node3D.new()
	body.name="Body"
	actor.add_child(body)
	var head:=Node3D.new()
	head.name="Head"
	head.position=Vector3(0,1.30,0)
	body.add_child(head)
	var head_offset:=head.position
	var arms: Array[Node3D]=[]
	for side in [-1,1]:
		var arm:=Node3D.new()
		arm.name="ArmL" if side==-1 else "ArmR"
		arm.position=Vector3(float(side)*0.41,1.11,0.035) if zombie else Vector3(float(side)*0.42,0.89,-0.10)
		body.add_child(arm)
		arms.append(arm)
	box(head,Vector3(0,1.42,0)-head_offset,Vector3(0.58,0.54,0.51),skin)
	box(head,Vector3(0,1.68,0.035)-head_offset,Vector3(0.59,0.19,0.52),mat(Color("#542c21")) if not zombie else mat(Color("#506531")))
	box(body,Vector3(0,0.91,0),Vector3(0.61,0.57,0.34),cloth)
	if zombie:
		var eye:=mat(Color("#f3f480"),0.7,0.4)
		for x in [-0.135,0.135]:
			box(head,Vector3(float(x),1.48,0.262)-head_offset,Vector3(0.115,0.085,0.025),eye)
		box(head,Vector3(0,1.29,0.265)-head_offset,Vector3(0.24,0.105,0.025),dark)
		var blood_maroon:=mat(Color("#963335"),0.78)
		var dried_maroon:=mat(Color("#572834"),0.82)
		box(head,Vector3(0.091,1.285,0.281)-head_offset,Vector3(0.058,0.050,0.018),blood_maroon)
		box(head,Vector3(0.122,1.255,0.278)-head_offset,Vector3(0.033,0.047,0.018),blood_maroon)
		box(head,Vector3(0.103,1.227,0.267)-head_offset,Vector3(0.027,0.036,0.018),dried_maroon)
		if kind=="runner":
			box(head,Vector3(0,1.61,0.02)-head_offset,Vector3(0.61,0.075,0.54),mat(Color("#fddf64")))
		elif kind=="brute":
			box(body,Vector3(0,1.08,0.188),Vector3(0.39,0.105,0.035),mat(Color("#f8b569")))
	else:
		for x in [-0.135,0.135]:
			box(head,Vector3(float(x),1.49,-0.262)-head_offset,Vector3(0.095,0.080,0.026),dark)
		box(head,Vector3(0,1.27,-0.267)-head_offset,Vector3(0.14,0.034,0.025),mat(Color("#834c47")))
		box(body,Vector3(0,1.18,0),Vector3(0.64,0.12,0.37),red)
		box(body,Vector3(-0.23,0.99,0.22),Vector3(0.15,0.43,0.11),red)
		pistol_mesh=make_weapon(actor,Vector3(0.43,1.03,-0.34),false)
		rifle_mesh=make_weapon(actor,Vector3(0.43,1.03,-0.34),true)
		build_special_models(actor)
		var held: Array[Node3D]=[pistol_mesh,rifle_mesh]
		for weapon in special_meshes.values():
			held.append(weapon)
		for weapon in held:
			weapon.set_meta("held_item",true)
			weapon.reparent(arms[1],true)
	for side in [-1,1]:
		var side_float:=float(side)
		var arm:=arms[0 if side==-1 else 1]
		if zombie:
			box(arm,Vector3(0,-0.06,0),Vector3(0.25,0.20,0.27) if kind=="brute" else Vector3(0.19,0.18,0.22),cloth)
			box(arm,Vector3(0,-0.29,0),Vector3(0.21,0.32,0.22) if kind=="brute" else Vector3(0.17,0.31,0.18),skin)
			box(arm,Vector3(0,-0.46,0.024),Vector3(0.23,0.16,0.25) if kind=="brute" else Vector3(0.19,0.15,0.20),skin)
		else:
			box(arm,Vector3.ZERO,Vector3(0.19,0.24,0.49),skin)
		var leg:=Node3D.new()
		leg.name="LegL" if side==-1 else "LegR"
		leg.position=Vector3(side_float*0.16,0.65,0)
		actor.add_child(leg)
		box(leg,Vector3(0,-0.22,0),Vector3(0.25,0.46,0.28),trousers)
		box(leg,Vector3(0,-0.51,0.033 if zombie else -0.033),Vector3(0.27,0.18,0.35),dark)
	var rig:Skeleton3D=preload("res://character_skeleton.gd").attach_to(actor,body,head,arms[0],arms[1])
	preload("res://levels/reference_character_art.gd").apply(self,rig,zombie,kind)
	if actor==player and not zombie:
		preload("res://hero_articulation.gd").install(actor,rig)
	if zombie and district==1:
		rig.enable_market_wall_guard(MARKET_WALL_POSE,kind)

func collapse_limbs(fallen: Node3D, fall: Tween) -> void:
	var body:Node3D=fallen.get_node("Body")
	var head:Node3D=body.get_node("Head")
	var left:Node3D=body.get_node("ArmL")
	var right:Node3D=body.get_node("ArmR")
	fall.tween_property(body,"rotation",Vector3(-0.12,0.13,-0.17),0.43)
	fall.tween_property(head,"rotation:z",0.24,0.42)
	fall.tween_property(left,"rotation",Vector3(-0.38,0.0,-0.95),0.46)
	fall.tween_property(right,"rotation",Vector3(-0.27,0.0,0.89),0.45)
	fall.tween_property(fallen.get_node("LegL"),"rotation:x",0.28,0.47)
	fall.tween_property(fallen.get_node("LegR"),"rotation:x",-0.11,0.47)

func spawn_enemy() -> void:
	enemy=Node3D.new()
	add_child(enemy)
	enemy.position=Vector3(-2.25,0,11.4) if wave==1 else Vector3(3.1,0,16.9)
	character(enemy,true)
	hits=0
	enemy_recoil=0.0
	attack_cd=0.0
	groan_cd=0.35

var combat_feedback_hud:Control

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mobile_combat_hud=MobileCombatHUD.new()
	mobile_combat_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(mobile_combat_hud)
	banner=Label.new()
	banner.anchor_left=0.5
	banner.anchor_right=0.5
	banner.offset_left=-250
	banner.offset_right=250
	banner.offset_top=134 if night_district else 86
	banner.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size",32)
	banner.add_theme_constant_override("outline_size",9)
	banner.add_theme_color_override("font_outline_color",Color("#172346"))
	banner.mouse_filter=Control.MOUSE_FILTER_IGNORE
	banner.hide()
	ui.add_child(banner)
	alarm_label=Label.new()
	alarm_label.position=Vector2(36,174)
	alarm_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	alarm_label.add_theme_font_size_override("font_size",22)
	alarm_label.add_theme_constant_override("outline_size",8)
	alarm_label.add_theme_color_override("font_outline_color",Color("#1e2542"))
	alarm_label.add_theme_color_override("font_color",Color("#ffd778"))
	ui.add_child(alarm_label)
	alarm_label.hide()
	hint=Label.new()
	hint.text="WASD / drag to aim  •  Left click or ● to fire"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.anchor_right=1.0
	hint.anchor_top=1.0
	hint.anchor_bottom=1.0
	hint.offset_top=-47
	hint.add_theme_font_size_override("font_size",20)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hint)













	if not uses_d1_speed_shoes():
		speed_label=Label.new()
		speed_label.position=Vector2(36,145)
		speed_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		speed_label.add_theme_font_size_override("font_size",22)
		speed_label.add_theme_color_override("font_color",Color("#a5ffee"))
		speed_label.hide()
		ui.add_child(speed_label)
	reticle=Label.new()
	reticle.text="+"
	reticle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	reticle.anchor_left=0.5
	reticle.anchor_right=0.5
	reticle.anchor_top=0.5
	reticle.anchor_bottom=0.5
	reticle.offset_left=-20
	reticle.offset_right=20
	reticle.offset_top=-20
	reticle.offset_bottom=20
	reticle.add_theme_font_size_override("font_size",30)
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(reticle)
	var locator:=preload("res://last_zombie_locator.gd").new()
	locator.name="LastZombieLocator"
	locator.game=self
	locator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(locator)
	combat_feedback_hud=preload("res://combat_feedback_hud.gd").new()
	combat_feedback_hud.game=self
	combat_feedback_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(combat_feedback_hud)

	var controls:=Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(controls)
	fire_controls=controls
	controls.draw.connect(func():
		var touch_art:=preload("res://photo_touch_hud.gd")
		var b:=fire_button_center()-fire_controls.get_global_rect().position
		touch_art.fire(controls,b,63)
		var left_home:=Vector2(122,controls.size.y-126)
		touch_art.movement(controls,touch_start if touch_id>=0 else left_home,stick*48.0 if touch_id>=0 else Vector2.ZERO,TOUCH_RADIUS)
		if touch_id>=0 and sprint_intensity(stick)>0.05:
			var center:=touch_start
			controls.draw_arc(center,TOUCH_RADIUS-4.0,PI*1.22,PI*1.78,18,Color("#65d8ff"),3.0,true)
	)
	controls.set_process(true)
	ui.resized.connect(controls.queue_redraw)
	get_tree().process_frame.connect(controls.queue_redraw)
	switch_button=Button.new()
	switch_button.text="WEAPON"
	switch_button.add_theme_font_size_override("font_size",21)
	switch_button.anchor_left=1.0
	switch_button.anchor_right=1.0
	switch_button.anchor_top=1.0
	switch_button.anchor_bottom=1.0
	switch_button.offset_left=-191
	switch_button.offset_right=-53
	switch_button.offset_top=-253
	switch_button.offset_bottom=-199
	ui.add_child(switch_button)
	switch_button.pressed.connect(cycle_weapon)
	switch_button.hide()
	throw_button=Button.new()
	throw_button.text="GRENADE  2"
	throw_button.add_theme_font_size_override("font_size",20)
	ui.add_child(throw_button)
	throw_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	throw_button.offset_left=-379
	throw_button.offset_right=-212
	throw_button.offset_top=-250
	throw_button.offset_bottom=-193
	throw_button.pressed.connect(throw_grenade)
	player_dash.build(ui)
	if uses_basic_reload():
		reload_state.build(self,ui)
	refresh()

func refresh() -> void:
	if is_instance_valid(throw_button):
		throw_button.text="GRENADE  %d" % grenades
		throw_button.disabled=grenades<=0
	var weapon_label:String=String(Arsenal.profile(special_weapon).get("title","")) if Arsenal.CATALOG.has(special_weapon) else "MINIGUN" if special_weapon=="minigun" else "FLAMETHROWER" if special_weapon=="flame" else "RIFLE" if using_rifle else "PISTOL"
	mobile_combat_hud.update_status(health,money,armor,ARMOR_MAX,armor_purchased,district==1 and wave_mode and not night_district)
	var grade: String=str(call("active_weapon_rarity")) if has_method("active_weapon_rarity") else "Common"
	mobile_combat_hud.update_hud(weapon_label,ammo,wave,wave_actors.size()+wave_queue.size(),grade,wave_mode)
	if uses_basic_reload():
		var reserve:=rifle_reserve if using_rifle else -1
		mobile_combat_hud.update_reload_status(reserve if special_weapon.is_empty() else -2,reload_state.kind!=&"")
		reload_state.sync(self)
	var capacity:=special_capacity(special_weapon) if not special_weapon.is_empty() else rifle_capacity() if using_rifle else PISTOL_CAPACITY
	var countdown:=ceili(wave_delay) if wave_mode and wave_delay>0.0 and not wave_cleared and wave_actors.is_empty() and wave_queue.is_empty() else 0
	var polish_visible:=not intro_playing and not changing_map and not resetting_run and health>0
	mobile_combat_hud.update_combat_polish(health,capacity,countdown,tick<rifle_pickup_notice_until,polish_visible)
	if is_instance_valid(switch_button):
		switch_button.visible=wave_mode and (basic_rifle_ready() or not special_ammo.is_empty())
	if wave_mode:
		alarm_label.visible=alarm_left>0.0 and not day_chapter_active
		if alarm_label.visible:
			# START uses an independent HUD layer; keep our outlined cue below it.
			if is_instance_valid(pause_panel) and is_instance_valid(pause_panel.start_button):
				alarm_label.position.y=pause_panel.start_button.get_global_rect().end.y+14.0-alarm_label.get_parent().get_global_rect().position.y
			alarm_label.text="ALARM  •  %d s  •  %d distracted" % [ceili(alarm_left),distracted_count]
	if is_instance_valid(hint):
		if chapter_transfer_active:
			hint.text=""
		elif changing_map:
			hint.text="LOADING NEXT DISTRICT"
		elif day_chapter_active and is_instance_valid(day_exteriors) and (not is_instance_valid(riverfront_mission) or riverfront_mission.objective().is_empty()):
			hint.text="SUNLINE COAST  •  "+day_exteriors.guidance_text()
		elif day_chapter_active and is_instance_valid(riverfront_mission) and not riverfront_mission.objective().is_empty():
			hint.text=riverfront_mission.objective()
		elif is_instance_valid(day_exteriors) and day_exteriors.current_zone>0:
			hint.text=day_exteriors.guidance_text()
		elif wave_mode and wave_cleared:
			hint.text="RUN COMPLETE"
		elif night_district:
			hint.text="NIGHT DISTRICT  •  E: ARC DISCHARGE"
		elif district>=2:
			hint.text=Campaign.name_at(district).to_upper()+"  •  Survive the waves"
		elif alarm_left>0.0:
			hint.text="Use the alarm to slip past the zombies"
		elif is_instance_valid(lost_supply_tag) and lost_supply_tag.carrying():
			hint.text="OPTIONAL  •  RETURN SUPPLY TAG TO THE STREET SHOP"
		elif player.position.z>DOOR_Z:
			hint.text="Blue door: minimarket  •  Shoot a car to distract zombies" if wave_mode else "STREET  •  Enter the minimarket through the blue door"
		elif is_instance_valid(rifle_drop):
			hint.text="MINIMARKET  •  Pick up the highlighted rifle"
		elif using_rifle:
			hint.text="MINIMARKET  •  Your pistol takes over when the rifle is empty"
		else:
			hint.text="MINIMARKET  •  Backup pistol equipped"

func fire_button_center() -> Vector2:
	if is_instance_valid(fire_controls):
		return fire_controls.get_global_rect().end-Vector2(122,126)
	return get_viewport().get_visible_rect().end-Vector2(122,126)

func _gamepad_connection(device:int, connected:bool)->void:
	if not connected and gamepad.disconnect_device(device):
		if shoot_touch<0 and not shoot_mouse:
			cancel_arsenal_fire()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready():
			reset_controls()

func reset_controls() -> void:
	gamepad.reset()
	cancel_arsenal_fire()
	player_dash.cancel()
	reload_state.clear_pointer()
	pending_touch_shot=false
	touch_id=-1
	look_id=-1
	stick=Vector2.ZERO
	keyboard_sprint=false
	touch_sprint=false
	aim_desktop=false
	shoot_touch=-1
	shoot_mouse=false

func _input(e: InputEvent) -> void:
	if not dev_entry_profile.is_empty():
		return
	# Release even when a modal has taken over input.
	if e is InputEventKey and e.physical_keycode==KEY_CTRL and not e.pressed:
		keyboard_sprint=false
	if chapter_transfer_active:
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(chapter_button) and can_travel_chapter():
		var gate_key:bool=e is InputEventKey and e.pressed and not e.echo and (e.physical_keycode==KEY_E or e.keycode==KEY_E)
		var gate_pad:bool=e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y
		var gate_tap:bool=(e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT) and e.pressed and chapter_button.visible and chapter_button.get_global_rect().has_point(e.position)
		if gate_key or gate_pad or gate_tap:
			if request_chapter_travel():
				get_viewport().set_input_as_handled()
				return
	if is_instance_valid(upgrade_kiosk) and (night_district or upgrade_kiosk.campaign_countdown()):
		if upgrade_kiosk.night_touch(e):
			get_viewport().set_input_as_handled()
			return
		if upgrade_kiosk.opened or (e is InputEventMouseButton and e.pressed and is_instance_valid(upgrade_kiosk.continue_button) and upgrade_kiosk.continue_button.visible and upgrade_kiosk.continue_button.get_global_rect().has_point(e.position)):
			return
	if is_instance_valid(pause_panel):
		if pause_panel.handle_game_hud_pointer(e):
			get_viewport().set_input_as_handled()
			return
		if e is InputEventMouseButton and e.pressed and is_instance_valid(pause_panel.hud_button_at(e.position)):
			# Leave native mouse clicks for GUI, not the gameplay trigger.
			return
	if is_instance_valid(shop_interactions) and shop_interactions.handle(e):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(riverfront_aid) and riverfront_aid.handle(e):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(riverfront_mission) and riverfront_mission.handle(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		if get_tree().paused or changing_map or intro_playing or resetting_run or health<=0:
			gamepad.reset()
			return
		var action:=gamepad.handle(e)
		if action.is_empty():
			return
		match action:
			"dash":
				player_dash.start(self,movement_world(movement_input()))
			"cycle":
				cycle_weapon()
		get_viewport().set_input_as_handled()
		return
	if uses_basic_reload() and reload_state.handle(e,self):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(wall_weapon) and wall_weapon.handle_touch(e):
		get_viewport().set_input_as_handled()
		return
	# End an owned role even when the finger releases over another control.
	if e is InputEventScreenTouch and (not e.pressed or e.canceled):
		if e.index==shoot_touch:
			shoot_touch=-1
			if e.canceled:
				pending_touch_shot=false
				cancel_arsenal_fire()
		if e.index==touch_id:
			touch_id=-1
			stick=Vector2.ZERO
			touch_sprint=false
		if e.index==look_id:
			look_id=-1
			if e.canceled:
				cancel_arsenal_fire()
		if is_instance_valid(mystery_box) and mystery_box.handle(e):
			get_viewport().set_input_as_handled()
		return
	if intro_playing or resetting_run or (is_instance_valid(chest) and chest.pointer_block(e) and e.pressed) or (is_instance_valid(wall_weapon) and wall_weapon.pointer_block(e) and e.pressed):
		return
	if is_instance_valid(mystery_box):
		if mystery_box.handle(e):
			get_viewport().set_input_as_handled()
			return
		if mystery_box.mouse_over(e):
			return

	if night_district and is_instance_valid(night_hud) and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and night_hud.pointer_blocks(e.position):
		return
	if night_district and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E:
		use_night_arc()
		return
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and is_instance_valid(paid_gate) and paid_gate.pointer_blocks(e.position):
		return
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		for window in d1_repair_windows():
			if window.pointer_blocks(e.position):
				return # leave the press to GUI; never start aim/fire on Repair
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and is_instance_valid(throw_button) and throw_button.get_global_rect().has_point(e.position):
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_G:
		throw_grenade()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E and is_instance_valid(upgrade_kiosk) and upgrade_kiosk.campaign_countdown() and upgrade_kiosk.can_open():
		upgrade_kiosk.open_shop()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E and is_instance_valid(paid_gate) and paid_gate.in_range() and not paid_gate.purchased:
		paid_gate.try_purchase()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E:
		for window in d1_repair_windows():
			if window.in_range():
				window.try_player_repair()
				get_viewport().set_input_as_handled()
				return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E and is_instance_valid(wall_weapon) and wall_weapon.in_range():
		wall_weapon.interact()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E and is_instance_valid(mystery_box) and mystery_box.near():
		mystery_box.interact()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_E and is_instance_valid(chest):
		chest.interact()
		return
	if is_instance_valid(upgrade_kiosk) and upgrade_kiosk.takes_pointer(e):
		return
	if changing_map:
		return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and is_instance_valid(switch_button) and switch_button.visible and switch_button.get_global_rect().has_point(e.position):
		return
	if e is InputEventKey and e.physical_keycode==KEY_CTRL and e.pressed:
		if not e.echo and not get_tree().paused and not intro_playing and not resetting_run:
			keyboard_sprint=true
		get_viewport().set_input_as_handled()
		return
	if (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton) and player_dash.press(e,self,movement_world(movement_input())):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_Q:
		cycle_weapon()
		return
	if e is InputEventScreenTouch:
		var v:=get_viewport().get_visible_rect()
		if e.index==touch_id or e.index==look_id or e.index==shoot_touch:
			return
		if e.position.distance_to(fire_button_center())<90.0:
			if shoot_touch<0:
				shoot_touch=e.index
				if fire_cd<=0.0:
					fire()
				else:
					pending_touch_shot=true
		elif e.position.x<v.get_center().x:
			if touch_id<0:
				touch_id=e.index
				touch_start=e.position
				stick=Vector2.ZERO
				touch_sprint=false
		elif look_id<0:
			look_id=e.index
	elif e is InputEventScreenDrag:
		if e.index==touch_id:
			var drift: Vector2=e.position-touch_start
			var raw:=drift.length()/TOUCH_RADIUS
			touch_sprint=raw>=(SPRINT_STICK_OFF if touch_sprint else SPRINT_STICK_ON)
			var strength:=minf(1.0,raw)
			stick=drift.normalized()*maxf(0.0,(strength-TOUCH_DEAD_ZONE)/(1.0-TOUCH_DEAD_ZONE))
		elif e.index==shoot_touch and look_id<0:
			# The same right thumb can aim while holding Fire.
			aim(e.relative)
		elif e.index==look_id:
			aim(e.relative)
	elif e is InputEventMouseButton:
		if e.device==InputEvent.DEVICE_ID_EMULATION:
			return
		if e.button_index==MOUSE_BUTTON_RIGHT:
			aim_desktop=e.pressed
		if e.button_index==MOUSE_BUTTON_LEFT:
			shoot_mouse=e.pressed
			if e.pressed:
				fire()
	elif e is InputEventMouseMotion and aim_desktop and e.device!=InputEvent.DEVICE_ID_EMULATION:
		aim(e.relative)

func set_look_sensitivity(value: float) -> void:
	look_sensitivity=clampf(value,0.25,3.0) if is_finite(value) else 1.0

func aim(p: Vector2) -> void:
	var sx:= -1.0 if invert_look_x else 1.0
	var sy:= -1.0 if invert_look_y else 1.0
	yaw=wrapf(yaw-p.x*0.004*look_sensitivity*sx,-PI,PI)
	pitch=clampf(pitch-p.y*0.003*look_sensitivity*sy,-0.27,0.26)

func obstruction_distance(pivot:Vector3, ideal:Vector3, volume:AABB, limit:float)->float:
	var expanded:=volume.grow(CAMERA_CLEARANCE)
	if expanded.has_point(pivot) and not volume.has_point(pivot):
		var nearest:=pivot.clamp(volume.position,volume.end)
		if (ideal-pivot).dot(pivot-nearest)>=0.0:
			return limit
	var hit:Variant=expanded.intersects_segment(pivot,ideal)
	if hit is Vector3:
		return minf(limit,maxf(0.0,pivot.distance_to(hit)-0.045))
	return limit

func apply_camera_projection()->void:
	if not is_instance_valid(camera):
		return
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=SHOULDER_FOV
	camera_extension=-1.0
	camera_release_hold=0.0

func move_camera(dt:float=-1.0) -> void:
	camera.h_offset=0.0
	camera.v_offset=0.0
	if dt>0 and arcade_frame_jolt>0.0:
		arcade_frame_jolt=maxf(0.0,arcade_frame_jolt-dt)
	var b:=Basis(Vector3.UP,yaw)
	var viewport_size:=get_viewport().get_visible_rect().size
	var aspect_scale:=clampf(viewport_size.x/maxf(1.0,viewport_size.y)/SHOULDER_REFERENCE_ASPECT,0.78,1.28)
	var ideal:=player.position+b*Vector3(SHOULDER_BOOM.x*aspect_scale,SHOULDER_BOOM.y,SHOULDER_BOOM.z)
	var pivot:=player.position+Vector3.UP*1.40
	var boom:=ideal-pivot
	var visible_boom:=boom.length()
	for wall in map_boxes:
		visible_boom=obstruction_distance(pivot,ideal,wall,visible_boom)
	for car in cars:
		visible_boom=obstruction_distance(pivot,ideal,car.volume,visible_boom)
	if dt<0.0 or camera_extension<0.0:
		camera_extension=visible_boom
		camera_release_hold=0.0
	elif visible_boom<camera_extension:
		if camera_extension-visible_boom>0.012:
			camera_release_hold=CAMERA_RESTORE_HOLD
		# Contraction is immediate; interpolation never crosses a solid.
		camera_extension=visible_boom
	elif dt>0.0:
		var resume_dt:=maxf(0.0,dt-camera_release_hold)
		camera_release_hold=maxf(0.0,camera_release_hold-dt)
		camera_extension=lerpf(camera_extension,visible_boom,1.0-exp(-CAMERA_RESTORE_SPEED*resume_dt))
		if camera_release_hold<=0.0 and visible_boom-camera_extension<0.004:
			camera_extension=visible_boom
	camera.position=pivot+boom.normalized()*camera_extension
	# Use identical sight direction during wall compression; don't yaw off the reticle.
	var target:=camera.position+b*Vector3(0.0,-SHOULDER_LOOK_DOWN+pitch*11.0,-10.0)
	camera.look_at(target,Vector3.UP)
	rendered_aim_yaw=yaw
	rendered_aim_pitch=pitch
	if camera_extension<SHOULDER_HIDE_NEAR:
		player.hide()
	elif camera_extension>SHOULDER_SHOW_AFTER:
		player.show()
	player.rotation.y=yaw

func movement_input()->Vector2:
	var keyboard:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var local := (keyboard+stick).limit_length()
	return local if local.length_squared()>0.0 or touch_id>=0 else gamepad.move_vector()

func movement_world(v:Vector2)->Vector3:
	var flat:=Vector3(v.x,0,v.y)
	return Basis(Vector3.UP,yaw)*flat

var hero_gait_phase:=0.0
var hero_gait_blend:=0.0
var hero_run_blend:=0.0
var hero_gait_direction:=Vector2(0,-1)
var hero_shot_recoil=preload("res://hero_shot_recoil.gd").new()

func step_hero_gait(delta:Vector3, dt:float, dashing:bool, run_intent:=0.0)->void:
	var local:=delta.rotated(Vector3.UP,-yaw)
	var travel:=Vector2(local.x,local.z)
	var speed:=travel.length()/maxf(dt,0.001)
	var moving:=speed>0.08 and not dashing
	var ratio:=clampf(speed/3.75,0.0,1.3) if moving else 0.0
	var gain:=1.0-exp(-14.0*dt)
	hero_gait_blend=lerpf(hero_gait_blend,ratio,gain)
	var speed_weight:=smoothstep(3.75*0.94,3.75*SPRINT_MULTIPLIER,speed)
	hero_run_blend=lerpf(hero_run_blend,minf(maxf(run_intent,1.0 if speed_boost_left>0.0 else 0.0),speed_weight) if moving else 0.0,gain)
	if moving:
		hero_gait_direction=hero_gait_direction.lerp(travel.normalized(),gain)
		hero_gait_phase=fposmod(hero_gait_phase+travel.length()*TAU/lerpf(1.75,2.05,hero_run_blend),TAU)
	for side in ["L","R"]:
		var leg:Node3D=player.get_node_or_null("Leg"+side)
		if leg==null:
			continue
		var knee:Node3D=leg.get_node_or_null("Knee")
		var gait_leg_phase:=hero_gait_phase+(PI if side=="R" else 0.0)
		var swing:=sin(gait_leg_phase)*hero_gait_blend
		var recovery:=smoothstep(0.04,0.76,cos(gait_leg_phase))
		var contact:=1.0-recovery
		leg.rotation.x=-hero_gait_direction.y*swing*lerpf(0.56,0.72,hero_run_blend)
		leg.rotation.z=-hero_gait_direction.x*swing*0.38
		if knee==null:
			continue
		knee.rotation.x=-hero_gait_blend*(0.065+recovery*lerpf(0.52,0.68,hero_run_blend))
		var foot:Node3D=knee.get_node("Foot")
		var pitch:=leg.rotation.x+knee.rotation.x
		# Settle the sole near flat in support; keep a small leading/trailing roll.
		var roll:=-hero_gait_direction.y*swing*0.12*contact
		foot.rotation.x=clampf(-pitch*lerpf(0.34,0.88,contact)+roll,-0.46,0.46)
		var elbow:Node3D=player.get_node_or_null("Body/Arm"+side+"/Elbow")
		if elbow:
			elbow.rotation.x=-swing*0.13-hero_gait_blend*0.045
			if side=="L" and not dashing and not using_rifle and special_weapon.is_empty() and reload_state.kind==&"":
				elbow.rotation.x+=hero_gait_direction.y*swing*0.06
			var hand:Node3D=elbow.get_node("Hand")
			var rest:=Transform3D(Basis.IDENTITY,Vector3(0,0,-0.155))
			var handgun_reload_visual:=reload_state.kind==&"pistol" and dev_entry_profile.is_empty()
			var held:=rest
			if not handgun_reload_visual and (side=="R" or using_rifle):
				held=hero_shot_recoil.hand_pose(rest,side=="L")
			if handgun_reload_visual:
				held=_handgun_reload_pose(rest,side=="L",reload_state.phase())
			elif reload_state.kind!=&"":
				var reload_phase:float=reload_state.phase()
				var dip:=smoothstep(0.0,0.22,reload_phase)*(1.0-smoothstep(0.69,1.0,reload_phase))
				held.origin+=Vector3(-0.032,-0.045,0.042)*dip if side=="R" else Vector3(0.24,0.025,-0.12)*dip
				held.basis=held.basis*Basis(Vector3.RIGHT,(-0.26 if side=="R" else 0.20)*dip)
			hand.transform=held
	hero_shot_recoil.advance(dt)

func _handgun_reload_pose(base:Transform3D,support_hand:bool,phase:float)->Transform3D:
	var p:=clampf(phase,0.0,1.0)
	var reach:=smoothstep(0.08,0.36,p)*(1.0-smoothstep(0.61,0.93,p))
	var seat:=smoothstep(0.42,0.51,p)*(1.0-smoothstep(0.53,0.66,p))
	var dip:=smoothstep(0.0,0.25,p)*(1.0-smoothstep(0.66,1.0,p))
	var posed:=base
	if support_hand:
		posed.origin+=Vector3(0.036,0.014,-0.027)*reach+Vector3(0.010,0.014,-0.008)*seat
		posed.basis=base.basis*Basis(Vector3.RIGHT,0.16*reach+0.07*seat)
	else:
		posed.origin+=Vector3(-0.026,-0.037,0.035)*dip+Vector3(-0.004,0.01,0.0)*seat
		posed.basis=base.basis*Basis(Vector3.RIGHT,-0.23*dip+0.035*seat)
	return posed

func _process(dt: float) -> void:
	if not dev_entry_profile.is_empty():
		return
	if chapter_transfer_active:
		tick_chapter_travel(dt)
		return
	if changing_map or intro_playing or resetting_run:
		return
	tick+=dt
	if is_instance_valid(night_combat):
		night_combat.tick(dt)
	update_hero_breath()
	fire_cd=maxf(0,fire_cd-dt)
	if uses_basic_reload():
		_finish_basic_reload(reload_state.tick(dt))
	attack_cd=maxf(0,attack_cd-dt)
	var modal:bool=is_instance_valid(upgrade_kiosk) and upgrade_kiosk.opened and (night_district or upgrade_kiosk.campaign_countdown())
	update_speed_boost(dt,not modal)
	update_armor_plate(dt,not modal)
	if modal:
		# No movement, shooting, or aim through the modal. Existing effects
		# and projectiles still expire so they cannot spill into the next wave.
		muzzle_sprite.tick(dt)
		advance_shots(dt)
		if is_instance_valid(fx):
			fx.end_flame()
		if flame_sound.playing:
			flame_sound.stop()
		flame_fuel_clock=0.0
		step_hero_gait(Vector3.ZERO,dt,false)
		process_wave(dt)
		return
	var pad_aim:=gamepad.aim_vector()
	if pad_aim.length_squared()>0.0 and look_id<0 and shoot_touch<0 and not aim_desktop:
		aim(pad_aim*minf(dt,0.05)*590.0)
	var v:=movement_input()
	var run_intent:=sprint_intensity(v)
	var origin_before_motion:=player.position
	var dashing:=player_dash.step(self,dt)
	if not dashing:
		player.position=constrain_move(player.position,player.position+movement_world(v)*movement_speed(run_intent)*dt)
	if day_chapter_active and is_instance_valid(day_exteriors):
		day_exteriors.refresh_zone(player.position.z)
	if is_instance_valid(chapter_button):
		chapter_button.visible=can_travel_chapter()
	if is_instance_valid(rifle_drop):
		rifle_drop.rotation.y+=dt*1.7
		if Vector2(player.position.x-rifle_drop.position.x, player.position.z-rifle_drop.position.z).length()<1.08:
			rifle_drop.queue_free()
			rifle_drop=null
			if not weapon_collected:
				rifle_pickup_notice_until=tick+2.1
			grant_basic_rifle()
			coin_sound.play()
	refresh()
	step_hero_gait(player.position-origin_before_motion,dt,dashing,run_intent)
	move_camera(dt)
	muzzle_sprite.tick(dt)
	advance_shots(dt)
	advance_arsenal_burst(dt)
	var firing:=shoot_mouse or shoot_touch>=0 or gamepad.trigger
	if gamepad.pending and fire_cd<=0.0 and burst_left==0:
		gamepad.pending=false
		fire()
	if pending_touch_shot and fire_cd<=0.0:
		pending_touch_shot=false
		if special_weapon!="flame" or firing:
			fire()
	if special_weapon=="flame" and firing:
		stream_flamethrower(dt)
	elif is_instance_valid(fx):
		fx.end_flame()
		if flame_sound.playing:
			flame_sound.stop()
		flame_fuel_clock=0.0
	if firing and hold_fire_allowed() and special_weapon!="flame" and fire_cd<=0.0:
		fire()
	if is_instance_valid(minigun_rotor) and special_weapon=="minigun" and fire_cd>0.0:
		minigun_rotor.rotation.z+=dt*17.0
	if wave_mode:
		process_wave(dt)
		return
	if is_instance_valid(enemy):
		enemy_recoil=move_toward(enemy_recoil,0.0,dt*2.1)
		enemy.rotation.x=-enemy_recoil
		groan_cd-=dt
		if groan_cd<=0.0:
			groan_cd=1.7
			groan()
		var d:=player.position-enemy.position
		d.y=0.0
		if d.length()>0.94:
			var step:=d
			if (enemy.position.z>DOOR_Z)!=(player.position.z>DOOR_Z):
				var door_target:=Vector3(0,0,DOOR_Z+(-0.60 if player.position.z<DOOR_Z else 0.60))
				step=door_target-enemy.position
			enemy.position=constrain_move(enemy.position,enemy.position+step.normalized()*(1.05+wave*0.12)*dt*(0.32 if enemy_recoil>0.06 else 1.0))
			enemy.rotation.y=atan2(step.x,step.z)
			walk(enemy,0.72)
		elif attack_cd<=0.0:
			attack_cd=0.85
			hurt_player(15,enemy.global_position)
			refresh()
			if health==0:
				restart_run()
				return
	if is_instance_valid(coin):
		coin.rotation.y+=2.9*dt
		coin.position.y=0.38+sin(tick*4.0)*0.09
		if coin.position.distance_to(player.position)<1.15:
			if is_instance_valid(combat_feedback_hud):
				combat_feedback_hud.show_cash_popup(coin.position,10)
			coin.queue_free()
			coin=null
			coin_sound.play()
			money+=10
			health=mini(100,health+15)
			wave+=1
			spawn_enemy()
			refresh()

func walk(a: Node3D, amount: float) -> void:
	a.get_node("LegL").rotation.x=sin(tick*10.0)*amount*0.55
	a.get_node("LegR").rotation.x=-sin(tick*10.0)*amount*0.55

func build_street() -> void:
	var asphalt:=mat(Color("#313951"),0.50)
	var curb:=mat(Color("#707986"),0.69)
	var paint:=mat(Color("#e8aa4a"),0.72,0.06)
	var post:=mat(Color("#202941"),0.45)
	var glass:=mat(Color("#267bbb"),0.37,0.36)
	var warm:=mat(Color("#ffc07a"),0.51,0.82)
	box(self,Vector3(0,-0.10,15),Vector3(18.8,0.16,16.5),asphalt)
	box(self,Vector3(0,-0.04,10.4),Vector3(17.6,0.08,2.75),curb)
	for i in range(-4,5):
		box(self,Vector3(i*2.08,0.002,16.7),Vector3(1.03,0.009,0.09),paint)
	for side in [-1,1]:
		var x:=float(side)
		box(self,Vector3(x*6.75,1.46,DOOR_Z+0.18),Vector3(0.47,2.00,0.08),glass)
		if side == 1 or not is_instance_valid(repair_window):
			box(self,Vector3(x*3.9,1.48,DOOR_Z+0.16),Vector3(4.20,1.42,0.09),glass)
		box(self,Vector3(x*5.6,1.93,12.48),Vector3(0.16,3.85,0.17),post)
		box(self,Vector3(x*5.45,3.67,12.48),Vector3(0.58,0.23,0.42),warm)
		lamp(Vector3(x*5.43,3.4,12.5),Color("#ffb86f"),2.6,8.2)
		if not wave_mode:
			box(self,Vector3(x*7.75,1.65,15.6),Vector3(0.22,3.3,10.9),post)
	for i in range(6):
		var x:=-6.3+i*2.5
		box(self,Vector3(x,1.75,33.40 if wave_mode else 23.2),Vector3(2.02,3.5+float(i%3)*0.7,0.8),mat(Color("#444c71")))
		box(self,Vector3(x,2.45,32.96 if wave_mode else 22.76),Vector3(0.64,0.64,0.03),warm)
	lamp(Vector3(0,3.1,9.6),Color("#5bdaff"),1.55,5.3)

func make_weapon(parent:Node3D, start:Vector3, long:bool) -> Node3D:
	var root:=Node3D.new()
	root.position=start
	parent.add_child(root)
	var blue:=mat(Color("#235ece"))
	var orange:=mat(Color("#ffac37"),0.55,0.10)
	var metal:=mat(Color("#26324f"),0.42)
	box(root,Vector3.ZERO,Vector3(0.17,0.15,0.63 if long else 0.27),blue)
	box(root,Vector3(0,-0.106,0.08),Vector3(0.145,0.16,0.13),metal)
	box(root,Vector3(0,0,-0.31 if long else -0.14),Vector3(0.15,0.13,0.10),orange)
	if long:
		box(root,Vector3(0,0,0.33),Vector3(0.15,0.15,0.22),metal)
		box(root,Vector3(0,0.1,-0.03),Vector3(0.12,0.065,0.13),orange)
	return root

func place_rifle() -> void:
	rifle_drop=Node3D.new()
	rifle_drop.position=Vector3(0,0,5.05)
	add_child(rifle_drop)
	box(rifle_drop,Vector3(0,0.02,0),Vector3(1.16,0.045,1.10),mat(Color("#efb74f"),0.55,0.65))
	make_weapon(rifle_drop,Vector3(0,0.78,0),true)
	var sign:=Label3D.new()
	sign.text="" # no letters on objects
	sign.position=Vector3(0,1.22,0)
	sign.font_size=58
	sign.pixel_size=0.006
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate=Color("#fff2a2")
	rifle_drop.add_child(sign)

func equip(want_rifle: bool) -> void:
	cancel_arsenal_fire()
	reload_state.cancel()
	special_weapon=""
	using_rifle=want_rifle and basic_rifle_ready()
	sync_weapon()
	if uses_basic_reload() and (rifle_ammo if using_rifle else pistol_ammo)<=0:
		begin_basic_reload()

func sync_weapon() -> void:
	pistol_mesh.visible=not using_rifle and special_weapon.is_empty()
	rifle_mesh.visible=using_rifle
	for key in special_meshes:
		special_meshes[key].visible=key==special_weapon
	ammo=int(special_ammo.get(special_weapon,0)) if not special_weapon.is_empty() else rifle_ammo if using_rifle else pistol_ammo

func equip_special(key:String) -> bool:
	if special_capacity(key)<=0 or not upgrades.has(key) or int(special_ammo.get(key,0))<=0:
		return false
	cancel_arsenal_fire()
	reload_state.cancel()
	if Arsenal.CATALOG.has(key):
		pending_touch_shot=false
	special_weapon=key
	using_rifle=false
	sync_weapon()
	refresh()
	return true

func cycle_weapon() -> void:
	var ready: Array[String]=["pistol"]
	if basic_rifle_ready():
		ready.append("rifle")
	for key in special_keys():
		if upgrades.has(key) and int(special_ammo.get(key,0))>0:
			ready.append(key)
	var current:=special_weapon if not special_weapon.is_empty() else "rifle" if using_rifle else "pistol"
	var next_key:=ready[(ready.find(current)+1)%ready.size()]
	if not equip_special(next_key):
		equip(next_key=="rifle")
	refresh()

func special_capacity(key:String)->int:
	return int(Arsenal.profile(key).get("capacity",SPECIAL_CAPACITY.get(key,0)))

func special_keys()->Array:
	return SPECIAL_CAPACITY.keys()+Arsenal.CATALOG.keys()

func buy_armor()->bool:
	if not is_instance_valid(upgrade_kiosk) or not upgrade_kiosk.opened or not upgrade_kiosk.campaign_offer_live() or money<ARMOR_PRICE or armor>=ARMOR_MAX:
		return false
	money-=ARMOR_PRICE
	armor=ARMOR_MAX
	armor_purchased=true
	refresh()
	return true

func buy_upgrade(key:String) -> bool:
	var cost:=int(Arsenal.profile(key).get("price",SHOP_COSTS.get(key,0)))
	if cost<=0 or upgrades.has(key) or money<cost:
		return false
	money-=cost
	upgrades[key]=true
	var capacity:=special_capacity(key)
	if capacity>0:
		special_ammo[key]=capacity
		equip_special(key)
	refresh()
	return true

func uses_basic_reload()->bool:
	return district==1 and wave_mode and not night_district

func rifle_capacity()->int:
	return (D1_RIFLE_MAG if uses_basic_reload() else RIFLE_CAPACITY)+(3 if upgrades.has("extended_mag") else 0)

func basic_rifle_ready()->bool:
	return rifle_ammo>0 or (uses_basic_reload() and weapon_collected and rifle_reserve>0)

func grant_basic_rifle()->void:
	weapon_collected=true
	rifle_ammo=rifle_capacity()
	if uses_basic_reload():
		rifle_reserve=D1_RIFLE_RESERVE
	equip(true)

func can_begin_reload()->bool:
	if not uses_basic_reload() or reload_state.kind!=&"" or not special_weapon.is_empty() or chapter_transfer_active or changing_map or resetting_run or intro_playing or health<=0 or get_tree().paused:
		return false
	if is_instance_valid(upgrade_kiosk) and upgrade_kiosk.opened:
		return false
	return rifle_reserve>0 and rifle_ammo<rifle_capacity() if using_rifle else pistol_ammo<PISTOL_CAPACITY

func begin_basic_reload()->bool:
	if not can_begin_reload():
		return false
	reload_state.begin(&"rifle" if using_rifle else &"pistol",upgrades.has("quick_reload"))
	pending_touch_shot=false
	return true

func _finish_basic_reload(kind:StringName)->void:
	if kind==&"" or not special_weapon.is_empty():
		return
	if kind==&"rifle" and using_rifle:
		var transfer:=mini(rifle_reserve,maxi(0,rifle_capacity()-rifle_ammo))
		rifle_ammo+=transfer
		rifle_reserve-=transfer
	elif kind==&"pistol" and not using_rifle:
		pistol_ammo=PISTOL_CAPACITY
	sync_weapon()
	refresh()

func hold_fire_allowed() -> bool:
	if Arsenal.CATALOG.has(special_weapon):
		return bool(Arsenal.profile(special_weapon).auto)
	return not special_weapon.is_empty() or upgrades.has("rapid")

func trigger_interval() -> float:
	if Arsenal.CATALOG.has(special_weapon):
		return float(Arsenal.profile(special_weapon).interval)
	if special_weapon=="minigun":
		return 0.075
	if special_weapon=="flame":
		return 0.145
	return (0.13 if using_rifle else 0.29)*(0.64 if upgrades.has("rapid") else 1.0)*float({"Common":1.0,"Uncommon":0.86,"Rare":0.76,"Ultra":0.64}.get(active_weapon_rarity(),1.0))

func constrain_move(old: Vector3, target: Vector3, window_crossing:=false,north_window_crossing:=false) -> Vector3:
	var out:=target
	var wide:=district==1 and wave_mode
	if wide and is_instance_valid(chapter_world):
		if day_chapter_active and is_instance_valid(day_exteriors):
			out.z=maxf(out.z,64.35)
			return day_exteriors.constrain(old,out)
		out.z=minf(out.z,DayExteriors.START_Z)
	out.x=clampf(out.x,WestServiceLane.WEST_LIMIT if wide else -7.3,14.9 if wide else 7.3)
	out.z=clampf(out.z,8.63 if district==2 else -7.3,(NorthStreet.END_Z if mercer_north_open() else MarketBlock.END_Z) if wide else 19.4)
	var aperture := window_crossing and absf(old.x+3.9)<0.65 and absf(out.x+3.9)<0.65
	if district==1 and not aperture and minf(old.z,out.z)<=DOOR_Z+0.30 and maxf(old.z,out.z)>=DOOR_Z-0.30:
		if absf(out.x)>DOOR_HALF_WIDTH-0.24:
			out.z=DOOR_Z+0.31 if old.z>DOOR_Z else DOOR_Z-0.31
	if district==1 and out.z<DOOR_Z-0.30:
		out.x=clampf(out.x,-4.5,4.25)
	if wide:
		var north_lease:bool=north_window_crossing and is_instance_valid(north_repair_window) and north_repair_window.crossing and absf(old.x-RepairWindow.NORTH_CENTER.x)<0.65 and absf(out.x-RepairWindow.NORTH_CENTER.x)<0.65 and absf(old.z-RepairWindow.NORTH_CENTER.z)<1.45 and absf(out.z-RepairWindow.NORTH_CENTER.z)<1.45
		out=MarketBlock.extents(old,WestServiceLane.placement(old,out),mercer_north_open(),north_lease)
		var rail:=ROUTE_DIVIDER.grow(0.28)
		if rail.has_point(Vector2(out.x,out.z)):
			if not rail.has_point(Vector2(old.x,out.z)):
				out.x=old.x
			elif not rail.has_point(Vector2(out.x,old.z)):
				out.z=old.z
			else:
				out=old
	for car in cars:
		var bounds: Rect2=car.footprint.grow(0.30)
		var attempt:=Vector2(out.x,out.z)
		if not bounds.has_point(attempt):
			continue
		var old_x:=Vector2(old.x,out.z)
		var old_z:=Vector2(out.x,old.z)
		if not bounds.has_point(old_x):
			out.x=old.x
		elif not bounds.has_point(old_z):
			out.z=old.z
		else:
			out=old
	if is_instance_valid(upgrade_kiosk) and not night_district and not day_chapter_active:
		out=upgrade_kiosk.constrain_booths(old,out)
	if night_district:
		for body:AABB in map_boxes:
			var block:=body.grow(0.27)
			if not block.has_point(out+Vector3.UP*0.73):
				continue
			if not block.has_point(Vector3(old.x,0.73,out.z)):
				out.x=old.x
			elif not block.has_point(Vector3(out.x,0.73,old.z)):
				out.z=old.z
			else:
				out=old
	if is_instance_valid(paid_gate) and not day_chapter_active:
		out=paid_gate.constrain(old,out)
	if is_instance_valid(mystery_box) and not day_chapter_active:
		out=mystery_box.constrain(old,out)
	if district==6:
		return preload("res://levels/neon_arcade.gd").constrain_move(self,old,out)
	if minimarket_slice!=null:
		return minimarket_slice.constrain(old,out)
	return out

func throw_grenade()->void:
	if grenades<=0 or chapter_transfer_active or intro_playing or changing_map or resetting_run or get_tree().paused or not is_instance_valid(fx):
		return
	grenades-=1
	var forward:=Basis(Vector3.UP,yaw)*Vector3.FORWARD
	var muzzle:=player.position+Vector3.UP*1.18+forward*0.48
	var stop:Vector3=fx.trace(muzzle,muzzle+forward*5.5)
	var length:=maxf(0.35,muzzle.distance_to(stop)-0.25)
	var goal:=muzzle+forward*length
	goal.y=0.0
	fx.grenade(muzzle,goal)
	refresh()

func stream_flamethrower(dt:float)->void:
	if not is_instance_valid(fx) or int(special_ammo.get("flame",0))<=0:
		return
	var muzzle:=player.position+Basis(Vector3.UP,yaw)*Vector3(0.43,1.03,-0.83)
	var center:=get_viewport().get_visible_rect().size*0.5
	var sight:=camera.project_ray_normal(center)
	var heading:Vector3=((camera.position+sight*7.6)-muzzle).normalized()
	fx.flame(dt,muzzle,heading)
	if not flame_sound.playing:
		flame_sound.play()
	flame_fuel_clock-=dt
	if flame_fuel_clock<=0.0:
		flame_fuel_clock=0.145
		special_ammo["flame"]=int(special_ammo["flame"])-1
		if int(special_ammo["flame"])<=0:
			fx.end_flame()
			flame_sound.stop()
			equip(false)
			fire_cd=0.24
		else:
			sync_weapon()

func cancel_arsenal_fire()->void:
	burst_left=0
	burst_delay=0.0
	if Arsenal.CATALOG.has(special_weapon):
		pending_touch_shot=false

func advance_arsenal_burst(dt:float)->void:
	if burst_left<=0:
		return
	if special_weapon!="burst_rifle" or get_tree().paused or intro_playing or changing_map or resetting_run or health<=0:
		cancel_arsenal_fire()
		return
	burst_delay-=dt
	if burst_delay<=0.0:
		burst_left-=1
		# Do not dump several rounds in a single slow frame.
		burst_delay=Arsenal.BURST_SPACING
		emit_round("burst_rifle",false)

func fire() -> void:
	if chapter_transfer_active:
		return
	if special_weapon=="flame" or changing_map or intro_playing or resetting_run or get_tree().paused or health<=0 or reload_state.kind!=&"" or burst_left>0 or fire_cd>0.0 or not is_instance_valid(camera):
		return
	if uses_basic_reload() and special_weapon.is_empty() and (rifle_ammo if using_rifle else pistol_ammo)<=0:
		if not begin_basic_reload() and using_rifle and rifle_reserve<=0:
			equip(false)
			refresh()
		return
	var mode:=special_weapon
	var rifle_shot:=using_rifle
	fire_cd=trigger_interval()
	if mode=="burst_rifle":
		burst_left=clampi(int(special_ammo.get(mode,0))-1,0,2)
		burst_delay=Arsenal.BURST_SPACING
	emit_round(mode,rifle_shot)

static func make_prism_pulse_cue()->AudioStreamWAV:
	# Original electronic arcade sound; no sampled firearm or external media.
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=16000
	var bytes:=PackedByteArray()
	var count:=3360
	bytes.resize(count*2)
	var phase:=0.0
	for i in count:
		var t:=float(i)/float(count)
		phase+=TAU*lerpf(820.0,165.0,smoothstep(0.0,0.9,t))/float(wav.mix_rate)
		var env:=smoothstep(0.0,0.025,t)*exp(-4.0*t)*(1.0-smoothstep(0.70,1.0,t))
		var buzz:=sin(phase+0.67*sin(phase*1.53))*0.73+sin(phase*0.48)*0.19
		bytes.encode_s16(i*2,roundi(buzz*env*18400.0))
	wav.data=bytes
	return wav

func emit_round(mode:String,rifle_shot:bool)->void:
	if not mode.is_empty():
		if int(special_ammo.get(mode,0))<=0:
			equip(false)
			refresh()
			return
		special_ammo[mode]=int(special_ammo[mode])-1
	elif rifle_shot:
		rifle_ammo-=1
	else:
		if pistol_ammo<=0:
			pistol_ammo=PISTOL_CAPACITY
			if not upgrades.has("quick_reload"):
				equip(false)
				refresh()
				return
		pistol_ammo-=1
	var player_sound:=prism_sound if mode=="ray_pistol" else flame_sound if mode=="flame" else rifle_sound if rifle_shot or mode=="minigun" or (Arsenal.CATALOG.has(mode) and mode!="smg") else fire_sound
	player_sound.pitch_scale=(1.09 if mode=="minigun" else 0.985)+float(ammo%4)*0.009
	player_sound.play()
	var muzzle_z:float=-0.83 if not mode.is_empty() else -0.70 if rifle_shot else -0.49
	light_flash.position=player.position+Basis(Vector3.UP,yaw)*Vector3(0.43,1.03,muzzle_z)
	var center:=player.position+Vector3.UP*1.03
	var tip:=light_flash.position
	if Arsenal.CATALOG.has(mode):
		tip=player.position+Basis(Vector3.UP,yaw)*(Vector3(0.43,1.03,-0.29)+ArsenalModels.muzzle_tip(mode))
	# Rig reach is cosmetic: every projectile starts on the player's side of solid cover.
	var block:=nearest_contact(center,tip,true)
	var safe_depth:=maxf(0.0,center.distance_to(block.point)-0.025)
	light_flash.position=tip if block.kind==0 else center+(tip-center).normalized()*safe_depth
	var visual_mount:Node3D=(special_meshes.get(mode) as Node3D) if not mode.is_empty() else rifle_mesh if rifle_shot else pistol_mesh
	muzzle_sprite.trigger(light_flash.global_position,player,yaw,visual_mount)
	launch_shot(light_flash.position,rifle_shot,mode)
	hero_shot_recoil.accept_shot(0.75 if rifle_shot else 1.0)
	if not mode.is_empty() and int(special_ammo[mode])==0:
		equip(false)
	elif uses_basic_reload() and mode.is_empty():
		if rifle_shot and rifle_ammo==0 and rifle_reserve<=0:
			equip(false)
		else:
			sync_weapon()
			if (rifle_ammo if rifle_shot else pistol_ammo)==0:
				begin_basic_reload()
	elif rifle_shot and rifle_ammo==0:
		equip(false)
	else:
		sync_weapon()
	refresh()

# Swept segments keep stylized projectiles from skipping a target or wall.
const CONTACT_TIE_DISTANCE := 0.001

func nearest_contact(a: Vector3,b: Vector3,solid_only:=false) -> Dictionary:
	var segment:=b-a
	var d2:=segment.length_squared()
	var contact:={ "point": b, "kind": 0, "t": 1.001 }
	if d2<0.000001:
		return contact
	for volume in map_boxes:
		var hit: Variant=a if volume.has_point(a) else volume.intersects_segment(a,b)
		if hit is Vector3:
			var offset: Vector3=hit-a
			var t:=offset.dot(segment)/d2
			if t<contact.t:
				contact={ "point": hit, "kind": 4 if minimarket_slice!=null and volume==minimarket_slice.VOLUME else 1, "t": t }
	if a.y>0.02 and b.y<=0.02:
		var t:=(a.y-0.02)/(a.y-b.y)
		if t<contact.t:
			contact={ "point": a.lerp(b,t), "kind": 1, "t": t }
	for i in range(cars.size()):
		if day_chapter_active:
			break # Mercer's traffic is not part of the Sunline chapter.
		var volume: AABB=cars[i].volume
		var result: Variant=a if volume.has_point(a) else volume.intersects_segment(a,b)
		if result is Vector3:
			var offset: Vector3=result-a
			var t:=offset.dot(segment)/d2
			if t<contact.t:
				contact={"point":result,"kind":3,"t":t,"car":i}
	if solid_only:
		return contact
	var tie_t:=CONTACT_TIE_DISTANCE/sqrt(d2)
	var targets: Array=wave_actors if wave_mode else [enemy]
	for actor in targets:
		if not is_instance_valid(actor):
			continue
		if not ZombieGroundEntry.targetable(actor):
			continue
		var hit_height:=1.70*float(actor.get_meta(&"d1_boss_height",1.0))
		var bounds: AABB=ZombieGroundEntry.visible_bounds(actor,AABB(actor.position+Vector3(-0.49,0.07,-0.39)*actor.scale,Vector3(0.98,hit_height,0.78)*actor.scale))
		if bounds.size.y <= 0.0:
			continue
		var target_kind:=String(actor.get_meta("kind",""))
		var result:Variant
		if target_kind=="dog":
			result=D1DogRound.intersect(actor,a,b)
		elif target_kind=="crawler":
			var local_from:Vector3=actor.to_local(a)
			var local_to:Vector3=actor.to_local(b)
			var crawler_hit:Variant=local_from if CRAWLER_HIT_BOX.has_point(local_from) else CRAWLER_HIT_BOX.intersects_segment(local_from,local_to)
			result=actor.to_global(crawler_hit) if crawler_hit is Vector3 else null
		else:
			result=a if bounds.has_point(a) else bounds.intersects_segment(a,b)
		if result is Vector3:
			var offset: Vector3=result-a
			var t:=offset.dot(segment)/d2
			if t<contact.t-(tie_t if contact.kind!=0 and contact.kind!=2 else 0.0):
				contact={ "point": result, "kind": 2, "t": t, "actor": actor }
	return contact

func launch_shot(muzzle: Vector3, rifle_shot: bool, mode: String="") -> void:
	# Touch aim and fire can arrive in one frame before the ordinary camera
	# tick. Apply current sight without skipping the outward recovery filter.
	if not is_equal_approx(rendered_aim_yaw,yaw) or not is_equal_approx(rendered_aim_pitch,pitch):
		move_camera(0.0)
	var center:=get_viewport().get_visible_rect().size*0.5
	var eye:=camera.project_ray_origin(center)
	var sight:=camera.project_ray_normal(center)
	var near_offset:=maxf(0.0,(muzzle-eye).dot(sight))
	var aim: Vector3=nearest_contact(eye+sight*near_offset,eye+sight*31.0).point
	var direction:=(aim-muzzle).normalized()
	# Aim slightly inside the camera hit, correcting for the offset muzzle.
	if muzzle.distance_squared_to(aim)<0.05 or direction.dot(sight)<0.0:
		direction=sight
	else:
		direction=(aim+sight*0.28-muzzle).normalized()
	var node:=Node3D.new()
	add_child(node)
	node.position=muzzle
	node.look_at(muzzle+direction,Vector3.UP)
	if mode=="ray_pistol":
		node.name="PrismPulse"
		var glow:=MeshInstance3D.new()
		var pulse:=SphereMesh.new()
		pulse.radius=0.104
		pulse.height=0.21
		pulse.radial_segments=10
		pulse.rings=4
		glow.mesh=pulse
		glow.material_override=prism_glow
		glow.scale=Vector3(1.0,1.0,1.72)
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(glow)
		box(node,Vector3(0,0,0.25),Vector3(0.045,0.045,0.43),prism_glow)
	else:
		var color:=rifle_glow if rifle_shot or mode=="minigun" or (Arsenal.CATALOG.has(mode) and mode!="smg") else pistol_glow
		box(node,Vector3.ZERO,Vector3(0.126,0.126,0.20),color)
		box(node,Vector3(0,0,0.24),Vector3(0.048,0.048,0.43),color)
	var profile:=Arsenal.profile(mode)
	var velocity:float=float(profile.get("velocity",17.0 if mode=="flame" else 34.0 if mode=="minigun" else 29.0 if rifle_shot else 21.0))
	var damage:int=int(profile.get("damage",2 if rifle_shot or mode=="flame" else 1))+rarity_damage()
	var life:float=float(profile.get("life",0.24 if mode=="flame" else 1.25))
	var weapon_key:=mode if not mode.is_empty() else "rifle" if rifle_shot else "pistol"
	shots_in_flight.append({ "node":node,"velocity":direction*velocity,"damage":damage,"life":life,"mode":mode,"weapon_key":weapon_key })

func advance_shots(dt: float) -> void:
	for i in range(shots_in_flight.size()-1,-1,-1):
		var shot:=shots_in_flight[i]
		var node:Node3D=shot.node
		var a:=node.position
		var velocity:Vector3=shot.velocity
		var travel:=minf(dt,float(shot.life))
		var contact:=nearest_contact(a,a+velocity*travel)
		if shot.mode=="flame":
			node.scale=Vector3.ONE*(1.0+(0.24-float(shot.life))*3.0)
		node.position=contact.point
		shot.life-=dt
		if contact.kind!=0 or shot.life<=0.0:
			if contact.kind==2:
				if wave_mode:
					hit_wave_enemy(contact.actor,contact.point,shot.damage,velocity,String(shot.get("weapon_key","")))
				else:
					hit_enemy(contact.point,shot.damage)
			elif contact.kind==3:
				impact_pixels(contact.point,false)
				if shot.mode!="flame":
					trigger_alarm(int(contact.car))
			elif contact.kind==4:
				impact_pixels(contact.point,false)
				minimarket_slice.shot(self,int(shot.damage))
			elif contact.kind==1:
				impact_pixels(contact.point,false)
			node.queue_free()
			shots_in_flight.remove_at(i)

func impact_pixels(where: Vector3, zombie: bool) -> void:
	var burst:=Node3D.new()
	add_child(burst)
	burst.position=where
	var tween:=create_tween().bind_node(burst).set_parallel()
	for i in range(7 if zombie else 4):
		var angle:=float(i)*2.399
		var chunk:=box(burst,Vector3.ZERO,Vector3.ONE*(0.085 if zombie else 0.056),impact_glow)
		var offset:=Vector3(cos(angle)*0.48,0.17+0.06*float(i),sin(angle)*0.35)
		tween.tween_property(chunk,"position",offset,0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chunk,"scale",Vector3.ONE*0.1,0.23).set_delay(0.08)
	tween.chain().tween_callback(burst.queue_free)

func hit_enemy(where: Vector3, damage: int) -> void:
	blood_hit(enemy,where,hits+damage>=3)
	hits+=damage
	enemy_recoil=0.24
	if hits<3:
		enemy.rotation.x=-enemy_recoil
		groan()
		return
	var fallen:=enemy
	last_fallen=fallen
	enemy=null
	var fall:=create_tween().bind_node(fallen).set_parallel()
	fall.tween_property(fallen,"rotation:x",-PI*0.49,0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(fallen,"position:y",0.27,0.44)
	collapse_limbs(fallen,fall)
	fall.chain().tween_callback(blood_pool.bind(fallen.position))
	fall.parallel().tween_callback(drop_coin.bind(fallen.position))
	fall.chain().tween_interval(6.0)
	fall.chain().tween_callback(fallen.queue_free)

func drop_coin(loc: Vector3) -> void:
	coin=Node3D.new()
	add_child(coin)
	coin.position=loc+Vector3.UP*0.38
	var g:=mat(Color("#ffc33e"),0.31,0.65,0.15)
	box(coin,Vector3.ZERO,Vector3(0.38,0.38,0.11),g)
	box(coin,Vector3.ZERO,Vector3(0.25,0.49,0.115),g)

func announce(message: String, duration:=2.0) -> void:
	banner.text=message
	banner.show()
	banner_left=duration

const WALKER_HP:=3
const WALKER_DAMAGE:=12
const HORDE_CAP:=5 # campaign; director cap 12-18 coop endless
const HORDE_PACKET_DELAY:=2.0
const REINFORCEMENTS := [
	[["walker","walker"],["walker","walker","runner"],["walker","runner","walker","brute","walker"]],
	[["walker","runner","walker"],["walker","runner","walker","walker"],["walker","runner","walker","brute","runner","walker"]],
	[["walker","runner","walker","walker"],["walker","runner","brute","walker","runner"],["runner","walker","brute","walker","runner","walker","brute"]],
	[["walker","runner","walker","runner","walker"],["walker","runner","brute","walker","runner","walker"],["runner","walker","brute","walker","runner","walker","brute","runner"]],
	[["walker","walker","runner","walker"],["walker","runner","walker","brute","walker","runner"],["walker","brute","runner","walker","brute","runner","walker"]],
	[["runner","walker","runner","walker"],["runner","walker","runner","runner","walker","brute"],["runner","walker","brute","runner","runner","walker","brute"]],
	[["walker","walker","runner","walker","walker"],["walker","runner","walker","brute","runner","walker"],["runner","walker","brute","walker","runner","brute","walker"]],
	[["walker","runner","walker","runner","walker"],["runner","walker","brute","walker","runner","walker"],["walker","runner","brute","walker","runner","walker","brute","runner"]]
]
var wave_queue:Array[String]=[]
var horde_delay:=0.0
var horde_spawned:=0
var horde_seen_waits:=0

func start_wave() -> void:
	if uses_direct_kill_cash():
		reset_ammo_drop_budget()
		_reset_armor_plate_budget()
	# Angelo 2026-12-18: every round starts with 2 grenades (top-up;
	# bought extras above 2 survive). Co-op host logic: coop/grenades.gd.
	grenades=maxi(grenades,2)
	if is_instance_valid(night_combat):
		night_combat.start_horde(self)
		return
	# Keep D1 on the existing map, including all live props and purchases.
	# Rounds past the authored arrays reuse the final tested campaign mix.
	var dog_total := D1DogRound.total_for(wave) if is_instance_valid(dog_round) else 0
	if dog_total>0:
		dog_round.begin(wave)
		wave_queue.clear()
		for _i in dog_total:
			wave_queue.append("dog")
		horde_spawned=0
		horde_delay=D1DogRound.START_DELAY
		wave_delay=-1.0
		return
	var openers: Array = CAMPAIGN_OPENERS.get(district,WAVES)
	var lineup:Array=openers[clampi(wave-1,0,openers.size()-1)]
	var reinforcements: Array = REINFORCEMENTS[clampi(district-1,0,REINFORCEMENTS.size()-1)]
	wave_queue.assign(reinforcements[clampi(wave-1,0,reinforcements.size()-1)])
	D1RoundBoss.add_round_reserve(district,wave_mode,night_district,wave,lineup.size(),wave_queue)
	if is_instance_valid(dog_round) and wave>=D1DogRound.MIXED_FROM:
		for i in D1DogRound.MIXED_DOGS:
			wave_queue.insert(mini(1+i*3,wave_queue.size()),"dog")
	horde_spawned=0
	horde_delay=HORDE_PACKET_DELAY+0.6
	var sites:Array[Vector3]=[Vector3(-3.8,0,11.1),Vector3(3.7,0,12.4),Vector3(0.1,0,12.7)]
	var alternate:Array[Vector3]=[Vector3(-4.5,0,17.4),Vector3(4.6,0,17.4),Vector3(0,0,18.3)]
	for i in range(lineup.size()):
		var where:=sites[i]
		if where.distance_to(player.position)<3.2:
			where=alternate[i]
		if not horde_site_clear(where):
			var safer:=horde_spawn_site()
			if safer.is_finite():
				where=safer
		var is_roof_boss:bool=district==8 and wave==WAVES.size() and i==1 and lineup[i]=="brute"
		if is_roof_boss and horde_site_clear(RooftopBoss.SAFE_CENTER):
			where=RooftopBoss.SAFE_CENTER
		spawn_wave_actor(lineup[i],where,i,is_roof_boss)
	wave_delay=-1.0
	groan_cd=0.42
	var cues: Array=CAMPAIGN_WAVE_CUES.get(district,["","  •  RUNNERS","  •  BRUTE"])
	var suffix: String=cues[wave-1] if wave<=cues.size() else ""
	announce("ROUND %d%s" % [wave,suffix])

const ZombieGroundEntry := preload("res://zombie_ground_entry.gd")

func d1_repair_windows()->Array[Node3D]:
	var result:Array[Node3D]=[]
	if is_instance_valid(north_repair_window):
		result.append(north_repair_window)
	if is_instance_valid(repair_window):
		result.append(repair_window)
	return result

func _claim_window_spawn(kind:String)->Node3D:
	var windows:=d1_repair_windows()
	# Preserve a single window-routed actor in the original round budget.
	for window in windows:
		if window.routed_wave==wave:
			return null
	for window in windows:
		if window.offer_spawn(kind):
			return window
	return null

func _tick_window_route(actor:Node3D,dt:float)->bool:
	if not actor.has_meta(&"repair_window_route"):
		return false
	for window in d1_repair_windows():
		if window.step(actor,dt):
			return true
	return false


func spawn_wave_actor(requested_kind:String,where:Vector3,i:int,is_roof_boss:=false)->void:
	var campaign_boss:=requested_kind==D1RoundBoss.TOKEN
	var kind:="brute" if campaign_boss else requested_kind
	var actor:=Node3D.new()
	add_child(actor)
	var route_window:Node3D=_claim_window_spawn(kind) if not is_roof_boss else null
	var use_window:=is_instance_valid(route_window)
	actor.position=route_window.start_pos if use_window else where
	actor.scale=Vector3.ONE*(RooftopBoss.SCALE if is_roof_boss else D1RoundBoss.SCALE if campaign_boss else 1.54 if kind=="brute" else 0.91 if kind=="runner" else 1.0)
	if is_roof_boss:
		actor.set_meta("roof_boss",true)
		if not is_instance_valid(roof_boss):
			roof_boss=RooftopBoss.new()
			roof_boss.setup(self)
		roof_boss.set_hp(RooftopBoss.HP)
	actor.set_meta("kind",kind)
	if campaign_boss:
		actor.set_meta(&"d1_boss",true)
		actor.set_meta(&"foreman_pose_profile",&"heavy_step_asymmetric_windup")
		actor.set_meta(&"foreman_last_pose_position",actor.position)
	var base_hp:=RooftopBoss.HP if is_roof_boss else D1RoundBoss.HP if campaign_boss else 8 if kind=="brute" else 2 if kind=="runner" else 4 if kind=="dog" else WALKER_HP
	var scaling:=is_instance_valid(dog_round) and not campaign_boss and not is_roof_boss
	actor.set_meta("hp",D1EnemyHealth.spawn_hp(kind,wave,base_hp) if scaling else base_hp)
	actor.set_meta("speed",D1RoundBoss.SPEED if campaign_boss else 0.87 if kind=="brute" else 2.52 if kind=="runner" else 1.24)
	actor.set_meta("recoil",0.0)
	actor.set_meta("swing",0.38+float(i)*0.15)
	actor.set_meta("attack",-1.0)
	actor.set_meta("anim_clock",float(i)*1.64)
	actor.set_meta("alarm_slot",i)
	if kind=="dog":
		actor.set_meta("speed",2.86)
		actor.add_child(DogVisual.build())
		wave_actors.append(actor)
		horde_spawned+=1
		return
	character(actor,true,kind)
	if is_roof_boss or campaign_boss:
		preload("res://levels/reference_rooftop_brute_art.gd").equip(self,actor)
	if campaign_boss:
		var face_path:="res://levels/d1_foreman_visual.gd"
		if ResourceLoader.exists(face_path):
			var foreman_art:=load(face_path) as Script
			actor.set_meta(&"foreman_face",foreman_art!=null and foreman_art.has_method(&"install") and bool(foreman_art.call(&"install",actor)))
	if not is_roof_boss:
		ZombieGroundEntry.begin(actor)
		if kind == "walker":
			var variant:StringName=&""
			if mercer_north_open():
				var slot:=horde_spawned % 4
				variant=[&"female",&"male",&"depot",&""][slot]
				if use_window and variant==&"":
					variant=&"female" if wave%2==1 else &"male"
			else:
				var legacy_slot:=horde_spawned % 3
				if legacy_slot<2:
					variant=&"female" if legacy_slot==0 else &"male"
			if variant!=&"":
				preload("res://zombie_variant_skin.gd").install(actor,variant)
		elif kind=="runner" and mercer_north_open():
			preload("res://zombie_variant_skin.gd").install(actor,&"runner")
	wave_actors.append(actor)
	if use_window:
		route_window.route(actor)
	horde_spawned+=1

func spawn_unseen(where:Vector3)->bool:
	# Director rule: never pop in view. Behind camera or far lateral.
	if not is_instance_valid(camera): return true
	return camera.is_position_behind(where+Vector3.UP) or where.distance_to(player.position)>14.0
func horde_site_clear(where:Vector3)->bool:
	if where.distance_to(player.position)<4.0:
		return false
	if where.distance_to(constrain_move(where,where))>0.04:
		return false
	for a in wave_actors:
		if a.position.distance_to(where)<1.75:
			return false
	for body in map_boxes:
		if body.grow(0.44).has_point(where+Vector3.UP*0.82):
			return false
	for car in cars:
		var body:AABB=car.volume
		if body.grow(0.52).has_point(where+Vector3.UP*0.82):
			return false
	return true

func horde_spawn_site()->Vector3:
	var sites:Array[Vector3]=[Vector3(-4.4,0,10.7),Vector3(4.4,0,10.7),Vector3(-4.3,0,15.9),Vector3(4.3,0,15.9),Vector3(-4.4,0,18.6),Vector3(4.4,0,18.6),Vector3(0,0,10.2),Vector3(0,0,18.5),Vector3(0,0,14.3)]
	for j in range(sites.size()):
		var idx:=(horde_spawned*2+j)%sites.size()
		if horde_site_clear(sites[idx]):
			return sites[idx]
	return Vector3.INF

func update_horde(dt:float)->void:
	if is_instance_valid(night_combat):
		night_combat.reinforce(self,dt)
		return
	if wave_queue.is_empty():
		return
	horde_delay=maxf(0.0,horde_delay-dt)
	if horde_delay>0 or wave_actors.size()>=HORDE_CAP:
		return
	var kind:String=wave_queue[0]
	if kind=="dog":
		var site:Vector3=dog_round.spawn_site()
		if not site.is_finite():
			horde_delay=0.20
			return
		wave_queue.pop_front()
		spawn_wave_actor(kind,site,horde_spawned%3)
		horde_delay=D1DogRound.STEP_DELAY
		return
	if kind==D1RoundBoss.TOKEN:
		var boss_site:=D1RoundBoss.spawn_site(self)
		if not boss_site.is_finite():
			horde_delay=0.35
			return
		if not spawn_unseen(boss_site) and horde_seen_waits<3:
			horde_seen_waits+=1
			horde_delay=0.35
			return
		horde_seen_waits=0
		wave_queue.pop_front()
		spawn_wave_actor(kind,boss_site,horde_spawned%3)
		horde_delay=HORDE_PACKET_DELAY
		return
	var formation:=preload("res://levels/street_swarm.gd")
	var preferred:=formation.preferred_site(self,kind)
	var directed:=preferred.is_finite()
	var interior: Vector3=minimarket_slice.preferred_site(self) if minimarket_slice!=null else Vector3.INF
	var where:=interior if interior.is_finite() else preferred if directed else horde_spawn_site()
	if not where.is_finite():
		horde_delay=0.35
		return
	if not spawn_unseen(where):
		var alt:=horde_spawn_site()
		if alt.is_finite() and spawn_unseen(alt):
			where=alt
		else:
			horde_seen_waits+=1
			if horde_seen_waits<3:
				horde_delay=0.35
				return
	horde_seen_waits=0
	wave_queue.pop_front()
	spawn_wave_actor(kind,where,horde_spawned%3)
	if directed and not interior.is_finite() and banner_left<=0.0:
		announce(formation.cue_for(kind),1.15)
	horde_delay=HORDE_PACKET_DELAY

func can_collect_standard_coin(token:Node3D)->bool:
	var magnet:=upgrades.has("coin_magnet")
	var reach:=1.90 if magnet else 1.10
	if token.position.distance_to(player.position)>=reach:
		return false
	if not magnet:
		return true
	# Horizontal waist-height visibility: obstacles, not zombies.
	var from:=player.position+Vector3.UP*0.55
	var to:=Vector3(token.position.x,from.y,token.position.z)
	if district==1 and wave_mode and WestServiceLane.blocked(from,to):
		return false
	for body in map_boxes:
		if body.intersects_segment(from,to)!=null:
			return false
	for car in cars:
		var bounds:AABB=car.volume
		if bounds.intersects_segment(from,to)!=null:
			return false
	return true

const EnemyCover:=preload("res://levels/enemy_cover_navigation.gd")
const D1RunnerCarDetour:=preload("res://levels/d1_runner_car_detour.gd")

func process_wave(dt: float) -> void:
	if chapter_transfer_active:
		return
	if day_chapter_active:
		banner_left=maxf(0.0,banner_left-dt)
		if banner_left<=0.0:
			banner.hide()
		return # optional day exploration; preserve the exact parent wave
	if is_instance_valid(dog_round):
		dog_round.tick(dt)
	update_horde(dt)
	update_alarms(dt)
	distracted_count=0
	banner_left-=dt
	if banner_left<=0.0:
		banner.hide()
	groan_cd-=dt
	if groan_cd<=0.0 and not wave_actors.is_empty():
		var who: Node3D=null
		var distance:=18.0
		for candidate in wave_actors:
			var gap:=candidate.position.distance_to(player.position)
			if candidate==last_chatter and wave_actors.size()>1:
				gap+=2.3
			if gap<distance and candidate.get_meta("kind","")!="dog" and float(candidate.get_meta("attack",-1.0))<0.0:
				distance=gap
				who=candidate
		if is_instance_valid(who):
			groan(who)
			last_chatter=who
		groan_cd=1.68
	for actor in wave_actors:
		if actor.get_meta(&"d1_boss",false):
			D1RoundBoss.update_clearance(actor)
		if ZombieGroundEntry.step(actor,dt):
			continue
		if _tick_window_route(actor,dt):
			continue
		var recoil:=move_toward(float(actor.get_meta("recoil")),0.0,dt*2.1)
		actor.set_meta("recoil",recoil)
		actor.rotation.x=0.0
		var kind: String=actor.get_meta("kind")
		var timeline_kind := "runner" if kind=="dog" or kind=="crawler" else kind
		var is_roof_boss:bool=actor.get_meta("roof_boss",false)
		var reach:=RooftopBoss.TRIGGER_REACH if is_roof_boss else 1.40 if kind=="brute" else 0.68 if kind=="crawler" else 1.02 if kind=="runner" or kind=="dog" else 0.92
		var cooldown:=maxf(0.0,float(actor.get_meta("swing"))-dt)
		actor.set_meta("swing",cooldown)
		var to_player:=player.position-actor.position
		var range_to_player:=to_player.length()
		var lane_occluded:=district==1 and wave_mode and range_to_player<1.75 and (WestServiceLane.blocked(actor.position,player.position) or MarketBlock.crosses(actor.position,player.position,0.0,mercer_north_open()))
		if is_instance_valid(night_combat) and range_to_player<1.85:
			lane_occluded=not night_combat.sight_clear(self,actor.position+Vector3.UP*0.75,player.position+Vector3.UP*0.75)
		if minimarket_slice!=null and range_to_player<2.10 and minimarket_slice.crosses_stack(actor.position,player.position):
			lane_occluded=true
		var sight_range:=RooftopBoss.RADIUS+0.01 if is_roof_boss else reach+0.27
		if not night_district and range_to_player<sight_range and not EnemyCover.sight_clear(self,actor.position,player.position):
			lane_occluded=true
		var attack:=float(actor.get_meta("attack"))
		var stride:=0.0
		if hears_alarm(actor):
			distracted_count+=1
			actor.set_meta("investigating",true)
			ZombieAttackTimeline.cancel(actor)
			var goal:=parking_spot(actor)
			var offset:=goal-actor.position
			if district==1 and wave_mode and WestServiceLane.needs_connection(actor.position,goal):
				offset=WestServiceLane.connection(actor.position,goal)-actor.position
			var toward_car:Vector3=cars[alarm_car].node.position-actor.position
			toward_car.y=0.0
			if offset.length()>0.42:
				var heading:=offset.normalized()
				step_around_cars(actor,heading,float(actor.get_meta("speed"))*1.08*dt*(0.42 if recoil>0.15 else 1.0),actor.position+offset)
				actor.rotation.y=lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),minf(dt*12.0,1.0))
				stride=0.42 if recoil>0.15 else 1.0
			else:
				actor.rotation.y=lerp_angle(actor.rotation.y,atan2(toward_car.x,toward_car.z),minf(dt*10.0,1.0))
			animate_wave_visual(actor,kind,stride,-1.0,recoil,dt)
			continue
		actor.set_meta("investigating",false)
		actor.set_meta("parked_car",-1)
		if attack>=0.0:
			var advance:=ZombieAttackTimeline.advance(actor,timeline_kind,dt)
			# A rendered-frame jump can cross multiple pose states; contact is consumed once.
			if advance.contact:
				var takes_damage:bool=(roof_boss.impact_would_hit(player.position) and not lane_occluded) if is_roof_boss else ZombieAttackTimeline.ordinary_contact(range_to_player,reach,lane_occluded)
				if is_roof_boss:
					roof_boss.finish()
				if takes_damage:
					var damage:=RooftopBoss.DAMAGE if is_roof_boss else 23 if kind=="brute" else 6 if kind=="crawler" else 8 if kind=="runner" or kind=="dog" else WALKER_DAMAGE
					if is_instance_valid(night_combat) and actor.get_meta(&"night_elite",false):
						damage=WALKER_DAMAGE*NightCombat.ELITE_MULTIPLIER
					hurt_player(damage,actor.global_position)
					if health==0:
						restart_run()
						return
			if advance.finished:
				actor.set_meta("swing",0.25 if kind=="brute" else 0.14)
			attack=advance.elapsed
		elif range_to_player<=reach and cooldown<=0.0 and recoil<=0.07 and not lane_occluded:
			actor.rotation.y=atan2(to_player.x,to_player.z)
			attack=0.0
			ZombieAttackTimeline.begin(actor)
			if is_roof_boss:
				roof_boss.begin(actor.position)
			if kind!="dog":
				zombie_voice(actor,"attack",0.05 if kind=="brute" else 0.0)
		elif range_to_player>reach or lane_occluded:
			var steer:=to_player
			var portal_transit:=false
			var portal_route:=false
			var dog_exit := D1DogRound.store_exit_waypoint(actor.position,player.position,DOOR_Z) if district==1 and wave_mode and kind=="dog" else Vector3.INF
			if dog_exit.is_finite():
				# Store doorway geometry takes precedence over the downstream
				# west divider goal. This step still uses swept map collision.
				steer=dog_exit-actor.position
				portal_route=true
				portal_transit=true
				actor.remove_meta(EnemyCover.NEXT_CORNER)
				actor.remove_meta(&"market_block_path")
			elif district==1 and wave_mode and WestServiceLane.needs_connection(actor.position,player.position):
				steer=WestServiceLane.connection(actor.position,player.position)-actor.position
			elif district==1 and (actor.position.z>DOOR_Z)!=(player.position.z>DOOR_Z):
				var door_sign:float=-1.0 if player.position.z<DOOR_Z else 1.0
				steer=Vector3(0,0,DOOR_Z+door_sign*0.60)-actor.position
			elif is_instance_valid(paid_gate):
				var waypoint:Vector3=paid_gate.pursuit_waypoint(actor.position,player.position)
				var crossing_goal:Vector3=actor.get_meta(&"mercer_crossing_goal",Vector3.INF)
				if crossing_goal.is_finite():
					if not paid_gate.in_pursuit_aperture(actor.position) or actor.position.distance_to(crossing_goal)<0.12:
						actor.remove_meta(&"mercer_crossing_goal")
					else:
						waypoint=crossing_goal
				if waypoint.is_finite():
					portal_route=true
					steer=waypoint-actor.position
					portal_transit=paid_gate.in_pursuit_aperture(actor.position)
					if portal_transit:
						actor.set_meta(&"mercer_crossing_goal",waypoint)
						actor.remove_meta(EnemyCover.NEXT_CORNER)
						actor.remove_meta(&"market_block_path")
			if district==1 and wave_mode and not portal_transit and maxf(actor.position.z,player.position.z)>MarketBlock.START_Z:
				steer=MarketBlock.heading(actor,actor.position+steer,tick,mercer_north_open())
			if mercer_north_open() and kind=="runner" and not portal_transit:
				var sedan_turn:=D1RunnerCarDetour.waypoint(self,actor,actor.position+steer)
				if sedan_turn.is_finite():
					steer=sedan_turn-actor.position
					actor.remove_meta(EnemyCover.NEXT_CORNER)
					portal_route=true
					portal_transit=true
			var heading:=steer.normalized()
			var separation:=Vector3.ZERO
			if not portal_transit:
				for other in wave_actors:
					if other==actor:
						continue
					var gap:=actor.position-other.position
					var distance:=gap.length()
					if distance>0.01 and distance<1.0:
						separation+=gap.normalized()*(1.0-distance)*0.64
			if night_district:
				# Swarming actors can slide past a blocker; allied pressure can't
				# cancel a lane's movement or act as a push force on the player.
				separation=separation.limit_length(0.46)
			var velocity:=(heading+separation).limit_length()*float(actor.get_meta("speed"))
			var before_move:=actor.position
			var move_budget:=velocity.length()*dt*(0.34 if recoil>0.06 else 1.0)
			if portal_route:
				move_budget=minf(steer.length(),move_budget)
			step_around_cars(actor,velocity.normalized(),move_budget,actor.position+steer)
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(heading.x,heading.z),minf(dt*15.0,1.0))
			stride=0.32 if recoil>0.06 else 1.0
			if (portal_route or kind=="dog" or kind=="crawler") and before_move.distance_squared_to(actor.position)<=0.000001:
				stride=0.0
		var pose_left:=float(actor.get_meta(&"arcade_pose_left",0.0))
		if pose_left>0.0:
			# A hit can hold its rendered pose for a frame without holding input,
			# projectiles, attack/contact timers, or the whole simulation.
			actor.set_meta(&"arcade_pose_left",maxf(0.0,pose_left-dt))
		if pose_left<=dt or attack>=0.0:
			animate_wave_visual(actor,kind,stride,attack,recoil,dt)
	update_ammo_drops(dt)
	for j in range(drops.size()-1,-1,-1):
		var token:=drops[j]
		token.rotation.y+=2.9*dt
		token.position.y=0.39+sin(tick*4.0+float(j))*0.08
		if can_collect_standard_coin(token):
			var value:=int(token.get_meta("value"))
			money+=value
			if is_instance_valid(arcade_feedback):
				arcade_feedback.show_coin(value)
			elif is_instance_valid(combat_feedback_hud):
				combat_feedback_hud.show_cash_popup(token.position,value)
			token.queue_free()
			drops.remove_at(j)
			coin_sound.play()
	if wave_delay>0.0:
		wave_delay-=dt
		if wave_delay<=0.0:
			if is_instance_valid(upgrade_kiosk) and (night_district or upgrade_kiosk.campaign_countdown()):
				upgrade_kiosk.dismiss_wave_shop()
			wave+=1
			health=mini(100,health+10)
			start_wave()
	refresh()

func animate_wave_visual(actor:Node3D,kind:String,stride:float,attack:float,recoil:float,dt:float)->void:
	if kind=="dog":
		var span:=ZombieAttackTimeline.attack_shape("runner")
		var elapsed:=clampf(attack/(span.x+span.y+span.z),0.0,1.0) if attack>=0.0 else -1.0
		DogVisual.animate(actor,stride,elapsed,recoil,dt)
	elif kind=="crawler":
		var span:=ZombieAttackTimeline.attack_shape("runner")
		var elapsed:=clampf(attack/(span.x+span.y+span.z),0.0,1.0) if attack>=0.0 else -1.0
		var before:Vector3=actor.get_meta(&"crawler_last_position",actor.position)
		var distance:=Vector2(actor.position.x-before.x,actor.position.z-before.z).length()
		var phase:=float(actor.get_meta(&"crawler_pull_phase",0.0))
		phase=fposmod(phase+distance*13.0,TAU)
		actor.set_meta(&"crawler_last_position",actor.position)
		if is_instance_valid(d1_floor_marks) and distance>0.0:
			d1_floor_marks.sample_crawl(self,actor,before,actor.position)
		actor.set_meta(&"crawler_pull_phase",phase)
		CrawlerVisual.animate(actor,phase,elapsed,recoil,dt)
	else:
		ZombieMotion.animate(actor,kind,stride,attack,recoil,dt)

func wave_damage_point(actor:Node3D)->Vector3:
	var kind:String=actor.get_meta("kind","")
	return actor.global_position+Vector3.UP*(0.26 if kind=="crawler" else 0.59 if kind=="dog" else 0.95)

func _convert_crawler(actor:Node3D)->void:
	actor.set_meta(&"crawler_origin_kind",actor.get_meta("kind"))
	actor.set_meta("kind","crawler")
	actor.set_meta(&"crawler",true)
	actor.set_meta("hp",2)
	actor.set_meta("speed",0.55)
	actor.set_meta("recoil",0.0)
	actor.set_meta("swing",0.50)
	actor.remove_meta(ZombieGroundEntry.META)
	ZombieAttackTimeline.cancel(actor)
	for window in d1_repair_windows():
		window.on_crawler_conversion(actor)
	actor.set_meta(&"crawler_last_position",actor.position)
	actor.set_meta(&"crawler_trail_rest",0.0)
	var stain:=actor.get_node_or_null("HitStain") as Node3D
	if stain!=null:
		stain.hide()
	CrawlerVisual.install(actor)

func hit_wave_enemy(actor: Node3D, where: Vector3, damage: int, travel:=Vector3.ZERO, weapon_key:String="", damage_source:StringName=&"") -> void:
	if not is_instance_valid(actor) or not ZombieGroundEntry.targetable(actor):
		return
	if damage<=0 or not is_instance_valid(actor) or not wave_actors.has(actor):
		return
	var hp:=int(actor.get_meta("hp"))-damage
	if hp<=0 and damage_source==&"grenade" and district==1 and wave_mode and wave>=6 and not night_district and not actor.get_meta(&"d1_boss",false) and not actor.get_meta(&"roof_boss",false) and actor.get_meta("kind") in ["walker","runner","brute"]:
		blood_hit(actor,where,false)
		_convert_crawler(actor)
		return
	blood_hit(actor,where,hp<=0)
	actor.set_meta("hp",hp)
	if actor.get_meta("roof_boss",false):
		roof_boss.set_hp(hp)
	if night_district:
		arcade_frame_jolt=maxf(arcade_frame_jolt,0.15 if hp<=0 else 0.07)
	if hp>0:
		var voice_due:=float(actor.get_meta("voice_due",0.0))
		if actor.get_meta("kind","")!="dog" and tick>=voice_due:
			actor.set_meta("voice_due",tick+0.29)
			zombie_voice(actor,"hit",0.085)
		var kind: String=actor.get_meta("kind")
		var recoil: float=0.32 if kind=="brute" else 0.52 if kind=="runner" else 0.47
		var heading:=Vector3(travel.x,0.0,travel.z)
		var local:=actor.global_transform.basis.orthonormalized().inverse()*heading.normalized()
		if heading.length_squared()<0.0001:
			local=Vector3.BACK*-1.0
		actor.set_meta("impact_direction",Vector2(local.x,local.z))
		actor.set_meta("vfx_stagger_age",-1.0/24.0)
		actor.set_meta("recoil",recoil)
		if kind!="brute":
			ZombieAttackTimeline.cancel(actor)
			if night_district:
				actor.set_meta(&"arcade_pose_left",0.036)
		animate_wave_visual(actor,kind,0.0,float(actor.get_meta("attack")) ,recoil,1.0/24.0)
		return
	ZombieAttackTimeline.mark_dead(actor)
	wave_actors.erase(actor)
	if not weapon_key.is_empty():
		arcade_weapon_xp.credit_kill(weapon_key,actor.get_instance_id())
	if actor.get_meta("kind","")=="dog":
		_finish_dog(actor)
		return
	zombie_voice(actor,"fall",0.11)
	last_fallen=actor
	var elite:bool=is_instance_valid(night_combat) and actor.get_meta(&"night_elite",false)
	var reward_kind:=String(actor.get_meta(&"crawler_origin_kind", actor.get_meta("kind")))
	var value:=NightCombat.ELITE_COINS if elite else 25 if reward_kind=="brute" else 10
	var direct := uses_direct_kill_cash()
	if direct:
		_credit_solo_kill_cash(actor,value)
	if is_instance_valid(night_combat):
		var score_before:=int(night_combat.score)
		night_combat.record_kill(value)
		if is_instance_valid(arcade_feedback):
			arcade_feedback.show_kill(actor.global_position,int(night_combat.score)-score_before)
		elif is_instance_valid(combat_feedback_hud):
			combat_feedback_hud.show_kill_popup(actor.position,int(night_combat.score)-score_before)
		if elite:
			actor.get_node("EliteBadge").hide()
	enemies_downed+=1
	var drops_ammo:bool=not direct and (enemies_downed%3==0 or (reward_kind=="brute" and not elite))
	if direct:
		_maybe_drop_d1_ammo(actor.position)
		_maybe_drop_speed_shoes(actor.position)
		if not actor.get_meta(&"d1_boss",false):
			_maybe_drop_armor_plate(actor.position)
	var fall:=create_tween().bind_node(actor).set_parallel()
	if actor.get_meta(&"crawler",false):
		var torso:=actor.get_node("Body") as Node3D
		fall.tween_property(torso,"rotation:z",-0.23,0.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		if district==1 and MARKET_WALL_POSE.needs_fall_redirect(actor):
			fall.tween_property(actor,"quaternion",MARKET_WALL_POSE.fall_rotation(actor),0.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			fall.tween_property(actor,"rotation:x",-PI*0.49,0.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(actor,"position:y",0.26*actor.scale.y,0.47)
		collapse_limbs(actor,fall)
	fall.chain().tween_callback(blood_pool.bind(actor.position))
	if not direct:
		fall.parallel().tween_callback(spawn_wave_coin.bind(actor.position,value))
	if drops_ammo:
		fall.parallel().tween_callback(spawn_ammo_drop.bind(actor.position+Vector3(0.68,0,0)))
	fall.chain().tween_interval(6.0)
	fall.chain().tween_callback(actor.queue_free)
	_maybe_finish_wave()
	refresh()

func _finish_dog(actor:Node3D)->void:
	var exclusive:bool=is_instance_valid(dog_round) and dog_round.active and int(dog_round.active_round)==wave
	if exclusive:
		dog_round.defeated+=1
	enemies_downed+=1
	DogVisual.defeat(self,actor)
	if uses_direct_kill_cash():
		_credit_solo_kill_cash(actor,10)
	else:
		spawn_wave_coin(actor.position,10)
	if exclusive and wave_actors.is_empty() and wave_queue.is_empty():
		spawn_ammo_drop(_d1_ammo_landing(actor.position),true)
		dog_round.finish()
	elif not exclusive:
		_maybe_drop_d1_ammo(actor.position)
	if player.position.distance_to(actor.position)<=D1DogRound.BLAST_RADIUS and health>0:
		hurt_player(2,actor.position)
	var cleanup:=create_tween().bind_node(actor)
	cleanup.tween_interval(0.40)
	cleanup.tween_callback(actor.queue_free)
	if health<=0:
		restart_run()
		return
	_maybe_finish_wave()
	refresh()

func _maybe_finish_wave()->void:
	if wave_actors.is_empty() and wave_queue.is_empty():
		var limit := D1_SURVIVAL_ROUND_LIMIT if district==1 and wave_mode and not night_district else WAVES.size()
		if wave<limit:
			wave_delay=CAMPAIGN_SHOP_SECONDS if district==1 and wave_mode and not night_district and wave>=5 else 2.35
			if night_district and is_instance_valid(upgrade_kiosk):
				upgrade_kiosk.offer_wave_shop()
			announce("WAVE %d CLEARED" % wave,2.32)
		else:
			wave_cleared=true
			announce("RUN COMPLETE",3.0)
			if is_instance_valid(combat_feedback_hud):
				combat_feedback_hud.show_clear(enemies_downed,limit)

func uses_direct_kill_cash()->bool:
	return district==1 and wave_mode and not night_district

func _credit_solo_kill_cash(actor:Node3D,value:int)->void:
	# Only the removed, defeated actor can commit. D1 has one local wallet;
	# this deliberately does not implement network/peer authority.
	if not uses_direct_kill_cash() or value<=0 or wave_actors.has(actor) or actor.get_meta(&"solo_kill_cash_paid",false):
		return
	actor.set_meta(&"solo_kill_cash_paid",true)
	money+=value
	if is_instance_valid(combat_feedback_hud):
		combat_feedback_hud.show_cash_popup(actor.position,value)
	if is_instance_valid(coin_sound) and not coin_sound.playing:
		coin_sound.play()

func spawn_wave_coin(loc: Vector3,value: int) -> void:
	var token:=Node3D.new()
	add_child(token)
	token.position=loc+Vector3.UP*0.39
	token.set_meta("value",value)
	var g:=mat(Color("#ffc33e"),0.31,0.65,0.15)
	box(token,Vector3.ZERO,Vector3(0.33,0.36,0.10),g)
	box(token,Vector3.ZERO,Vector3(0.22,0.44,0.105),g)
	drops.append(token)

func build_exit() -> void:
	paid_gate=preload("res://levels/mercer_paid_gate.gd").new()
	paid_gate.setup(self)
	gate=paid_gate.bars
	gate_message=Label3D.new()
	gate_message.hide()
	gate.add_child(gate_message)

func exit_position()->Vector3:
	return Vector3(EXIT_X,0,EXIT_Z) if district==1 else Vector3(0,0,10.0 if district==2 else 4.0)

func build_local_gate()->void:
	var p:=exit_position()
	var trim:=mat(Color("#8be8c0"),0.54,0.45)
	var frame:=mat(Color("#29485d"),0.71)
	for x in [-1.16,1.16]:
		box(self,p+Vector3(x,1.35,0),Vector3(0.16,2.70,0.20),frame)
		box(self,p+Vector3(x,2.48,0.12),Vector3(0.12,0.21,0.12),trim)
	box(self,p+Vector3(0,2.72,0),Vector3(2.48,0.17,0.26),frame)
	gate=Node3D.new()
	add_child(gate)
	gate.position=p
	for i in range(5):
		box(gate,Vector3(0,0.26+0.35*float(i),0),Vector3(2.08,0.20,0.105),frame)
	gate_message=Label3D.new()
	gate_message.position=p+Vector3(0,3.04,0.19)
	gate_message.text=""
	gate_message.hide()
	gate_message.font_size=38
	gate_message.pixel_size=0.0045
	gate_message.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	gate_message.modulate=Color("#ffde91")
	add_child(gate_message)

func build_snow()->void:
	var snow:=CPUParticles3D.new()
	snow.amount=145
	snow.lifetime=4.5
	snow.preprocess=4.4
	snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents=Vector3(9.0,2.7,14.2)
	snow.gravity=Vector3(0.34,-0.38,0.0)
	snow.position=Vector3(0,6,6)
	var flake:=BoxMesh.new()
	flake.size=Vector3.ONE*0.075
	flake.material=arcade_glow(Color("#c9e8ff"))
	snow.mesh=flake
	snow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(snow)

func has_next_district()->bool:
	return Campaign.has_next(district)

func load_next_district() -> void:
	if changing_map or chapter_transfer_active or day_chapter_active or not has_next_district():
		return
	changing_map=true
	reset_controls()
	refresh()
	var tree:=get_tree()
	var old:=self
	var load_layer:=MapChange.new()
	stage_loader=load_layer
	tree.root.add_child(load_layer)
	var was_current:bool=tree.current_scene==self
	var state: Dictionary={"hp":health,"grenades":grenades,"money":money,"pistol":pistol_ammo,"rifle":rifle_ammo,"equipped":using_rifle,"upgrades":upgrades.duplicate(),"special_ammo":special_ammo.duplicate(),"special_weapon":special_weapon,"has_rifle":weapon_collected,"rewards":chest_rewards.duplicate()}
	# Connect on the loader, not the old level: the level is freed before the
	# loading screen fades and the completion signal is emitted.
	var live_weapon_xp=arcade_weapon_xp
	load_layer.finished.connect(func(next:Node):
		next.arcade_weapon_xp=live_weapon_xp
	,CONNECT_ONE_SHOT)
	load_layer.finished.connect(load_layer.finish_district.bind(tree,was_current,state),CONNECT_ONE_SHOT)
	load_layer.failed.connect(func(_message: String):
		changing_map=false
		announce("Could not load the next district. Step away and try the gate again.",3.0)
		player.position.x-=1.5
		load_layer.queue_free()
	,CONNECT_ONE_SHOT)
	load_layer.open_level(Campaign.name_at(district+1),Campaign.path_at(district+1),get_parent(),old)

func build_service_lot() -> void:
	var slate:=mat(Color("#45495f"))
	var gravel:=mat(Color("#333e4f"))
	var orange:=mat(Color("#f49b58"),0.54,0.88)
	var stripe:=mat(Color("#ddb87c"))
	var rail:=mat(Color("#3b475d"))
	box(self,Vector3(0,-0.14,6.0),Vector3(16.7,0.24,30.0),gravel)
	box(self,Vector3(0,1.95,8.26),Vector3(15.9,3.9,0.31),slate)
	for side in [-1,1]:
		var x:=float(side)*7.5
		box(self,Vector3(x,1.3,15.3),Vector3(0.18,2.6,14.2),rail)
		lamp(Vector3(x*0.81,2.75,13.2),Color("#ffb368"),4.0,12.0)
	for j in range(5):
		var x:=-6.0+float(j)*3.0
		var shade:=Color("#544e69") if j%2==0 else Color("#68515a")
		box(self,Vector3(x,1.18,8.50),Vector3(2.58,2.36,0.25),mat(shade))
		box(self,Vector3(x,2.83,8.54),Vector3(1.17,0.13,0.15),orange)
		box(self,Vector3(x+1.26,0.012,10.7),Vector3(0.084,0.014,3.7),stripe)
	for i in range(8):
		box(self,Vector3(-6.0+float(i)*1.7,0.014,16.2),Vector3(0.87,0.017,0.093),stripe)
	var sign:=Label3D.new()
	sign.position=Vector3(0,3.40,8.50)
	sign.font_size=64
	sign.pixel_size=0.012
	sign.text=""
	sign.modulate=Color("#ffc484")
	add_child(sign)


# Short voxel splash for enemy impacts; scenery still gives dust sparks.
func blood_hit(actor: Node3D, where: Vector3, lethal: bool) -> void:
	blood_hits+=1
	var burst:=Node3D.new()
	burst.name="BloodBurst"
	add_child(burst)
	burst.position=where
	var facing:=(player.position-actor.position).normalized()
	var side:=facing.cross(Vector3.UP)
	var tween:=create_tween().bind_node(burst).set_parallel()
	for i in range(15 if lethal else 9):
		var phi:=2.399*float(i)
		var size:=0.12+float(i%3)*0.025
		var chunk:=box(burst,side*sin(phi)*0.10,Vector3.ONE*size,blood_red if i%3!=0 else blood_dark)
		var spread: float=1.28 if lethal else 0.84
		var goal:=(side*cos(phi)*0.62+facing*(0.28+float(i%4)*0.07)+Vector3.UP*(0.12+float(i%5)*0.105))*spread
		tween.tween_property(chunk,"position",goal,0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chunk,"scale",Vector3.ONE*0.04,0.22).set_delay(0.14)
	tween.chain().tween_callback(burst.queue_free)
	# A blocky mark follows the character when it recoils and falls.
	if not actor.has_node("HitStain"):
		var stain:=Node3D.new()
		stain.name="HitStain"
		actor.add_child(stain)
		box(stain,Vector3(0.10,0.96,0.178),Vector3(0.22,0.18,0.019),blood_dark)
		box(stain,Vector3(0.01,0.86,0.183),Vector3(0.11,0.08,0.020),blood_red)

func blood_pool(loc: Vector3) -> void:
	if is_instance_valid(d1_floor_marks):
		d1_floor_marks.add_death(loc)
		return
	if is_instance_valid(arcade_feedback):
		arcade_feedback.stain(loc)
		return
	var stain:=Node3D.new()
	stain.name="BloodGround"
	add_child(stain)
	stain.position=Vector3(loc.x,0.022,loc.z-0.20)
	for i in range(5):
		var angle:=2.399*float(i)
		var offset:=Vector3(cos(angle)*0.34,0.0003*float(i),sin(angle)*0.28)
		box(stain,offset,Vector3(0.59-float(i)*0.063,0.014,0.43-float(i)*0.038),blood_floor)
	blood_marks.append(stain)
	if blood_marks.size()>20:
		blood_marks.pop_front().queue_free()

func build_block_extension() -> void:
	var asphalt:=mat(Color("#2e374d"),0.72)
	var walk_tile:=mat(Color("#69738a"))
	var concrete:=mat(Color("#434d68"))
	var stripe:=mat(Color("#f6d581"),0.7,0.17)
	var shop_window:=mat(Color("#4bdddc"),0.48,0.69)
	var brick:=mat(Color("#544962"))
	box(self,Vector3(0,-0.19,21.13),Vector3(31,0.23,23.0),asphalt)
	box(self,Vector3(0,-0.075,30.92),Vector3(30.4,0.13,1.55),concrete)
	for j in range(-7,8):
		box(self,Vector3(float(j)*2.04,0.011,28.98),Vector3(0.80,0.015,0.11),stripe)
	for x in [-13.0,13.0]:
		lamp(Vector3(x,2.96,29.1),Color("#efa869"),2.25,8.6)
	block_sign("SOUTH LOOP",Vector3(-10.7,1.97,31.95),Color("#ffdc9d"))
	box(self,Vector3(0,-0.08,24.02),Vector3(30,0.12,1.46),concrete)
	for side in [-1,1]:
		var fx:=float(side)
		box(self,Vector3(fx*11.8,-0.025,10.42),Vector3(6.3,0.066,2.7),walk_tile)
		box(self,Vector3(fx*11.32,1.73,8.67),Vector3(7.92,3.46,0.38),brick)
		for j in range(3):
			box(self,Vector3(fx*(8.95+float(j)*2.22),1.84,9.17),Vector3(1.60,1.14,0.065),shop_window)
		for j in range(4):
			var x:=fx*(8.45+float(j)*1.7)
			box(self,Vector3(x,0.007,15.58),Vector3(0.064,0.014,3.02),stripe)
			box(self,Vector3(x,0.008,20.10),Vector3(0.83,0.016,0.065),stripe)
		box(self,Vector3(fx*13.1,1.72,20.7),Vector3(0.12,3.44,0.12),concrete)
		box(self,Vector3(fx*13.0,3.47,20.7),Vector3(0.48,0.15,0.42),stripe)
		lamp(Vector3(fx*12.9,3.22,20.7),Color("#ffc386"),2.5,9.0)
		for j in range(2):
			var x:=fx*(9.85+float(j)*3.5)
			box(self,Vector3(x,0.62,32.15),Vector3(0.16,1.25,0.16),concrete)
			box(self,Vector3(x,1.35,32.15),Vector3(0.39,0.39,0.12),stripe)
		block_sign("LAUNDROMAT" if side<0 else "PARKING",Vector3(fx*11.1,3.02,9.25),Color("#a6ffdc") if side<0 else Color("#ffdf9c"))
	for j in range(-7,8):
		box(self,Vector3(float(j)*2.05,0.014,23.16),Vector3(0.73,0.018,0.083),stripe)
	for j in range(7):
		box(self,Vector3(9.1+float(j)*0.66,0.014,18.1),Vector3(0.36,0.017,1.19),mat(Color("#9faecc")))
	place_car(Vector3(-5.63,0,15.9),Color("#b0545d"),true)
	place_car(Vector3(5.59,0,19.42),Color("#36a2b6"),false)
	place_car(Vector3(11.16,0,13.75),Color("#d5a355"),true)
	place_car(Vector3(-11.70,0,21.23),Color("#6886c2"),false)

func block_sign(words:String, where:Vector3, tint:Color, pixel_scale:float=0.008) -> void:
	var plaque:=Label3D.new()
	plaque.text=words
	plaque.position=where
	plaque.font_size=48
	plaque.pixel_size=minf(pixel_scale,0.0055)
	plaque.modulate=tint
	add_child(plaque)

const AlarmMarker=preload("res://levels/car_alarm_marker.gd")

func place_car(at: Vector3, tint: Color, reverse: bool) -> void:
	var car:=Node3D.new()
	add_child(car)
	car.position=at
	car.rotation.y=PI if reverse else 0.0
	var paint:=mat(tint,0.44,0.08,0.23)
	var glass:=mat(Color("#274465"),0.28,0.20,0.21)
	var tyre:=mat(Color("#1b2233"))
	var metal:=mat(Color("#7690a2"),0.46,0.12)
	var dark_lamp:=mat(Color("#68254c"),0.47,0.10)
	var glow:=mat(Color("#ffd75c"),0.48,1.15)
	box(car,Vector3(0,0.48,0),Vector3(1.79,0.49,3.65),paint)
	box(car,Vector3(0,0.77,-1.19),Vector3(1.76,0.14,1.17),paint)
	box(car,Vector3(0,1.01,0.13),Vector3(1.52,0.47,1.62),glass)
	box(car,Vector3(0,1.29,0.17),Vector3(1.48,0.095,1.29),paint)
	for end in [-1,1]:
		var z:=float(end)
		box(car,Vector3(0,0.32,z*1.83),Vector3(1.77,0.15,0.11),metal)
		box(car,Vector3(0,0.50,z*1.875),Vector3(0.43,0.14,0.045),tyre)
	for side in [-1,1]:
		var x:=float(side)
		for end in [-1,1]:
			var wheel:=MeshInstance3D.new()
			var rim:=CylinderMesh.new()
			rim.top_radius=0.29
			rim.bottom_radius=0.29
			rim.height=0.25
			rim.radial_segments=10
			wheel.mesh=rim
			wheel.material_override=tyre
			car.add_child(wheel)
			wheel.position=Vector3(x*0.84,0.31,float(end)*1.15)
			wheel.rotation.z=PI*0.5
			box(car,Vector3(x*0.982,0.31,float(end)*1.15),Vector3(0.022,0.24,0.24),metal)
		box(car,Vector3(x*0.79,0.98,-0.11),Vector3(0.055,0.49,0.10),paint)
		box(car,Vector3(x*0.94,0.91,-0.56),Vector3(0.23,0.09,0.18),paint)
		box(car,Vector3(x*0.59,0.60,-1.84),Vector3(0.38,0.15,0.05),mat(Color("#b0dbff"),0.72,0.35))
		box(car,Vector3(x*0.63,0.56,1.84),Vector3(0.34,0.14,0.05),dark_lamp)
	var flashes: Array[MeshInstance3D]=[]
	for z in [-1.88,1.88]:
		for x in [-0.70,0.70]:
			var bulb:=box(car,Vector3(float(x),0.62,float(z)),Vector3(0.39,0.17,0.065),glow)
			bulb.hide()
			flashes.append(bulb)
	var badge:=Label3D.new()
	badge.text=""
	badge.font_size=40
	badge.pixel_size=0.010
	badge.position=Vector3(0,1.68,0)
	badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	badge.modulate=Color("#ffd56b")
	car.add_child(badge)
	badge.hide()
	var horn:=AudioStreamPlayer3D.new()
	horn.stream=load("res://audio/car_security_alarm.wav") as AudioStream
	horn.unit_size=9.0
	horn.max_distance=26.0
	horn.max_db=-1.0
	horn.volume_db=-3.0
	horn.position=Vector3(0,0.63,-1.0)
	car.add_child(horn)
	var marker:=AlarmMarker.build(self,car)
	cars.append({"node":car,"horn":horn,"marker":marker,"lights":flashes,"badge":badge,"cool":0.0,
		"footprint":Rect2(Vector2(at.x-1.0,at.z-1.88),Vector2(2.0,3.76)),
		"volume":AABB(at+Vector3(-1.0,0.12,-1.89),Vector3(2.0,1.21,3.78))})

func trigger_alarm(index: int) -> void:
	if day_chapter_active or index<0 or index>=cars.size() or alarm_car==index or float(cars[index].cool)>0.0:
		return
	if alarm_car>=0:
		stop_alarm()
	alarm_car=index
	alarm_left=ALARM_DURATION
	var car:=cars[index]
	car.cool=ALARM_DURATION+ALARM_COOLDOWN
	car.horn.play()
	car.badge.show()
	AlarmMarker.show_status(car.marker,true,false)

func stop_alarm() -> void:
	if alarm_car>=0:
		var car:=cars[alarm_car]
		car.horn.stop()
		car.badge.hide()
		AlarmMarker.show_status(car.marker,false,false)
		for bulb in car.lights:
			bulb.hide()
	alarm_left=0.0
	alarm_car=-1

func update_alarms(dt: float) -> void:
	for i in range(cars.size()):
		var car:Dictionary=cars[i]
		var before:float=float(car.cool)
		car.cool=maxf(0.0,before-dt)
		if before>0.0 and float(car.cool)<=0.0 and i!=alarm_car:
			AlarmMarker.show_status(car.marker,false,true)
	if alarm_car<0:
		return
	alarm_left-=dt
	if alarm_left<=0.0:
		stop_alarm()
		return
	var blink:=fmod(ALARM_DURATION-alarm_left,0.50)<0.27
	for bulb in cars[alarm_car].lights:
		bulb.visible=blink

func hears_alarm(actor: Node3D) -> bool:
	if alarm_car<0 or actor.position.z<DOOR_Z+0.08:
		return false
	var source: Node3D=cars[alarm_car].node
	return actor.position.distance_to(source.position)<ALARM_RADIUS

func parking_spot(actor: Node3D) -> Vector3:
	if int(actor.get_meta("parked_car",-1))==alarm_car:
		return actor.get_meta("parked_goal")
	var car: Node3D=cars[alarm_car].node
	var offset:=actor.position-car.position
	var index:=int(actor.get_meta("alarm_slot",0))
	var spread:float=(float(index%3)-1.0)*0.59
	var pick:Vector3
	if absf(offset.z)*1.54>=absf(offset.x)*2.43:
		pick=Vector3(spread,0,2.47 if offset.z>=0.0 else -2.47)
	else:
		pick=Vector3(1.56 if offset.x>=0.0 else -1.56,0,spread)
	var goal:=car.position+pick
	actor.set_meta("parked_car",alarm_car)
	actor.set_meta("parked_goal",goal)
	return goal

func step_around_cars(actor:Node3D,heading:Vector3,distance:float,goal:=Vector3.INF)->void:
	# Preserve normal tick speed but never spend an unbounded hitch budget.
	var remaining:=minf(distance,4.0)
	while remaining>0.0001:
		var stride:=minf(remaining,0.24)
		remaining-=stride
		if not _enemy_cover_step(actor,heading,stride,goal):
			break

func _enemy_cover_step(actor:Node3D,heading:Vector3,distance:float,goal:Vector3)->bool:
	var old:=actor.position
	var h:=heading
	var next:Vector3=actor.get_meta(EnemyCover.NEXT_CORNER,Vector3.INF)
	if next.is_finite():
		var can_resume:=goal.is_finite() and (not night_district or old.distance_to(goal)<8.0) and EnemyCover.sight_clear(self,old,goal) and not EnemyCover.first_solid(self,old,goal).has_volume()
		if old.distance_to(next)<=0.18 or can_resume:
			actor.remove_meta(EnemyCover.NEXT_CORNER)
			actor.set_meta(&"cover_last",next)
		else:
			h=(next-old).normalized()
	var proposed:=EnemyCover.normal_step(self,old,old+h*distance)
	if proposed.distance_to(old)<distance*0.38:
		if goal.is_finite() and (not night_district or tick>=float(actor.get_meta(&"cover_retry",0.0))):
			var block:=EnemyCover.first_solid(self,old,old+h*maxf(distance,0.28 if night_district else distance))
			if night_district:
				actor.set_meta(&"cover_retry",tick+0.20)
			if block.has_volume():
				var detour:=EnemyCover.remember_turn(self,actor,block,goal)
				if detour.is_finite():
					proposed=EnemyCover.normal_step(self,old,old+(detour-old).normalized()*distance)
		if proposed.distance_to(old)<distance*0.38:
			var side:=Vector3(h.z,0,-h.x)
			var sign_value:float=1.0 if int(actor.get_meta("alarm_slot",0))%2==0 else -1.0
			var across:=EnemyCover.normal_step(self,old,old+side*distance*sign_value)
			if across.distance_to(old)<distance*0.30:
				across=EnemyCover.normal_step(self,old,old-side*distance*sign_value)
			if across.distance_to(old)>proposed.distance_to(old):
				proposed=across
	if district==1 and wave_mode and not night_district and not mercer_north_open():
		proposed.z=minf(proposed.z,DayExteriors.SAFE_ENEMY_Z)
	actor.position=proposed
	return proposed.distance_squared_to(old)>0.000001


func build_special_models(actor: Node3D) -> void:
	var metal:=mat(Color("#29445e"),0.48,0.08,0.30)
	var silver:=mat(Color("#83c1d0"),0.42,0.14,0.42)
	var amber:=mat(Color("#ed7852"),0.50,0.18)
	var tank_blue:=mat(Color("#208c9b"),0.45,0.14)
	for kind in special_keys():
		var mount:=Node3D.new()
		actor.add_child(mount)
		mount.position=Vector3(0.43,1.03,-0.29)
		mount.hide()
		special_meshes[kind]=mount
		if Arsenal.CATALOG.has(kind):
			ArsenalModels.build(self,mount,kind)
			continue
		box(mount,Vector3(0,-0.05,0.10),Vector3(0.28,0.24,0.39),metal)
		if kind=="minigun":
			minigun_rotor=Node3D.new()
			mount.add_child(minigun_rotor)
			for i in range(4):
				var phase:=TAU*float(i)/4.0
				box(minigun_rotor,Vector3(cos(phase)*0.102,sin(phase)*0.102,-0.32),Vector3(0.075,0.075,0.62),silver)
			box(minigun_rotor,Vector3(0,0,-0.11),Vector3(0.30,0.30,0.075),metal)
			box(minigun_rotor,Vector3(0,0,-0.48),Vector3(0.28,0.28,0.065),metal)
		else:
			box(mount,Vector3(0,0.0,-0.27),Vector3(0.18,0.17,0.63),tank_blue)
			box(mount,Vector3(0,0,-0.53),Vector3(0.25,0.23,0.14),amber)
			box(mount,Vector3(0,-0.21,0.05),Vector3(0.23,0.25,0.31),tank_blue)

func reset_ammo_drop_budget()->void:
	if ammo_generated_wave==wave:
		return # a same-wave retry is not a second budget
	ammo_generated_wave=wave
	ammo_generated_this_wave=0
	ammo_guaranteed_generated=false

func _maybe_drop_d1_ammo(loc:Vector3)->bool:
	if not uses_direct_kill_cash() or D1DogRound.total_for(wave)>0:
		return false
	reset_ammo_drop_budget()
	if ammo_generated_this_wave>=AMMO_DROP_CAP or ammo_drops.size()>=AMMO_DROP_CAP:
		return false
	if ammo_drop_rng.randi_range(1,1000)>AMMO_ROLL_PER_1000:
		return false
	return spawn_ammo_drop(_d1_ammo_landing(loc))

func _d1_ammo_landing(anchor:Vector3,side:=1.0)->Vector3:
	var start:=Vector3(anchor.x,0.44,anchor.z)
	for offset in [Vector3(side*0.68,0,0),Vector3(-side*0.68,0,0),Vector3(0,0,0.68),Vector3(0,0,-0.68)]:
		var loc:Vector3=anchor+offset
		var point:=Vector3(loc.x,start.y,loc.z)
		if int(nearest_contact(start,point,true).kind)!=0:
			continue
		var fits:=true
		for solid:AABB in map_boxes:
			if solid.grow(0.20).has_point(point):
				fits=false
				break
		if fits:
			return loc
	return anchor

func spawn_ammo_drop(loc:Vector3,guaranteed_dog:=false) -> bool:
	var campaign:=uses_direct_kill_cash()
	if campaign:
		reset_ammo_drop_budget()
		var dog_only:=D1DogRound.total_for(wave)>0
		if ammo_generated_this_wave>=AMMO_DROP_CAP:
			return false
		if guaranteed_dog:
			if not dog_only or ammo_guaranteed_generated or not is_instance_valid(dog_round) or not dog_round.active or not wave_actors.is_empty() or not wave_queue.is_empty():
				return false
		elif dog_only:
			return false
	if ammo_drops.size()>=AMMO_DROP_CAP:
		if not guaranteed_dog:
			return false
		var oldest:Node3D=ammo_drops.pop_front()
		oldest.queue_free()
	var crate:=Node3D.new()
	crate.name="MaxAmmoCrate"
	add_child(crate)
	crate.position=loc+Vector3.UP*0.45
	if guaranteed_dog:
		crate.set_meta(&"guaranteed_dog_ammo",true)
		crate.set_meta(&"dog_reward_wave",wave)
	if campaign:
		ammo_generated_this_wave+=1
		if guaranteed_dog:
			ammo_guaranteed_generated=true
		crate.set_meta(&"ammo_origin_wave",wave)
		crate.set_meta(&"ammo_expires_at",tick+AMMO_PICKUP_SECONDS)
	_build_max_ammo_art(crate,campaign,guaranteed_dog)
	ammo_drops.append(crate)
	return true

func build_developer_ammo_replica(loc:Vector3)->Node3D:
	if not dev_entry_built:
		return null
	var crate:=Node3D.new()
	crate.name="MaxAmmoCrate"
	add_child(crate)
	crate.position=loc+Vector3.UP*0.45
	crate.set_meta(&"guaranteed_dog_ammo",true)
	crate.set_meta(&"dog_reward_wave",5)
	_build_max_ammo_art(crate,true,true)
	ammo_drops.append(crate)
	return crate

func _build_max_ammo_art(crate:Node3D,campaign:bool,guaranteed_dog:bool)->void:
	var glow:=mat(Color("#ffca68") if guaranteed_dog else Color("#edb650") if campaign else Color("#63e4b6"),0.51,0.95 if guaranteed_dog else 0.59)
	var dark:=mat(Color("#a46524") if campaign and guaranteed_dog else Color("#285575"),0.64,0.25 if campaign and guaranteed_dog else 0.16)
	box(crate,Vector3.ZERO,Vector3(0.60,0.34,0.37),dark)
	box(crate,Vector3(0,0.16,0),Vector3(0.64,0.08,0.40),glow)
	for x in [-0.16,0.16]:
		box(crate,Vector3(float(x),0.0,0.19),Vector3(0.06,0.27,0.03),glow)
	if campaign:
		var brass:=mat(Color("#daa959"),0.42,0.18,0.44)
		for x in [-0.092,0.0,0.092]:
			box(crate,Vector3(float(x),0.214,0.01),Vector3(0.044,0.021,0.115),brass)
		crate.set_meta(&"ammo_glow",glow)
	else:
		var label:=Label3D.new()
		label.name="AmmoDropLabel"
		label.text=""
		label.position=Vector3(0,0.48,0)
		label.font_size=51
		label.pixel_size=0.0065
		label.modulate=Color("#adffdc")
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.visible=not night_district
		crate.add_child(label)

func update_ammo_drops(dt:float) -> void:
	for j in range(ammo_drops.size()-1,-1,-1):
		var crate:=ammo_drops[j]
		var remaining:=float(crate.get_meta(&"ammo_expires_at",INF))-tick
		if remaining<=0.0:
			ammo_drops.remove_at(j)
			crate.queue_free()
			continue
		if remaining<10.0:
			var glow:=crate.get_meta(&"ammo_glow",null) as StandardMaterial3D
			if glow!=null:
				var blip:=(10.0-remaining) if remaining>5.0 else (5.0-remaining)*3.0
				var intensity:=1.55 if crate.has_meta(&"guaranteed_dog_ammo") else 1.0
				glow.emission_energy_multiplier=(0.30+0.46*(0.5+0.5*cos(TAU*blip)))*intensity
		crate.rotation.y+=1.6*dt
		crate.position.y=0.43+sin(tick*3.2)*0.075
		if crate.position.distance_to(player.position)>1.16:
			continue
		if crate.has_meta(&"ammo_origin_wave"):
			var from:=Vector3(player.position.x,crate.position.y,player.position.z)
			if int(nearest_contact(from,crate.position,true).kind)!=0:
				continue
		if not refill_owned_ammo():
			continue
		coin_sound.play()
		announce("MAX AMMO  •  WEAPONS REFILLED",2.15)
		crate.queue_free()
		ammo_drops.remove_at(j)
	if night_district:
		refresh_night_ammo_labels()

func refresh_night_ammo_labels()->void:
	if not is_instance_valid(camera) or ammo_drops.is_empty():
		return
	var viewport_rect:=get_viewport().get_visible_rect()
	var right:=camera.global_basis.x.normalized()
	var up:=camera.global_basis.y.normalized()
	var candidates:Array[Dictionary]=[]
	var max_caption:="MAX AMMO ×%d"%ammo_drops.size()
	var measured:=ThemeDB.fallback_font.get_string_size(max_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,51)
	var half_world:=Vector2(maxf(1.22,measured.x*0.5*0.0065+0.025),maxf(0.21,measured.y*0.5*0.0065+0.025))
	for crate:Node3D in ammo_drops:
		if not is_instance_valid(crate) or crate.is_queued_for_deletion():
			continue
		var label:=crate.get_node_or_null("AmmoDropLabel") as Label3D
		if not is_instance_valid(label):
			continue
		var at:=label.global_position
		if camera.is_position_behind(at):
			label.hide()
			continue
		var center:=camera.unproject_position(at)
		if not viewport_rect.has_point(center):
			label.hide()
			continue
		# Reserve the width of the counted label up front; a count never creates
		# a new overlap. Convert billboard axes to viewport pixels in both views.
		var half_w:=center.distance_to(camera.unproject_position(at+right*half_world.x))+3.0
		var half_h:=center.distance_to(camera.unproject_position(at+up*half_world.y))+3.0
		# Give stacked overhead hints breathing room in dense fights without changing pickup positions.
		var half:=Vector2(half_w,half_h)
		var rect:=Rect2(center-half,half*2.0)
		candidates.append({"label":label,"rect":rect,"distance":camera.global_position.distance_squared_to(at)})
	# The nearest crate wins a visual clash. A hidden label only counts once
	# toward that winning crate. Pickup and refill logic remain per crate.
	candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return a.distance<b.distance)
	var clusters:Array[Dictionary]=[]
	for entry:Dictionary in candidates:
		var recipient:=-1
		for k:int in range(clusters.size()):
			var bounds:Rect2=clusters[k].rect
			if bounds.intersects(entry.rect):
				recipient=k
				break
		if recipient>=0:
			clusters[recipient].count+=1
			entry.label.hide()
		else:
			clusters.append({"label":entry.label,"rect":entry.rect,"count":1})
	for group:Dictionary in clusters:
		var shown:Label3D=group.label
		var caption:String="MAX AMMO ×%d"%group.count if group.count>1 else "MAX AMMO"
		if shown.text!=caption:
			shown.text=caption
		shown.show()

func refill_owned_ammo()->bool:
	var rifle_cap:int=int(call("rifle_capacity")) if has_method("rifle_capacity") else RIFLE_CAPACITY
	var can_refill:=pistol_ammo<PISTOL_CAPACITY or (weapon_collected and (rifle_ammo<rifle_cap or (uses_basic_reload() and rifle_reserve<D1_RIFLE_RESERVE)))
	for key in special_keys():
		can_refill=can_refill or (upgrades.has(key) and int(special_ammo.get(key,0))<special_capacity(key))
	if not can_refill:
		return false
	reload_state.cancel()
	pistol_ammo=PISTOL_CAPACITY
	if weapon_collected:
		rifle_ammo=rifle_cap
		if uses_basic_reload():
			rifle_reserve=D1_RIFLE_RESERVE
	for key in special_keys():
		if upgrades.has(key):
			special_ammo[key]=special_capacity(key)
	sync_weapon()
	return true

func build_route_guides() -> void:
	var aqua:=mat(Color("#68e7fe"),0.6,1.1)
	var dark:=mat(Color("#25324d"),0.72)
	var orange:=mat(Color("#ffc268"),0.6,0.9)
	var lane:=mat(Color("#5f514a"),0.75)
	var reflective:=mat(Color("#ffc771"),0.65,0.3)
	box(self,Vector3(0,3.87,9.29),Vector3(4.8,0.53,0.30),dark)
	box(self,Vector3(0,3.59,9.45),Vector3(4.8,0.07,0.055),aqua)
	block_sign("MINIMARKET ↓",Vector3(-0.16,3.87,9.48),Color("#99f3ff"),0.0070)
	for direction in [-1,1]:
		var x:=float(direction)*1.46
		box(self,Vector3(x,1.55,9.43),Vector3(0.10,2.99,0.085),aqua)
	for i in range(3):
		var z:=10.19+0.44*i
		for side in [-1,1]:
			var arrow:=box(self,Vector3(0.22*float(side),0.027,z),Vector3(0.09,0.02,0.56),aqua)
			arrow.rotation.y=0.88*float(side)
	box(self,Vector3(13.14,0.004,17.54),Vector3(2.08,0.021,12.35),lane)
	for z in [11.29,23.45]:
		box(self,Vector3(12.51,2.54,z),Vector3(2.69,0.45,0.17),dark)
		box(self,Vector3(12.51,2.28,z),Vector3(2.69,0.065,0.19),orange)
		block_sign("PASSAGE  ↔",Vector3(12.51,2.54,z+0.11),Color("#ffdb9a"))
		block_sign("PASSAGE  ↔",Vector3(12.51,2.54,z-0.11),Color("#ffdb9a"))
	for mark in range(12):
		var z:=12.10+float(mark)*0.93
		box(self,Vector3(12.43,0.027,z),Vector3(0.07,0.015,0.57),reflective)
		box(self,Vector3(13.91,0.027,z),Vector3(0.07,0.015,0.57),reflective)
	box(self,Vector3(11.665,0.59,19.20),Vector3(0.18,0.12,5.20),dark)
	for i in range(6):
		var z:=16.68+float(i)*1.01
		box(self,Vector3(11.665,0.40,z),Vector3(0.24,0.80,0.20),dark)
		box(self,Vector3(11.665,0.81,z),Vector3(0.25,0.065,0.22),orange)


func sprint_intensity(move:Vector2)->float:
	if not (keyboard_sprint or (touch_id>=0 and touch_sprint)) or move.length_squared()<0.10:
		return 0.0
	# Only the forward cone accelerates. Side/back input retains ordinary
	# strafe speed and forward diagonals taper rather than snap.
	var forward_share:=maxf(0.0,-move.normalized().y)
	return smoothstep(0.50,0.95,forward_share)

func _reset_armor_plate_budget()->void:
	if armor_plate_wave!=wave:
		armor_plate_wave=wave
		armor_plates_generated_this_wave=0

func _maybe_drop_armor_plate(anchor:Vector3)->bool:
	if not uses_direct_kill_cash() or not armor_purchased or is_instance_valid(armor_plate_pickup):
		return false
	_reset_armor_plate_budget()
	if armor_plates_generated_this_wave>=ARMOR_PLATE_WAVE_CAP or armor_plate_drop_rng.randi_range(1,1000)>ARMOR_PLATE_DROP_PER_1000:
		return false
	var origin:=Vector3(anchor.x,0.43,anchor.z)
	var landing:=anchor
	for offset in [Vector3(0,0,0.70),Vector3(0,0,-0.70),Vector3(-0.70,0,0),Vector3(0.70,0,0)]:
		var point:Vector3=origin+offset
		if int(nearest_contact(origin,point,true).kind)!=0:
			continue
		var clear:=true
		for wall:AABB in map_boxes:
			if wall.grow(0.19).has_point(point):
				clear=false
				break
		if clear:
			landing=anchor+offset
			break
	armor_plate_pickup=Node3D.new()
	armor_plate_pickup.name="ArmorPlate"
	add_child(armor_plate_pickup)
	armor_plate_pickup.position=Vector3(landing.x,0.32,landing.z)
	armor_plate_pickup.set_meta(&"plate_expires_at",tick+ARMOR_PLATE_FLOOR_SECONDS)
	armor_plate_pickup.set_meta(&"plate_origin_wave",wave)
	armor_plates_generated_this_wave+=1
	ArmorPlateArt.build(armor_plate_pickup)
	return true

func update_armor_plate(dt:float,allow_collect:=true)->void:
	if not is_instance_valid(armor_plate_pickup):
		return
	var remaining:=float(armor_plate_pickup.get_meta(&"plate_expires_at"))-tick
	if remaining<=0.0:
		armor_plate_pickup.queue_free()
		armor_plate_pickup=null
		return
	armor_plate_pickup.rotation.y=fposmod(armor_plate_pickup.rotation.y+dt*1.25,TAU)
	armor_plate_pickup.position.y=0.32+sin(tick*3.0)*0.04
	if not allow_collect or day_chapter_active or not armor_purchased or armor>=ARMOR_MAX:
		return
	if player.position.distance_to(armor_plate_pickup.position)>=0.95:
		return
	var from:=Vector3(player.position.x,0.43,player.position.z)
	var to:=Vector3(armor_plate_pickup.position.x,0.43,armor_plate_pickup.position.z)
	if from.distance_squared_to(to)>0.000001 and int(nearest_contact(from,to,true).kind)!=0:
		return
	armor_plate_pickup.queue_free()
	armor_plate_pickup=null
	armor=mini(ARMOR_MAX,armor+ARMOR_PLATE_RESTORE)
	refresh()

func movement_speed(run_intent:=0.0)->float:
	# Sprint and shoes each can grant fast movement, but never multiply each
	# other. Dash owns a separate fixed rate/duration and remains untouched.
	return 3.75*maxf(SPEED_BOOST_SCALE if speed_boost_left>0.0 else 1.0,lerpf(1.0,SPRINT_MULTIPLIER,run_intent))

func uses_d1_speed_shoes()->bool:
	return district==1 and wave_mode and not night_district

func _maybe_drop_speed_shoes(anchor:Vector3)->bool:
	if not uses_d1_speed_shoes() or is_instance_valid(speed_pickup):
		return false
	if speed_drop_rng.randi_range(1,1000)>SPEED_DROP_PER_1000:
		return false
	return spawn_speed_pickup(_d1_ammo_landing(anchor,-1.0))

func spawn_speed_pickup(at:Vector3)->bool:
	if not uses_d1_speed_shoes() or is_instance_valid(speed_pickup):
		return false
	speed_pickup=Node3D.new()
	speed_pickup.name="SpeedShoes"
	add_child(speed_pickup)
	speed_pickup.position=Vector3(at.x,0.04,at.z)
	speed_pickup.set_meta(&"speed_expires_at",tick+SPEED_FLOOR_SECONDS)
	SpeedShoeArt.build(speed_pickup)
	return true

func update_speed_boost(dt:float,allow_collect:=true)->void:
	speed_boost_left=maxf(0.0,speed_boost_left-dt)
	if is_instance_valid(speed_pickup):
		var remaining:=float(speed_pickup.get_meta(&"speed_expires_at"))-tick
		if remaining<=0.0:
			speed_pickup.queue_free()
			speed_pickup=null
		else:
			speed_pickup.rotation.y=fposmod(speed_pickup.rotation.y+dt*1.4,TAU)
			speed_pickup.position.y=0.07+sin(tick*3.1)*0.04
			SpeedShoeArt.pulse(speed_pickup,remaining)
			if allow_collect and not day_chapter_active and player.position.distance_to(speed_pickup.position)<0.95:
				var from:=Vector3(player.position.x,0.43,player.position.z)
				var shoes_at:=Vector3(speed_pickup.position.x,0.43,speed_pickup.position.z)
				if from.distance_squared_to(shoes_at)<0.000001 or int(nearest_contact(from,shoes_at,true).kind)==0:
					# Refreshes one local duration; never stacks.
					speed_boost_left=SPEED_BOOST_SECONDS
					speed_pickup.queue_free()
					speed_pickup=null
					if is_instance_valid(speed_pickup_sound):
						speed_pickup_sound.play()
	if uses_d1_speed_shoes() and is_instance_valid(mobile_combat_hud):
		mobile_combat_hud.update_speed_icon(speed_boost_left)
	if is_instance_valid(speed_label):
		speed_label.visible=speed_boost_left>0.0
		if speed_label.visible:
			speed_label.text="SPEED BOOST  •  %d s" % ceili(speed_boost_left)

static func _make_speed_pickup_chime()->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=12000
	var samples:=PackedByteArray()
	var n:=4200
	var tones:=[390.0,520.0,780.0]
	samples.resize(n*2)
	for i in n:
		var t:=float(i)/float(wav.mix_rate)
		var slot:=mini(2,floori(t/0.098))
		var age:=t-0.098*float(slot)
		var phase:=age*TAU*float(tones[slot])
		var env:=smoothstep(0.0,0.009,age)*(1.0-smoothstep(0.042,0.095,age))
		samples.encode_s16(i*2,roundi((0.71*sin(phase)+0.25*sin(phase*2.01))*env*14500.0))
	wav.data=samples
	return wav

func build_chapter_travel_ui()->void:
	chapter_button=Button.new()
	chapter_button.name="ChapterTravelButton"
	chapter_button.text=CHAPTER_WAYFINDER.hint(false)
	chapter_button.focus_mode=Control.FOCUS_NONE
	ui.add_child(chapter_button)
	chapter_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	chapter_button.offset_left=-230
	chapter_button.offset_right=230
	chapter_button.offset_top=-127
	chapter_button.offset_bottom=-63
	chapter_button.add_theme_font_size_override("font_size",23)
	chapter_button.pressed.connect(request_chapter_travel)
	chapter_button.hide()
	chapter_curtain=CanvasLayer.new()
	chapter_curtain.name="ChapterTravelOverlay"
	chapter_curtain.layer=110
	add_child(chapter_curtain)
	var screen:=ColorRect.new()
	screen.color=Color("#101a24")
	chapter_curtain.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text:=VBoxContainer.new()
	center.add_child(text)
	text.add_theme_constant_override("separation",13)
	chapter_transfer_caption=Label.new()
	chapter_transfer_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	chapter_transfer_caption.add_theme_color_override("font_color",Color("#f6c878"))
	chapter_transfer_caption.add_theme_font_size_override("font_size",22)
	text.add_child(chapter_transfer_caption)
	chapter_title=Label.new()
	chapter_title.add_theme_font_size_override("font_size",46)
	chapter_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(chapter_title)
	chapter_curtain.hide()

func can_travel_chapter()->bool:
	if not allows_legacy_day_chapter() or not is_instance_valid(chapter_world) or chapter_transfer_active or changing_map or resetting_run or intro_playing or health<=0 or not is_instance_valid(player) or get_tree().paused:
		return false
	var p:=player.position
	return absf(p.x)<=2.65 and (p.z>=64.30 and p.z<=68.0 if day_chapter_active else p.z>=58.9 and p.z<=DayExteriors.START_Z+0.01)

func request_chapter_travel()->bool:
	if not can_travel_chapter():
		return false
	chapter_transfer_active=true
	chapter_committed=false
	chapter_transfer_clock=0.0
	reset_controls()
	chapter_button.hide()
	chapter_transfer_caption.text="CHAPTER TRAVEL   /   NIGHT"
	chapter_title.text="MERCER SQUARE" if day_chapter_active else "SUNLINE COAST"
	chapter_curtain.show()
	return true

func tick_chapter_travel(dt:float)->void:
	# Cap elapsed step: even after a hitch, render the boundary before the
	# load and show one settled destination frame before giving input back.
	chapter_transfer_clock+=minf(dt,0.10)
	if not chapter_committed and chapter_transfer_clock>=0.24:
		chapter_committed=true
		commit_chapter_travel()
	if chapter_transfer_clock>=0.84:
		chapter_transfer_active=false
		chapter_curtain.hide()
		chapter_button.text=CHAPTER_WAYFINDER.hint(day_chapter_active)
		chapter_button.visible=can_travel_chapter()
		refresh()

func mount_day_geometry()->void:
	if not allows_legacy_day_chapter() or not is_instance_valid(chapter_world) or is_instance_valid(day_exteriors):
		return
	var previous:=get_child_count()
	var original_bounds:=map_boxes.size()
	day_exteriors=DayExteriors.new()
	day_exteriors.install(self,chapter_world)
	riverfront_aid=preload("res://levels/riverfront_aid.gd").attach(self)
	riverfront_mission=preload("res://levels/riverfront_mission.gd").attach(self)
	CHAPTER_WAYFINDER.build(self,true,Vector3(3.4,0,66))
	for i in range(previous,get_child_count()):
		var n:=get_child(i)
		if n is Node3D:
			chapter_day_nodes.append(n)
	for i in range(original_bounds,map_boxes.size()):
		chapter_day_bounds.append(map_boxes[i])
	map_boxes.resize(original_bounds)

func commit_chapter_travel()->void:
	if not allows_legacy_day_chapter() or not is_instance_valid(chapter_world):
		return
	reset_controls()
	for shot in shots_in_flight:
		var bolt:Node3D=shot.node
		if is_instance_valid(bolt):
			bolt.queue_free()
	shots_in_flight.clear()
	if not day_chapter_active:
		chapter_night_yaw=yaw
		chapter_night_pitch=pitch
		mount_day_geometry()
		chapter_saved_banner_left=banner_left if banner.visible else 0.0
		chapter_saved_banner_text=banner.text
		banner.hide()
		banner_left=0.0
		chapter_night_fx=fx
		chapter_night_fx.end_flame()
		chapter_night_fx.hide()
		chapter_night_fx.process_mode=Node.PROCESS_MODE_DISABLED
		if not is_instance_valid(chapter_day_fx):
			chapter_day_fx=CombatEffects.new()
			chapter_day_fx.game=self
			add_child(chapter_day_fx)
		fx=chapter_day_fx
		fx.process_mode=Node.PROCESS_MODE_INHERIT
		fx.show()
		chapter_night_bounds=map_boxes
		map_boxes=chapter_day_bounds
		chapter_night_hidden.clear()
		var hide_list:=chapter_night_nodes.duplicate()
		hide_list.append_array(wave_actors)
		hide_list.append_array(drops)
		hide_list.append_array(ammo_drops)
		hide_list.append_array(blood_marks)
		for n in [rifle_drop,speed_pickup,armor_plate_pickup,last_fallen]:
			if is_instance_valid(n):
				hide_list.append(n)
		for n in hide_list:
			if is_instance_valid(n) and n.visible:
				chapter_night_hidden.append(n)
				n.hide()
		for n in chapter_day_nodes:
			if is_instance_valid(n):
				n.show()
		if alarm_car>=0:
			cars[alarm_car].horn.stream_paused=true
		chapter_night_actors=wave_actors
		wave_actors=[]
		day_chapter_active=true
		set_meta(&"chapter_id","sunline_coast")
		player.position=Vector3(0,0,66)
		yaw=PI
		pitch=0
		chapter_arrivals+=1
	else:
		chapter_day_fx.end_flame()
		chapter_day_fx.hide()
		chapter_day_fx.process_mode=Node.PROCESS_MODE_DISABLED
		fx=chapter_night_fx
		fx.process_mode=Node.PROCESS_MODE_INHERIT
		fx.show()
		banner.text=chapter_saved_banner_text
		banner_left=chapter_saved_banner_left
		banner.visible=banner_left>0.0
		for n in chapter_day_nodes:
			if is_instance_valid(n):
				n.hide()
		for n in chapter_night_hidden:
			if is_instance_valid(n):
				n.show()
		chapter_night_hidden.clear()
		map_boxes=chapter_night_bounds
		wave_actors=chapter_night_actors
		chapter_night_actors=[]
		if alarm_car>=0:
			cars[alarm_car].horn.stream_paused=false
		day_chapter_active=false
		set_meta(&"chapter_id","mercer_square")
		player.position=chapter_return_point
		yaw=chapter_night_yaw
		pitch=chapter_night_pitch
	day_exteriors.refresh_zone(player.position.z)
	apply_camera_projection()
	move_camera()
	refresh()
