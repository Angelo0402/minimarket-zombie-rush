extends Node3D
## Night Market loop (PRUEBA bloque5): mystery crate + perk sodas + trap.
## Original names/art only. One shared system, color-only objects (no
## letters floating), price/prompt only in the HUD button. Prices scaled
## to this economy (kill $10, brute $25, wall SMG $30); Angelo tunes.
const ArsenalModels=preload("res://levels/arsenal_models.gd")
const Arsenal=preload("res://arsenal_weapons.gd")

const CRATE_PRICE:=40
const CRATE_DUD_CHANCE:=0.12 # crate relocates, half refund
const CRATE_POOL:=["smg","burst_rifle","heavy_rifle","sniper","minigun","flame"]
const PERKS:Dictionary={
	"vital":{"title":"VITAL POP","price":50,"color":Color("#ff5d73")}, # +50 max HP
	"swift":{"title":"SWIFT POP","price":40,"color":Color("#4be1b8")}, # +12% move, faster trigger
	"deadeye":{"title":"DEADEYE POP","price":50,"color":Color("#ffb44b")}, # +1 damage
}
const TRAP_PRICE:=30
const TRAP_SECONDS:=20.0
const TRAP_COOLDOWN:=45.0
const TRAP_DAMAGE:=2
const CRATE_SPOTS:=[Vector3(-4.2,0,13.5),Vector3(4.6,0,15.8)]

var game
var rng:=RandomNumberGenerator.new()
var forced_roll:="" # test hook: pool key or "dud"
var near_button:Button
var dots:Dictionary={}

# crate state
var crate:Node3D
var crate_lid:Node3D
var crate_mount:Node3D
var crate_beam:Node3D
var crate_spot:=0
var crate_state:="idle" # idle | rolling | ready
var crate_result:=""
var roll_left:=0.0
var cycle_left:=0.0
var cycle_idx:=0

# perk machines: key -> Node3D
var machines:Dictionary={}
# trap state
var trap_switch:Node3D
var trap_arcs:Node3D
var trap_left:=0.0
var trap_cooldown_left:=0.0
var trap_tick:=0.0
var age:=0.0

func _ready()->void:
	rng.randomize()
	_build_crate()
	_build_machine("vital",Vector3(5.6,0,10.7))
	_build_machine("swift",Vector3(-5.6,0,10.7))
	_build_machine("deadeye",Vector3(-4.6,0,17.6))
	_build_trap()
	near_button=Button.new()
	if is_instance_valid(game.ui):
		game.ui.add_child(near_button)
	else:
		game.call_deferred("_attach_wall_button",near_button)
	near_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	near_button.offset_left=-200
	near_button.offset_right=200
	near_button.offset_top=-153
	near_button.offset_bottom=-97
	near_button.add_theme_font_size_override("font_size",23)
	near_button.pressed.connect(interact_nearest)
	near_button.hide()
	call_deferred("_build_dots")

func _build_dots()->void:
	# perk dots: color only, top-left under HUD
	if is_instance_valid(game.ui) and dots.is_empty():
		var x:=36
		for key in PERKS:
			var d:=ColorRect.new()
			d.color=PERKS[key].color
			d.position=Vector2(x,178)
			d.size=Vector2(18,18)
			d.mouse_filter=Control.MOUSE_FILTER_IGNORE
			d.hide()
			game.ui.add_child(d)
			dots[key]=d
			x+=26

