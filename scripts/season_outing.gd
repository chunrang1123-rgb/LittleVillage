extends Control
## The title preview is read-only. In play the farm owns time and the day's snowman.
signal closed
signal toggle_sound
const Art = preload("res://scripts/minhwa_art.gd")
const Sun = preload("res://scripts/seasonal_light.gd")
const State = preload("res://scripts/game_state.gd")
const PLACES := ["봄  ·  꽃그늘 산책","여름  ·  계곡 피서","가을  ·  은행나무 길","겨울  ·  눈 오는 마당"]
const ACTION := Rect2(17,316,149,30)
const ALT := Rect2(173,316,114,30)
const EXIT := Rect2(529,14,96,26)
const TEA := Color("#203836ec")
const INK := Color("#233b37")
const CREAM := Color("#fff4d7")
const MAIZE := Color("#ffe0a0")
var creek := preload("res://scripts/creek_play.gd").new()
var orchard := preload("res://scripts/orchard_play.gd").new()
var snow := preload("res://scripts/snow_play.gd").new()
var sounds := preload("res://scripts/outing_sounds.gd").new()
var farm: State
var preview := false
var quarter := 0
var age := 0.0
var gentle := false
var held := {}
var mouse_at := Vector2(-50,-50)
var backdrop := StyleBoxFlat.new()
var accent := StyleBoxFlat.new()
var hover := StyleBoxFlat.new()
var ambient := AudioStreamPlayer.new()
var listening := true
var _preview_snow := 0
var _last_sound := -1.0

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(sounds)
	add_child(ambient)
	for s in [backdrop,accent,hover]:
		s.set_border_width_all(1)
		s.set_corner_radius_all(8)
		s.border_color=Color("#f4db9fca")
	backdrop.bg_color=TEA
	accent.bg_color=MAIZE
	hover.bg_color=Color("#fff5cb")

func enter(state: State, demo: bool, quiet: bool, listen: bool) -> void:
	preview=demo
	farm=null if demo else state
	gentle=quiet
	listening=listen
	_preview_snow=0
	show()
	_choose(0 if preview else State.SEASONS.find(state.season_name()))

func _choose(i: int) -> void:
	held.clear()
	age=0
	_last_sound=-1
	quarter=i
	if i==3: snow.reset(_preview_snow if preview else farm.snowman_stage)
	elif i==1: creek.reset()
	else: orchard.reset(i)
	var dusk := not preview and Sun.darkness(farm.day,farm.minute_of_day)>0.6
	var wet := not preview and farm.weather_name()=="Rain"
	var theme_key := "rain" if wet else ("evening" if dusk and i!=3 else "day")
	var path := "res://assets/audio/porch_"+theme_key+".ogg"
	ambient.stop()
	if ResourceLoader.exists(path):
		var track := load(path) as AudioStreamOggVorbis
		if track:
			track.loop=true
			ambient.stream=track
			ambient.volume_db=-14.0 if i==3 else -6.0
			if DisplayServer.get_name()!="headless": ambient.play()
	set_listening(listening)
	queue_redraw()

func set_listening(on: bool) -> void:
	listening=on
	ambient.stream_paused=not on
	sounds.set_listening(on)
	if not on: held.clear()

func leave() -> void:
	if not visible: return
	hide()
	held.clear()
	ambient.stop()
	ambient.stream=null
	sounds.set_listening(false)
	farm=null
	closed.emit()

func _act() -> void:
	var cue := ""
	match quarter:
		0,2:
			orchard.act()
			cue="spin" if quarter==0 else "leaves"
		1:
			if not creek.game: cue="splash"
			elif not creek.flying: cue="throw"
			creek.act()
		3:
			snow.act()
			if preview: _preview_snow=snow.stage
			else: farm.snowman_stage=snow.stage
			cue="throw" if snow.duel else "snow"
	if not cue.is_empty() and age-_last_sound>=0.28:
		_last_sound=age
		sounds.play(cue)

