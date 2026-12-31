extends RefCounted
## One-shot kitchen effects. Reuse the outdoor synth's filtered noise and
## rising/falling tones, without instantiating its players or changing buses.
const Synth := preload("res://scripts/outing_sounds.gd")
const HZ := Synth.HZ
const LENGTH := {"fire":0.62, "chop":0.33, "boil":0.65, "serve":0.56}
static var _bank := {}

static func sound(id: String) -> AudioStreamWAV:
	if not LENGTH.has(id): return null
	if _bank.has(id): return _bank[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var mix := PackedFloat32Array()
	mix.resize(ceili(HZ*LENGTH[id]))
	match id:
		"fire":
			Synth._gust(mix,rng,0,0.62,0.75,0.093,0.26)
			for i in range(24):
				var at := rng.randf_range(0.015,0.55)
				var size := rng.randf_range(0.008,0.044)
				Synth._gust(mix,rng,at,size,0.23+size*9.0,0.79)
				if size>0.032: Synth._tone(mix,at,size,0.14,840,290)
		"chop":
			for at in [0.0,0.158]:
				# The short swish precedes the blade's tap and the hollow board.
				Synth._gust(mix,rng,at,0.040,0.32,0.41,0.74)
				Synth._gust(mix,rng,at+0.03,0.039,0.8,0.76)
				Synth._tone(mix,at+0.03,0.095,0.50,316+at*280,213)
				Synth._tone(mix,at+0.03,0.051,0.26,952,838)
				Synth._tone(mix,at+0.03,0.128,0.045,2461,2460)
		"boil":
			Synth._gust(mix,rng,0,0.65,0.52,0.17,0.35)
			for i in range(14):
				var at := 0.01+i*0.040+rng.randf_range(0,0.035)
				var hz := rng.randf_range(202,670)
				Synth._tone(mix,at,0.079,rng.randf_range(0.11,0.23),hz,hz*1.65)
				Synth._gust(mix,rng,at,0.033,0.13,0.48)
		"serve":
			# Two bowls settle on the table with slightly different rim tones.
			for at in [0.0,0.133]:
				Synth._gust(mix,rng,at,0.043,0.42,0.52)
				Synth._tone(mix,at,0.104,0.35,205,134)
				var rim: float = 1112.0+at*1750.0
				Synth._tone(mix,at,0.412,0.127,rim,rim)
				Synth._tone(mix,at,0.193,0.075,rim*2.39,rim*2.39)
	var peak := 0.001
	for sample in mix: peak=maxf(peak,absf(sample))
	var pcm := PackedByteArray()
	pcm.resize(mix.size()*2)
	for i in range(mix.size()): pcm.encode_s16(2*i,roundi(14500.0*mix[i]/peak))
	var clip := AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=HZ
	clip.stereo=false
	clip.loop_mode=AudioStreamWAV.LOOP_DISABLED
	clip.data=pcm
	_bank[id]=clip
	return clip
