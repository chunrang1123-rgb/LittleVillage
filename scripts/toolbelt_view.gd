extends Control
## Drawing and editing only. The farm or mine owns input dispatch and tool use.

const Belt = preload("res://scripts/toolbelt.gd")
const INK := Color("#162920")
const DARK := Color("#273d32")
const SLOT := Color("#355347")
const LINE := Color("#79937a")
const TEXT := Color("#f9ebc8")
const FAINT := Color("#b7c9ac")
const GOLD := Color("#ffd276")
const FILL := Color("#48634b")
const WOOD := Color("#b88a60")
const METAL := Color("#c0d4d0")
const BLUE := Color("#82d4e3")
const LEAF := Color("#9bce70")
const SOIL := Color("#ac7752")
const BAR := Rect2(10, 258, 620, 44)
const SET_BUTTON := Rect2(15, 263, 55, 34)
const EDIT_BUTTON := Rect2(566, 263, 59, 34)
# The compact farm strip leaves the lower-right corner free for vital stats.
# Wide sizing is retained in the cave and in modal layout editing.
const COMPACT_BAR := Rect2(10, 320, 430, 32)
const COMPACT_SET := Rect2(14, 323, 64, 26)
const COMPACT_EDIT := Rect2(384, 323, 52, 26)
const CLOSE_BUTTON := Rect2(533, 58, 78, 24)
const SET_A := Rect2(29, 90, 104, 26)
const SET_B := Rect2(139, 90, 104, 26)
var _belt
var _font := SystemFont.new()
var _layout_path := Belt.DEFAULT_PATH
var editor_open := false
var compact := false
var _notice := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true

func setup(belt, path: String = Belt.DEFAULT_PATH) -> void:
	_belt = belt
	_layout_path = path
	refresh()

func set_compact(enabled: bool) -> void:
	compact = enabled
	refresh()

func _is_compact() -> bool:
	return compact and not editor_open

func bar_bounds() -> Rect2:
	return COMPACT_BAR if _is_compact() else BAR

func _set_bounds() -> Rect2:
	return COMPACT_SET if _is_compact() else SET_BUTTON

func _edit_bounds() -> Rect2:
	return COMPACT_EDIT if _is_compact() else EDIT_BUTTON

func refresh() -> void:
	queue_redraw()

func close_editor() -> void:
	editor_open = false
	_notice = ""
	refresh()

func handle_key(key: int) -> bool:
	if not is_visible_in_tree() or _belt == null:
		return false
	if key == KEY_B:
		editor_open = not editor_open
		_notice = ""
		refresh()
		return true
	if editor_open and key == KEY_ESCAPE:
		close_editor()
		return true
	if key == KEY_TAB:
		_belt.swap()
		_notice = ""
		refresh()
		return true
	var index := -1
	if key >= KEY_1 and key <= KEY_9:
		index = key - KEY_1
	elif key >= KEY_KP_1 and key <= KEY_KP_9:
		index = key - KEY_KP_1
	elif key == KEY_0 or key == KEY_KP_0:
		index = 9
	if index >= 0:
		_belt.select(index)
		_notice = ""
		refresh()
		return true
	# The editor is modal; other keys cannot act on the farm underneath it.
	return editor_open

func _slot_rect(index: int) -> Rect2:
	if _is_compact():
		return Rect2(81 + index * 30, 323, 28, 26)
	return Rect2(75 + index * 49, 262, 46, 36)

func _palette_rect(index: int) -> Rect2:
	return Rect2(28 + (index % 8) * 73, 137 + floori(float(index) / 8.0) * 45, 69, 41)

func handle_click(pos: Vector2) -> bool:
	if not is_visible_in_tree() or _belt == null:
		return false
	if editor_open:
		if CLOSE_BUTTON.has_point(pos):
			close_editor()
			return true
		if SET_A.has_point(pos) or SET_B.has_point(pos):
			_belt.select_row(0 if SET_A.has_point(pos) else 1)
			_notice = ""
			refresh()
			return true
		for index in range(Belt.TOOL_IDS.size()):
			if _palette_rect(index).has_point(pos):
				var id: String = Belt.TOOL_IDS[index]
				_belt.assign(_belt.active_row, _belt.selected_index, id)
				_notice = ("배치 완료: " + Belt.name_for(id)) if _belt.save_layout(_layout_path) else "배치했지만 설정을 저장하지 못했어요."
				refresh()
				return true
	if _set_bounds().has_point(pos):
		_belt.swap()
		_notice = ""
		refresh()
		return true
	if _edit_bounds().has_point(pos):
		editor_open = not editor_open
		_notice = ""
		refresh()
		return true
	for index in range(Belt.SLOT_COUNT):
		if _slot_rect(index).has_point(pos):
			_belt.select(index)
			_notice = ""
			refresh()
			return true
	return editor_open or bar_bounds().has_point(pos)

