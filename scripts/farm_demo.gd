extends Node2D
## Farm presentation and input. Authoritative single-player simulation lives in GameState.
## All art is original, drawn with pixel-aligned primitives.

const Toolbelt = preload("res://scripts/toolbelt.gd")
const ToolbeltView = preload("res://scripts/toolbelt_view.gd")
const ImpactFX = preload("res://scripts/impact_fx.gd")
const MineView = preload("res://scripts/mine_view.gd")
const MINE_GATE := Vector2(610, 212)
var mine_view: Control
const MAP := Vector2(1460, 640)
const WALK_SPEED := 86.0
const RUN_SPEED := 144.0
const REACH := 36.0
const GameState = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const FarmBook = preload("res://scripts/farm_book.gd")
const WorkChallenge = preload("res://scripts/work_challenge.gd")
const START_POSITION := Vector2(494, 358)
const PLOTS := [Vector2(424, 280), Vector2(472, 280), Vector2(424, 328), Vector2(472, 328)]
# Original four plots keep their legacy IDs; the west field uses targets 21–28.
const WEST_PLOTS := [Vector2(75,450), Vector2(123,450), Vector2(171,450), Vector2(219,450), Vector2(75,498), Vector2(123,498), Vector2(171,498), Vector2(219,498)]
const SELL := Vector2(572, 332)
const SEEDS := Vector2(572, 282)
const FEED := Vector2(360, 310)
const COW := Vector2(266, 346)
const FOREST_PLOTS := [Vector2(425, 466), Vector2(510, 466)]
const COMPOST := Vector2(334, 466)
const BARN_STATION := Vector2(256, 294)
const SLEEP := Vector2(372, 223)
# East ranch expansion: old positions/target IDs are unchanged.
const ANIMAL_PLOTS := [
	Vector2(1000, 292), Vector2(1115, 292), Vector2(1230, 292), Vector2(1345, 292),
	Vector2(1057, 491), Vector2(1172, 491), Vector2(1287, 491)
]
const TARGET_POINTS := [PLOTS[0], PLOTS[1], PLOTS[2], PLOTS[3], SEEDS, SELL, FEED, COW, FOREST_PLOTS[0], FOREST_PLOTS[1], COMPOST, BARN_STATION, ANIMAL_PLOTS[0], ANIMAL_PLOTS[1], ANIMAL_PLOTS[2], ANIMAL_PLOTS[3], ANIMAL_PLOTS[4], ANIMAL_PLOTS[5], ANIMAL_PLOTS[6], SLEEP, MINE_GATE, WEST_PLOTS[0], WEST_PLOTS[1], WEST_PLOTS[2], WEST_PLOTS[3], WEST_PLOTS[4], WEST_PLOTS[5], WEST_PLOTS[6], WEST_PLOTS[7]]
const HOUSE := Rect2(296, 132, 152, 72)
const BARN := Rect2(190, 210, 132, 68)
# Fence rails leave 48-pixel gates at north and south.
const FENCES := [
	Rect2(196, 309, 40, 5), Rect2(284, 309, 44, 5),
	Rect2(196, 373, 40, 5), Rect2(284, 373, 44, 5),
	Rect2(196, 309, 5, 69), Rect2(323, 309, 5, 69)
]
const POND := Rect2(650, 250, 184, 126)
const TREES := [Vector2(114, 156), Vector2(192, 240), Vector2(101, 342), Vector2(232, 101), Vector2(582, 123), Vector2(745, 142), Vector2(866, 190), Vector2(865, 440), Vector2(743, 508), Vector2(260, 555), Vector2(306, 530), Vector2(527, 532)]
var state := GameState.new()
var toolbelt := Toolbelt.new()
var toolbelt_view: Control
var impact: ImpactFX
var title_screen: Control
var title_notice: Label
var zoom_target := 1.0
var move_velocity := Vector2.ZERO
var player := START_POSITION
var facing := Vector2.DOWN
var walking := false
var walk_phase := 0.0
var obstacles: Array[Rect2] = []
var camera: Camera2D
var world_font := SystemFont.new()
var hud_stats: Label
var hud_materials: Label
var hud_livestock: Label
var guide_panel: Control
var book: Control
var challenge: Control
var challenge_target := -1
var ambience_phase := 0.0
var music: AudioStreamPlayer
var music_enabled := true
var hud_clock: Label
var hud_action: Label
var hud_tip: Label
var hud_message: Label
var message := "작은 마을에 오신 것을 환영합니다. J로 농장 수첩을 열 수 있어요."
var message_time := 4.0

func _ready() -> void:
	world_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	world_font.allow_system_fallback = true
	# Feet-based collision, independent of the taller visual sprites.
	obstacles.append(HOUSE)
	obstacles.append(POND)
	obstacles.append(BARN)
	for fence in FENCES:
		obstacles.append(fence)
	for tree in TREES:
		obstacles.append(Rect2(tree - Vector2(9, 10), Vector2(18, 16)))
	camera = Camera2D.new()
	camera.position = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP.x)
	camera.limit_bottom = int(MAP.y)
	add_child(camera)
	camera.make_current()
	impact = ImpactFX.new()
	add_child(impact)
	if DisplayServer.get_name() != "headless":
		toolbelt.load_layout()
	_make_hud()
	_setup_music()
	_update_hud()
	# First-time orientation is modal only in a real interactive window.
	if DisplayServer.get_name() != "headless" and not "--self-test" in OS.get_cmdline_user_args():
		title_screen.show()
	if "--self-test" in OS.get_cmdline_user_args():
		_run_self_test.call_deferred()

