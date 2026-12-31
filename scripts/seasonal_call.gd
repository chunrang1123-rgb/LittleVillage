extends Control
## A short, optional call. No time passes and no food is claimed just by opening it.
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
	# Pixel bowl, seasonal filling and steam.
	var food: Color = [Color("#83aa51"),Color("#f2bf66"),Color("#bf875b"),Color("#974440")][portion]
	draw_rect(Rect2(149,198,40,4),Color("#102824"))
	for k in range(5):
		draw_rect(Rect2(143+4*k,174+5*k,52-8*k,5),Color("#67a7a0") if k in [1,4] else Color("#d0e5ce"))
	draw_rect(Rect2(141,170,56,5),PALE)
	draw_rect(Rect2(145,167,48,6),food)
	draw_rect(Rect2(151,164,36,5),food)
	for dot in [Vector2(155,167),Vector2(170,165),Vector2(180,169)]:
		draw_rect(Rect2(dot,Vector2(6,4)),Color("#fff3c4") if portion == 3 else Color("#567754"))
	for x in [156,167,179]:
		draw_rect(Rect2(x,151,2,8),Color("#b7d1bd"))
		draw_rect(Rect2(x+2,144,2,7),Color("#a2b49d"))
	draw_rect(ITEM, Color("#fff0b7") if hover == 1 else GOLD)
	draw_rect(LATER, Color("#52715a") if hover == 2 else Color("#284c41"))
	draw_rect(LATER, Color("#9ab497"),false,1)