func _text(value: String, at: Vector2, width: float, size_px: int, tint: Color = TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font, at, value, align, width, size_px, tint)

func _box(bounds: Rect2, tint: Color, border: Color) -> void:
	draw_rect(bounds, tint)
	draw_rect(bounds, border, false, 1)

func _rect(p: Vector2, x: int, y: int, w: int, h: int, tint: Color) -> void:
	draw_rect(Rect2(p + Vector2(x,y), Vector2(w,h)), tint)

func _line(p: Vector2, a: Vector2, b: Vector2, tint: Color, width: float = 2.0) -> void:
	draw_line(p + a, p + b, tint, width)

# Distinct hand-drawn pixel glyphs for each virtual tool, not external art.
func _icon(id: String, p: Vector2) -> void:
	match id:
		"hoe":
			_line(p, Vector2(4,15), Vector2(13,3), WOOD, 3)
			_line(p, Vector2(12,3), Vector2(18,6), METAL, 3)
			_rect(p, 16,5,3,6,TEXT)
		"hand":
			_rect(p, 5, 6, 9, 7, GOLD)
			_rect(p, 7, 1, 2, 7, GOLD)
			_rect(p, 10, 2, 2, 6, GOLD)
			_rect(p, 13, 4, 2, 6, GOLD)
			_rect(p, 2, 5, 3, 4, GOLD)
			_rect(p, 7, 13, 6, 2, METAL)
		"seed":
			_rect(p, 3, 4, 12, 11, WOOD)
			_rect(p, 5, 2, 8, 3, GOLD)
			_rect(p, 5, 7, 8, 6, TEXT)
			_rect(p, 7, 9, 3, 2, SOIL)
			_rect(p, 10, 8, 2, 2, LEAF)
		"water":
			_rect(p, 4, 6, 10, 9, BLUE)
			_rect(p, 6, 4, 6, 2, METAL)
			_rect(p, 2, 8, 2, 5, METAL)
			_line(p, Vector2(13,9), Vector2(18,4), METAL, 3)
			_rect(p, 17, 2, 3, 2, BLUE)
		"sickle":
			_line(p, Vector2(4,15), Vector2(10,8), WOOD, 3)
			_line(p, Vector2(9,8), Vector2(16,7), METAL, 2)
			_line(p, Vector2(16,7), Vector2(18,3), METAL, 2)
			_line(p, Vector2(18,3), Vector2(14,1), METAL, 2)
			_rect(p, 10, 1, 4, 2, TEXT)
		"feed":
			_rect(p, 3, 8, 14, 7, WOOD)
			_rect(p, 5, 6, 10, 2, GOLD)
			_rect(p, 6, 9, 2, 2, TEXT)
			_rect(p, 11, 10, 2, 2, GOLD)
			_rect(p, 9, 7, 2, 2, LEAF)
		"collect":
			_rect(p, 4, 6, 12, 9, METAL)
			_rect(p, 6, 8, 8, 6, BLUE)
			_rect(p, 7, 2, 6, 2, WOOD)
			_rect(p, 5, 4, 2, 4, WOOD)
			_rect(p, 13, 4, 2, 4, WOOD)
		"axe":
			_line(p, Vector2(4,15), Vector2(13,3), WOOD, 3)
			_rect(p, 10, 2, 7, 5, METAL)
			_rect(p, 16, 1, 3, 7, TEXT)
		"sapling":
			_rect(p, 3, 12, 14, 3, SOIL)
			_rect(p, 9, 4, 2, 9, WOOD)
			_rect(p, 5, 3, 5, 4, LEAF)
			_rect(p, 10, 1, 6, 4, LEAF)
			_rect(p, 10, 7, 5, 3, Color("#61a85e"))
		"fertilizer":
			_rect(p, 3, 5, 13, 10, SOIL)
			_rect(p, 5, 2, 9, 3, GOLD)
			_rect(p, 6, 8, 7, 5, TEXT)
			_rect(p, 8, 9, 3, 3, LEAF)
		"pickaxe":
			_line(p, Vector2(5,15), Vector2(13,3), WOOD, 3)
			_line(p, Vector2(5,3), Vector2(12,1), METAL, 2)
			_line(p, Vector2(12,1), Vector2(17,4), METAL, 2)
			_line(p, Vector2(17,4), Vector2(19,8), TEXT, 2)
		"mill":
			_rect(p, 3, 6, 14, 9, WOOD)
			_rect(p, 6, 2, 8, 4, METAL)
			_rect(p, 7, 8, 6, 5, INK)
			_rect(p, 9, 9, 2, 3, GOLD)
		"compost":
			_rect(p, 3, 3, 14, 12, Color("#84ab6e"))
			_rect(p, 2, 3, 16, 2, LEAF)
			_rect(p, 6, 7, 8, 6, SOIL)
			_rect(p, 8, 7, 4, 2, GOLD)
		"build":
			_line(p, Vector2(5,15), Vector2(12,5), WOOD, 3)
			_rect(p, 6, 2, 12, 4, METAL)
			_rect(p, 16, 1, 3, 6, TEXT)
		_:
			draw_rect(Rect2(p + Vector2(5,4), Vector2(10,9)), LINE, false, 1)