func _physics_process(delta: float) -> void:
	if _modal_open():
		walking = false
		move_velocity = Vector2.ZERO
		impact.advance(delta)
		camera.offset = Vector2.ZERO
		toolbelt_view.visible = toolbelt_view.editor_open and not (guide_panel.visible or book.visible or challenge.visible or mine_view.visible or title_screen.visible)
		_update_hud()
		queue_redraw()
		return
	toolbelt_view.show()
	var direction := Vector2(
		int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	if direction.length_squared() > 0.0:
		direction = direction.normalized()
		facing = direction
	var speed := RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
	move_velocity = move_velocity.move_toward(direction * speed, delta * 1150.0)
	var next := _move_with_collision(player, move_velocity * delta)
	walking = next.distance_squared_to(player) > 0.001
	if walking:
		walk_phase += delta * (16.0 if speed == RUN_SPEED else 12.0)
	else:
		walk_phase = 0.0
	player = next
	state.tick(delta)
	ambience_phase = fmod(ambience_phase + delta, 3600.0)
	message_time = maxf(0.0, message_time - delta)
	camera.position = player.round()
	impact.advance(delta)
	camera.offset = impact.shake()
	camera.zoom = camera.zoom.lerp(Vector2.ONE * zoom_target, minf(1.0, delta * 12.0))
	_update_hud()
	queue_redraw()

func _modal_open() -> bool:
	return guide_panel.visible or book.visible or challenge.visible or mine_view.visible or title_screen.visible or toolbelt_view.editor_open

func _input(event: InputEvent) -> void:
	if toolbelt_view == null or title_screen == null or mine_view == null or mine_view.visible:
		return
	if title_screen.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.physical_keycode == KEY_ENTER):
			_start_from_title(false)
			get_viewport().set_input_as_handled()
		return
	if not (guide_panel.visible or book.visible or challenge.visible):
		if event is InputEventKey and event.pressed and not event.echo:
			var hotkey: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			if toolbelt_view.handle_key(hotkey):
				toolbelt_view.refresh()
				get_viewport().set_input_as_handled()
				return
			if toolbelt_view.editor_open:
				get_viewport().set_input_as_handled()
				return
			if hotkey in [KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
				_adjust_zoom(1 if hotkey in [KEY_EQUAL, KEY_KP_ADD] else -1)
				get_viewport().set_input_as_handled()
				return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT and toolbelt_view.handle_click(event.position):
				toolbelt_view.refresh()
				get_viewport().set_input_as_handled()
				return
			if toolbelt_view.editor_open:
				get_viewport().set_input_as_handled()
				return
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				_adjust_zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
				get_viewport().set_input_as_handled()
				return
			if event.button_index == MOUSE_BUTTON_LEFT and event.position.y > 97 and event.position.y < 258:
				# Only a clicked nearby station is actionable; a UI click cannot spend stock.
				var target := _target_at(get_global_transform_with_canvas().affine_inverse() * event.position)
				if target >= 0 and target == _target():
					_use_selected()
					get_viewport().set_input_as_handled()
					return
	if book == null or challenge == null or mine_view == null or mine_view.visible or challenge.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_M:
		_toggle_music()
		get_viewport().set_input_as_handled()
		return
	if key != KEY_J and key != KEY_ESCAPE:
		return
	if book.visible:
		_close_book()
	elif guide_panel.visible and key == KEY_ESCAPE:
		guide_panel.hide()
	else:
		guide_panel.hide()
		_open_book(4 if key == KEY_ESCAPE else 0)
		walking = false
	get_viewport().set_input_as_handled()

func _setup_music() -> void:
	music = AudioStreamPlayer.new()
	music.name = "CountrysideMusic"
	add_child(music)
	var song = load("res://assets/audio/countryside_morning.ogg") if ResourceLoader.exists("res://assets/audio/countryside_morning.ogg") else null
	if song is AudioStreamOggVorbis:
		song.loop = true
		music.stream = song
		music.volume_db = -3.0
		if DisplayServer.get_name() != "headless":
			music.play()

func _toggle_music() -> void:
	music_enabled = not music_enabled
	if music != null:
		music.stream_paused = not music_enabled
	book.set_music_enabled(music_enabled)
	_notify("배경음악을 켰습니다." if music_enabled else "배경음악을 껐습니다.")
	if book.visible:
		book.set_notice("배경음악 켜짐" if music_enabled else "배경음악 꺼짐")

func _open_book(page: int) -> void:
	book.set_market_allowed(_target() == 5)
	book.set_seed_shop_allowed(_target() == 4)
	book.open_book(state, page)
	walking = false

func _close_book() -> void:
	book.close_book()
	_update_hud()
	queue_redraw()

func _book_save(path: String = "") -> void:
	var ok := _save_game(path)
	book.set_notice("저장했습니다." if ok else message)

func _book_quit() -> void:
	if _save_game():
		get_tree().quit()
	else:
		book.set_notice("저장 실패: " + message)

func _book_load(path: String = "") -> void:
	var ok := _load_game(path)
	book.set_market_allowed(_target() == 5)
	book.set_seed_shop_allowed(_target() == 4)
	book.refresh()
	book.set_notice("불러오기를 완료했습니다." if ok else message)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if book.visible or challenge.visible or mine_view.visible or title_screen.visible or toolbelt_view.editor_open:
		return
	if key == KEY_I:
		guide_panel.visible = not guide_panel.visible
		get_viewport().set_input_as_handled()
		return
	if guide_panel.visible:
		return
	match key:
		KEY_E:
			_interact()
		KEY_R:
			_use_selected()
		KEY_F:
			_fertilize()
		KEY_SPACE:
			_start_challenge()
		KEY_K:
			_save_game()
		KEY_L:
			_load_game()
		_:
			return
	_update_hud()
	queue_redraw()
	get_viewport().set_input_as_handled()

func _save_game(path: String = "") -> bool:
	var error: String = SaveStore.save_game(state, player) if path.is_empty() else SaveStore.save_game(state, player, path)
	if not error.is_empty():
		_notify("Save failed: " + error)
		return false
	_notify("게임을 저장했습니다. L로 불러올 수 있습니다.")
	return true

func _load_game(path: String = "") -> bool:
	var result: Dictionary = SaveStore.load_game(state) if path.is_empty() else SaveStore.load_game(state, path)
	if not result.get("ok", false):
		_notify("Load failed: " + str(result.get("error", "Unknown error.")))
		return false
	var restored_position: Vector2 = result.get("position", START_POSITION)
	var blocked := _is_blocked(restored_position)
	player = START_POSITION if blocked else restored_position
	walking = false
	move_velocity = Vector2.ZERO
	walk_phase = 0.0
	camera.position = player.round()
	camera.reset_smoothing()
	if blocked:
		_notify("불러오기 완료 · 저장 위치가 막혀 농장 입구로 이동했습니다.")
	else:
		_notify("저장된 농장 진행 상황을 불러왔습니다.")
	_update_hud()
	queue_redraw()
	return true

func _ranch_rails(p: Vector2) -> Array[Rect2]:
	# Open north/south gates, wide enough for the player collider.
	return [
		Rect2(p.x - 46, p.y - 43, 27, 5), Rect2(p.x + 19, p.y - 43, 27, 5),
		Rect2(p.x - 46, p.y + 43, 27, 5), Rect2(p.x + 19, p.y + 43, 27, 5),
		Rect2(p.x - 46, p.y - 43, 5, 91), Rect2(p.x + 41, p.y - 43, 5, 91)
	]

func _is_blocked(at: Vector2) -> bool:
	var feet := Rect2(at - Vector2(6, 5), Vector2(12, 7))
	if at.x < 10.0 or at.y < 36.0 or at.x > MAP.x - 10.0 or at.y > MAP.y - 8.0:
		return true
	for obstacle in obstacles:
		if feet.intersects(obstacle):
			return true
	# A newly constructed pen starts colliding only after ownership commits.
	for i in range(ANIMAL_PLOTS.size()):
		var p: Vector2 = ANIMAL_PLOTS[i]
		if absf(at.x - p.x) > 54.0 or absf(at.y - p.y) > 54.0 or not state.animal_owned(12 + i):
			continue
		for rail in _ranch_rails(p):
			if feet.intersects(rail):
				return true
	return false

func _move_with_collision(from: Vector2, amount: Vector2) -> Vector2:
	# Move each axis independently so walking against corners slides naturally.
	var at := from
	var horizontal := at + Vector2(amount.x, 0)
	if not _is_blocked(horizontal):
		at = horizontal
	var vertical := at + Vector2(0, amount.y)
	if not _is_blocked(vertical):
		at = vertical
	return at

func _target_at(at: Vector2) -> int:
	var best := -1
	var distance := REACH
	for i in range(TARGET_POINTS.size()):
		var d: float = at.distance_to(TARGET_POINTS[i])
		if d < distance:
			best = i
			distance = d
	return best

func _target() -> int:
	return _target_at(player)

func _adjust_zoom(direction: int) -> void:
	zoom_target = clampf(zoom_target + float(direction) * 0.15, 0.85, 1.6)

func _use_selected() -> void:
	var target := _target()
	var tool: String = toolbelt.selected_tool()
	if tool == "hand":
		_interact()
		return
	_apply_work(target, tool, false)

func _apply_work(target: int, tool: String, contextual: bool) -> void:
	var before: Dictionary = state.snapshot()
	var was_owned: bool = state.animal_owned(target) if target >= 12 else false
	var result: String = state.perform_action(target) if contextual else state.use_tool(tool, target)
	var localized := {
		"Select a tool first.": "도구를 먼저 선택하세요.",
		"This tool cannot be used here right now.": "지금은 이곳에서 해당 도구를 사용할 수 없어요.",
		"Use the pickaxe on a mine vein.": "곡괭이는 광산의 광맥에서 사용하세요.",
		"Unknown tool.": "알 수 없는 도구입니다."
	}
	_notify(_work_message(localized.get(result, result), before, target, tool))
	if before != state.snapshot() and target >= 0 and target < TARGET_POINTS.size():
		_play_work_effect(target, tool)
	# Never strand a player if a newly built pen appears beneath them.
	if target >= 12 and target <= 18 and not was_owned and state.animal_owned(target) and _is_blocked(player):
		player = TARGET_POINTS[target]
		camera.position = player.round()

func _work_message(result: String, before: Dictionary, target: int, tool: String) -> String:
	var after: Dictionary = state.snapshot()
	var skill := "farm" if state.plot_index(target) >= 0 else ("forest" if target in [8, 9] else ("ranch" if target == 7 or target in range(12, 19) else ""))
	var old_progress: Dictionary = before.get("progress", {})
	var suffix := ""
	if not skill.is_empty() and old_progress.has(skill):
		var old_xp: int = old_progress[skill]
		var gained: int = state.progress.xp(skill) - old_xp
		if gained > 0:
			var old_level := 1
			for threshold in GameState.Progress.THRESHOLDS.slice(1):
				if old_xp >= threshold: old_level += 1
			suffix = " · 숙련도 +%d" % gained
			if state.progress.level(skill) > old_level:
				suffix += " / Lv.%d 달성!" % state.progress.level(skill)
	var already_korean := false
	for i in range(result.length()):
		var cp := result.unicode_at(i)
		if cp >= 0xac00 and cp <= 0xd7a3:
			already_korean = true
			break
	if already_korean:
		return result.replace(" Skill bonus +1!", " · 숙련 보상 +1!") + suffix
	if before != after:
		var gained_items := PackedStringArray()
		for id in after.inventory:
			var delta: int = int(after.inventory[id]) - int(before.inventory.get(id, 0))
			if delta > 0:
				gained_items.append("%s +%d" % [FarmBook.ITEMS.get(id, id), delta])
		var text: String = {
			"feed":"사료를 주었습니다.", "collect":"가축 생산품 수집 완료",
			"axe":"벌목 완료", "sapling":"묘목을 심었습니다.",
			"build":"시설을 설치했습니다.", "mill":"사료 제작 완료", "compost":"퇴비 제작 완료",
			"fertilizer":"퇴비를 사용했습니다.", "water":"물을 주었습니다."
		}.get(tool, "작업 완료")
		return str(text) + (" · " + ", ".join(gained_items) if not gained_items.is_empty() else "") + suffix
	if result.contains("inventory") and result.contains("full"):
		return "보관함의 여유가 부족합니다."
	if result.contains("You need"):
		if result.contains("wood"): return "목재가 부족합니다."
		if result.contains("feed"): return "사료가 부족합니다."
		if result.contains("manure"): return "분뇨가 부족합니다."
		if result.contains("compost"): return "퇴비가 부족합니다."
		if result.contains("carrot"): return "당근이 부족합니다."
	if result.contains("growing"): return "아직 성장 중입니다."
	if result.contains("resting"): return "가축이 쉬고 있습니다."
	if result.contains("already"): return "이미 작업을 완료했습니다."
	return "지금은 이 작업을 할 수 없습니다."

func _play_work_effect(target: int, tool: String) -> void:
	var at: Vector2 = TARGET_POINTS[target]
	var direction := at - player
	if direction.length_squared() > 1.0:
		facing = direction.normalized()
	impact.strike(at, tool)
	queue_redraw()

func _interact() -> void:
	var target := _target()
	if target == 20:
		walking = false
		mine_view.open_mine(state)
		return
	if target == 4:
		_open_book(7)
		return
	if target == 5:
		_open_book(5)
		return
	if target == 19:
		var previous_day: int = state.day
		state.sleep_until_morning()
		_notify("새로운 하루가 밝았습니다 · %s %d일" % [FarmBook.SEASONS.get(state.season_name(), state.season_name()), state.season_day()] if state.day > previous_day else "더 이상 날짜를 진행할 수 없습니다.")
		return
	_apply_work(target, state.contextual_tool(target), true)

func _start_challenge() -> void:
	if challenge.visible or challenge_target >= 0 or not state.harvest_ready(_target()):
		return
	var target := _target()
	var kind := ""
	if state.plot_index(target) >= 0:
		kind = "crop"
	elif target == 7 or (target >= 12 and target <= 18):
		kind = "animal"
	elif target == 8 or target == 9:
		kind = "forest"
	if kind.is_empty():
		return
	challenge_target = target
	walking = false
	challenge.start_challenge(kind)

func _challenge_completed(success: bool) -> void:
	# Consume the pending target before awarding anything; duplicate callbacks
	# are harmless, and an interrupted or moved player cannot harvest remotely.
	var target := challenge_target
	challenge_target = -1
	if target < 0:
		return
	if target == _target() and state.harvest_ready(target):
		var tool: String = state.contextual_tool(target)
		var before: Dictionary = state.snapshot()
		var result: String = state.skill_harvest(target, success)
		_notify(_work_message(result, before, target, tool))
		if before != state.snapshot():
			_play_work_effect(target, tool)
	else:
		_notify("이미 수확했거나 아직 수확할 수 없습니다.")
	_update_hud()
	queue_redraw()

func _challenge_cancelled() -> void:
	challenge_target = -1
	_notify("숙련 작업 취소 · E로 수확하거나 Space로 다시 도전하세요.")
	_update_hud()
	queue_redraw()

func _fertilize() -> void:
	_apply_work(_target(), "fertilizer", false)

func _notify(text: String) -> void:
	message = text
	message_time = 4.0

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	font.allow_system_fallback = true
	var hud_theme := Theme.new()
	hud_theme.default_font = font
	root.theme = hud_theme
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	_panel(root, Rect2(10, 8, 620, 89), Color("#263d30"), Color("#b0b789"))
	_label(root, Vector2(23, 12), 15, Color("#f7e7af"), "LittleVillage  v0.1.0")
	hud_clock = _label(root, Vector2(240, 13), 13, Color("#f7e7af"), "")
	hud_clock.size.x = 371.0
	hud_clock.clip_text = true
	hud_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_stats = _label(root, Vector2(23, 29), 11, Color("#f7e7af"), "")
	hud_materials = _label(root, Vector2(23, 45), 11, Color("#f7e7af"), "")
	hud_livestock = _label(root, Vector2(23, 61), 11, Color("#f7e7af"), "")
	hud_tip = _label(root, Vector2(23, 79), 10, Color("#bde3b3"), "WASD 이동 · Shift 달리기 · E 상호작용 · R 도구 · Space 숙련 · J 수첩 · 휠 확대/축소")
	_panel(root, Rect2(10, 305, 620, 45), Color("#263d30"), Color("#b0b789"))
	hud_action = _label(root, Vector2(23, 312), 13, Color("#fff3c7"), "")
	hud_action.size.x = 594.0
	hud_action.clip_text = true
	hud_message = _label(root, Vector2(23, 329), 10, Color("#bde3b3"), "")
	hud_message.size.x = 594.0
	hud_message.clip_text = true
	toolbelt_view = ToolbeltView.new()
	root.add_child(toolbelt_view)
	toolbelt_view.setup(toolbelt)
	_make_guide(root)
	book = FarmBook.new()
	root.add_child(book)
	book.resume_requested.connect(_close_book)
	book.save_requested.connect(_book_save)
	book.load_requested.connect(_book_load)
	book.toast_requested.connect(_notify)
	book.music_toggle_requested.connect(_toggle_music)
	book.quit_requested.connect(_book_quit)
	challenge = WorkChallenge.new()
	root.add_child(challenge)
	challenge.completed.connect(_challenge_completed)
	challenge.cancelled.connect(_challenge_cancelled)
	mine_view = MineView.new()
	root.add_child(mine_view)
	mine_view.returned.connect(_returned_from_mine)
	mine_view.set_toolbelt(toolbelt)
	_make_title(root)

func _make_title(root: Control) -> void:
	title_screen = Control.new()
	title_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_screen)
	_panel(title_screen, Rect2(0, 0, 640, 360), Color(0.07, 0.13, 0.11, 0.70), Color("#365b41"))
	_panel(title_screen, Rect2(126, 63, 388, 235), Color("#263d30"), Color("#e2c17b"))
	var heading := _label(title_screen, Vector2(145, 86), 35, Color("#ffe0a0"), "LittleVillage")
	heading.size.x = 350
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := _label(title_screen, Vector2(145, 132), 14, Color("#c9e6b5"), "숲과 들판, 나만의 작은 마을")
	subtitle.size.x = 350
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in range(3):
		var button := Button.new()
		button.position = Vector2(215, 165 + i * 32)
		button.size = Vector2(210, 27)
		button.text = ["새로 시작", "이어 하기", "종료"][i]
		button.focus_mode = Control.FOCUS_NONE
		if i == 2:
			button.pressed.connect(func(): get_tree().quit())
		else:
			button.pressed.connect(_start_from_title.bind(i == 1))
		title_screen.add_child(button)
	title_notice = _label(title_screen, Vector2(145, 265), 10, Color("#ffc68d"), "개발 체험판 · v0.1.0")
	title_notice.size.x = 350
	title_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_screen.hide()

