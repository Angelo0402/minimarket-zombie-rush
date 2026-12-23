extends RefCounted
## Original, short percussive UI/gameplay cue. No source recording or new audio bus.
static func make()->AudioStreamWAV:
	var cue:=AudioStreamWAV.new()
	cue.mix_rate=22050
	cue.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=PackedByteArray()
	samples.resize(1324)
	for i in 662:
		var t:=float(i)/22050.0
		var envelope:float=minf(t/.0006,1.0)*exp(-t*240.0)
		var wave_sample:=.46*sin(TAU*1360.0*t)+.19*sin(TAU*3190.0*t)
		samples.encode_s16(2*i,roundi(32767.0*wave_sample*envelope))
	cue.data=samples
	return cue
