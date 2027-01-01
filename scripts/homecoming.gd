extends Control
## A new game stays outside the clock, save slots and RNG until the bus arrives.
signal finished

const Art := preload("res://scripts/homecoming_art.gd")
const SHOTS := [
	[4.1, "서울의 대기업에서 밤낮없이 일했다.", "오늘도 막차는 끊겼다."],
	[4.0, "주식이 폭락했다.", "밤새 일해 모은 돈이 하루 만에 사라졌다."],
	[4.4, "과로와 스트레스로 쓰러졌다. 눈을 뜨니 병실이었다.", "언제부터 아침 햇살이 이렇게 낯설었을까."],
	[5.2, "학자금 대출은 아직 남아 있었다.", "저금리 귀농 대출을 받아 강원도 솔내마을로 내려왔다."],
	[4.3, "오랜만에 엄마에게 먼저 전화를 걸었다.", "“응, 나 아침 먹었어. 여기 햇볕이 참 좋다.”"],
]
const SKIP := Rect2(530,318,110,42)
var shot := 0
var elapsed := 0.0
var reduced := false
var _ink := Art.new()
var _font := SystemFont.new()
var _skip_hover := false
var _inactive := false
var _finished := false

func _ready() -> void:
	size = Vector2(640,360)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback = true

func _notification(what:int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _inactive = true
	if what == NOTIFICATION_APPLICATION_FOCUS_IN: _inactive = false

func _process(delta:float) -> void:
	if _inactive or _finished or not is_visible_in_tree(): return
	elapsed += delta
	if elapsed >= SHOTS[shot][0]:
		_next()
	elif not reduced:
		queue_redraw()

func _input(event:InputEvent) -> void:
	if _inactive or _finished or not is_visible_in_tree(): return
	if event is InputEventKey:
		if event.alt_pressed: return
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		match event.physical_keycode if event.physical_keycode else event.keycode:
			KEY_ESCAPE: _finish()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_RIGHT: _next()
			KEY_LEFT:
				shot = maxi(shot-1,0)
				elapsed = 0.0
				queue_redraw()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if SKIP.has_point(get_global_transform_with_canvas().affine_inverse()*event.position): _finish()
			else: _next()
	elif event is InputEventMouseMotion:
		var hover := SKIP.has_point(get_global_transform_with_canvas().affine_inverse()*event.position)
		if _skip_hover != hover:
			_skip_hover = hover
			queue_redraw()

func _next() -> void:
	if shot+1 == SHOTS.size():
		_finish()
		return
	shot += 1
	elapsed = 0.0
	queue_redraw()

func _finish() -> void:
	if _finished: return
	_finished = true
	hide()
	queue_free()
	finished.emit()

func _draw() -> void:
	var timing:float = SHOTS[shot][0]
	var progress := 0.58 if reduced else clampf(elapsed/timing,0,1)
	draw_rect(Rect2(0,0,640,360),Color("#101f29"))
	_ink.draw_scene(self,shot,progress,_font)
	draw_rect(Rect2(0,268,640,92),Color("#101f29"))
	var fade := 1.0 if reduced else smoothstep(0,.28,elapsed)*(1.0-smoothstep(timing-.24,timing,elapsed))
	if fade < 1.0:
		draw_rect(Rect2(0,0,640,268),Color("#101f29",1-fade))
	for row in 2:
		var text:String = SHOTS[shot][row+1]
		var shade := Color("#ffdc8b") if shot==4 and row==1 else Color("#fff2d7")
		draw_string(_font,Vector2(15,295+row*22),text,HORIZONTAL_ALIGNMENT_CENTER,610,15,Color(shade,fade))
	for i in SHOTS.size():
		draw_rect(Rect2(282+16*i,340,11,2),Color("#ffce7a" if i==shot else "#50626d"))
	draw_string(_font,Vector2(17,345),"← 이전    Space 다음",HORIZONTAL_ALIGNMENT_LEFT,210,10,Color("#b2c6c6"))
	draw_string(_font,Vector2(530,345),"Esc 건너뛰기",HORIZONTAL_ALIGNMENT_RIGHT,91,11,Color("#ffda80" if _skip_hover else "#cad5cd"))