func _start_from_title(continue_game: bool) -> void:
	if continue_game and not _load_game():
		title_notice.text = "저장된 게임을 불러올 수 없습니다."
		return
	title_screen.hide()
	toolbelt_view.show()
	if not continue_game:
		_open_book(0)

func _returned_from_mine() -> void:
	_notify("광산에서 귀환했습니다 · J: 공방 · K: 저장")
	_update_hud()
	queue_redraw()

func _make_guide(root: Control) -> void:
	guide_panel = Control.new()
	guide_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(guide_panel)
	_panel(guide_panel, Rect2(83, 101, 474, 198), Color("#243c32"), Color("#b0b789"))
	_label(guide_panel, Vector2(100, 109), 16, Color("#f7e7af"), "작은 농장에서 시작하는 마을 생활")
	_label(guide_panel, Vector2(100, 133), 12, Color("#c6e5a3"), "농업: 집 앞 4칸과 서쪽 8칸 · 씨앗 상점에서 품종 선택")
	_label(guide_panel, Vector2(100, 151), 12, Color("#c6e5a3"), "사료 작업대: 당근 1개를 사료로 바꾸기 (E)")
	_label(guide_panel, Vector2(100, 169), 12, Color("#f7e7af"), "축산: 젖소와 동쪽 목장 · 목재로 새 우리 설치")
	_label(guide_panel, Vector2(100, 187), 12, Color("#f7e7af"), "사료 주기 → 기다리기 → 가축 생산품 수집")
	_label(guide_panel, Vector2(100, 205), 12, Color("#bde3b3"), "임업: 묘목 심기 → 성장 → 벌목하여 목재 획득")
	_label(guide_panel, Vector2(100, 223), 12, Color("#f7e7af"), "퇴비통: 분뇨로 퇴비 제작 → 작물 수확량 증가")
	_label(guide_panel, Vector2(100, 241), 12, Color("#c6e5a3"), "도구: 1~0 선택 · R 사용 · Tab 전환 · B 배치")
	_label(guide_panel, Vector2(100, 259), 12, Color("#f7e7af"), "판매소(E)에서 판매 · J 수첩에서 숙련도와 주문 확인")
	_label(guide_panel, Vector2(100, 280), 10, Color("#bde3b3"), "I / Esc 닫기 · J 농장 수첩 · 안내 중 시간 정지")
	guide_panel.hide()

func _panel(parent: Control, bounds: Rect2, color: Color, border: Color) -> void:
	var panel := Panel.new()
	panel.position = bounds.position
	panel.size = bounds.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

func _label(parent: Control, at: Vector2, font_size: int, tint: Color, value: String) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _quantity(value: int) -> String:
	# Keep high stock counts readable in a 640-pixel-wide HUD.
	if value >= 1000000:
		return "%dM" % floori(float(value) / 1000000.0)
	if value >= 10000:
		return "%dK" % floori(float(value) / 1000.0)
	return str(value)

func _stock(id: String) -> String:
	return _quantity(state.item_count(id))

func _update_hud() -> void:
	hud_clock.text = "%s %d일  |  %s  |  %s" % [FarmBook.SEASONS.get(state.season_name(), state.season_name()), state.season_day(), FarmBook.WEATHER.get(state.weather_name(), state.weather_name()), state.time_text()]
	var crop: Dictionary = GameState.CROPS[state.selected_crop]
	hud_stats.text = "코인 %s  파종: %s ×%s  사료 %s  퇴비 %s  묘목 %s  목재 %s" % [_quantity(state.coins), crop.label, _stock(crop.seed), _stock("feed"), _stock("compost"), _stock("sapling"), _stock("wood")]
	hud_materials.text = "우유 %s      달걀 %s      양털 %s      염소젖 %s" % [_stock("milk"), _stock("egg"), _stock("wool"), _stock("goat_milk")]
	hud_livestock.text = "숙련도  농업 Lv.%d   축산 Lv.%d   임업 Lv.%d   탐험 Lv.%d   ·   J 수첩" % [state.progress.level("farm"), state.progress.level("ranch"), state.progress.level("forest"), state.progress.level("explore")]
	var target := _target()
	hud_action.text = _world_hint(target)
	if target == 20:
		hud_action.text = "E: 광산 입장 · 회복 물품: 당근 / 우유 · 전투는 선택"
	elif target == 5:
		hud_action.text = "E: 판매소 · 판매할 품목과 수량 선택"
	elif state.harvest_ready(target):
		hud_action.text += "  |  Space: 숙련 수확 (+1)"
	hud_message.text = message if message_time > 0.0 else "서쪽 밭 8칸 · 씨앗 선택은 J 수첩 / 씨앗 상점 · 작물과 가축을 함께 성장시키세요"

func _world_hint(target: int) -> String:
	if state.plot_index(target) >= 0: return state.action_hint(target)
	if target == 4: return "E: 씨앗 상점 · 씨앗 종류와 수량 선택"
	if target == 19: return "E: 집에서 휴식 · 다음 날 오전 6시"
	if target == 6: return "E: 당근 1개로 사료 %d개 제작" % (2 + state.item_count("separator"))
	if target == 10: return "E: 분뇨 1개로 퇴비 제작" if state.compost_built else "E: 목재 2개로 퇴비통 설치"
	if target == 11: return "축사 강화 완료" if state.barn_upgraded else "E: 목재 2개로 축사 강화"
	if target in [8, 9]:
		match state.tree_states[target - 8]:
			GameState.TreeState.EMPTY: return "E: 묘목 심기"
			GameState.TreeState.GROWING: return "나무 성장 중 · %d초" % ceili(state.tree_timers[target - 8])
			GameState.TreeState.MATURE: return "E: 목재와 묘목 수확"
	if target == 7 or target in range(12, 19):
		var label: String = FarmBook.ANIMALS.get(target, "가축")
		var info: Dictionary = GameState.LIVESTOCK.get(target, {"feed":1,"wood":0})
		if not state.animal_owned(target): return "E: %s 우리 건설 · 목재 %d개" % [label, info.wood]
		match state.animal_state(target):
			GameState.CowState.HUNGRY: return "E: %s 먹이 주기 · 사료 %d개" % [label, info.feed]
			GameState.CowState.PROCESSING: return "%s 휴식 중 · %d초" % [label, ceili(state.animal_timer(target))]
			GameState.CowState.READY: return "E: %s 생산품 수집" % label
	return "서쪽: 경작지 · 북쪽: 광산 · 동쪽: 목장 · J: 수첩"

# Pixel-art primitives
func _r(x: float, y: float, w: float, h: float, tint: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(tint))

func _at(origin: Vector2, x: int, y: int, w: int, h: int, tint: String) -> void:
	_r(origin.x + x, origin.y + y, w, h, tint)

func _draw() -> void:
	_draw_land()
	_draw_mine_gate()
	_draw_cottage()
	_draw_sleep_spot()
	_draw_pond()
	_draw_pasture()
	_draw_barn()
	_draw_forestry()
	_draw_feed_mill()
	_draw_compost_bin()
	_draw_barn_station()
	_draw_ranch()
	for i in range(PLOTS.size()):
		_draw_plot(PLOTS[i], i)
	for i in range(WEST_PLOTS.size()):
		_draw_plot(WEST_PLOTS[i], 4 + i)
	_draw_crate(SEEDS, true)
	_draw_crate(SELL, false)
	# Draw depth-sorted trees and the player for natural canopy occlusion.
	var entities: Array[Dictionary] = []
	for tree in TREES:
		entities.append({"y": tree.y, "position": tree, "player": false})
	entities.append({"y": COW.y, "position": COW, "cow": true, "player": false})
	for i in range(ANIMAL_PLOTS.size()):
		var p: Vector2 = ANIMAL_PLOTS[i]
		entities.append({"y": p.y, "position": p, "animal": 12 + i, "player": false})
	entities.append({"y": player.y, "position": player.round(), "player": true})
	entities.sort_custom(func(a, b): return a["y"] < b["y"])
	for entity in entities:
		if entity["player"]:
			_draw_player(entity["position"])
		elif entity.get("cow", false):
			_draw_cow(entity["position"])
		elif entity.has("animal"):
			_draw_ranch_animal(entity["animal"], entity["position"])
		else:
			_draw_tree(entity["position"])
	_draw_atmosphere()
	_draw_station_labels()
	_draw_ranch_labels()
	var target := _target()
	if target >= 0:
		var location: Vector2 = TARGET_POINTS[target]
		draw_rect(Rect2(location - Vector2(18, 18), Vector2(36, 36)), Color("#fff0ad"), false, 1.0)
		# Readable interaction badge follows the closest station, not the player.
		_station_label(location + Vector2(18, -25), "E", "#ffe29a")

