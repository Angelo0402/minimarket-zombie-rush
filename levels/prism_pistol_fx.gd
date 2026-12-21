extends RefCounted

static func cue()->AudioStreamWAV:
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

static func pulse(g:Node3D,node:Node3D,mat:Material)->void:
	node.name="PrismPulse"
	var glow:=MeshInstance3D.new()
	var pulse:=SphereMesh.new()
	pulse.radius=0.104
	pulse.height=0.21
	pulse.radial_segments=10
	pulse.rings=4
	glow.mesh=pulse
	glow.material_override=mat
	glow.scale=Vector3(1.0,1.0,1.72)
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(glow)
	g.box(node,Vector3(0,0,0.25),Vector3(0.045,0.045,0.43),mat)
