extends Node
## Village traffic is heard locally, in short passes. No engine loops, global RNG,
## mixer changes or saved state. A separate voice handles direct player actions.
const Synth=preload("res://scripts/outing_sounds.gd")
const HZ:=Synth.HZ
# Low engine harmonics need only half the bandwidth of the metallic transients.
const MOTOR_HZ:=11025
const PROBE:=0.15
const RANGE:=143.0
const MIN_GAP:=3.25
const MOVING:={"scooter":"scooter","pickup":"truck","tiller":"truck","car":"car","taxi":"car","coop":"truck","mart":"truck","oil":"truck","bus":"truck","bike":"bell"}
const LENGTH:={"bell":0.75,"scooter":1.64,"truck":1.93,"car":1.72,"bus":1.05,"parcel":0.48,"motor":0.59,"fuel":0.86,"checkout":0.51}
const DB:={"bell":-16.0,"scooter":-13.0,"truck":-14.0,"car":-14.0,"bus":-14.0,"parcel":-13.0,"motor":-13.0,"fuel":-13.0,"checkout":-15.0}
const REST:={"bell":25.0,"scooter":10.0,"truck":9.0,"car":7.0,"bus":22.0,"parcel":13.0}
static var _bank:={}
var _road:AudioStreamPlayer
var _direct:AudioStreamPlayer
var _enabled:=false
var _time:=0.0
var _probe:=0.36
var _next:=0.0
var _next_action:=0.0
var _ready_at:={}
var _near:={}
var _last:=""
var _index:=0

func _ready()->void:
	if DisplayServer.get_name()=="headless": return
	_road=AudioStreamPlayer.new()
	_direct=AudioStreamPlayer.new()
	add_child(_road)
	add_child(_direct)

func listen(on:bool)->void:
	_enabled=on
	if not on: _stop()

func _stop()->void:
	if _road!=null: _road.stop()
	if _direct!=null: _direct.stop()

func reset()->void:
	_stop()
	_time=0.0
	_probe=0.36
	_next=0.0
	_next_action=0.0
	_ready_at.clear()
	_near.clear()
	_last=""
	_index=0

func _exit_tree()->void:
	listen(false)

func cue(id:String)->void:
	if not _enabled or _time<_next_action or not LENGTH.has(id): return
	_next_action=_time+minf(0.32,LENGTH[id])
	_next=maxf(_next,_time+LENGTH[id]+0.55)
	_ready_at[id]=_time+float(REST.get(id,0.0))
	_last=id
	_index+=1
	if _direct==null: return
	_direct.stream=sound(id)
	_direct.volume_db=DB[id]
	_direct.play()

static func _event(v:Dictionary,delta_pos:Vector2)->String:
	var distance_sq:=delta_pos.length_squared()
	if v.speed<4.0:
		if distance_sq>87.0*87.0: return ""
		if v.kind=="bus" and v.action=="승하차": return "bus"
		if v.action.ends_with("배달"): return "parcel"
		return ""
	# Time the pass for the point of closest approach. Distant departures
	# and slow vehicles queued at a crossing are deliberately left silent.
	if v.speed<12.0: return ""
	var lead:float=delta_pos.dot(v.dir)
	var cross:float=delta_pos.cross(v.dir)
	var reach:=clampf(v.speed*0.94,33.0,95.0)
	if lead>reach or lead< -10.0 or absf(cross)>(53.0 if v.kind=="bike" else 91.0): return ""
	return MOVING.get(v.kind,"")

func advance(delta:float,avatar:Vector2,vehicles:Array)->void:
	if not _enabled or delta<=0.0 or not is_finite(delta) or not avatar.is_finite(): return
	_time+=delta
	if _time<_probe: return
	_probe=_time+PROBE
	var present:={}
	var best:=""
	var rank:=INF
	var pan:=0
	var level:=0.0
	for vehicle in vehicles:
		var diff:Vector2=avatar-vehicle.pos
		var d2:=diff.length_squared()
		if d2>RANGE*RANGE or not is_finite(d2): continue
		var id:int=vehicle.id
		var heard:String=_near.get(id,"")
		present[id]=heard
		var event:=_event(vehicle,diff)
		if event=="" or event==heard: continue
		# Remember the first approach even when crowded. Never play a
		# deferred series of bells after a traffic jam or a time jump.
		present[id]=event
		if _time<_next or _time<_ready_at.get(event,0.0): continue
		var score:=d2
		if event in ["bus","parcel"]: score-=11000.0
		if score>=rank: continue
		best=event
		rank=score
		pan=signi(roundi(vehicle.dir.x)) if vehicle.speed>4.0 else 0
		level=float(DB[event])-10.0*d2/(RANGE*RANGE)
	_near=present
	if best=="": return
	_index+=1
	_last=best
	_next=_time+MIN_GAP
	_ready_at[best]=_time+float(REST[best])
	if _road==null: return
	_road.stream=sound(best,pan)
	_road.pitch_scale=[0.99,1.02,0.97,1.0][_index%4]
	_road.volume_db=level
	_road.play()

