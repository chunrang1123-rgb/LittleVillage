extends Node
## Small, dry, one-shot sounds under the outdoor ambience. No global RNG,
## save state, files, or mixer-bus changes. Voices can overlap, e.g. a throw
## followed immediately by a hit, but cannot outlive the outing.
const HZ := 22050
const LENGTH := {"splash":0.46, "skip":0.20, "snow":0.35, "throw":0.31, "hit":0.24, "leaves":0.51, "spin":0.34}
const DB := {"splash":-9.0, "skip":-12.0, "snow":-10.0, "throw":-12.0, "hit":-11.0, "leaves":-12.0, "spin":-14.0}
const VOICES := 4
var _listening := false
var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	for i in range(VOICES):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_players.append(voice)

func set_listening(on: bool) -> void:
	_listening = on
	if not on:
		for player in _players:
			player.stop()
		_next = 0

func play(cue: String) -> void:
	if not _listening or _players.is_empty() or not LENGTH.has(cue): return
	var voice := _players[_next]
	voice.stream = _clip(cue)
	voice.volume_db = DB[cue]
	voice.pitch_scale = [1.0,1.043,0.966,1.018][_next]
	voice.play()
	_next = (_next+1)%VOICES

func _exit_tree() -> void:
	set_listening(false)

# A shaped gust of filtered noise. The difference of two low passes keeps
# the wind and granular details away from both DC and harsh white hiss.
static func _gust(mix: PackedFloat32Array, rng: RandomNumberGenerator, at: float, duration: float, level: float, cutoff: float, attack := 0.06) -> void:
	var offset := roundi(at*HZ)
	var count := mini(roundi(duration*HZ), mix.size()-offset)
	var soft := 0.0
	var low := 0.0
	for i in range(count):
		var progress := float(i)/(count-1)
		soft += (rng.randf_range(-1,1)-soft)*cutoff
		low += (soft-low)*cutoff*0.25
		var env := smoothstep(0.0,attack,progress)*(1.0-smoothstep(attack,1.0,progress))
		mix[i+offset] += level*env*(soft-low)

# Rising, short resonances for air bubbles and a low descending one for
# compacting snow. Integrating the frequency keeps phase continuous.
static func _tone(mix: PackedFloat32Array, at: float, duration: float, level: float, start_hz: float, end_hz: float) -> void:
	var offset := roundi(at*HZ)
	var count := mini(roundi(duration*HZ),mix.size()-offset)
	for i in range(count):
		var u := float(i)/(count-1)
		var env := smoothstep(0.0,0.055,u)*(1.0-u)*(1.0-u)
		mix[i+offset] += level*env*sin(TAU*i/HZ*lerpf(start_hz,end_hz,u*0.5))

func _clip(cue: String) -> AudioStreamWAV:
	if not LENGTH.has(cue): return null
	if _bank.has(cue): return _bank[cue]
	var rng := RandomNumberGenerator.new()
	rng.seed = cue.hash()
	var mix := PackedFloat32Array()
	mix.resize(ceili(HZ*LENGTH[cue]))
	match cue:
		"splash":
			_gust(mix,rng,0,0.25,1.4,0.19)
			_gust(mix,rng,0.029,0.38,0.35,0.66,0.22)
			_tone(mix,0,0.17,0.31,142,272)
			for i in range(11):
				var t := rng.randf_range(0.046,0.37)
				var hz := rng.randf_range(480,1470)
				_tone(mix,t,0.084,0.105,hz,hz*1.43)
		"skip":
			_gust(mix,rng,0,0.138,0.48,0.49)
			_tone(mix,0,0.135,0.39,312,650)
			_tone(mix,0.036,0.110,0.16,732,1120)
			_tone(mix,0.094,0.082,0.078,1010,1390)
		"snow":
			_gust(mix,rng,0,0.34,1.5,0.16,0.22)
			for i in range(17):
				_gust(mix,rng,rng.randf_range(0.01,0.29),0.03,0.33,0.53)
		"throw":
			_gust(mix,rng,0,0.31,1.7,0.10,0.44)
			_gust(mix,rng,0.046,0.23,0.30,0.35,0.53)
		"hit":
			_gust(mix,rng,0,0.16,1.4,0.14)
			_tone(mix,0,0.132,0.20,144,70)
			_gust(mix,rng,0.018,0.20,0.24,0.57)
		"leaves":
			_gust(mix,rng,0,0.50,0.60,0.34,0.29)
			for i in range(20):
				_gust(mix,rng,rng.randf_range(0.007,0.43),rng.randf_range(0.022,0.069),0.29,0.78,0.16)
		"spin":
			_gust(mix,rng,0,0.34,0.54,0.33,0.24)
			for i in range(5):
				var t := 0.031+i*0.046+i*i*0.005
				_gust(mix,rng,t,0.036,0.24,0.61)
				_tone(mix,t,0.041,0.098,553,322)
	var peak := 0.001
	for sample in mix: peak = maxf(peak,absf(sample))
	var pcm := PackedByteArray()
	pcm.resize(mix.size()*2)
	for i in range(mix.size()): pcm.encode_s16(i*2,roundi(18700.0*mix[i]/peak))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = HZ
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = pcm
	_bank[cue] = stream
	return stream