func _draw_sleep_spot() -> void:
	_at(SLEEP, -11, -4, 22, 8, "#a37953")
	_at(SLEEP, -9, -3, 18, 6, "#d9ac6c")
	for x in [-6, 0, 6]:
		_at(SLEEP, x, -2, 2, 4, "#9b794f")

func _draw_atmosphere() -> void:
	var hour := float(state.minute_of_day) / 60.0
	var darkness := clampf((6.0 - hour) / 4.0, 0.0, 1.0) if hour < 6.0 else clampf((hour - 18.0) / 4.0, 0.0, 1.0)
	if darkness > 0.0:
		draw_rect(Rect2(Vector2.ZERO, MAP), Color(0.13, 0.22, 0.42, darkness * 0.25))
	elif hour < 8.0 or hour > 16.0:
		draw_rect(Rect2(Vector2.ZERO, MAP), Color(1.0, 0.69, 0.30, 0.055))
	var weather: String = state.weather_name()
	if weather == "Clear":
		return
	var fall_speed := 98.0 if weather == "Rain" else 19.0
	for i in range(165):
		var y := fposmod(float(i * 107) + ambience_phase * fall_speed, MAP.y)
		var x := fposmod(float(i * 193) + ambience_phase * (70.0 if weather == "Wind" else 13.0), MAP.x)
		var point := Vector2(floorf(x), floorf(y))
		match weather:
			"Rain":
				draw_line(point, point + Vector2(-2, 7), Color(0.69, 0.85, 0.95, 0.54), 1)
			"Snow":
				draw_rect(Rect2(point, Vector2(2, 2)), Color(0.99, 0.99, 1.0, 0.79))
			"Wind":
				draw_line(point, point + Vector2(8, 1), Color(0.98, 0.96, 0.79, 0.26), 1)

func _draw_land() -> void:
	var season: String = state.season_name()
	var ground := "#88ba70"
	var grass := "#71a55d"
	var flower := "#f2e4a4"
	match season:
		"Summer":
			ground = "#91bb63"
			grass = "#709d52"
		"Autumn":
			ground = "#b7ad68"
			grass = "#9c9251"
			flower = "#ebae67"
		"Winter":
			ground = "#d3e2da"
			grass = "#b4cabf"
			flower = "#f7f9df"
	_r(0, 0, MAP.x, MAP.y, ground)
	for y in range(0, int(MAP.y), 16):
		for x in range(0, int(MAP.x), 16):
			var v := (x * 41 + y * 67 + (x * y) / 256) as int
			if posmod(v, 11) < 3:
				_r(x + 2, y + 9, 2, 3, grass)
				_r(x + 5, y + 7, 1, 4, grass)
			if posmod(v, 37) == 0:
				_r(x + 10, y + 3, 2, 2, flower)
	# Paths with dark edging and a light worn center.
	_r(354, 204, 38, 175, "#a9a06a")
	_r(357, 204, 32, 175, "#d9c585")
	_r(0, 374, MAP.x, 48, "#a9a06a")
	_r(0, 378, MAP.x, 40, "#dac78c")
	_r(518, 234, 36, 145, "#a9a06a")
	_r(522, 235, 28, 145, "#dac78c")
	for x in range(12, int(MAP.x), 36):
		_r(x, 389 + (x % 19), 3, 2, "#c5b178")
	# A narrow stone path leads north from the market to the mine.
	for i in range(16):
		var x := 608 + (i % 3) * 3
		var y := 219 + 10 * i
		_r(x, y, 12, 6, "#8e866e")
		_r(x, y, 11, 4, "#c8bd98")
		_r(x + 13, y + 2, 5, 4, "#d4c9aa")
	# East ranch lanes link each gate to the existing road.
	for i in range(ANIMAL_PLOTS.size()):
		var p: Vector2 = ANIMAL_PLOTS[i]
		if i < 4:
			_r(p.x - 15, p.y + 44, 30, 374 - p.y - 44, "#cebb81")
		else:
			_r(p.x - 15, 422, 30, p.y - 43 - 422, "#cebb81")
	# Compact dirt lanes connect the barn, feed mill, compost bin and forest.
	_r(246, 278, 22, 99, "#d4bc78")
	_r(316, 311, 37, 23, "#c5ad73")
	_r(321, 419, 26, 59, "#d4bc78")
	_r(347, 454, 191, 31, "#cbb779")
	# West field connects to the road by a small gravel track.
	_r(137, 420, 20, 24, "#b1a477")
	_r(50, 425, 194, 98, "#688e52")
	_r(53, 428, 188, 92, "#8ca66a")
	for x in range(54, 241, 16):
		_r(x, 425, 3, 3, "#c5b88a")
		_r(x, 520, 3, 3, "#c5b88a")
	# Garden border and natural meadow patches.
	_r(392, 249, 112, 105, "#77a264")
	_r(397, 253, 102, 96, "#6e9757")
	for x in range(36, 930, 52):
		_r(x, 574 + (x % 13), 3, 4, "#f1d685")
		_r(x + 3, 578 + (x % 13), 2, 3, "#608f49")

func _draw_ranch() -> void:
	# A cohesive east pasture district, clearly connected to the original farm.
	_r(944, 213, 465, 144, "#7ea768")
	_r(999, 421, 349, 134, "#7ea768")
	for i in range(ANIMAL_PLOTS.size()):
		var p: Vector2 = ANIMAL_PLOTS[i]
		_draw_ranch_pen(12 + i, p)
	# Direction signs are inside the original camera view and along the east road.
	for p in [Vector2(611, 397), Vector2(902, 397), Vector2(1010, 397)]:
		_at(p, -2, 2, 4, 12, "#71513e")
		_station_label(p + Vector2(0, -10), "목장 →" if p.x < 1000 else "동쪽 목장")

func _draw_ranch_pen(target: int, p: Vector2) -> void:
	var owned: bool = state.animal_owned(target)
	_at(p, -48, -45, 96, 94, "#6e995c")
	_at(p, -44, -41, 88, 86, "#98bc76" if owned else "#91a779")
	for o in [Vector2(-33, -20), Vector2(30, 21), Vector2(-31, 29), Vector2(26, -27)]:
		_at(p + o, 0, 0, 3, 5, "#6f995c")
		_at(p + o, 5, 3, 2, 3, "#82a967")
	if owned:
		for rail in _ranch_rails(p):
			_r(rail.position.x, rail.position.y, rail.size.x, rail.size.y, "#88684a")
			_r(rail.position.x, rail.position.y - 2, rail.size.x, 2, "#c5a66c")
			var length := int(maxf(rail.size.x, rail.size.y))
			for j in range(0, length, 16):
				var post := rail.position + (Vector2(j, 0) if rail.size.x > rail.size.y else Vector2(0, j))
				_at(post, 0, -3, 4, 8, "#9b7952")
				_at(post, 0, -3, 4, 2, "#d3bc8b")
		# Little water trough on the east side.
		_at(p, 25, -21, 13, 9, "#8d6b4a")
		_at(p, 27, -19, 9, 5, "#78b6c4")
		_at(p, 28, -19, 7, 1, "#b8d7d4")
	else:
		# Locked sites are construction footprints, not invisible obstacles.
		for x in range(-44, 45, 8):
			_at(p, x, -43, 5, 2, "#d8c997")
			_at(p, x, 43, 5, 2, "#d8c997")
		for y in range(-40, 41, 8):
			_at(p, -44, y, 2, 5, "#d8c997")
			_at(p, 43, y, 2, 5, "#d8c997")
		_at(p, -34, 23, 19, 6, "#aa8252")
		_at(p, -30, 20, 15, 4, "#c5a36b")
		_at(p, -25, 17, 13, 3, "#886840")

func _draw_ranch_animal(target: int, p: Vector2) -> void:
	_at(p, -17, -2, 34, 6, "#719b61")
	match target:
		12: _draw_chicken(p)
		13: _draw_sheep(p)
		14: _draw_goat(p)
		15: _draw_duck(p)
		16: _draw_angora(p)
		17: _draw_alpaca(p)
		18: _draw_pig(p)
	if not state.animal_owned(target):
		# Muted preview plus lock icon: no animal is active until the pen is built.
		draw_rect(Rect2(p - Vector2(24, 41), Vector2(48, 44)), Color(0.57, 0.66, 0.47, 0.5))
		_at(p, -7, 9, 14, 11, "#4d674e")
		_at(p, -5, 5, 10, 5, "#4d674e")
		_at(p, -3, 6, 6, 4, "#9cb480")
		_at(p, -1, 12, 2, 4, "#ddc782")
		return
	var info: Dictionary = GameState.LIVESTOCK[target]
	var animal_status := state.animal_state(target)
	match animal_status:
		0:
			_at(p, -4, 10, 9, 7, "#e2c77a")
			_at(p, -1, 11, 3, 4, "#806741")
		1:
			_at(p, -13, 10, 26, 4, "#43584a")
			var progress := clampi(roundi(24.0 * (1.0 - state.animal_timer(target) / float(info["seconds"]))), 0, 24)
			_at(p, -12, 11, progress, 2, "#b0d17c")
		2:
			_at(p, -5, 8, 10, 10, "#cce8b2")
			_at(p, -2, 10, 4, 5, "#4f8660")
			_at(p, -1, 15, 2, 2, "#4f8660")

func _draw_chicken(p: Vector2) -> void:
	_at(p, -11, -15, 20, 13, "#e8ddbd")
	_at(p, -8, -17, 16, 15, "#fff3d9")
	_at(p, -14, -17, 6, 8, "#e5d8b4")
	_at(p, 5, -20, 8, 10, "#fff3d9")
	_at(p, 6, -23, 3, 6, "#aa5342")
	_at(p, 10, -22, 3, 5, "#b64f40")
	_at(p, 12, -16, 5, 3, "#e7ad52")
	_at(p, 9, -18, 2, 2, "#524538")
	_at(p, -2, -3, 2, 5, "#c58942")
	_at(p, 4, -3, 2, 5, "#c58942")
	_at(p, -5, -11, 8, 5, "#eadbb9")

func _draw_sheep(p: Vector2) -> void:
	_at(p, -16, -20, 31, 16, "#bcb8a5")
	_at(p, -13, -23, 25, 18, "#eee5cd")
	_at(p, -17, -18, 7, 10, "#e8dfc5")
	_at(p, -8, -25, 14, 8, "#f6ecd6")
	_at(p, 7, -21, 11, 13, "#766b5f")
	_at(p, 4, -22, 5, 4, "#998777")
	_at(p, 16, -22, 5, 4, "#998777")
	_at(p, 14, -18, 2, 2, "#332f2a")
	_at(p, 14, -12, 6, 4, "#9c8773")
	for x in [-13, -5, 6, 13]:
		_at(p, x, -6, 4, 8, "#705d4e")

