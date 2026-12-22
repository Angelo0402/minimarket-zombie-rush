extends Node
## Driven only by the active street director.
var active:=false
var fog_phase:=0.0 # Linear transition clock; presentation is eased separately.
var fog_amount:=0.0
var alarm_count:=0


var active_round:=0
var environment:Environment
var old_enabled:=false
var old_density:=0.0
var old_light:=Color.WHITE
var alarm:AudioStreamPlayer

func setup(host:Node3D, world:Environment)->void:
	environment=world
	name="FirehoundWeather"
	host.add_child(self)
	alarm=AudioStreamPlayer.new()
	alarm.volume_db=-12.0
	alarm.stream=_alarm_stream()
	add_child(alarm)

func begin(round_no:int)->void:
	if active or not round_no in [5,10,15]: return
	active=true
	active_round=round_no
	if fog_phase<=0.0:
		old_enabled=environment.fog_enabled
		old_density=environment.fog_density
		old_light=environment.fog_light_color
	alarm_count+=1
	alarm.play()

func finish() -> void:
	active=false

func tick(dt:float) -> void:
	if not active and fog_phase<=0.0:
		return
	fog_phase=move_toward(fog_phase,1.0 if active else 0.0,maxf(0.0,dt)/(0.8 if active else 5.0))
	fog_amount=smoothstep(0.0,1.0,fog_phase)
	environment.fog_enabled=old_enabled or fog_amount>0.0
	environment.fog_density=lerpf(old_density if old_enabled else 0.0,0.038,fog_amount) if fog_amount>0.0 else old_density
	environment.fog_light_color=old_light.lerp(Color("#49526a"),fog_amount)

static func _alarm_stream() -> AudioStreamWAV:
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=16000
	var data:=PackedByteArray()
	var count:=17600
	data.resize(count*2)
	var phase:=0.0
	for i in count:
		var t:=float(i)/float(count)
		var gate:=smoothstep(0.0,0.06,t)*(1.0-smoothstep(0.65,1.0,t))
		phase+=TAU*lerpf(145.0,88.0,t)/float(audio.mix_rate)
		var sample:=sin(phase)*0.61+sin(phase*0.49)*0.25
		data.encode_s16(i*2,roundi(sample*gate*19000.0))
	audio.data=data
	return audio
