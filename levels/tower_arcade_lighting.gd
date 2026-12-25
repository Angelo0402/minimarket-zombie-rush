extends Node3D
## Existing ceiling strip light response, four shadowless slots maximum.
## Row parity allows smooth nearest-row handoff without moving a lit slot.
const ROWS:=[-8.,-4.,0.,4.,8.]
const COLUMNS:=[0.,6.5]
const ENERGY:=1.05
var game:Node3D
var lamps:Array[OmniLight3D]=[]

static func install(g:Node3D,room:Node3D)->void:
	var pool:=new()
	pool.name="ArcadePracticalLightPool"
	pool.game=g
	room.add_child(pool)

func _ready()->void:
	for i in 4:
		var light:=OmniLight3D.new()
		light.name="ArcadeStrip%d"%i
		light.omni_range=5.4
		light.omni_attenuation=1.20
		light.shadow_enabled=false
		light.light_energy=0.
		light.hide()
		add_child(light)
		lamps.append(light)

func _process(_dt:float)->void:
	if not is_visible_in_tree() or not is_instance_valid(game.player):
		for light in lamps:
			light.light_energy=0.
			light.hide()
		return
	update_at(to_local(game.player.global_position))

func update_at(p:Vector3)->void:
	var lower:=clampi(floori((p.z+8.)/4.),-1,4)
	for parity in 2:
		var row:=lower if posmod(lower,2)==parity else lower+1
		for col in 2:
			var light:=lamps[parity*2+col]
			var energy:=0.
			if row>=0 and row<ROWS.size():
				var head:=Vector3(COLUMNS[col],3.02,ROWS[row])
				# Slots change rows at 4 m. Fade fully before reassigning them.
				energy=ENERGY*(1.-smoothstep(1.7,4.0,absf(head.z-p.z)))*(1.-smoothstep(2.8,8.5,absf(head.x-p.x)))
				if energy>0.:
					light.position=head
					light.light_color=Color("#35ccda") if row%2==0 else Color("#fa5893")
			light.light_energy=energy
			light.visible=energy>0.
