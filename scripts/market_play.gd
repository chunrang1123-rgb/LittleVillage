extends Control
## A single fair four-stick cast at the village market. Reopening the booth,
## including after loading a save, cannot buy another cast on the same day.
signal closed

const Sound = preload("res://scripts/hearth_sounds.gd")
const FEE := 50
# Index by the number of flat faces showing. Each mask of four bits is equally likely.
const NAMES := ["모", "도", "개", "걸", "윷"]
const RETURNS := [260, 0, 20, 45, 200]
const ODDS := [1, 4, 6, 4, 1]
const COLORS := ["#e6ac3b","#ca5e42","#347761","#476890","#543f50"]
const PAPER := Color("#fff2cf")
const INK := Color("#213e39")
const GOLD := Color("#ffcf78")
const MINT := Color("#abe2c7")
const START := Rect2(74,285,223,32)
const CONFIRM := Rect2(343,285,223,32)
const EXIT := Rect2(490,38,77,23)
const FLIGHT := 1.22
enum { PREVIEW, ARMED, TOSS, RESULT }
var phase := PREVIEW
var _day := 0
var _cast := 0
var _timer := 0.0
var _font := SystemFont.new()
var _fx := AudioStreamPlayer.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"])
	_font.allow_system_fallback = true
	_fx.volume_db = -9
	add_child(_fx)
	hide()
	set_process(false)

static func mask_for(farm) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = farm.fields.seed * 4000001 + farm.day
	return rng.randi() & 15

static func flat_count(mask: int) -> int:
	var count := 0
	for i in 4:
		count += (mask >> i) & 1
	return count

func open_view() -> bool:
	var area := get_parent()
	if visible or not area.at_market() or not area._farm.market_class_open():
		return false
	_day = area._farm.day
	_cast = mask_for(area._farm)
	phase = RESULT if area._farm.game_day == _day else PREVIEW
	_timer = 0
	show()
	queue_redraw()
	return true

func close_view() -> void:
	if visible:
		hide()
		set_process(false)
		_fx.stop()
		closed.emit()

func _blocked() -> String:
	var area := get_parent()
	if not area.at_market() or area._farm.day != _day or not area._farm.market_class_open():
		return "첫날과 오일장, 오전 8시부터 오후 6시 전까지 열려요."
	var farm = area._farm
	if farm.game_day >= _day:
		return "오늘은 이미 던졌어요. 다음 장날에 또 만나요."
	if farm.coins < FEE:
		return "참가하려면 게임 머니 50원이 필요해요."
	if farm.coins > farm.MAX_COINS - RETURNS[0] + FEE:
		return "지갑에 상금을 받을 공간이 부족해요."
	return ""

func _confirm() -> void:
	if phase != ARMED or not _blocked().is_empty():
		return
	var farm = get_parent()._farm
	# Settle before the animation so closing mid-air never voids a result.
	farm.game_day = _day
	farm.coins += RETURNS[flat_count(_cast)] - FEE
	_timer = 0
	phase = TOSS
	set_process(true)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if get_parent()._away or not event.is_pressed() or event.is_echo():
		return
	var key := 0
	var pos := Vector2(-1,-1)
	if event is InputEventKey:
		key = event.physical_keycode if event.physical_keycode else event.keycode
	elif event.button_index == MOUSE_BUTTON_LEFT and not event.double_click:
		pos = get_global_transform_with_canvas().affine_inverse() * event.position
	if key == KEY_ESCAPE or EXIT.has_point(pos):
		close_view()
	elif phase == PREVIEW and (key == KEY_SPACE or START.has_point(pos)) and _blocked().is_empty():
		phase = ARMED
	elif phase == ARMED and (key in [KEY_ENTER,KEY_KP_ENTER] or CONFIRM.has_point(pos)):
		_confirm()
	elif phase == RESULT and (key in [KEY_ENTER,KEY_KP_ENTER] or CONFIRM.has_point(pos)):
		close_view()
	queue_redraw()

func _process(delta: float) -> void:
	if phase != TOSS or get_parent()._away:
		return
	var prev := _timer
	_timer += delta
	if get_parent().listening and prev < 0.76 and _timer >= 0.76:
		_fx.stream = Sound.sound("chop")
		_fx.play()
	if _timer >= FLIGHT:
		phase = RESULT
		set_process(false)
	queue_redraw()

