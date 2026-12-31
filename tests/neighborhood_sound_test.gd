extends SceneTree

const Town = preload("res://scripts/neighborhood_sound.gd")
const CENTER := Vector2(329,176)
var checks := 0
var errors := 0

func check(condition: bool, note: String) -> void:
	checks+=1
	if not condition:
		printerr("FAIL ",note)
		errors+=1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var node:=Town.new()
	root.add_child(node)
	# The nearest performer, per cue radius, wins a single available voice.
	var smith:={"id":"smith","activity":"repair","walking":false,"pos":CENTER+Vector2(54,2)}
	var cook:={"id":"cook","activity":"cook","walking":false,"pos":CENTER}
	var mail:={"id":"mail","activity":"walk","walking":true,"pos":CENTER}
	var cart:={"id":"farmer","activity":"cart","walking":true,"pos":CENTER}
	var people:=[smith,cook]
	var before:=people.duplicate(true)
	check(Town._cue(mail,590,"Clear")=="bell","postman's bicycle")
	check(Town._cue(mail,610,"Snow")=="snow","footsteps in the snow")
	check(Town._cue(cart,603,"Wind")=="cart","wheel on a dry lane")
	cart.walking=false
	check(Town._cue(cart,603,"Wind")=="","parked cart stays quiet")
	cart.opacity=0.1
	cart.walking=true
	check(Town._cue(cart,603,"Snow")=="","no sounds from inside houses")
	node.advance(10,CENTER,people,480,"Clear")
	check(node._index==0,"no cues until enabled")
	node.listen(true)
	node.advance(1.2,CENTER,people,720,"Clear")
	check(node._index==1 and node._last=="soup","single nearest speaker")
	for frame in range(240): node.advance(1.0/60.0,CENTER,people,720,"Clear")
	check(node._index==1,"minimum gap")
	node.advance(2,CENTER,people,720,"Clear")
	check(node._index==2 and node._last=="hammer","other work when cook is cooling down")
	node.advance(10,CENTER,people,720,"Clear")
	check(node._index==2,"per-cue cooldown")
	node.advance(20,Vector2(30,78),people,720,"Clear")
	check(node._index==2,"no distant work")
	for minute in [1340,2,250,359]:
		node.advance(1.5,CENTER,people,minute,"Clear")
		check(node._index==2,"silent after hours")
	node.advance(10,CENTER,[],438,"Rain")
	check(node._index==2,"birds wait out rain")
	node.advance(2,CENTER,[],438,"Clear")
	check(node._index==3 and node._last=="bird","a clear morning")
	node.advance(2,CENTER,[],438,"Clear")
	check(node._index==3,"bird cooldown")
	node.reset()
	check(node._last=="" and node._index==0 and node._ready_at.is_empty(),"travel resets transient audio")
	node.advance(0.2,CENTER,people,480,"Clear")
	check(node._index==0,"arrival grace period")
	node.advance(240,CENTER,people,720,"Snow")
	check(node._index==1,"no burst after time jump")
	node.listen(false)
	node.advance(120,CENTER,people,571,"Clear")
	check(node._index==1,"muting prevents work sounds")
	check(people==before,"sound never mutates the simulation")
	node.queue_free()
	await process_frame
	_check_pcm()
	print("NEIGHBORHOOD SOUND ",checks," checks, ",errors," failures")
	quit(int(errors>0))

func _check_pcm() -> void:
	check(Town.sound("unknown")==null,"ignored cue")
	var seen:={}
	for key in Town.DURATIONS:
		var wave:=Town.sound(key)
		check(wave!=null and wave==Town.sound(key),key+" is cached")
		if wave==null: continue
		check(wave.mix_rate==22050 and wave.format==AudioStreamWAV.FORMAT_16_BITS and not wave.stereo,key+" mono PCM")
		check(wave.loop_mode==AudioStreamWAV.LOOP_DISABLED and absf(wave.get_length()-Town.DURATIONS[key])<0.001,key+" one shot")
		var samples:=wave.data
		check(samples.decode_s16(0)==0 and samples.decode_s16(samples.size()-2)==0,key+" silent ends")
		var peak:=0
		for j in range(0,samples.size(),2):
			peak=maxi(peak,absi(samples.decode_s16(j)))
		check(peak>10000 and peak<16000 and Town.DB[key]<=-10,key+" headroom")
		var signature:=hash(samples)
		check(not seen.has(signature),key+" distinct timbre")
		seen[signature]=true