func _draw_editor() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.03, 0.07, 0.04, 0.78))
	_box(Rect2(16, 50, 608, 202), DARK, LINE)
	_text("도구 배치", Vector2(29, 76), 230, 18)
	_box(CLOSE_BUTTON, SLOT, LINE)
	_text("닫기  Esc", Vector2(533, 75), 78, 11, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	for row in range(2):
		var bounds := SET_A if row == 0 else SET_B
		_box(bounds, FILL if row == _belt.active_row else SLOT, GOLD if row == _belt.active_row else LINE)
		_text("세트 %s   Tab" % ("A" if row == 0 else "B"), bounds.position + Vector2(0,17), bounds.size.x, 12, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text("선택: %s번 칸 · %s" % [str((_belt.selected_index + 1) % 10), Belt.name_for(_belt.selected_tool())],
		Vector2(259, 107), 350, 12, GOLD)
	_text("아래 단축칸을 선택하고 도구를 눌러 배치하세요.", Vector2(29, 130), 575, 11, FAINT)
	for i in range(Belt.TOOL_IDS.size()):
		var bounds := _palette_rect(i)
		var id: String = Belt.TOOL_IDS[i]
		_box(bounds, FILL if _belt.selected_tool() == id else SLOT, GOLD if _belt.selected_tool() == id else LINE)
		_icon(id, bounds.position + Vector2(24,3))
		_text(Belt.name_for(id), bounds.position + Vector2(0,34), bounds.size.x, 11, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text(_notice if not _notice.is_empty() else "배치 변경은 자동으로 저장됩니다.", Vector2(29, 242), 575, 11, GOLD)

func _draw_compact() -> void:
	# A small, solid shadow makes the strip readable against changing seasons.
	var shadow := Rect2(COMPACT_BAR.position + Vector2(1, 3), COMPACT_BAR.size)
	draw_rect(shadow, Color(0.06, 0.12, 0.08, 0.55))
	_box(COMPACT_BAR, Color("#192e25f8"), LINE)
	_box(COMPACT_SET, FILL, LINE)
	var active := "A" if _belt.active_row == 0 else "B"
	_text("%s · Tab" % active, COMPACT_SET.position + Vector2(0,10), COMPACT_SET.size.x, 9, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Belt.name_for(_belt.selected_tool()), COMPACT_SET.position + Vector2(0,22), COMPACT_SET.size.x, 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var slots: Array = _belt.row_slots(_belt.active_row)
	for i in range(Belt.SLOT_COUNT):
		var bounds := _slot_rect(i)
		var selected: bool = i == _belt.selected_index
		_box(bounds, FILL if selected else SLOT, GOLD if selected else LINE)
		if selected:
			draw_rect(Rect2(bounds.position + Vector2(1,1), Vector2(bounds.size.x - 2,2)), GOLD)
		_text(str((i + 1) % 10), bounds.position + Vector2(3,10), 12, 9, GOLD if selected else FAINT)
		_icon(slots[i], bounds.position + Vector2(4,10))
	_box(COMPACT_EDIT, SLOT, LINE)
	_text("도구 배치", COMPACT_EDIT.position + Vector2(0,11), COMPACT_EDIT.size.x, 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text("B", COMPACT_EDIT.position + Vector2(0,22), COMPACT_EDIT.size.x, 9, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	if _belt == null:
		return
	if editor_open:
		_draw_editor()
	elif compact:
		_draw_compact()
		return
	_box(BAR, INK, LINE)
	_box(SET_BUTTON, SLOT, LINE)
	_text("세트 %s" % ("A" if _belt.active_row == 0 else "B"), Vector2(15, 277), 55, 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Tab 전환", Vector2(15, 291), 55, 10, FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	var slots: Array = _belt.row_slots(_belt.active_row)
	for i in range(Belt.SLOT_COUNT):
		var bounds := _slot_rect(i)
		var selected: bool = i == _belt.selected_index
		_box(bounds, FILL if selected else SLOT, GOLD if selected else LINE)
		if selected:
			draw_rect(Rect2(bounds.position + Vector2(1,1), Vector2(bounds.size.x - 2,2)), GOLD)
		_text(str((i + 1) % 10), bounds.position + Vector2(3,10), 11, 9, GOLD if selected else FAINT)
		_icon(slots[i], bounds.position + Vector2(14,3))
		_text(Belt.name_for(slots[i]), bounds.position + Vector2(0,32), bounds.size.x, 9, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_box(EDIT_BUTTON, FILL if editor_open else SLOT, GOLD if editor_open else LINE)
	_text("도구 배치", Vector2(566, 277), 59, 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text("B", Vector2(566, 291), 59, 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
