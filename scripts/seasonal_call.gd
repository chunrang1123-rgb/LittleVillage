extends Control
## A short, optional call. No time passes and no food is claimed just by opening it.
const Art = preload("res://scripts/minhwa_art.gd")
signal accepted
signal deferred_call
const GOLD := Color("#ffda87")
const PALE := Color("#fff3d4")
const ITEM := Rect2(293,226,209,32)
const LATER := Rect2(137,226,138,32)
var heading: Label
var voice: Label
var take: Label
var later: Label
var sender: Label
var portion := 0
var claimed := false
var hover := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	sender = _text(Rect2(141,97,165,21),12,GOLD)
	heading = _text(Rect2(218,125,291,28),17,PALE)
	voice = _text(Rect2(219,156,282,61),13,Color("#dcead4"))
	voice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	later = _text(LATER,12,PALE)
	take = _text(ITEM,13,Color("#1b3634"))
	later.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	take.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide()

func _text(bounds: Rect2, size_px: int, ink: Color) -> Label:
	var l := Label.new()
	l.position = bounds.position
	l.size = bounds.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", ink)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return l

func present(details: Dictionary, season: int) -> void:
	portion = clampi(season,0,3)
	claimed = details.claimed
	sender.text = "전화가 왔어요   /   " + str(details.author)
	heading.text = details.title
	voice.text = details.body
	take.text = "통화 마치기   Enter" if claimed else "%s 받기   Enter" % details.label
	later.text = "닫기   Esc" if claimed else "나중에   Esc"
	hover = 0
	show()
	grab_focus()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var confirm := false
	var dismiss := false
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		confirm = event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
		dismiss = event.keycode in [KEY_ESCAPE,KEY_T] or event.physical_keycode in [KEY_ESCAPE,KEY_T]
	elif event is InputEventMouse:
		var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		hover = 1 if ITEM.has_point(at) else (2 if LATER.has_point(at) else 0)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover != 0 else Control.CURSOR_ARROW
		queue_redraw()
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			confirm = hover == 1
			dismiss = hover == 2
	if confirm or dismiss:
		release_focus()
		hide()
		if confirm and not claimed:
			accepted.emit()
		else:
			deferred_call.emit()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#081b23a8"))
	draw_rect(Rect2(113,83,421,203),Color("#0d232684"))
	draw_rect(Rect2(110,78,420,202),Color("#193836"))
	draw_rect(Rect2(110,78,420,202),Color("#d1b575"),false,2)
	draw_rect(Rect2(120,88,400,182),Color("#577361"),false,1)
	draw_rect(Rect2(139,119,361,1),Color("#608377"))
	for i in range(11):
		var h := [3,7,6,12,16,8,12,5,10,7,4][i] as int
		draw_rect(Rect2(453+i*4,107-floori(h*0.5),2,h),GOLD)
	# A portrait ties the seasonal voice to the same grandmother each year.
	draw_circle(Vector2(170,170),42,Color("#365849"))
	draw_arc(Vector2(170,170),42,0,TAU,56,Color("#cba365"),1.5,true)
	Art.sprite(self,"neighbors",15,Rect2(139,129,61,82))
	if portion==3:
		draw_rect(Rect2(174,204,29,2),Color("#112826"))
		for k in range(4):
			draw_rect(Rect2(174+k*2,193+3*k,28-4*k,3),Color("#74afad" if k==2 else "#e1eacb"))
		draw_rect(Rect2(173,192,30,3),PALE)
		draw_rect(Rect2(176,190,24,3),Color("#a94b44"))
		for x in [179,187,193]: draw_circle(Vector2(x,190),1.8,PALE)
		for x in [184,192]:
			draw_line(Vector2(x,186),Vector2(x+1,181),Color("#e3f1e3b9"))
			draw_line(Vector2(x+1,181),Vector2(x,177),Color("#e3f1e382"))
	draw_rect(ITEM, Color("#fff0b7") if hover == 1 else GOLD)
	draw_rect(LATER, Color("#52715a") if hover == 2 else Color("#284c41"))
	draw_rect(LATER, Color("#9ab497"),false,1)
