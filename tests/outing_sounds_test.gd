extends SceneTree
const Sounds = preload("res://scripts/outing_sounds.gd")
var checks := 0
var errors := 0

func check(condition: bool, why: String) -> void:
	checks += 1
	if not condition:
		printerr("FAIL ",why)
		errors += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var sounds := Sounds.new()
	root.add_child(sounds)
	sounds.play("hit")
	check(sounds._bank.is_empty(),"silent before opt-in")
	sounds.set_listening(true)
	sounds.play("missing")
	check(sounds._clip("missing")==null and sounds._bank.is_empty(),"unknown cue ignored")
	var silent := DisplayServer.get_name()=="headless"
	if silent:
		sounds.play("splash")
		check(sounds._players.is_empty() and sounds._bank.is_empty(),"no playback or synthesis on a headless server")
	var fingerprints := {}
	for cue in ["splash","skip","snow","throw","hit","leaves","spin"]:
		var clip := sounds._clip(cue)
		check(clip!=null and clip==sounds._clip(cue),"reuse cached "+cue)
		if clip==null: continue
		check(clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo and clip.mix_rate==22050,"mono 16-bit "+cue)
		check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and clip.get_length()>=0.15 and clip.get_length()<=0.55,"short non-looping "+cue)
		var data := clip.data
		check(data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0,"silent endpoints "+cue)
		var peak := 0
		var energy := 0.0
		for i in range(0,data.size(),2):
			var sample := data.decode_s16(i)
			peak = maxi(peak,absi(sample))
			energy += float(sample*sample)
		var rms := sqrt(energy*2.0/data.size())/32768.0
		check(peak<19660 and rms>0.023 and rms<0.24 and Sounds.DB[cue]<=-9,"audible with headroom "+cue)
		var mark := hash(data)
		check(not fingerprints.has(mark),"distinct timbre "+cue)
		fingerprints[mark] = true
		sounds.play(cue)
	sounds.set_listening(false)
	sounds.play("throw")
	check(sounds._next==0 and not sounds._listening,"muted play ignored")
	for voice in sounds._players:
		check(not voice.playing,"muting stops every active voice")
	sounds.queue_free()
	await process_frame
	print("OUTING SOUNDS %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))
