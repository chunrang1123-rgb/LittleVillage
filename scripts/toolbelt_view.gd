extends Control
## Drawing and editing only. The farm or mine owns input dispatch and tool use.

const Belt = preload("res://scripts/toolbelt.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const COLUMNS := 5
const SHORT := {"egg_basket":"알바구니","basket":"채집통","grain_scoop":"바가지"}
const INK := Color("#203a30")
const DARK := Color("#29483c")
const SLOT := Color("#e9dfc8")
const LINE := Color("#aea083")
const TEXT := Color("#fff4d6")
const FAINT := Color("#d8d3b5")
const GOLD := Color("#e9c77c")
const FILL := Color("#f9e8b8")
const PAPER := Color("#f4e8ca")
const LABEL_INK := Color("#302b20")
const LABEL_FAINT := Color("#6b5b40")
const OUTLINE := Color("#554635")
const WOOD := Color("#ae7642")
const METAL := Color("#bccac6")
const BLUE := Color("#6da7b1")
const LEAF := Color("#79a662")
const SOIL := Color("#ac7752")
const RAIL := Color("#304f44")
const RAIL_EDGE := Color("#6c8a75")
const ACTION := Color("#3c6153")
const ACTION_EDGE := Color("#688475")
const BAR := Rect2(10, 258, 620, 44)
const SET_BUTTON := Rect2(18, 263, 52, 34)
const EDIT_BUTTON := Rect2(566, 263, 56, 34)
# The compact farm strip leaves the lower-right corner free for vital stats.
# Wide sizing is retained in the cave and in modal layout editing.
const COMPACT_BAR := Rect2(10, 320, 430, 32)
const COMPACT_SET := Rect2(17, 323, 57, 26)
const COMPACT_EDIT := Rect2(383, 323, 50, 26)
const CLOSE_BUTTON := Rect2(533, 26, 78, 24)
const SET_A := Rect2(29, 90, 104, 26)
const SET_B := Rect2(139, 90, 104, 26)
var _belt
var _font := SystemFont.new()
var farm
var grade := 1

func _tool_name(id: String) -> String:
	return farm.tool_label(id) if farm!=null else Belt.name_for(id)

var _layout_path := Belt.DEFAULT_PATH
var editor_open := false
var compact := false
var _notice := ""
var _skin_cache: Dictionary = {}
var _cursor := 0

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

func _sync_cursor() -> void:
	_cursor = maxi(0, Belt.TOOL_IDS.find(_belt.selected_tool()))
	_notice = ""
	refresh()

func _assign(index: int) -> void:
	var id: String = Belt.TOOL_IDS[index]
	if not _belt.assign(_belt.active_row, _belt.selected_index, id): return
	_cursor = index
	var slot: int = (_belt.selected_index+1)%10
	if _belt.save_layout(_layout_path):
		_notice = "%d번 칸에 %s 배치 · 저장 완료" % [slot,_tool_name(id)] if id!="" else "%d번 칸 비움 · 저장 완료" % slot
	else:
		_notice = "배치했지만 설정을 저장하지 못했어요."
	refresh()

func handle_key(key: int) -> bool:
	if not is_visible_in_tree() or _belt == null:
		return false
	if key == KEY_B:
		editor_open = not editor_open
		_sync_cursor()
		return true
	if editor_open and key == KEY_ESCAPE:
		close_editor()
		return true
	if key == KEY_TAB:
		_belt.swap()
		_sync_cursor()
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
		_sync_cursor()
		return true
	if not editor_open: return false
	# Navigation moves a preview cursor. Only explicit assignment changes a slot.
	match key:
		KEY_LEFT, KEY_A: _cursor = posmod(_cursor-1,Belt.TOOL_IDS.size())
		KEY_RIGHT, KEY_D: _cursor = posmod(_cursor+1,Belt.TOOL_IDS.size())
		KEY_UP, KEY_W: _cursor = posmod(_cursor-COLUMNS,Belt.TOOL_IDS.size())
		KEY_DOWN, KEY_S: _cursor = posmod(_cursor+COLUMNS,Belt.TOOL_IDS.size())
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_assign(_cursor)
			return true
		KEY_DELETE, KEY_BACKSPACE:
			_assign(Belt.TOOL_IDS.find(""))
			return true
		_: return true
	_notice = ""
	refresh()
	return true

func _slot_rect(index: int) -> Rect2:
	if _is_compact():
		return Rect2(80 + index * 30, 323, 27, 26)
	return Rect2(76 + index * 49, 262, 44, 36)

func _palette_rect(index: int) -> Rect2:
	return Rect2(28 + (index % COLUMNS) * 118, 121 + floori(float(index) / COLUMNS) * 26, 113, 24)

func handle_click(pos: Vector2) -> bool:
	if not is_visible_in_tree() or _belt == null:
		return false
	if editor_open:
		if CLOSE_BUTTON.has_point(pos):
			close_editor()
			return true
		if SET_A.has_point(pos) or SET_B.has_point(pos):
			_belt.select_row(0 if SET_A.has_point(pos) else 1)
			_sync_cursor()
			return true
		for index in range(Belt.TOOL_IDS.size()):
			if _palette_rect(index).has_point(pos):
				_assign(index)
				return true
	if _set_bounds().has_point(pos):
		return handle_key(KEY_TAB)
	if _edit_bounds().has_point(pos):
		return handle_key(KEY_B)
	for index in range(Belt.SLOT_COUNT):
		if _slot_rect(index).has_point(pos):
			_belt.select(index)
			_sync_cursor()
			return true
	return editor_open or bar_bounds().has_point(pos)

func _text(value: String, at: Vector2, width: float, size_px: int, tint: Color = TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font, at, value, align, width, size_px, tint)

func _box(bounds: Rect2, tint: Color, border: Color, radius: int = 4, border_width: int = 1) -> void:
	# Reuse the static skins instead of allocating styles during each redraw.
	var key := "%s/%s/%d/%d" % [tint.to_html(), border.to_html(), radius, border_width]
	var skin: StyleBoxFlat = _skin_cache.get(key)
	if skin == null:
		skin = StyleBoxFlat.new()
		skin.bg_color = tint
		skin.border_color = border
		skin.set_border_width_all(border_width)
		skin.set_corner_radius_all(radius)
		skin.anti_aliasing = true
		_skin_cache[key] = skin
	draw_style_box(skin, bounds)

func _poly(canvas,p: Vector2, coords: Array, tint: Color) -> void:
	var points := PackedVector2Array()
	for coord in coords:
		points.append(p + Vector2(coord[0], coord[1]))
	canvas.draw_colored_polygon(points, tint)
	points.append(points[0])
	canvas.draw_polyline(points, OUTLINE, 1.0, true)

func _stroke(canvas,p: Vector2, coords: Array, tint: Color, width: float) -> void:
	var points := PackedVector2Array()
	for coord in coords:
		points.append(p + Vector2(coord[0], coord[1]))
	canvas.draw_polyline(points, OUTLINE, width + 1.2, true)
	canvas.draw_polyline(points, tint, width, true)

func _spot(canvas,p: Vector2, center: Vector2, radius: float, tint: Color) -> void:
	canvas.draw_circle(p+center, radius+0.45, OUTLINE, true, -1.0, true)
	canvas.draw_circle(p+center, radius, tint, true, -1.0, true)

# Original miniature ink glyphs with warm wooden handles, metal blades,
# seed pouches and glazed vessel shapes. All fit the existing clickable slots.
func _icon(id: String, p: Vector2, canvas = self) -> void:
	if canvas==null: return
	var index := Belt.art_index(id)
	if id in ["hoe","sickle"] and Art.sprite(canvas,"market_life",8+(grade-1)*2+index,Rect2(p,Vector2(20,16))):
		return
	if index>=0 and canvas is CanvasItem and Art.sprite(canvas,"implements",index,Rect2(p,Vector2(20,16))):
		return
	match id:
		"milk_pail":
			_stroke(canvas,p,[[4,7],[6,2],[14,2],[16,7]],METAL,1.7)
			_poly(canvas,p,[[3,6],[17,6],[15,15],[5,15]],METAL)
			_stroke(canvas,p,[[5,7],[15,7]],Color.WHITE,1.9)
		"shears":
			_poly(canvas,p,[[5,1],[12,10],[11,13],[9,10]],METAL)
			_poly(canvas,p,[[16,1],[10,11],[7,12],[9,8]],METAL)
			_spot(canvas,p,Vector2(6,13),2.5,WOOD)
			_spot(canvas,p,Vector2(14,13),2.5,WOOD)
		"egg_basket","basket":
			_stroke(canvas,p,[[4,9],[7,2],[13,2],[16,9]],WOOD,1.5)
			for x in [6,10,14]:
				_spot(canvas,p,Vector2(x,7 if x!=10 else 6),2.7,PAPER if id=="egg_basket" else LEAF)
			_poly(canvas,p,[[2,8],[18,8],[15,15],[5,15]],WOOD)
			_stroke(canvas,p,[[5,11],[15,11]],GOLD,1.1)
		"saw":
			_poly(canvas,p,[[3,11],[16,1],[19,4],[16,6],[15,5],[14,8],[13,7],[11,10],[10,9],[9,12],[6,13]],METAL)
			_stroke(canvas,p,[[3,11],[7,15]],WOOD,3)
		"rod":
			_stroke(canvas,p,[[3,15],[9,6],[14,2],[18,1]],METAL,1.5)
			_stroke(canvas,p,[[3,15],[7,10]],WOOD,2.5)
			_spot(canvas,p,Vector2(9,12),2,METAL)
			canvas.draw_line(p+Vector2(18,1),p+Vector2(18,13),OUTLINE)
			_spot(canvas,p,Vector2(18,13),1,BLUE)
		"shovel":
			_stroke(canvas,p,[[6,12],[15,2]],WOOD,2.4)
			_poly(canvas,p,[[2,13],[5,8],[10,12],[6,15],[2,15]],METAL)
			_stroke(canvas,p,[[13,1],[17,4]],WOOD,1.7)
		"knife":
			_stroke(canvas,p,[[3,15],[8,10]],WOOD,2.7)
			_poly(canvas,p,[[7,9],[18,1],[16,7],[10,12]],METAL)
		"woodpack":
			for x in [6,14]: _stroke(canvas,p,[[x,1],[x,15]],WOOD,2)
			for y in [5,9,13]: _stroke(canvas,p,[[4,y],[16,y]],GOLD,1.6)
		"grain_scoop":
			_stroke(canvas,p,[[9,10],[18,2]],WOOD,2.4)
			_poly(canvas,p,[[2,8],[13,8],[10,15],[5,15]],WOOD)
			_stroke(canvas,p,[[4,8],[11,8]],GOLD,2.0)
		"hoe":
			_stroke(canvas,p, [[4,15],[13,3]], WOOD, 2.5)
			_poly(canvas,p, [[12,2],[18,4],[19,8],[16,9],[14,5],[12,5]], METAL)
		"hand":
			_poly(canvas,p, [[6,15],[3,10],[3,7],[5,7],[7,10],[7,2],[9,1],[10,8],[11,2],[13,2],[13,9],[15,5],[17,6],[16,12],[13,15]], Color("#d6a065"))
			_stroke(canvas,p, [[7,14],[13,14]], Color("#9b8062"), 1.1)
		"seed":
			_poly(canvas,p, [[5,2],[15,2],[17,13],[14,15],[5,15],[3,12]], Color("#d7b07a"))
			_stroke(canvas,p, [[5,5],[15,5]], Color("#f2d4a3"), 1.2)
			_poly(canvas,p, [[6,7],[14,7],[14,13],[6,13]], Color("#ede0b5"))
			_spot(canvas,p, Vector2(9,10), 1.5, WOOD)
			_spot(canvas,p, Vector2(12,9), 1.0, LEAF)
		"water":
			canvas.draw_arc(p+Vector2(5,9), 4.0, PI*0.4, PI*1.6, 10, OUTLINE, 2.6, true)
			canvas.draw_arc(p+Vector2(5,9), 4.0, PI*0.4, PI*1.6, 10, BLUE, 1.3, true)
			_poly(canvas,p, [[5,6],[13,6],[15,9],[14,14],[5,14],[4,8]], BLUE)
			_poly(canvas,p, [[13,8],[17,4],[20,3],[20,5],[15,10]], METAL)
			_stroke(canvas,p, [[7,6],[7,3],[12,3],[12,6]], METAL, 1.5)
			canvas.draw_circle(p+Vector2(18,7),1.1,Color("#64899d"),true,-1.0,true)
		"sickle":
			_stroke(canvas,p, [[4,15],[10,8]], WOOD, 2.5)
			_poly(canvas,p, [[9,9],[14,8],[18,5],[18,2],[14,1],[9,2],[13,3],[14,5],[12,7],[9,7]], METAL)
		"feed":
			_poly(canvas,p, [[7,3],[13,3],[16,7],[17,12],[14,15],[5,15],[3,12],[4,8]], Color("#b99a64"))
			_stroke(canvas,p, [[6,5],[14,5]], WOOD, 1.8)
			for pt in [Vector2(7,10),Vector2(11,9),Vector2(13,12),Vector2(9,13)]:
				_spot(canvas,p, pt, 1.15, GOLD)
		"collect":
			canvas.draw_arc(p+Vector2(10,8), 6, PI, TAU, 12, OUTLINE, 2.6, true)
			canvas.draw_arc(p+Vector2(10,8), 6, PI, TAU, 12, METAL, 1.3, true)
			_poly(canvas,p, [[3,7],[17,7],[15,15],[5,15]], METAL)
			_stroke(canvas,p, [[5,9],[15,9]], BLUE, 1.5)
		"axe":
			_stroke(canvas,p, [[4,15],[12,3]], WOOD, 2.4)
			_poly(canvas,p, [[10,2],[15,2],[19,1],[19,8],[16,10],[13,6],[10,5]], METAL)
		"sapling":
			_poly(canvas,p, [[4,12],[16,12],[14,15],[6,15]], SOIL)
			_stroke(canvas,p, [[10,12],[10,2]], WOOD, 1.4)
			_poly(canvas,p, [[10,7],[5,6],[3,3],[8,3],[11,6]], LEAF)
			_poly(canvas,p, [[10,5],[13,1],[17,2],[15,5]], LEAF)
		"fertilizer":
			_poly(canvas,p, [[6,2],[14,2],[17,12],[15,15],[5,15],[3,12]], SOIL)
			_stroke(canvas,p, [[6,5],[14,5]], WOOD, 1.5)
			_poly(canvas,p, [[6,8],[14,8],[14,13],[6,13]], PAPER)
			_poly(canvas,p, [[8,11],[11,8],[13,10],[11,12]], LEAF)
		"pickaxe":
			_stroke(canvas,p, [[5,15],[12,3]], WOOD, 2.5)
			_poly(canvas,p, [[3,5],[7,2],[13,1],[17,4],[20,8],[16,6],[12,4],[8,4]], METAL)
		"mill":
			_poly(canvas,p, [[6,1],[14,1],[13,5],[7,5]], METAL)
			_poly(canvas,p, [[4,5],[16,5],[17,13],[15,15],[5,15],[3,13]], WOOD)
			_poly(canvas,p, [[7,8],[13,8],[13,13],[7,13]], INK)
			_spot(canvas,p, Vector2(10,11), 1.5, GOLD)
		"compost":
			_poly(canvas,p, [[4,6],[16,6],[15,15],[5,15]], LEAF)
			_poly(canvas,p, [[3,3],[17,3],[17,6],[3,6]], Color("#9ebd78"))
			_poly(canvas,p, [[7,10],[10,8],[13,10],[11,13]], SOIL)
		"build":
			_stroke(canvas,p, [[5,15],[11,5]], WOOD, 2.5)
			_poly(canvas,p, [[6,2],[13,1],[19,3],[18,8],[13,7],[11,5],[6,6]], METAL)
		_:
			# Empty slot has no false object or noisy placeholder.
			canvas.draw_line(p+Vector2(7,9), p+Vector2(13,9), Color("#9e8c65"), 1.2, true)

func _rail(bounds: Rect2) -> void:
	# One lacquered capsule, with a broad radius and a muted rim instead of
	# an angular metal frame. The narrow shadow stays under the tool strip.
	var radius := floori(bounds.size.y * 0.5)
	_box(Rect2(bounds.position + Vector2(0,2),bounds.size),Color("#142c2268"),Color(0,0,0,0),radius,0)
	_box(bounds,RAIL,RAIL_EDGE,radius,1)
	_box(bounds.grow(-2.0),Color(0,0,0,0),Color("#9cb09a35"),radius-2,1)

func _action_pill(bounds: Rect2, emphasized := false) -> void:
	var radius := floori(bounds.size.y * 0.5)
	_box(bounds,ACTION,GOLD if emphasized else ACTION_EDGE,radius,1)

func _slot_skin(bounds: Rect2, selected: bool) -> void:
	# Corners are deliberately softer than the individual ink glyphs. A
	# restrained golden frame identifies the active slot even without colour.
	var radius := roundi(minf(bounds.size.x,bounds.size.y) * 0.31)
	_box(Rect2(bounds.position + Vector2(0,1),bounds.size),Color("#1d2b2254"),Color(0,0,0,0),radius,0)
	_box(bounds,FILL if selected else SLOT,GOLD if selected else Color("#bfb195"),radius,2 if selected else 1)
	if selected:
		_box(bounds.grow(-2.0),Color(0,0,0,0),Color("#fff4d8"),maxi(3,radius-2),1)

func _draw_editor() -> void:
	draw_rect(Rect2(0,0,640,360),Color(0.03,0.07,0.04,0.78))
	_box(Rect2(16,22,608,234),Color("#101c1780"),Color(0,0,0,0),12,0)
	_box(Rect2(16,18,608,234),PAPER,LINE,12,1)
	_box(Rect2(18,20,604,36),DARK,DARK,10,0)
	_text("도구 배치",Vector2(30,45),110,18,TEXT)
	_text("1~0 칸 선택     방향키 이동     Enter 배치     Del 비우기",Vector2(147,43),375,11,FAINT)
	_action_pill(CLOSE_BUTTON)
	_text("닫기  Esc",CLOSE_BUTTON.position+Vector2(0,17),78,11,TEXT,HORIZONTAL_ALIGNMENT_CENTER)
	var tip := "아래 단축칸을 고른 뒤 도구를 누르세요. 변경한 배치는 자동으로 저장됩니다."
	_text(_notice if not _notice.is_empty() else tip,Vector2(30,78),578,12,LABEL_FAINT if _notice.is_empty() else INK)
	for row in range(2):
		var bounds := SET_A if row == 0 else SET_B
		_box(bounds, ACTION if row == _belt.active_row else SLOT, GOLD if row == _belt.active_row else LINE, 13)
		_text("세트 %s   Tab" % ("A" if row == 0 else "B"), bounds.position + Vector2(0,17), bounds.size.x, 12, TEXT if row == _belt.active_row else LABEL_INK, HORIZONTAL_ALIGNMENT_CENTER)
	var slot: int = (_belt.selected_index+1)%10
	var current: String = _belt.selected_tool()
	var target: String = Belt.TOOL_IDS[_cursor]
	var preview := "%d번 칸    %s" % [slot,_tool_name(current)]
	if current!=target: preview += "    →    "+_tool_name(target)
	_text(preview,Vector2(260,108),349,12,LABEL_INK)
	for i in range(Belt.TOOL_IDS.size()):
		var bounds := _palette_rect(i)
		var id: String = Belt.TOOL_IDS[i]
		var focused := i==_cursor
		_box(bounds, FILL if focused else (Color("#dae6c8") if id==current else Color("#fff6df")),
			ACTION if focused else LINE,7,2 if focused else 1)
		_icon(id,bounds.position+Vector2(8,4))
		_text(_tool_name(id),bounds.position+Vector2(33,16),78,11,LABEL_INK)

func _draw_compact() -> void:
	# Rounded lacquer rail, individually framed pale slots, and a compact
	# readable name for the selected tool. No vital/stat area is covered.
	_rail(COMPACT_BAR)
	_action_pill(COMPACT_SET)
	var active := "A" if _belt.active_row == 0 else "B"
	_text("%s · Tab" % active, COMPACT_SET.position + Vector2(0,10), COMPACT_SET.size.x, 9, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_text(SHORT.get(_belt.selected_tool(),_tool_name(_belt.selected_tool())), COMPACT_SET.position + Vector2(0,22), COMPACT_SET.size.x, 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	var slots: Array = _belt.row_slots(_belt.active_row)
	for i in range(Belt.SLOT_COUNT):
		var bounds := _slot_rect(i)
		var selected: bool = i == _belt.selected_index
		_slot_skin(bounds, selected)
		_text(str((i + 1) % 10), bounds.position + Vector2(4,9), 10, 8, LABEL_INK if selected else LABEL_FAINT)
		_icon(slots[i], bounds.position + Vector2(3.5,9))
	_action_pill(COMPACT_EDIT)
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
	_rail(BAR)
	_action_pill(SET_BUTTON)
	_text("세트 %s" % ("A" if _belt.active_row == 0 else "B"), SET_BUTTON.position + Vector2(0,14), SET_BUTTON.size.x, 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Tab 전환", SET_BUTTON.position + Vector2(0,28), SET_BUTTON.size.x, 10, FAINT, HORIZONTAL_ALIGNMENT_CENTER)
	var slots: Array = _belt.row_slots(_belt.active_row)
	for i in range(Belt.SLOT_COUNT):
		var bounds := _slot_rect(i)
		var selected: bool = i == _belt.selected_index
		_slot_skin(bounds, selected)
		_text(str((i + 1) % 10), bounds.position + Vector2(5,11), 11, 9, LABEL_INK if selected else LABEL_FAINT)
		_icon(slots[i], bounds.position + Vector2(12,3))
		_text(SHORT.get(slots[i],_tool_name(slots[i])), bounds.position + Vector2(0,31), bounds.size.x, 9, LABEL_INK, HORIZONTAL_ALIGNMENT_CENTER)
	_action_pill(EDIT_BUTTON,editor_open)
	_text("도구 배치", EDIT_BUTTON.position + Vector2(0,14), EDIT_BUTTON.size.x, 10, TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_text("B", EDIT_BUTTON.position + Vector2(0,28), EDIT_BUTTON.size.x, 10, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
