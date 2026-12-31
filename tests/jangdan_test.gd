extends SceneTree
const Jangdan = preload("res://scripts/jangdan.gd")
const Farm = preload("res://scripts/game_state.gd")
var checks := 0
var failures := 0
var exits := 0
var music_requests := 0
var panel := Jangdan.new()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",detail)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func key(code: Key, repeat := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = repeat
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func click(rect: Rect2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = panel.get_global_transform_with_canvas()*rect.get_center()
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func advance_to(seconds: float) -> void:
	panel._process(seconds-panel.elapsed)

func run() -> void:
	root.add_child(panel)
	panel.closed.connect(func(): exits+=1)
	panel.toggle_sound.connect(func(): music_requests+=1)
	var farm := Farm.new()
	var prior := farm.snapshot().duplicate(true)
	key(KEY_SPACE)
	check(not panel.visible and panel.phase==Jangdan.READY,"starts hidden and ignores input")
	panel.open_view(farm,false)
	panel.set_process(false)
	check(panel.visible and not panel.listening,"silent mode")
	key(KEY_F)
	check(panel._impact[Jangdan.BUK]>0 and panel.hits==0,"free practice")
	key(KEY_SPACE)
	check(panel.phase==Jangdan.LISTEN,"starts on keyboard")
	for i in range(6):
		advance_to((i+1)*Jangdan.BEAT)
		check(panel._impact[Jangdan.PATTERNS[0][i]]>0,"visual cue %d"%i)
		key(KEY_J)
	check(panel.hits==0,"unscored call")
	advance_to(7*Jangdan.BEAT)
	check(panel.phase==Jangdan.REPLY and panel._impact[Jangdan.GONG]>0,"response signalled")
	key(KEY_F)
	check(panel.hits==0,"outside timing window")
	advance_to(8*Jangdan.BEAT-0.28)
	key(KEY_J)
	key(KEY_F,true)
	check(panel.hits==0,"wrong drum and key repeat ignored")
	key(KEY_F)
	key(KEY_F)
	check(panel.hits==1,"early correction and no double scoring")
	for i in range(1,6):
		advance_to((8+i)*Jangdan.BEAT+0.28)
		click(Jangdan.PADS[Jangdan.PATTERNS[0][i]])
		check(panel.hits==i+1,"late mouse strike %d"%i)
	advance_to(14*Jangdan.BEAT)
	check(panel.phase==Jangdan.DONE and panel.hits==6,"complete")
	key(KEY_R)
	check(panel.pattern==0 and panel.phase==Jangdan.LISTEN and panel.hits==0,"replay resets hits")
	advance_to(20.0)
	check(panel.phase==Jangdan.DONE and panel.hits==0,"watching only is valid")
	for pattern in range(1,5):
		click(Jangdan.PLAY)
		check(panel.pattern==pattern%4 and panel.phase==Jangdan.LISTEN,"cycle patterns")
		for frame in range(1,114):
			panel._process(1.0/12.0)
			if frame in [64,72,80,88,96,104]:
				var i := floori(float(frame-64)/8.0)
				key(KEY_F if Jangdan.PATTERNS[panel.pattern][i]==0 else KEY_J)
		check(panel.phase==Jangdan.DONE and panel.hits==6,"12 fps response")
	key(KEY_M)
	check(music_requests==1,"music toggle delegates to host")
	click(Jangdan.MUSIC)
	check(music_requests==2,"mouse mute delegates to host")
	panel.set_listening(true)
	var marks := []
	for i in range(3):
		var clip := panel._voices[i].stream as AudioStreamWAV
		var data := clip.data
		check(clip.mix_rate==22050 and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS,"mono PCM")
		check(clip.get_length()>0.30 and clip.get_length()<0.8 and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,"short one-shot")
		check(data==Jangdan.make_sample(i).data and hash(data) not in marks,"distinct and repeatable")
		marks.append(hash(data))
		var peak := 0
		for offset in range(0,data.size(),2):
			peak = maxi(peak,absi(data.decode_s16(offset)))
		check(peak==14500 and data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0,"level and silent endpoints")
	click(Jangdan.AGAIN)
	await create_timer(0.06).timeout
	panel._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	panel._process(15.0)
	check(panel.elapsed==0.0 and panel.phase==Jangdan.LISTEN,"focus loss pauses exchange")
	panel._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	panel._process(0.1)
	check(panel.elapsed>0,"focus regained resumes exchange")
	panel.set_listening(false)
	check(not panel._voices[Jangdan.GONG].playing and panel.phase==Jangdan.LISTEN,"mute preserves round")
	key(KEY_ESCAPE)
	panel.close_view()
	check(not panel.visible and exits==1,"single exit")
	key(KEY_R)
	key(KEY_M)
	check(music_requests==2 and not panel.visible,"hidden input inactive")
	panel.open_view(farm)
	check(panel.phase==Jangdan.READY and panel.hits==0 and panel.pattern==0,"fresh entry")
	click(Jangdan.EXIT)
	check(exits==2 and not panel.visible,"exit with mouse")
	check(prior==farm.snapshot(),"no farm mutations or rewards")
	await create_timer(0.15).timeout
	panel.free()
	Jangdan.Art.clear_cache()
	print("jangdan ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