func _draw_goat(p: Vector2) -> void:
	_at(p, -16, -19, 29, 15, "#c49c70")
	_at(p, -14, -21, 25, 15, "#e1c093")
	_at(p, -18, -21, 5, 7, "#c49c70")
	_at(p, 9, -22, 10, 14, "#d8b789")
	_at(p, 9, -27, 3, 7, "#7d7163")
	_at(p, 16, -28, 3, 7, "#7d7163")
	_at(p, 14, -20, 2, 2, "#51483f")
	_at(p, 17, -13, 5, 4, "#b59773")
	_at(p, 16, -9, 3, 5, "#d3c5ab")
	for x in [-13, -6, 7, 12]:
		_at(p, x, -5, 3, 8, "#7d614d")

func _draw_duck(p: Vector2) -> void:
	_at(p, -15, -13, 27, 11, "#afb4a2")
	_at(p, -12, -15, 22, 12, "#ddd9ba")
	_at(p, -17, -15, 6, 7, "#6f7566")
	_at(p, 7, -22, 12, 11, "#4f8c64")
	_at(p, 10, -24, 8, 6, "#6aa574")
	_at(p, 17, -17, 7, 3, "#e8ad55")
	_at(p, 13, -20, 2, 2, "#3a4437")
	_at(p, 7, -12, 11, 3, "#f4efdc")
	_at(p, -5, -11, 9, 6, "#8a9a8a")
	_at(p, -4, -3, 6, 4, "#d29648")
	_at(p, 4, -3, 6, 4, "#d29648")

func _draw_angora(p: Vector2) -> void:
	_at(p, -14, -12, 28, 13, "#e4d9bf")
	_at(p, -11, -15, 23, 14, "#fff1d8")
	_at(p, -17, -13, 7, 8, "#f5ead3")
	_at(p, 5, -19, 10, 13, "#f7ecd3")
	_at(p, 6, -30, 4, 14, "#eee6ce")
	_at(p, 12, -28, 4, 13, "#eee6ce")
	_at(p, 7, -28, 2, 9, "#cb9a91")
	_at(p, 13, -26, 2, 8, "#cb9a91")
	_at(p, 12, -16, 2, 2, "#6b514e")
	_at(p, 15, -10, 3, 2, "#cf9e98")
	_at(p, -10, 0, 8, 3, "#ddd0b3")
	_at(p, 7, 0, 7, 3, "#ddd0b3")

func _draw_alpaca(p: Vector2) -> void:
	_at(p, -16, -19, 28, 15, "#b68f6d")
	_at(p, -14, -22, 25, 17, "#d8b88e")
	_at(p, -12, -23, 19, 5, "#e7caa1")
	_at(p, 7, -32, 8, 22, "#cba87e")
	_at(p, 7, -34, 12, 9, "#e6c9a2")
	_at(p, 8, -39, 3, 8, "#b08b6a")
	_at(p, 16, -38, 3, 8, "#b08b6a")
	_at(p, 16, -31, 2, 2, "#4c4035")
	_at(p, 17, -27, 5, 3, "#aa8b70")
	_at(p, -18, -19, 5, 6, "#bc9672")
	for x in [-13, -6, 5, 11]:
		_at(p, x, -6, 3, 9, "#79614b")

func _draw_pig(p: Vector2) -> void:
	_at(p, -17, -17, 32, 14, "#c99092")
	_at(p, -14, -20, 28, 15, "#e3aaa5")
	_at(p, -10, -21, 17, 5, "#e9b9b1")
	_at(p, 10, -19, 12, 13, "#eab6af")
	_at(p, 9, -24, 5, 8, "#c78988")
	_at(p, 18, -23, 5, 7, "#c78988")
	_at(p, 15, -16, 2, 2, "#6b4c45")
	_at(p, 18, -12, 8, 6, "#c48a8e")
	_at(p, 20, -10, 2, 2, "#785e5a")
	_at(p, 24, -10, 1, 2, "#785e5a")
	_at(p, -20, -17, 4, 3, "#c58d8a")
	_at(p, -21, -20, 3, 4, "#c58d8a")
	for x in [-13, -5, 6, 12]:
		_at(p, x, -5, 4, 7, "#a87976")

func _draw_ranch_labels() -> void:
	for i in range(ANIMAL_PLOTS.size()):
		var p: Vector2 = ANIMAL_PLOTS[i]
		var target := 12 + i
		var info: Dictionary = GameState.LIVESTOCK[target]
		_station_label(p + Vector2(0, -70), str(FarmBook.ANIMALS.get(target, info["name"])))
		if not state.animal_owned(target):
			_station_label(p + Vector2(0, -54), "목재 %d개" % int(info["wood"]), "#e6c989")
		else:
			var status := state.animal_state(target)
			_station_label(p + Vector2(0, -54), ["배고픔", "생산 중", "수확 가능"][clampi(status, 0, 2)], "#c9ea9d" if status == 2 else "#fff1c0")

func _draw_pasture() -> void:
	_r(193, 306, 138, 75, "#6f9d5c")
	_r(201, 314, 122, 59, "#90bc73")
	for p in [Vector2(212, 324), Vector2(306, 347), Vector2(214, 360)]:
		_at(p, 0, 0, 3, 5, "#639957")
		_at(p, 4, 2, 3, 5, "#75a95e")
	for rail in FENCES:
		_r(rail.position.x, rail.position.y, rail.size.x, rail.size.y, "#88684a")
		_r(rail.position.x, rail.position.y - 2, rail.size.x, 2, "#cfb27b")
		var length: float = maxf(rail.size.x, rail.size.y)
		for i in range(0, int(length), 12):
			var p: Vector2 = rail.position + (Vector2(i, 0) if rail.size.x > rail.size.y else Vector2(0, i))
			_at(p, 0, -3, 4, 9, "#9b7952")
			_at(p, 0, -3, 4, 2, "#d3bc8b")
	# Water trough.
	_r(299, 318, 19, 9, "#8f714b")
	_r(301, 319, 15, 5, "#79b6c4")
	_r(302, 319, 11, 1, "#b3d4d0")

func _draw_barn() -> void:
	var p := BARN.position
	var roof := "#4a7271" if state.barn_upgraded else "#8a4d41"
	var highlight := "#6c9990" if state.barn_upgraded else "#aa6550"
	_at(p, 4, 5, 132, 70, "#67965b")
	_at(p, 0, 15, 132, 53, "#a7644e")
	_at(p, 3, 23, 126, 40, "#d8a77b")
	for x in range(7, 127, 12):
		_at(p, x, 28, 1, 34, "#bd8b63")
	_at(p, -7, -15, 146, 39, roof)
	_at(p, 1, -23, 130, 10, highlight)
	_at(p, -7, 12, 146, 5, highlight)
	for x in range(3, 130, 14):
		_at(p, x, -13, 2, 25, "#634c49")
	_at(p, 48, 33, 36, 35, "#634536")
	_at(p, 51, 36, 30, 31, "#76513d")
	_at(p, 65, 35, 2, 32, "#4f3e31")
	_at(p, 50, 37, 30, 3, "#b68b5d")
	_at(p, 50, 62, 30, 3, "#b68b5d")
	for x in [13, 103]:
		_at(p, x, 37, 16, 16, "#6e624d")
		_at(p, x+2, 39, 12, 12, "#a9c6b5")
		_at(p, x+7, 39, 2, 12, "#766c55")
	_at(p, 8, 64, 116, 4, "#9d7652")

func _draw_feed_mill() -> void:
	var p := FEED
	_at(p, -16, 2, 35, 9, "#72965b")
	_at(p, -14, -23, 28, 28, "#917548")
	_at(p, -11, -21, 22, 23, "#d4ad73")
	_at(p, -17, -27, 34, 7, "#507a81")
	_at(p, -13, -26, 26, 3, "#77a4a3")
	_at(p, -8, -16, 16, 15, "#644d3b")
	_at(p, -6, -14, 12, 11, "#d9bf66")
	_at(p, -8, -10, 17, 2, "#735849")
	_at(p, -2, -16, 2, 14, "#735849")
	_at(p, 10, -1, 4, 7, "#70513b")

func _draw_cow(p: Vector2) -> void:
	_at(p, -19, -3, 38, 6, "#649457")
	_at(p, -17, -19, 29, 16, "#494b43")
	_at(p, -15, -21, 29, 17, "#f7ebce")
	_at(p, -13, -21, 7, 9, "#5d5c52")
	_at(p, 3, -21, 6, 7, "#6d665a")
	_at(p, -17, -5, 5, 8, "#68584a")
	_at(p, -7, -5, 4, 8, "#68584a")
	_at(p, 7, -5, 4, 8, "#68584a")
	_at(p, 12, -5, 4, 8, "#68584a")
	_at(p, -6, -6, 9, 4, "#ce9990")
	_at(p, 11, -20, 12, 13, "#e9d9bb")
	_at(p, 10, -23, 4, 6, "#6d665a")
	_at(p, 20, -22, 4, 6, "#6d665a")
	_at(p, 12, -13, 13, 6, "#ccaaa0")
	_at(p, 15, -18, 2, 2, "#443e37")
	_at(p, 22, -18, 2, 2, "#443e37")
	_at(p, -19, -20, 3, 10, "#696050")
	_at(p, -20, -14, 4, 4, "#5a5143")
	match state.cow_state:
		0:
			_at(p, -4, -32, 8, 7, "#e7c97a")
			_at(p, -1, -31, 2, 4, "#7b633d")
		1:
			_at(p, -9, -30, 18, 4, "#43584a")
			_at(p, -8, -29, clampi(roundi(16.0 * (1.0 - state.cow_timer / GameState.COW_SECONDS)), 0, 16), 2, "#a9cf76")
		2:
			_at(p, -4, -33, 9, 9, "#cbe8d8")
			_at(p, -2, -34, 5, 2, "#e6eddc")
			_at(p, -2, -30, 5, 4, "#ffffff")

func _draw_forestry() -> void:
	_r(397, 434, 143, 65, "#719954")
	_r(402, 439, 133, 55, "#8fa96c")
	for i in range(FOREST_PLOTS.size()):
		var p: Vector2 = FOREST_PLOTS[i]
		_at(p, -23, -18, 46, 36, "#697a4c")
		_at(p, -20, -15, 40, 30, "#a07850")
		_at(p, -18, -13, 36, 26, "#b48e5b")
		_at(p, -13, 5, 6, 2, "#8d6f48")
		_at(p, 7, -6, 8, 2, "#957149")
		match state.tree_states[i]:
			0:
				_at(p, -2, -4, 4, 4, "#72513c")
				_at(p, 4, 1, 4, 3, "#a98b59")
			1:
				_at(p, -2, -17, 4, 18, "#7a523a")
				_at(p, -7, -18, 14, 4, "#4c9254")
				_at(p, -5, -24, 10, 9, "#70b76b")
				_at(p, -1, -28, 4, 8, "#85c678")
				_at(p, -13, -33, 26, 4, "#43584a")
				_at(p, -12, -32, clampi(roundi(24.0 * (1.0 - state.tree_timers[i] / GameState.TREE_SECONDS)), 0, 24), 2, "#b0d17c")
			2:
				_draw_tree(p)
				_at(p, 10, -15, 8, 8, "#c49851")
				_at(p, 12, -17, 4, 3, "#edcc80")

