extends Node3D
## Four reusable shadowless lights. Midpoints between rows crossfade the two
## nearest rows; a slot changes position only once its previous row has faded.
const ROWS := [70.,82.,94.,106.,118.,130.,142.,154.]
const ENERGY := 1.1
var game: Node3D
var lamps: Array[OmniLight3D] = []

static func install(g: Node3D, street: Node3D) -> void:
	var pool = new()
	pool.name = "StreetLightPool"
	pool.game = g
	street.add_child(pool)

func _ready() -> void:
	for i in 4:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#72cad1") if i%2==0 else Color("#efa35d")
		lamp.omni_range = 8.5
		lamp.omni_attenuation = 1.15
		lamp.shadow_enabled = false
		lamp.light_energy = 0.0
		lamp.visible = false
		add_child(lamp)
		lamps.append(lamp)

func _process(_dt: float) -> void:
	if is_instance_valid(game.player):
		update_at(to_local(game.player.global_position))

func update_at(p: Vector3) -> void:
	# Consecutive rows have opposite parity, so they never contend for a slot.
	var lower := floori((p.z-70.)/12.)
	for parity in 2:
		var row := lower if posmod(lower,2)==parity else lower+1
		for side in 2:
			var lamp := lamps[parity*2+side]
			var energy := 0.0
			if row>=0 and row<ROWS.size():
				var x := 4.78 if row<4 else 4.35
				var y := 3.33 if row<4 else 3.22
				var head := Vector3(-x if side==0 else x,y,ROWS[row])
				var axial := 1.0-smoothstep(5.0,12.0,absf(head.z-p.z))
				var lateral := 1.0-smoothstep(11.0,19.0,absf(head.x-p.x))
				var vertical := 1.0-smoothstep(4.0,10.0,absf(head.y-p.y))
				energy = ENERGY*axial*lateral*vertical
				if energy>0.0: lamp.position = head
			lamp.light_energy = energy
			lamp.visible = energy>0.0