# A soft tyre wash with two engine harmonics, a lower pulse and a gradual
# pitch drop. The crossing envelope also drives the stereo motion below.
static func _pass(mix:PackedFloat32Array,rng:RandomNumberGenerator,id:String)->void:
	var hz:float={"car":103.0,"scooter":153.0,"truck":77.0}[id]
	var body:float={"car":0.16,"scooter":0.43,"truck":0.31}[id]
	var air:float={"car":0.79,"scooter":0.33,"truck":0.63}[id]
	var rate:=TAU*hz/MOTOR_HZ
	var phase:=0.0
	var tire:=0.0
	var bass:=0.0
	for i in mix.size():
		var t:=float(i)/(mix.size()-1)
		var approach:=smoothstep(0.29,0.71,t)
		var env:=sin(PI*t)
		phase+=rate*(1.053-0.115*approach+0.005*sin(31*t))
		tire+=0.32*(rng.randf_range(-1,1)-tire)
		bass+=0.064*(tire-bass)
		var pulse:=sin(phase)+0.46*sin(phase*2.0)+0.27*sin(phase*3.0)
		mix[i]=env*env*(body*pulse*(0.84+0.16*sin(phase*0.25))+air*(tire-bass))

static func sound(id:String,pan:=0)->AudioStreamWAV:
	if not LENGTH.has(id): return null
	var moving:=id in ["car","truck","scooter"]
	pan=signi(pan) if moving else 0
	var key:=id+str(pan)
	if _bank.has(key): return _bank[key]
	var rng:=RandomNumberGenerator.new()
	rng.seed=id.hash()
	var mix:=PackedFloat32Array()
	var hz:=MOTOR_HZ if moving else HZ
	mix.resize(roundi(hz*float(LENGTH[id])))
	match id:
		"car","truck","scooter":
			_pass(mix,rng,id)
		"bell":
			for at in [0.0,0.137]:
				Synth._tone(mix,at,0.60,0.24,1089,1087)
				Synth._tone(mix,at,0.39,0.13,1101,1098)
				Synth._tone(mix,at,0.18,0.06,2702,2690)
				Synth._gust(mix,rng,at,0.04,0.24,0.6)
		"bus":
			Synth._gust(mix,rng,0,0.55,0.63,0.54,0.21)
			Synth._tone(mix,0,0.45,0.14,115,72)
			Synth._tone(mix,0.33,0.32,0.14,784,784)
			Synth._tone(mix,0.52,0.5,0.16,622,622)
		"parcel":
			Synth._gust(mix,rng,0,0.33,0.54,0.27,0.24)
			Synth._tone(mix,0.22,0.19,0.40,146,75)
			Synth._gust(mix,rng,0.21,0.21,0.71,0.12)
			Synth._tone(mix,0.28,0.19,0.14,218,141)
		"motor":
			Synth._gust(mix,rng,0,0.13,0.42,0.43)
			Synth._tone(mix,0.07,0.50,0.36,115,219)
			Synth._tone(mix,0.07,0.49,0.22,230,438)
			Synth._gust(mix,rng,0.07,0.49,0.55,0.15)
		"fuel":
			Synth._gust(mix,rng,0.06,0.64,0.60,0.14,0.27)
			for at in [0.0,0.68]:
				Synth._tone(mix,at,0.12,0.25,530,206)
				Synth._gust(mix,rng,at,0.069,0.47,0.45)
			for at in [0.18,0.30,0.47]:
				Synth._tone(mix,at,0.15,0.11,280,405)
		"checkout":
			Synth._tone(mix,0,0.26,0.32,659,659)
			Synth._tone(mix,0.118,0.38,0.30,988,988)
			Synth._gust(mix,rng,0.08,0.055,0.14,0.4)
	var peak:=0.001
	for s in mix: peak=maxf(peak,absf(s))
	var pcm:=PackedByteArray()
	pcm.resize(mix.size()*(4 if pan!=0 else 2))
	for i in mix.size():
		var sample:=roundi(14300*mix[i]/peak)
		if pan==0:
			pcm.encode_s16(i*2,sample)
		else:
			var pos:=float(i)/(mix.size()-1)
			var direction:=pan*(pos*2-1)
			pcm.encode_s16(i*4,roundi(sample*(0.75-0.25*direction)))
			pcm.encode_s16(i*4+2,roundi(sample*(0.75+0.25*direction)))
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=hz
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.stereo=pan!=0
	clip.loop_mode=AudioStreamWAV.LOOP_DISABLED
	clip.data=pcm
	_bank[key]=clip
	return clip