func _draw_compost_bin() -> void:
	var p := COMPOST
	_at(p, -23, -13, 46, 30, "#718d57")
	_at(p, -18, -9, 36, 23, "#9c7952")
	if not state.compost_built:
		_at(p, -17, -9, 34, 2, "#d4b87c")
		_at(p, -17, 11, 34, 2, "#d4b87c")
		_at(p, -17, -9, 2, 23, "#d4b87c")
		_at(p, 15, -9, 2, 23, "#d4b87c")
		_at(p, -7, -1, 16, 4, "#7b573d")
		_at(p, -3, -6, 5, 13, "#a07b52")
		return
	_at(p, -18, -20, 36, 29, "#674f38")
	_at(p, -15, -17, 30, 20, "#a57948")
	_at(p, -12, -15, 24, 13, "#57583b")
	_at(p, -10, -13, 12, 4, "#798444")
	_at(p, 4, -11, 6, 6, "#9d9a52")
	_at(p, -12, -4, 24, 3, "#795838")
	_at(p, -14, 3, 28, 3, "#cfaa6c")

func _draw_barn_station() -> void:
	var p := BARN_STATION
	_at(p, -13, -5, 26, 11, "#a89064")
	_at(p, -12, -12, 24, 13, "#77563c")
	_at(p, -10, -14, 20, 8, "#527f87" if state.barn_upgraded else "#a37a51")
	_at(p, -5, -11, 10, 3, "#d6bd76")
	_at(p, -2, -17, 4, 8, "#c2c9b3")

