extends AudioStreamPlayer

# Seamless mono bed of wind, wash against the quay and damped cable knocks.
func _ready():
	var rate = 12000
	var pcm = PackedByteArray()
	pcm.resize(rate*16)
	var rng = RandomNumberGenerator.new()
	rng.seed = 19827
	var wind = 0.0
	var water = 0.0
	for i in rate*8:
		var t = float(i)/rate
		var noise = rng.randf_range(-1,1)
		wind = lerpf(wind,noise,.039)
		water = lerpf(water,noise,.36)
		var wash = .5+.5*sin(t*TAU*.375+.83*sin(t*TAU*.25))
		var sample = wind*(.74+.23*cos(t*TAU*.125))+water*.16*wash
		var age = t-2.37 if t<5.91 else t-5.91
		if age>0:
			sample += exp(-age*9)*(.069*sin(age*1347)+.043*sin(age*3510))
		sample *= smoothstep(0,.1,minf(t,8-t))
		pcm.encode_s16(i*2,clampi(int(sample*28000),-32767,32767))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = rate*8
	stream = wav
	volume_db = -21
	if DisplayServer.get_name()!="headless": play()