func _text(value: String, x: int, y: int, width: int, pixels: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(_font,Vector2(x,y),value,align,width,pixels,color)

func _stick(i: int) -> void:
	var landed := phase == RESULT
	var progress := clampf((_timer - i*0.065)/0.93,0.0,1.0) if phase == TOSS else (1.0 if landed else 0.0)
	var height := 4.0*progress*(1.0-progress)
	var x := 212 + (i-1.5)*lerpf(31.0,53.0,progress)
	var y := 169 + ([6,-7,5,-9][i] as int) * progress
	var spin := (1.0-progress) * TAU * (i%2+2)
	var scale_x := 0.2 + 0.8*absf(cos(spin))
	var flat := bool((_cast >> i) & 1) if landed or progress>0.9 else bool(i%2)
	if cos(spin) < 0.0:
		flat = not flat
	draw_rect(Rect2(x-9,y-26,22,70),Color("#301c2744"))
	draw_set_transform(Vector2(x,y-height*45),sin(spin)*0.5+(i-1.5)*0.13,Vector2(scale_x,1.0))
	draw_rect(Rect2(-11,-37,22,74),Color("#523a27"))
	draw_rect(Rect2(-9,-35,18,70),Color("#ffda92" if flat else "#b9753c"))
	draw_rect(Rect2(-8,-34,3,68),Color("#fff0b5" if flat else "#df9b56"))
	for side in [-1,1]:
		draw_rect(Rect2(-9,side*28-2,18,4),Color(COLORS[i]))
	if not flat:
		for line in [-17,0,17]:
			draw_line(Vector2(-5,line-5),Vector2(5,line+5),Color("#573d30"),2)
			draw_line(Vector2(-5,line+5),Vector2(5,line-5),Color("#573d30"),2)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not visible:
		return
	var farm = get_parent()._farm
	var amount: int = RETURNS[flat_count(_cast)]
	var balance: int = farm.coins - (amount-FEE if phase == TOSS else 0)
	draw_rect(Rect2(0,0,640,360),Color("#101820ab"))
	draw_rect(Rect2(56,26,528,307),INK)
	draw_rect(Rect2(56,26,528,307),GOLD,false,2)
	for i in 5:
		draw_rect(Rect2(59+104*i,29,104,4),Color(COLORS[i]))
	_text("오색 윷가락",74,57,136,18,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_text("중앙시장    ·    보유금 %d원" % balance,211,55,256,12,PAPER)
	_text("Esc  닫기",490,55,77,12,PAPER)
	draw_rect(Rect2(74,70,276,167),Color("#73462d"))
	draw_rect(Rect2(78,74,268,159),Color("#b7824c"))
	for y in range(79,231,5):
		draw_line(Vector2(80,y),Vector2(344,y),Color("#d3a266"),1)
	draw_rect(Rect2(84,80,256,147),Color("#3e6652"))
	draw_rect(Rect2(84,80,256,147),Color("#f0cd8a"),false,1)
	if phase != TOSS:
		_text("평평한 면의 수로 정해져요" if phase != RESULT else "평평한 면 %d개" % flat_count(_cast),90,103,244,12,PAPER)
	for i in 4:
		_stick(i)
	_text("결과",367,85,52,11,MINT)
	_text("확률",426,85,61,11,MINT)
	_text("총 지급",494,85,69,11,MINT)
	for i in 5:
		var row := (i+1)%5
		var y := 102+i*27
		var active := phase == RESULT and row == flat_count(_cast)
		draw_rect(Rect2(364,y-11,202,25),GOLD if active else Color("#31534b"))
		var tone := INK if active else PAPER
		_text(NAMES[row],367,y+6,52,14,tone)
		_text("%d / 16" % ODDS[row],426,y+6,61,12,tone)
		_text("%d원" % RETURNS[row],494,y+6,69,12,tone)
	var status := "게임 머니 50원으로 하루 한 번만 참여해요.  ·  현금 교환 불가"
	var button := "Space    50원 참가 준비"
	var bounds := START
	match phase:
		ARMED:
			status = "참가비 50원을 내고 한 번 던질까요?   ·   Esc로 취소"
			bounds = CONFIRM
			button = "Enter    50원 내고 던지기"
		TOSS:
			status = "윷가락이 구르는 중이에요."
			button = ""
		RESULT:
			status = "%s!    지급 %d원    ·    참가비 50원    ·    잔액 변화 %+d원" % [NAMES[flat_count(_cast)],amount,amount-FEE]
			button = "Enter    장터로 돌아가기"
			bounds = CONFIRM
	if phase in [PREVIEW,ARMED] and not _blocked().is_empty():
		status = _blocked()
		button = ""
	_text(status,72,268,496,13,PAPER)
	if button != "":
		draw_rect(bounds,GOLD)
		_text(button,int(bounds.position.x),306,223,13,INK)
	if phase == PREVIEW:
		_text("첫날과 오일장   ·   08시 ~ 18시",310,305,256,12,MINT)
	if phase == RESULT:
		_text("다음 장날에 또 만나요.",74,305,238,12,MINT)