func _station_label(p: Vector2, text: String, tint: String = "#fff1c0") -> void:
	var font: Font = world_font
	var size := 10
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + 7.0
	var x := roundf(p.x - w * 0.5)
	_r(x, p.y, w, 14, "#304c3c")
	_r(x, p.y, w, 1, "#a7b77f")
	draw_string(font, Vector2(x + 3, p.y + 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(tint))

func _draw_mine_gate() -> void:
	var p := MINE_GATE
	for i in range(5):
		_at(p, -9 - i * 6, -53 + i * 9, 18 + i * 12, 12, "#4b5362")
		_at(p, -7 - i * 6, -53 + i * 9, 13 + i * 9, 4, "#86919a")
	_at(p, -19, -35, 38, 33, "#171d2a")
	for x in [-21, 16]:
		_at(p, x, -35, 6, 34, "#754634")
		_at(p, x, -33, 2, 30, "#bc8051")
		_at(p, x, -20, 6, 4, "#3c3b46")
	_at(p, -25, -39, 51, 7, "#966043")
	_at(p, -24, -39, 49, 2, "#e3ab72")
	for y in [-12,-6,0,6]:
		_at(p, -11, y, 22, 3, "#81513d")
	for x in [-8,6]:
		_at(p,x,-14,2,24,"#aab4b8")
	_at(p, -30, -20, 6, 11, "#50b6b4")
	_at(p, -27, -22, 2, 10, "#c7fff1")
	_at(p, 22, -25, 7, 10, "#5f4230")
	_at(p, 23, -23, 5, 6, "#ffcb66")

func _draw_station_labels() -> void:
	_station_label(Vector2(147, 415), "서쪽 경작지 · 8칸", "#c9ea9d")
	_station_label(Vector2(447, 241), "집 앞 경작지 · 4칸", "#c9ea9d")
	_station_label(Vector2(619, 346), "광산 ↑", "#a1e9ee")
	_station_label(MINE_GATE + Vector2(0, 11), "광산", "#9ceadf")
	_station_label(SLEEP + Vector2(0, 12), "집 / 휴식", "#ffe29a")
	_station_label(SEEDS + Vector2(0, 12), "씨앗 상점", "#c9ea9d")
	_station_label(SELL + Vector2(0, 12), "판매소", "#ffcd8f")
	_station_label(FEED + Vector2(0, 12), "사료 작업대")
	_station_label(COW + Vector2(0, 10), "젖소 · " + ["배고픔", "생산 중", "수확 가능"][clampi(state.cow_state, 0, 2)])
	_station_label(BARN_STATION + Vector2(0, -20), "축사 강화" if not state.barn_upgraded else "강화 축사")
	_station_label(COMPOST + Vector2(0, -38), "퇴비통" if state.compost_built else "퇴비통 설치")
	for i in range(FOREST_PLOTS.size()):
		var p: Vector2 = FOREST_PLOTS[i]
		_station_label(p + Vector2(0, -66), "나무 %d" % (i + 1), "#c9ea9d")

func _draw_cottage() -> void:
	_at(HOUSE.position, -6, 7, 162, 71, "#699557")
	_at(HOUSE.position, 0, 0, 152, 72, "#885840")
	_at(HOUSE.position, 4, 28, 144, 40, "#e0bc89")
	_at(HOUSE.position, 4, 62, 144, 6, "#c08959")
	for x in range(7, 147, 16):
		_at(HOUSE.position, x, 29, 2, 31, "#cda775")
	# Broad tiled roof.
	_at(HOUSE.position, -10, -30, 172, 60, "#733c35")
	_at(HOUSE.position, -7, -27, 166, 52, "#a95a45")
	_at(HOUSE.position, -3, -25, 158, 8, "#c07452")
	for y in range(-16, 25, 9):
		_at(HOUSE.position, -7, y, 166, 2, "#88493d")
		for x in range(2, 150, 14):
			_at(HOUSE.position, x + (y % 4), y + 2, 1, 6, "#92493c")
	# Door and two windows.
	_at(HOUSE.position, 64, 40, 24, 32, "#684736")
	_at(HOUSE.position, 67, 43, 18, 29, "#986a48")
	_at(HOUSE.position, 81, 58, 3, 3, "#f2c36a")
	for x in [20, 111]:
		_at(HOUSE.position, x, 38, 21, 18, "#826b51")
		_at(HOUSE.position, x + 3, 41, 15, 12, "#9ecac5")
		_at(HOUSE.position, x + 10, 41, 2, 12, "#f0d4aa")
		_at(HOUSE.position, x + 3, 47, 15, 2, "#f0d4aa")
	_at(HOUSE.position, 112, -42, 17, 24, "#705245")
	_at(HOUSE.position, 110, -44, 21, 4, "#936b56")
	_at(HOUSE.position, 54, 73, 44, 5, "#b4a17f")

func _draw_pond() -> void:
	var p := POND.position
	_at(p, -4, -4, 192, 134, "#6c9b6e")
	_at(p, 0, 0, 184, 126, "#9ab675")
	_at(p, 6, 6, 172, 114, "#5f9cbc")
	_at(p, 11, 11, 162, 104, "#77b4c8")
	_at(p, 16, 16, 152, 94, "#85c1cd")
	for i in range(12):
		var x := 16 + ((i * 41) % 142)
		var y := 20 + ((i * 19) % 86)
		_at(p, x, y, 11, 2, "#b8d9d1")
		_at(p, x + 4, y + 3, 9, 1, "#69b0cb")
	for o in [Vector2(19, 19), Vector2(146, 89), Vector2(130, 19)]:
		_at(p + o, 0, 2, 13, 7, "#589768")
		_at(p + o, 2, 0, 9, 10, "#589768")
		_at(p + o, 6, 4, 4, 2, "#e8b9aa")
	for x in [10, 25, 158, 172]:
		_at(p, x, 3, 2, 9, "#436f49")
		_at(p, x + 3, 6, 2, 6, "#658b4b")

func _draw_plot(p: Vector2, i: int) -> void:
	_at(p, -20, -20, 40, 40, "#695942")
	_at(p, -18, -18, 36, 36, "#9d7047")
	_at(p, -16, -16, 32, 32, "#b5814d")
	var phase: int = state.crop_states[i]
	if phase == GameState.CropState.WATERED:
		_at(p, -16, -16, 32, 32, "#79604a")
	for y in [-11, -1, 10]:
		_at(p, -15, y, 30, 2, "#946544" if phase != GameState.CropState.WATERED else "#69543f")
		_at(p, -12, y+2, 22, 1, "#c18c59" if phase != GameState.CropState.WATERED else "#8b6d50")
	if state.fertilized[i]:
		for o in [Vector2(-13,-13), Vector2(12,12), Vector2(-13,12)]:
			_at(p + o, 0, 0, 3, 2, "#b8d877")
	if phase == GameState.CropState.EMPTY:
		return
	var id: String = state.crop_ids[i]
	var spec: Dictionary = GameState.CROPS[id]
	if phase == GameState.CropState.PLANTED:
		for o in [Vector2(-7,3), Vector2(7,-3)]:
			_at(p + o, -2, -2, 4, 3, str(spec.color))
		return
	var ratio: float = state.crop_growth_ratio(i)
	var stage := 2 if phase == GameState.CropState.RIPE else (1 if ratio >= 0.5 else 0)
	for o in [Vector2(-8,5), Vector2(8,-3)]:
		_draw_crop_sprite(p + o, id, stage, Color(spec.color))
	if phase == GameState.CropState.WATERED:
		_at(p,-13,-22,26,4,"#43584a")
		_at(p,-12,-21,clampi(roundi(24.0*ratio),0,24),2,"#9cd58c")
	elif phase == GameState.CropState.RIPE:
		_at(p,14,-19,2,6,"#fff4ae")
		_at(p,12,-17,6,2,"#fff4ae")

func _draw_crop_sprite(p: Vector2, id: String, stage: int, tint: Color) -> void:
	var bright := "#" + tint.lightened(0.22).to_html(false)
	var base := "#" + tint.to_html(false)
	var deep := "#" + tint.darkened(0.25).to_html(false)
	_at(p, -5, 3, 10, 3, "#68543f")
	_at(p, -1, -5-stage*2, 2, 10+stage*2, "#477b45")
	_at(p, -5-stage, -4-stage*2, 5+stage, 4, "#72ad5b")
	_at(p, 1, -7-stage*2, 5+stage, 4, "#9dce72")
	if stage == 0: return
	match id:
		"carrot":
			_at(p, -4, -1, 8, 7 if stage == 2 else 4, base)
			_at(p, -2, 5, 4, 4 if stage == 2 else 1, deep)
			_at(p, -3, 0, 2, 4, bright)
		"springbell":
			_at(p, -6,-13 if stage == 2 else -8, 6,5,base)
			_at(p, 2,-11 if stage == 2 else -7,5,4,bright)
			_at(p, -4,-9 if stage == 2 else -4,3,3,deep)
		"honeybean":
			_at(p, -7,-9, 14,8,"#547e48")
			_at(p, -6,-7, 5,4,base)
			_at(p, 2,-10, 5,4,bright)
			if stage == 2: _at(p, 0,-3, 6,5,base)
		"ember_pumpkin":
			var width := 16 if stage == 2 else 10
			var half := floori(width * 0.5)
			_at(p,-half,-3,width,9,deep)
			_at(p,-half+2,-5,width-4,12,base)
			_at(p,-2,-4,4,9,bright)
			_at(p,0,-8,3,4,"#62854a")
		"frostleaf":
			_at(p,-7,-10,7,8,deep)
			_at(p,1,-13,7,10,base)
			if stage == 2:
				_at(p,-4,-15,8,10,bright)
				_at(p,-1,-9,2,8,"#c9f3df")
		"moonroot":
			_at(p,-5,-1,10,7,base)
			_at(p,-3,5,6,4,deep)
			_at(p,-4,0,3,4,bright)
			if stage == 2: _at(p,-1,8,2,3,bright)

func _draw_crate(p: Vector2, is_seed: bool) -> void:
	_at(p, -15, -11, 31, 21, "#795b3a")
	_at(p, -13, -15, 27, 22, "#c18f5a")
	_at(p, -10, -12, 21, 8, "#604e39")
	_at(p, -11, -1, 23, 2, "#9d6c44")
	_at(p, -11, 5, 23, 2, "#9d6c44")
	var tint := "#86b866" if is_seed else "#eb9c50"
	_at(p, -8, -12, 5, 6, tint)
	_at(p, 0, -10, 6, 4, tint)
	_at(p, 6, -12, 3, 6, tint)
	# Icon sign at the top: leaf or carrot.
	_at(p, -8, -27, 16, 12, "#f8e6ac")
	_at(p, -6, -25, 12, 8, tint)
	_at(p, -1, -26, 2, 5, "#477951")

func _draw_tree(p: Vector2) -> void:
	_at(p, -14, -5, 28, 7, "#6f995c")
	_at(p, -5, -17, 10, 19, "#71513e")
	_at(p, -2, -16, 3, 17, "#a4774d")
	var season: String = state.season_name()
	var dark := "#38734a"
	var middle := "#548e54"
	var leaf := "#62a65c"
	var light := "#77b76a"
	if season == "Autumn":
		dark = "#876444"
		middle = "#b28147"
		leaf = "#c5924c"
		light = "#e7b45d"
	_at(p, -24, -37, 48, 20, dark)
	_at(p, -20, -47, 40, 37, dark)
	_at(p, -13, -53, 26, 40, dark)
	_at(p, -21, -40, 42, 20, middle)
	_at(p, -15, -49, 30, 39, leaf)
	_at(p, -8, -48, 16, 14, light)
	_at(p, -19, -27, 11, 6, dark)
	_at(p, 9, -32, 11, 4, light)
	_at(p, -13, -40, 3, 2, light)
	if season == "Winter":
		_at(p, -13, -53, 26, 5, "#e8f0e8")
		_at(p, -17, -42, 14, 4, "#dcebe5")
		_at(p, 5, -37, 17, 4, "#e8f0e8")

func _draw_player(p: Vector2) -> void:
	var step := roundi(sin(walk_phase) * 2.0) if walking else 0
	var side := absf(facing.x) >= absf(facing.y)
	var sign_x := 1 if facing.x >= 0 else -1
	_at(p, -8, -3, 16, 4, "#608d51")
	_at(p, -6, -10 + step, 5, 9, "#334e55")
	_at(p, 1, -10 - step, 5, 9, "#334e55")
	_at(p, -6, -2 + step, 5, 3, "#5e483b")
	_at(p, 1, -2 - step, 5, 3, "#5e483b")
	_at(p, -8, -20, 16, 10, "#d0a74f")
	_at(p, -5, -19, 10, 11, "#3d8192")
	_at(p, -9, -16, 3, 6, "#e8b78a")
	_at(p, 6, -16, 3, 6, "#e8b78a")
	_at(p, -6, -31, 12, 12, "#e9b487")
	_at(p, -7, -32, 14, 6, "#704e39")
	_at(p, -10, -31, 20, 3, "#e1bc61")
	_at(p, -7, -36, 14, 6, "#c99a4f")
	if side:
		_at(p, -7 if sign_x > 0 else 2, -28, 5, 9, "#704e39")
		_at(p, 3 if sign_x > 0 else -5, -25, 2, 2, "#403731")
		_at(p, 5 if sign_x > 0 else -7, -23, 2, 3, "#edc398")
	elif facing.y >= 0.0:
		_at(p, -4, -25, 2, 2, "#403731")
		_at(p, 2, -25, 2, 2, "#403731")
		_at(p, -1, -22, 2, 1, "#a66e54")
	else:
		_at(p, -6, -29, 12, 10, "#704e39")
		_at(p, -4, -22, 8, 4, "#95674b")
	if impact != null and impact.remaining > 0.0:
		var phase := 1.0 - impact.remaining / ImpactFX.DURATION
		var aim := facing.angle()
		var arm := Vector2.from_angle(aim + lerpf(-0.9, 0.8, phase)) * 13.0
		var shoulder := p - Vector2(0, 15)
		draw_line(shoulder, shoulder + arm, Color("#956c46"), 3.0)
		if impact.tool in ["axe", "sickle", "build", "pickaxe"]:
			var perp := arm.normalized().orthogonal() * 4.0
			draw_line(shoulder + arm - perp, shoulder + arm + perp, Color("#e3dfc5"), 3.0)
		elif impact.tool == "water":
			draw_rect(Rect2(shoulder + arm - Vector2(3, 3), Vector2(6, 6)), Color("#73b3c5"))

func _targets_accessible() -> bool:
	# Walk a coarse 8-pixel grid through the actual collision map. Each
	# interaction must be discoverable from a reachable location, not just
	# by teleporting a test player into a target center.
	var found: Array[bool] = []
	found.resize(TARGET_POINTS.size())
	found.fill(false)
	var queue: Array[Vector2] = [START_POSITION]
	var visited: Dictionary = {START_POSITION: true}
	var cursor := 0
	var remaining := TARGET_POINTS.size()
	while cursor < queue.size() and remaining > 0:
		var at: Vector2 = queue[cursor]
		cursor += 1
		var target := _target_at(at)
		if target >= 0 and not found[target]:
			found[target] = true
			remaining -= 1
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var next: Vector2 = at + direction * 8.0
			if not visited.has(next) and not _is_blocked(next):
				visited[next] = true
				queue.append(next)
	return remaining == 0

func _run_self_test() -> void:
	state = GameState.new()
	var ok := true
	ok = ok and _is_blocked(Vector2(700, 300))
	ok = ok and _is_blocked(Vector2(370, 170))
	ok = ok and _is_blocked(Vector2(114, 151))
	ok = ok and _is_blocked(Vector2(0, 350))
	ok = ok and _is_blocked(Vector2(200, 35))
	ok = ok and not _is_blocked(START_POSITION)
	ok = ok and _move_with_collision(Vector2(640, 300), Vector2(10, 0)).x == 640.0
	ok = ok and state.day == 1 and state.minute_of_day == 360
	ok = ok and TARGET_POINTS.size() == 29 and _targets_accessible()
	ok = ok and _is_blocked(BARN.get_center())
	ok = ok and _is_blocked(Vector2(198, 338))
	# All four plots: planting alone must not grow a crop.
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		ok = ok and _target() == i
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.PLANTED
	ok = ok and state.seeds == 0
	state.tick(GameState.GROW_SECONDS * 2)
	ok = ok and state.day == 1 and state.minute_of_day > 360
	for i in range(PLOTS.size()):
		ok = ok and state.crop_states[i] == GameState.CropState.PLANTED
		player = PLOTS[i]
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.WATERED
	state.tick(GameState.GROW_SECONDS - 0.5)
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.WATERED
	ok = ok and state.carrots == 0
	state.tick(0.5)
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		ok = ok and state.crop_states[i] == GameState.CropState.RIPE
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.EMPTY
		_interact() # empty and no seeds: no duplicate harvest or negative inventory
		ok = ok and state.crop_states[i] == GameState.CropState.EMPTY and state.seeds == 0
	ok = ok and state.carrots == 4
	player = SELL
	var market_snapshot: Dictionary = state.snapshot()
	_interact()
	ok = ok and book.visible and state.snapshot() == market_snapshot
	_close_book()
	state.perform_action(5)
	ok = ok and state.coins == 80 and state.carrots == 0
	state.perform_action(5)
	ok = ok and state.coins == 80
	player = SEEDS
	_interact()
	ok = ok and book.visible
	state.buy_seeds("carrot", 1)
	_close_book()
	ok = ok and state.coins == 72 and state.seeds == 1
	state.coins = 0
	state.buy_seeds("carrot", 1)
	ok = ok and state.coins == 0 and state.seeds == 1
	state.perform_action(99)
	ok = ok and state.coins == 0 and state.seeds == 1

	# Real save/load helpers, isolated unique test slot; never touch the normal save.
	player = PLOTS[0]
	_interact()
	_interact()
	state.tick(1.0)
	var saved_day: int = state.day
	var saved_minute: int = state.minute_of_day
	var saved_timer: float = state.crop_timers[0]
	var test_path := "user://integration_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_msec()]
	var save_ok := _save_game(test_path)
	ok = ok and save_ok
	state.tick(5.0)
	state.coins = 31
	player = START_POSITION
	var load_ok := _load_game(test_path)
	ok = ok and load_ok
	ok = ok and player == PLOTS[0] and state.coins == 0 and state.seeds == 0
	ok = ok and state.day == saved_day and state.minute_of_day == saved_minute
	ok = ok and state.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(state.crop_timers[0], saved_timer)
	# A valid save location may become obstructed after a future map edit.
	player = Vector2(700, 300)
	save_ok = _save_game(test_path)
	ok = ok and save_ok
	load_ok = _load_game(test_path)
	ok = ok and load_ok and player == START_POSITION
	# Cross-industry production through actual world interaction locations.
	state = GameState.new()
	player = PLOTS[0]
	_interact()
	_interact()
	state.tick(GameState.GROW_SECONDS)
	_interact()
	ok = ok and state.carrots == 1
	player = FEED
	ok = ok and _target() == 6
	_interact()
	ok = ok and state.carrots == 0 and state.item_count("feed") == 2
	player = COW
	ok = ok and _target() == 7
	_interact()
	ok = ok and state.cow_state == 1 and state.item_count("feed") == 1
	for i in range(FOREST_PLOTS.size()):
		player = FOREST_PLOTS[i]
		ok = ok and _target() == 8 + i
		_interact()
		ok = ok and state.tree_states[i] == 1
	state.tick(GameState.TREE_SECONDS)
	for i in range(FOREST_PLOTS.size()):
		player = FOREST_PLOTS[i]
		ok = ok and state.tree_states[i] == 2
		_interact()
		ok = ok and state.tree_states[i] == 0
	ok = ok and state.item_count("wood") == 4 and state.item_count("sapling") == 2
	player = COW
	ok = ok and state.cow_state == 2
	_interact()
	ok = ok and state.item_count("milk") == 1 and state.item_count("manure") == 1 and state.cow_state == 0
	player = COMPOST
	ok = ok and _target() == 10
	_interact()
	ok = ok and state.compost_built and state.item_count("wood") == 2
	_interact()
	ok = ok and state.item_count("manure") == 0 and state.item_count("compost") == 1
	player = BARN_STATION
	ok = ok and _target() == 11
	_interact()
	ok = ok and state.barn_upgraded and state.item_count("wood") == 0
	player = PLOTS[1]
	_interact()
	var f_event := InputEventKey.new()
	f_event.physical_keycode = KEY_F
	f_event.pressed = true
	_unhandled_key_input(f_event)
	ok = ok and state.fertilized[1] and state.item_count("compost") == 0
	_interact()
	state.tick(GameState.GROW_SECONDS)
	_interact()
	ok = ok and state.carrots == 2 and not state.fertilized[1]
	player = COW
	_interact()
	state.tick(GameState.COW_SECONDS)
	_interact()
	ok = ok and state.item_count("milk") == 3 and state.item_count("manure") == 1
	player = FOREST_PLOTS[0]
	_interact()
	state.tick(GameState.TREE_SECONDS)
	_interact()
	ok = ok and state.item_count("wood") == 2 and state.item_count("sapling") == 2
	player = SELL
	state.perform_action(5)
	ok = ok and state.coins == 128 and state.carrots == 0 and state.item_count("milk") == 0 and state.item_count("wood") == 0
	# Persist the expanded states through scene-level save/load, not just core serialization.
	player = COMPOST
	_interact()
	player = FOREST_PLOTS[1]
	_interact()
	state.tick(1.0)
	saved_timer = state.tree_timers[1]
	save_ok = _save_game(test_path)
	ok = ok and save_ok
	state = GameState.new()
	load_ok = _load_game(test_path)
	ok = ok and load_ok and player == FOREST_PLOTS[1] and state.compost_built and state.barn_upgraded
	ok = ok and state.coins == 128 and state.item_count("compost") == 1 and state.tree_states[1] == 1
	ok = ok and is_equal_approx(state.tree_timers[1], saved_timer)
	# Every new species is exercised through its actual map station. A full
	# forestry cycle funds the pens; farm carrots fund feed, not test cheats.
	state = GameState.new()
	ok = ok and state.animal_owned(12)
	player = ANIMAL_PLOTS[1]
	_interact()
	ok = ok and not state.animal_owned(13)
	for cycle in range(4):
		for i in range(FOREST_PLOTS.size()):
			player = FOREST_PLOTS[i]
			_interact()
		state.tick(GameState.TREE_SECONDS)
		for i in range(FOREST_PLOTS.size()):
			player = FOREST_PLOTS[i]
			_interact()
	ok = ok and state.item_count("wood") == 16
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		_interact()
		_interact()
	state.tick(GameState.GROW_SECONDS)
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		_interact()
	player = SEEDS
	_interact()
	ok = ok and book.visible
	state.buy_seeds("carrot", 1)
	_close_book()
	player = PLOTS[0]
	_interact()
	_interact()
	state.tick(GameState.GROW_SECONDS)
	_interact()
	ok = ok and state.carrots == 5 and state.coins == 8
	player = FEED
	for i in range(5):
		_interact()
	ok = ok and state.item_count("feed") == 10 and state.carrots == 0
	for i in range(ANIMAL_PLOTS.size()):
		player = ANIMAL_PLOTS[i]
		var id := i + 12
		ok = ok and _target() == id
		if not state.animal_owned(id):
			_interact()
		ok = ok and state.animal_owned(id)
		_interact()
		ok = ok and state.animal_state(id) == GameState.CowState.PROCESSING
	ok = ok and state.item_count("wood") == 0 and state.item_count("feed") == 1
	ok = ok and _targets_accessible() # New fences have been constructed.
	for p in ANIMAL_PLOTS:
		ok = ok and _is_blocked(p + Vector2(-44, 0))
	state.tick(2.0)
	var pig_timer: float = state.animal_timer(18)
	save_ok = _save_game(test_path)
	ok = ok and save_ok
	state = GameState.new()
	load_ok = _load_game(test_path)
	ok = ok and load_ok and player == ANIMAL_PLOTS[6]
	for id in range(12, 19):
		ok = ok and state.animal_owned(id) and state.animal_state(id) == GameState.CowState.PROCESSING
	ok = ok and is_equal_approx(state.animal_timer(18), pig_timer)
	state.tick(14.0)
	for i in range(ANIMAL_PLOTS.size()):
		player = ANIMAL_PLOTS[i]
		var id := 12 + i
		ok = ok and state.animal_state(id) == GameState.CowState.READY
		_interact()
		var info: Dictionary = GameState.LIVESTOCK[id]
		ok = ok and state.item_count(info["product"]) == int(info["yield"])
	ok = ok and state.item_count("manure") == 8
	player = SELL
	state.perform_action(5)
	ok = ok and state.coins == 192
	for id in range(12, 19):
		ok = ok and state.item_count(GameState.LIVESTOCK[id]["product"]) == 0
	# Upgrade applies to the new chicken as well as the original cow.
	player = FOREST_PLOTS[0]
	_interact()
	state.tick(GameState.TREE_SECONDS)
	_interact()
	player = BARN_STATION
	_interact()
	ok = ok and state.barn_upgraded
	player = ANIMAL_PLOTS[0]
	_interact()
	state.tick(float(GameState.LIVESTOCK[12]["seconds"]))
	_interact()
	ok = ok and state.item_count("egg") == 3 and state.item_count("feed") == 0
	player = SELL
	state.perform_action(5)
	ok = ok and state.coins == 213
	var i_event := InputEventKey.new()
	i_event.physical_keycode = KEY_I
	i_event.pressed = true
	_unhandled_key_input(i_event)
	ok = ok and guide_panel.visible
	_unhandled_key_input(i_event)
	ok = ok and not guide_panel.visible
	# Sleep station and farm book modal operate through actual presentation input.
	state = GameState.new()
	player = PLOTS[0]
	_interact()
	player = SLEEP
	ok = ok and _target() == 19 and not _is_blocked(SLEEP)
	_interact()
	ok = ok and state.day == 2 and state.minute_of_day == 360 and state.weather_name() == "Rain"
	ok = ok and state.crop_states[0] == GameState.CropState.WATERED
	var j_event := InputEventKey.new()
	j_event.physical_keycode = KEY_J
	j_event.pressed = true
	_input(j_event)
	ok = ok and book.visible
	var before_book: Dictionary = state.snapshot()
	var before_position := player
	_physics_process(1.0)
	var e_event := InputEventKey.new()
	e_event.physical_keycode = KEY_E
	e_event.pressed = true
	_unhandled_key_input(e_event)
	ok = ok and state.snapshot() == before_book and player == before_position
	# Exercise the same save/load handlers with a private test path, never the real save.
	_book_save(test_path)
	player = START_POSITION
	state.sleep_until_morning()
	_book_load(test_path)
	ok = ok and book.visible and state.snapshot() == before_book and player == before_position
	book.toast_requested.emit("Book notice test")
	ok = ok and message == "Book notice test"
	book.resume_requested.emit()
	ok = ok and not book.visible
	var esc_event := InputEventKey.new()
	esc_event.physical_keycode = KEY_ESCAPE
	esc_event.pressed = true
	_input(esc_event)
	ok = ok and book.visible
	_input(esc_event)
	ok = ok and not book.visible
	# Optional challenge consumes only a ready target; pause and cancel are lossless.
	state = GameState.new()
	var space_event := InputEventKey.new()
	space_event.physical_keycode = KEY_SPACE
	space_event.pressed = true
	player = PLOTS[0]
	_unhandled_key_input(space_event)
	ok = ok and not challenge.visible and challenge_target == -1
	_interact()
	_interact()
	state.tick(GameState.GROW_SECONDS)
	_unhandled_key_input(space_event)
	ok = ok and challenge.visible and challenge_target == 0
	var before_skill: Dictionary = state.snapshot()
	_physics_process(2.0)
	_unhandled_key_input(e_event)
	_input(j_event)
	ok = ok and not book.visible and state.snapshot() == before_skill and player == PLOTS[0]
	challenge.close_challenge()
	challenge.cancelled.emit()
	ok = ok and challenge_target == -1 and state.snapshot() == before_skill
	_unhandled_key_input(space_event)
	ok = ok and challenge.visible
	challenge.close_challenge()
	challenge.completed.emit(true)
	ok = ok and challenge_target == -1 and state.carrots == 2 and not state.harvest_ready(0)
	challenge.completed.emit(true)
	ok = ok and state.carrots == 2
	# E stays the standard harvest path, and a failed skill grants base yield.
	player = PLOTS[1]
	_interact()
	_interact()
	state.tick(GameState.GROW_SECONDS)
	_unhandled_key_input(space_event)
	challenge.close_challenge()
	challenge.completed.emit(false)
	ok = ok and state.carrots == 3
	player = FOREST_PLOTS[0]
	_interact()
	state.tick(GameState.TREE_SECONDS)
	_unhandled_key_input(space_event)
	ok = ok and challenge.visible and challenge_target == 8
	challenge.close_challenge()
	challenge.completed.emit(true)
	ok = ok and state.item_count("wood") == 3
	player = FEED
	_interact()
	player = COW
	_interact()
	state.tick(GameState.COW_SECONDS)
	_unhandled_key_input(space_event)
	ok = ok and challenge.visible and challenge_target == 7
	challenge.close_challenge()
	challenge.completed.emit(true)
	ok = ok and state.item_count("milk") == 2 and state.item_count("manure") == 1
	player = SELL
	_unhandled_key_input(e_event)
	ok = ok and book.visible and state.item_count("milk") == 2 and state.item_count("wood") == 3
	_close_book()
	# Verify the longest legitimate stock-display counts fit at 640x360.
	state = GameState.new()
	state.coins = GameState.MAX_COINS
	for id in ["carrot_seed", "carrot", "feed", "manure", "compost", "sapling", "wood", "milk", "egg", "wool", "goat_milk", "duck_egg", "angora_wool", "alpaca_fiber", "truffle"]:
		state.add_item(id, GameState.MAX_ITEM_COUNT - 1 - state.item_count(id))
	_update_hud()
	for label in [hud_stats, hud_materials, hud_livestock, hud_tip]:
		var font: Font = label.get_theme_font("font")
		var text_width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		ok = ok and text_width <= 594.0
	for suffix in ["", ".tmp", ".bak", ".rollback"]:
		var cleanup_path: String = test_path + suffix
		if FileAccess.file_exists(cleanup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(cleanup_path))
	if ok:
		print("LittleVillage integration self-test PASS: movement/collision, four plots, harvest/trade guards, clock progression, all 29 stations reachable, linked agriculture/livestock/forestry, fertilize and barn upgrades, expanded save/load roundtrip, seven new livestock stations and products, all owned-pen paths, ranch upgrade, guide toggle, cottage sleep, book input pause, save/load handlers and signals, optional skill harvest pause/cancel/success/failure for crops, animal and tree, market open without auto sale, maximum stock HUD width.")
		get_tree().quit(0)
	else:
		push_error("LittleVillage integration self-test FAILED.")
		get_tree().quit(1)
