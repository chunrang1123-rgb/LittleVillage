extends Node
## Short, local sounds on top of the existing score. Only one voice may start
## per quiet interval. No world RNG, global effects or saved state are used.
const Synth = preload("res://scripts/outing_sounds.gd")
const Hearth = preload("res://scripts/hearth_sounds.gd")
const HZ := Synth.HZ
const DURATIONS := {"hammer":0.66, "cart":0.94, "bell":0.78, "soup":0.56, "bird":0.83, "snow":0.72}
const COOLDOWN := {"hammer":18.0, "cart":21.0, "bell":42.0, "soup":23.0, "bird":35.0, "snow":16.0}
const RADIUS := {"hammer":158.0, "cart":121.0, "bell":167.0, "soup":101.0, "snow":74.0}
const DB := {"hammer":-14.0, "cart":-10.0, "bell":-16.0, "soup":-12.0, "bird":-16.0, "snow":-10.0}
static var _bank := {}
var _voice: AudioStreamPlayer
var _enabled := false
var _elapsed := 0.0
var _next := 1.1
var _ready_at := {}
var _index := 0
var _last := ""

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	_voice=AudioStreamPlayer.new()
	add_child(_voice)

func listen(on: bool) -> void:
	_enabled=on
	if not on and _voice!=null: _voice.stop()

func reset() -> void:
	if _voice!=null: _voice.stop()
	_elapsed=0.0
	_next=1.1
	_ready_at.clear()
	_index=0
	_last=""

static func _cue(person: Dictionary, minute: int, weather: String) -> String:
	if person.get("opacity",1.0)<0.6: return ""
	if person.walking:
		if person.activity=="cart": return "cart"
		if weather=="Snow": return "snow"
		if person.id=="mail" or (person.id=="child" and minute>=420 and minute<545):
			return "bell"
	elif person.activity=="repair": return "hammer"
	elif person.activity=="cook": return "soup"
	elif person.activity=="shovel" and weather=="Snow": return "snow"
	return ""

func advance(delta: float, player: Vector2, people: Array, minute: int, weather: String) -> void:
	if not _enabled or not is_finite(delta) or delta<=0: return
	_elapsed+=delta
	if minute<360 or minute>=1200 or _elapsed<_next: return
	# A sparse probe, even when there is no eligible work within earshot.
	_next=_elapsed+0.24
	var best := ""
	var norm := 1.0
	for person in people:
		var cue := _cue(person,minute,weather)
		if cue.is_empty() or _elapsed<_ready_at.get(cue,0.0): continue
		var relative := player.distance_to(person.pos)/float(RADIUS[cue])
		if relative<norm:
			best=cue
			norm=relative
	if best.is_empty() and weather=="Clear" and (minute<567 or (minute>=987 and minute<1110)):
		if _elapsed>=_ready_at.get("bird",0.0):
			best="bird"
			norm=0.25
	if best.is_empty(): return
	_last=best
	_ready_at[best]=_elapsed+float(COOLDOWN[best])
	_next=_elapsed+float([5.2,7.4,6.3,8.1][_index%4])
	_index+=1
	if _voice==null: return
	_voice.stream=sound(best)
	_voice.pitch_scale=[0.99,1.03,0.96,1.0][_index%4]
	_voice.volume_db=float(DB[best])-12.0*norm*norm
	_voice.play()

static func sound(id: String) -> AudioStreamWAV:
	if id=="soup": return Hearth.sound("serve")
	if not DURATIONS.has(id): return null
	if _bank.has(id): return _bank[id]
	var rng:=RandomNumberGenerator.new()
	rng.seed=id.hash()
	var mix:=PackedFloat32Array()
	mix.resize(ceili(HZ*float(DURATIONS[id])))
	match id:
		"hammer":
			Synth._gust(mix,rng,0,0.046,0.71,0.79)
			Synth._tone(mix,0,0.090,0.59,311,193)
			for f in [882,1570,2371,3940]:
				Synth._tone(mix,0.012,0.50-f*0.000071,211.0/f,f,f-3)
		"cart":
			Synth._gust(mix,rng,0,0.94,0.42,0.087)
			for i in range(6):
				var t:=i*0.141+rng.randf_range(0.0,0.022)
				var level:=0.17 if i%2==0 else 0.10
				Synth._tone(mix,t,0.125,level,147,96)
				Synth._gust(mix,rng,t,0.086,level*1.3,0.33)
				Synth._tone(mix,t+0.029,0.058,level*0.44,374,279)
			Synth._tone(mix,0.30,0.18,0.027,537,684)
		"bell":
			for at in [0.0,0.128]:
				var f: float=1302.0+at*147.0
				Synth._tone(mix,at,0.63,0.20,f,f)
				Synth._tone(mix,at,0.48,0.099,f*1.013,f*1.013)
				Synth._tone(mix,at,0.21,0.046,f*2.64,f*2.64)
				Synth._gust(mix,rng,at,0.029,0.20,0.71)
		"bird":
			for start in [0.0,0.256,0.61]:
				var f: float=1610.0+start*433.0
				Synth._tone(mix,start,0.10,0.068,f,f*1.37)
				Synth._tone(mix,start+0.044,0.157,0.10,f*1.29,f*0.91)
				Synth._gust(mix,rng,start,0.163,0.023,0.76,0.16)
		"snow":
			for at in [0.0,0.366]:
				Synth._gust(mix,rng,at,0.335,0.87,0.13,0.22)
				Synth._tone(mix,at,0.128,0.093,185,85)
				for i in range(17):
					Synth._gust(mix,rng,at+rng.randf_range(0.01,0.217),0.045,0.19,0.63)
	var peak:=0.001
	for sample in mix: peak=maxf(peak,absf(sample))
	var pcm:=PackedByteArray()
	pcm.resize(mix.size()*2)
	for i in range(mix.size()): pcm.encode_s16(i*2,roundi(14300.0*mix[i]/peak))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=HZ
	clip.stereo=false
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.loop_mode=AudioStreamWAV.LOOP_DISABLED
	clip.data=pcm
	_bank[id]=clip
	return clip