func _alt() -> void:
	if quarter==1: creek.toggle()
	if quarter==3: snow.toggle()
	held.clear()

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		var k: int = event.physical_keycode if event.physical_keycode else event.keycode
		held[k]=event.pressed
		if not event.pressed or event.echo: return
		if k in [KEY_ESCAPE,KEY_N]: leave()
		elif k==KEY_M: toggle_sound.emit()
		elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: _act()
		elif k==KEY_F: _alt()
		elif preview and k>=KEY_1 and k<=KEY_4: _choose(k-KEY_1)
		elif preview and k==KEY_TAB: _choose(posmod(quarter+(-1 if event.shift_pressed else 1),4))
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		mouse_at=get_global_transform_with_canvas().affine_inverse()*event.position
		if not event is InputEventMouseButton or not event.pressed: return
		if event.button_index==MOUSE_BUTTON_RIGHT: leave()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(mouse_at): leave()
			elif preview and mouse_at.y<48:
				for i in range(4):
					if _tab(i).has_point(mouse_at): _choose(i)
			elif quarter in [1,3] and ALT.has_point(mouse_at): _alt()
			elif ACTION.has_point(mouse_at) or (mouse_at.y>48 and mouse_at.y<310): _act()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: held.clear()

func advance(delta: float) -> void:
	if not visible: return
	age+=delta
	var dx := float(int(held.get(KEY_D,false) or held.get(KEY_RIGHT,false))-int(held.get(KEY_A,false) or held.get(KEY_LEFT,false)))
	match quarter:
		0,2: orchard.advance(delta,dx)
		1:
			var count: int=creek.skips
			creek.advance(delta)
			if creek.skips>count: sounds.play("skip")
		3:
			var impacts: int=snow.hits+snow.received
			snow.advance(delta,dx,held.get(KEY_S,false) or held.get(KEY_DOWN,false))
			if snow.hits+snow.received>impacts: sounds.play("hit")
	queue_redraw()

func _tab(i:int) -> Rect2:
	return Rect2(214+i*53,14,49,26)

func _chip(box: Rect2, title: String, focused := false, active := true) -> void:
	var over := active and box.has_point(mouse_at)
	draw_style_box(hover if over else (accent if focused else backdrop),box)
	var font := get_theme_default_font()
	var px := 12
	while px>9 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>box.size.x-12: px-=1
	draw_string(font,box.position+Vector2(0,box.size.y*0.5+px*0.36),title,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,INK if over or focused else CREAM)

func _draw() -> void:
	if not visible: return
	var area := Rect2(0,0,640,360)
	var t := 0.0 if gentle else age
	var weather: String = ("Snow" if quarter==3 else "Clear") if preview else farm.weather_name()
	var shade := Color("#cad7e7") if weather=="Rain" else Color.WHITE
	draw_rect(area,INK)
	Art.sprite(self,"season_places",quarter,area,shade,false)
	var line := ""
	var primary := ""
	var secondary := ""
	match quarter:
		0,2:
			orchard.draw(self,t,gentle)
			line=orchard.hint()
			primary="바람개비 돌리기" if quarter==0 else "낙엽 뿌리기"
		1:
			creek.draw(self,t,gentle)
			line=creek.hint()
			primary="한 번 더!" if creek.skip_window() else ("돌 던지기" if creek.game else "물장구")
			secondary="발 담그기" if creek.game else "물수제비"
		3:
			snow.draw(self,t,gentle)
			line=snow.hint()
			primary="던지기" if snow.duel else ["눈 굴리기","머리 올리기","모자 씌우기","눈 털기"][snow.stage]
			secondary="눈사람" if snow.duel else "눈싸움"
	if weather in ["Rain","Snow"]:
		var rain := weather=="Rain"
		for i in range(115 if rain else 83):
			var y:=fposmod(i*32.19+t*((202+i%7*15) if rain else (18+i%19)),330.0)
			var x:=fposmod(13+i*139.52+(-y*0.18 if rain else 12*sin(t*1.45+i)),640.0)
			if rain: draw_line(Vector2(x,y),Vector2(x-1.4,y+7),Color("#dcedff77"),1.0)
			else: draw_circle(Vector2(x,y),0.75+i%3*0.55,Color("#ffffffc7"))
	if not preview:
		var dark := Sun.darkness(farm.day,farm.minute_of_day)
		var dusk := Sun.twilight(farm.day,farm.minute_of_day)
		draw_rect(area,Color(1.0,0.63,0.24,dusk*0.16))
		draw_rect(area,Color(0.07,0.13,0.30,dark*0.52))
	_chip(Rect2(15,14,188,26),PLACES[quarter]+("   ·   체험" if preview else "   "+farm.time_text().right(5)),false,false)
	if preview:
		for i in range(4): _chip(_tab(i),["1 봄","2 여름","3 가을","4 겨울"][i],i==quarter)
	_chip(EXIT,"Esc  돌아가기")
	_chip(ACTION,"Space  "+primary,true)
	var has_alt := not secondary.is_empty()
	if has_alt: _chip(ALT,"F  "+secondary)
	_chip(Rect2(294 if has_alt else 173,316,329 if has_alt else 450,30),line,false,false)