func _no_shadow(root:Node)->void:
	for n in root.find_children("*","MeshInstance3D",true,false):
		(n as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_crate()->void:
	crate=Node3D.new()
	crate.position=CRATE_SPOTS[crate_spot]
	add_child(crate)
	var body:=Color("#3a2b52")
	var trim:=Color("#d281ff")
	game.box(crate,Vector3(0,0.34,0),Vector3(1.15,0.62,0.8),game.mat(body,0.7,0.08))
	for x in [-0.52,0.52]:
		game.box(crate,Vector3(x,0.36,0),Vector3(0.09,0.68,0.84),game.arcade_glow(trim))
	game.box(crate,Vector3(0,0.36,0.42),Vector3(0.3,0.3,0.06),game.arcade_glow(Color("#ffe182")))
	crate_lid=Node3D.new()
	crate_lid.position=Vector3(0,0.66,-0.38)
	crate.add_child(crate_lid)
	game.box(crate_lid,Vector3(0,0.08,0.38),Vector3(1.18,0.16,0.82),game.mat(body.lightened(0.25),0.6,0.15))
	game.box(crate_lid,Vector3(0,0.18,0.38),Vector3(1.18,0.05,0.2),game.arcade_glow(trim))
	# light beam: emissive column + one omni, only while rolling/ready
	crate_beam=Node3D.new()
	crate.add_child(crate_beam)
	var beam_mat:=StandardMaterial3D.new()
	beam_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color=Color(0.82,0.51,1.0,0.35)
	game.box(crate_beam,Vector3(0,2.2,0),Vector3(0.5,3.4,0.5),beam_mat)
	var l:=OmniLight3D.new()
	l.position=Vector3(0,1.4,0)
	l.omni_range=3.2
	l.light_color=trim
	l.light_energy=1.4
	crate_beam.add_child(l)
	crate_beam.hide()
	crate_mount=Node3D.new()
	crate_mount.position=Vector3(0,1.05,0.15)
	crate_mount.rotation.y=PI/2.0
	crate_mount.scale=Vector3.ONE*1.3
	crate.add_child(crate_mount)
	_no_shadow(crate)

func _build_machine(key:String,at:Vector3)->void:
	var m:=Node3D.new()
	m.position=at
	add_child(m)
	var color:Color=PERKS[key].color
	game.box(m,Vector3(0,0.95,0),Vector3(0.85,1.9,0.6),game.mat(color.darkened(0.55),0.6,0.1))
	game.box(m,Vector3(0,1.72,0.32),Vector3(0.7,0.34,0.05),game.arcade_glow(color))
	game.box(m,Vector3(0,1.05,0.32),Vector3(0.5,0.8,0.05),game.mat(Color("#141c28"),0.4,0.2))
	# glowing can in the slot: color is the identity, no letters
	game.box(m,Vector3(0,0.62,0.36),Vector3(0.2,0.34,0.2),game.arcade_glow(color))
	game.box(m,Vector3(0,0.83,0.36),Vector3(0.14,0.06,0.14),game.mat(Color("#d9ded2"),0.4,0.3))
	machines[key]=m
	_no_shadow(m)

func _build_trap()->void:
	# electric fence across the minimarket door + switch beside it
	trap_arcs=Node3D.new()
	add_child(trap_arcs)
	for x in [-1.45,1.45]:
		game.box(trap_arcs,Vector3(x,1.0,9.03),Vector3(0.14,2.0,0.14),game.mat(Color("#2b3444"),0.6,0.1))
		game.box(trap_arcs,Vector3(x,2.05,9.03),Vector3(0.2,0.16,0.2),game.arcade_glow(Color("#5eb7ff")))
	for i in range(7):
		var x:=-1.2+float(i)*0.4
		var arc:MeshInstance3D=game.box(trap_arcs,Vector3(x,1.0+sin(float(i)*2.1)*0.45,9.03),Vector3(0.46,0.09,0.09),game.arcade_glow(Color("#c9f1ff")))
		arc.rotation.z=sin(float(i)*1.7)*0.7
		game.box(trap_arcs,Vector3(x,1.0,9.03),Vector3(0.06,1.9,0.06),game.arcade_glow(Color("#5eb7ff")))
	trap_arcs.hide()
	trap_switch=Node3D.new()
	trap_switch.position=Vector3(2.1,0,10.3)
	add_child(trap_switch)
	game.box(trap_switch,Vector3(0,0.75,0),Vector3(0.4,1.5,0.3),game.mat(Color("#2b3444"),0.6,0.1))
	game.box(trap_switch,Vector3(0,1.25,0.17),Vector3(0.24,0.24,0.06),game.arcade_glow(Color("#5eb7ff")))
	_no_shadow(trap_arcs)
	_no_shadow(trap_switch)

# --- station lookup -------------------------------------------------
func _stations()->Array:
	var out:Array=[{"id":"crate","at":crate.position}]
	for key in machines:
		out.append({"id":key,"at":machines[key].position})
	out.append({"id":"trap","at":trap_switch.position})
	return out

func nearest_id()->String:
	var best:=""
	var best_d:=2.3
	for s in _stations():
		var d:float=game.player.position.distance_to(s.at)
		if d<best_d:
			best_d=d
			best=s.id
	return best

func pointer_block(e:InputEvent)->bool:
	return near_button.visible and (e is InputEventScreenTouch or e is InputEventMouseButton) and near_button.get_global_rect().has_point(e.position)

func _prompt(id:String)->String:
	match id:
		"crate":
			if crate_state=="rolling": return "ROLLING..."
			if crate_state=="ready": return "TAKE "+_title(crate_result)
			return "MYSTERY CRATE $%d"%CRATE_PRICE if game.money>=CRATE_PRICE else "CRATE $%d"%CRATE_PRICE
		"trap":
			if trap_left>0.0: return "TRAP ON %ds"%ceili(trap_left)
			if trap_cooldown_left>0.0: return "TRAP CHARGING %ds"%ceili(trap_cooldown_left)
			return "ELECTRIC TRAP $%d"%TRAP_PRICE if game.money>=TRAP_PRICE else "TRAP $%d"%TRAP_PRICE
		_:
			var p:Dictionary=PERKS[id]
			if game.perks.has(id): return p.title+" OWNED"
			return "BUY %s $%d"%[p.title,p.price] if game.money>=int(p.price) else "%s $%d"%[p.title,p.price]

func _title(key:String)->String:
	return String(Arsenal.profile(key).get("title",key.to_upper()))

func interact_nearest()->void:
	var id:=nearest_id()
	if id.is_empty() or game.intro_playing:
		return
	match id:
		"crate": _crate_interact()
		"trap": _trap_interact()
		_: _perk_interact(id)

func _crate_interact()->void:
	if crate_state=="rolling":
		return
	if crate_state=="ready":
		_grant(crate_result)
		crate_state="idle"
		crate_result=""
		_clear_mount()
		crate_beam.hide()
		create_tween().tween_property(crate_lid,"rotation:x",0.0,0.25)
		return
	if game.money<CRATE_PRICE:
		game.announce("NEED $%d"%CRATE_PRICE,1.2)
		return
	if not game.spend_money("crate",CRATE_PRICE):
		return
	crate_state="rolling"
	roll_left=1.25
	cycle_left=0.0
	crate_beam.show()
	create_tween().tween_property(crate_lid,"rotation:x",-1.15,0.28)
	game.coin_sound.play()
	game.refresh()

func _finish_roll()->void:
	var dud:bool=forced_roll=="dud" or (forced_roll.is_empty() and rng.randf()<CRATE_DUD_CHANCE)
	if dud:
		crate_state="idle"
		_clear_mount()
		crate_beam.hide()
		create_tween().tween_property(crate_lid,"rotation:x",0.0,0.25)
		game.earn_money(CRATE_PRICE/2)
		crate_spot=(crate_spot+1)%CRATE_SPOTS.size()
		crate.position=CRATE_SPOTS[crate_spot]
		game.announce("EMPTY! CRATE MOVED  +$%d"%(CRATE_PRICE/2),2.2)
		game.refresh()
		return
	crate_result=forced_roll if CRATE_POOL.has(forced_roll) else CRATE_POOL[rng.randi_range(0,CRATE_POOL.size()-1)]
	forced_roll=""
	crate_state="ready"
	_show_weapon(crate_result)
	game.announce(_title(crate_result)+"!",1.6)

func _grant(key:String)->void:
	# owned roll is never dead: refill + equip
	game.upgrades[key]=true
	game.special_ammo[key]=game.special_capacity(key)
	game.equip_special(key)
	game.announce(_title(key)+" EQUIPPED")
	game.refresh()

func _show_weapon(key:String)->void:
	_clear_mount()
	if Arsenal.CATALOG.has(key):
		ArsenalModels.build(game,crate_mount,key)
	else:
		game.make_weapon(crate_mount,Vector3.ZERO,true)
	_no_shadow(crate_mount)

func _clear_mount()->void:
	for c in crate_mount.get_children():
		c.queue_free()

func _perk_interact(key:String)->void:
	if game.perks.has(key):
		return
	var price:=int(PERKS[key].price)
	if game.money<price:
		game.announce("NEED $%d"%price,1.2)
		return
	if not game.spend_money("perk:"+key,price,"perk:"+key):
		return
	game.perks[key]=true
	if key=="vital":
		game.health=mini(game.max_health(),game.health+50)
	game.coin_sound.play()
	game.announce(PERKS[key].title+"!")
	game.refresh()

func _trap_interact()->void:
	if trap_left>0.0 or trap_cooldown_left>0.0:
		return
	if game.money<TRAP_PRICE:
		game.announce("NEED $%d"%TRAP_PRICE,1.2)
		return
	if not game.spend_money("trap",TRAP_PRICE):
		return
	trap_left=TRAP_SECONDS
	trap_tick=0.0
	trap_arcs.show()
	game.announce("TRAP ON!",1.6)
	game.refresh()

func _trap_zone(p:Vector3)->bool:
	return absf(p.x)<1.45 and p.z>8.55 and p.z<9.55

func _process(dt:float)->void:
	age+=dt
	if crate_state=="rolling":
		roll_left-=dt
		cycle_left-=dt
		if cycle_left<=0.0:
			cycle_left=0.12
			cycle_idx=(cycle_idx+1)%CRATE_POOL.size()
			_show_weapon(CRATE_POOL[cycle_idx])
		crate_mount.rotation.y+=dt*3.0
		if roll_left<=0.0:
			_finish_roll()
	elif crate_state=="ready":
		crate_mount.rotation.y+=dt*1.6
		crate_mount.position.y=1.05+sin(age*4.0)*0.08
	if trap_left>0.0:
		trap_left-=dt
		trap_arcs.visible=fmod(age,0.16)<0.11 # arc flicker
		trap_tick-=dt
		if trap_tick<=0.0:
			trap_tick=0.5
			for actor in game.wave_actors.duplicate():
				if is_instance_valid(actor) and _trap_zone(actor.position):
					game.hit_wave_enemy(actor,actor.position+Vector3.UP,TRAP_DAMAGE)
			if _trap_zone(game.player.position):
				game.hurt_player(4,Vector3(0,1,9.03))
				game.refresh()
		if trap_left<=0.0:
			trap_arcs.hide()
			trap_cooldown_left=TRAP_COOLDOWN
			game.announce("TRAP OFF",1.2)
	elif trap_cooldown_left>0.0:
		trap_cooldown_left=maxf(0.0,trap_cooldown_left-dt)
	for key in dots:
		dots[key].visible=game.perks.has(key)
	var id:=nearest_id()
	var show:bool=not id.is_empty() and not game.intro_playing
	near_button.visible=show
	if show:
		near_button.text=_prompt(id)
