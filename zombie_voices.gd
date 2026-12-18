extends Node3D

const BANK := {
	"walker":{"near":"walker_near","attack":"walker_attack","hit":"walker_hit","fall":"walker_fall"},
	"runner":{"near":"runner_near","attack":"runner_attack","hit":"runner_hit","fall":"runner_fall"},
	"brute":{"near":"brute_near","attack":"brute_attack","hit":"brute_hit","fall":"brute_fall"}
}
const VOLUMES := {"near":-5.0,"attack":-1.5,"hit":-2.5,"fall":-1.0}
const CAP:=6
var clips: Dictionary={}
var active: Array[AudioStreamPlayer3D]=[]
var event_counts: Dictionary={}
var last_mix:=""
var count:=0

func _ready() -> void:
	for kind in BANK:
		for cue in BANK[kind]:
			var key: String=BANK[kind][cue]
			clips[key]=load("res://audio/voices/"+key+".wav") as AudioStream

func cue(kind: String, event: String, where: Vector3) -> void:
	if not is_inside_tree():
		return
	if not BANK.has(kind):
		kind="walker"
	var key: String=BANK[kind][event]
	var stream:=clips.get(key) as AudioStream
	if stream==null:
		return
	for i in range(active.size()-1,-1,-1):
		if not is_instance_valid(active[i]):
			active.remove_at(i)
	if active.size()>=CAP:
		if event=="near":
			return
		var expendable: AudioStreamPlayer3D=null
		for voice in active:
			if voice.get_meta("cue")=="near":
				expendable=voice
				break
		if expendable==null:
			expendable=active[0]
		expendable.stop()
		active.erase(expendable)
		expendable.queue_free()
	var node:=AudioStreamPlayer3D.new()
	node.stream=stream
	if AudioServer.get_bus_index(&"World SFX")>=0:
		node.bus=&"World SFX"
	node.set_meta("cue",event)
	node.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	node.unit_size=5.5
	node.max_distance=20.0
	node.max_db=-1.5
	node.panning_strength=0.64
	node.volume_db=VOLUMES[event]
	node.pitch_scale=0.98+0.012*float(count%4)
	add_child(node)
	node.global_position=where
	active.append(node)
	node.finished.connect(node.queue_free)
	node.play()
	if OS.is_debug_build():
		event_counts[key]=int(event_counts.get(key,0))+1
		last_mix=key
	count+=1
