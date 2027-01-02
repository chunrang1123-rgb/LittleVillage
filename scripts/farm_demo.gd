extends Node2D
## Farm presentation and input. Authoritative single-player simulation lives in GameState.
## Country homes and ranches grow outwards around fixed entrances.
## Pixel primitives remain a complete fallback when a sheet is absent.

const SeasonalScenery = preload("res://scripts/seasonal_scenery.gd")
var seasonal_scenery := SeasonalScenery.new()
var snow_trail := preload("res://scripts/boot_trail.gd").new()
const SeasonalLight = preload("res://scripts/seasonal_light.gd")
const Toolbelt = preload("res://scripts/toolbelt.gd")
const ToolbeltView = preload("res://scripts/toolbelt_view.gd")
const ImpactFX = preload("res://scripts/impact_fx.gd")
const MineView = preload("res://scripts/mine_view.gd")
const MINE_GATE := Vector2(772, 194)
var mine_view: Control
const FriendArt=preload("res://scripts/companion_art.gd")
const GuardianView = preload("res://scripts/guardian_view.gd")
const GuardianArt = preload("res://scripts/guardian_art.gd")
const RuralActor = preload("res://scripts/rural_actor.gd")
const MinhwaArt = preload("res://scripts/minhwa_art.gd")
const MINHWA_CROP_IDS := ["potato","corn","buckwheat","carrot","springbell","honeybean","ember_pumpkin","frostleaf","moonroot","tomato","cucumber","pepper","lettuce","zucchini"]
const MINHWA_RANCH_ICONS := {7:0,12:1,13:2,14:3,15:4,16:5,17:6,18:7,32:8,33:9}
const RegionMap = preload("res://scripts/region_map.gd")
const CreekAngling = preload("res://scripts/creek_angling.gd")
const EXITS := {"village":Vector2(1428,398),"creek":Vector2(740,620),"backmountain":Vector2(900,50),"westfield":Vector2(32,398),"meadow":Vector2(32,607)}
const EXIT_NAMES := {"village":"동 · 마을 → 해안","creek":"남 · 계곡 → 호수","backmountain":"북 · 뒷산 → 산맥","westfield":"서 · 일터 → 평야","meadow":"남서 · 물빛 들녘"}
var guardians_view: Control
var regions: Control
const FamilyYard=preload("res://scripts/family_yard.gd")
var hearts:=preload("res://scripts/heart_book.gd").new()
var fish_album:=preload("res://scripts/fish_album.gd").new()
var rumor_view:=preload("res://scripts/rumor_view.gd").new()
var winter:=preload("res://scripts/winter_view.gd").new()
var heirloom_view:=preload("res://scripts/heirloom_view.gd").new()
var paddy_view:=preload("res://scripts/paddy_view.gd").new()
var angling: Control
const RanchHousingView = preload("res://scripts/ranch_housing_view.gd")
var ranch_view: Control
const RanchVisit = preload("res://scripts/ranch_visit.gd")
const HomesteadYear = preload("res://scripts/homestead_year.gd")
var ranch_visit: RanchVisit
const HomeView = preload("res://scripts/home_view.gd")
const Porch = preload("res://scripts/porch.gd")
var home_view: HomeView
var porch: Porch
const SeasonOuting = preload("res://scripts/season_outing.gd")
var outing: SeasonOuting
const Pack = preload("res://scripts/pack_view.gd")
const Stall = preload("res://scripts/market_stall.gd")
const WorkTools = preload("res://scripts/work_tools.gd")
var pack: Pack
var stall: Stall
const SkillsView=preload("res://scripts/skills_view.gd")
var skills_view: SkillsView
var new_farm_orientation := false
var regional_mine := false
var angling_region := false
var hud_pet: Label
const Courtyard = preload("res://scripts/courtyard.gd")
const MAP := Vector2(1460, 640)
const WALK_SPEED := 86.0
const RUN_SPEED := 144.0
const REACH := 36.0
const GameState = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const FarmBook = preload("res://scripts/farm_book.gd")
const WorkChallenge = preload("res://scripts/work_challenge.gd")
const START_POSITION := Vector2(372, 242)
const PLOTS := [Vector2(458, 247), Vector2(506, 247), Vector2(458, 295), Vector2(506, 295)]
# Original four plots keep their legacy IDs; the west field uses targets 21–28.
const WEST_PLOTS := [Vector2(75,450), Vector2(123,450), Vector2(171,450), Vector2(219,450), Vector2(75,498), Vector2(123,498), Vector2(171,498), Vector2(219,498)]
const FORAGE_POINTS := [Vector2(-222,66), Vector2(-215,153), Vector2(802,100)]
const SELL := Vector2(671, 487)
const SEEDS := Vector2(591, 487)
const FEED := Vector2(752, 500)
const COW := Vector2(866, 564)
const FOREST_PLOTS := [Vector2(425, 466), Vector2(510, 466)]
const COMPOST := Vector2(-92, 25)
const BARN_STATION := Vector2(856, 512)
const SLEEP := Vector2(372, 165)
# Five shared ranch properties. Legacy animal targets retain their IDs but
# resolve to one entrance per building rather than a separate animal pen.
const RANCH_TARGETS := [12,13,14,15,16,17,18,32,33]
const HOUSE_TARGETS := {"cow":7,"coop":12,"grazing":13,"rabbit":16,"pig":18}
const RANCH_ENTRANCES := {"cow":COW,"coop":Vector2(1020,292),"grazing":Vector2(1260,292),"rabbit":Vector2(1057,491),"pig":Vector2(1287,491)}
const RANCH_ART := {"coop":0,"grazing":1,"rabbit":2,"pig":3}
const RANCH_COLORS := {"coop":"#a05b49","grazing":"#596e68","rabbit":"#be9a65","pig":"#6b8460"}
# Four directional guardian stones: a first playable lore layer, no rewards.
const GUARDIAN_POINTS := [Vector2(1400,350), Vector2(-218,245), Vector2(740,580), Vector2(515,-115)]
const GUARDIAN_NAMES := ["동쪽 청룡", "서쪽 백호", "남쪽 주작", "북쪽 현무"]
const GUARDIAN_LORE := ["청룡의 돌 · 산골에 물길을 열고 새싹을 깨운다는 이야기가 전해진다.", "백호의 돌 · 숲을 아끼고 산짐승과 더불어 살라는 뜻을 새겼다.", "주작의 돌 · 따뜻한 불빛 아래 이웃과 수확의 기쁨을 나누었다.", "현무의 돌 · 겨울에도 땅과 샘을 지키며 기다림을 가르친다."]
const GUARDIAN_COLORS := ["#417f78", "#eee3ce", "#b85746", "#454d5e"]
const TARGET_POINTS := [PLOTS[0], PLOTS[1], PLOTS[2], PLOTS[3], SEEDS, SELL, FEED, COW, FOREST_PLOTS[0], FOREST_PLOTS[1], COMPOST, BARN_STATION, RANCH_ENTRANCES.coop, RANCH_ENTRANCES.grazing, RANCH_ENTRANCES.grazing, RANCH_ENTRANCES.coop, RANCH_ENTRANCES.rabbit, RANCH_ENTRANCES.grazing, RANCH_ENTRANCES.pig, SLEEP, MINE_GATE, WEST_PLOTS[0], WEST_PLOTS[1], WEST_PLOTS[2], WEST_PLOTS[3], WEST_PLOTS[4], WEST_PLOTS[5], WEST_PLOTS[6], WEST_PLOTS[7], FORAGE_POINTS[0], FORAGE_POINTS[1], FORAGE_POINTS[2], RANCH_ENTRANCES.coop, RANCH_ENTRANCES.coop, GUARDIAN_POINTS[0], GUARDIAN_POINTS[1], GUARDIAN_POINTS[2], GUARDIAN_POINTS[3], Vector2(742, 398)]
const HOUSE := Rect2(296, 74, 152, 72)
const BARN := Rect2(790, 428, 132, 68)
# Fence rails leave 48-pixel gates at north and south.
const FENCES := [
	Rect2(796,527,40,5), Rect2(884,527,44,5), Rect2(796,591,40,5),
	Rect2(884,591,44,5), Rect2(796,527,5,69), Rect2(923,527,5,69)
]
const POND := Rect2(650, 250, 184, 126)
const FISHING_SPOT := Vector2(742, 398)
const TREES := [Vector2(114, 156), Vector2(103, 272), Vector2(101, 342), Vector2(206, 74), Vector2(603, 92), Vector2(745, 142), Vector2(866, 190), Vector2(966, 170), Vector2(713, 562), Vector2(260, 555), Vector2(306, 530), Vector2(527, 532)]
const RestTimer = preload("res://scripts/rest_timer.gd")
var state := GameState.new()
var field_view:=preload("res://scripts/field_view.gd").new()
var toolbelt := Toolbelt.new()
var toolbelt_view: Control
var impact: ImpactFX
const DawnMenu = preload("res://scripts/dawn_menu.gd")
const NightSave = preload("res://scripts/night_save.gd")
const StreamChallenge = preload("res://scripts/stream_challenge.gd")
const FarmAtlas = preload("res://scripts/farm_atlas.gd")
# Separate story, including backups. Never load a late visit from the ordinary menu.
var summer_manual:="user://solnae_visit_v1.json"
var summer_night:="user://solnae_visit_night_v1.json"
var visiting:=false
var night_path := NightSave.DEFAULT_PATH
var manual_path := SaveStore.DEFAULT_PATH
var stream_challenge: Control
var fishing_pending := false
const SeasonalCall = preload("res://scripts/seasonal_call.gd")
var phone: Control
var atlas: Control
var pin := Vector2.ZERO
var pin_name := ""
var title_screen: Control
var title_notice: Label
var zoom_target := 0.74
var move_velocity := Vector2.ZERO
var player := START_POSITION
var pet_at := START_POSITION
var facing := Vector2.DOWN
var walking := false
var walk_phase := 0.0
var obstacles: Array[Rect2] = []
var camera: Camera2D
var world_font := SystemFont.new()
var hud_stats: Label
var hud_route: Label
var hud_vital_bars: Array[ProgressBar] = []
var hud_vital_labels: Array[Label] = []
var country_album=preload("res://scripts/country_album.gd").new()
var site_editor=preload("res://scripts/site_editor.gd").new()
var farm_camera=preload("res://scripts/farm_camera.gd").new()
var pc_options=preload("res://scripts/pc_options.gd").new()
const YardArt=preload("res://scripts/farmyard_art.gd")
var yard_view=preload("res://scripts/yard_view.gd").new()
var dure_view=preload("res://scripts/dure_view.gd").new()
var wardrobe_view=preload("res://scripts/wardrobe_view.gd").new()
var garden_view=preload("res://scripts/garden_view.gd").new()
var improvement_view: Control
var household_view: Control
var bills_view: Control
var garden_task:Control
var garden_work:Dictionary={}
var price_board: Control
var guide_panel: Control
var book: Control
var challenge: Control
var challenge_target := -1
var challenge_animal:=Vector2i(-1,-1)
var ambience_phase := 0.0
var music: AudioStreamPlayer
var music_enabled := true
var gentle := false
var unfocused := false
var options_path := "user://littlevillage_preferences_v1.cfg"
var option_delay := 0.0
var hud_clock: Label
var hud_action: Label
var hud_tip: Label
var hud_message: Label
var hud_hint_panel: Panel
var message := "작은 마을에 오신 것을 환영합니다. J로 농장 수첩을 열 수 있어요."
var message_time := 4.0
var _measured_message := ""
var meal_check_timer := 0.0

func _ready() -> void:
	# Leave room for the Windows taskbar and title bar on smaller displays.
	if OS.get_name() == "Windows" and DisplayServer.get_name() != "headless" and not OS.has_feature("movie"):
		var window := get_window()
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		var unit := mini((usable.size.x-20)/16,(usable.size.y-60)/9)
		if window.mode == Window.MODE_WINDOWED and unit >= 40 and unit < 120 and window.size == Vector2i(1920,1080):
			window.size = Vector2i(16,9)*unit
			window.position = usable.position+(usable.size-window.size)/2
	world_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	world_font.allow_system_fallback = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Feet-based collision, independent of the taller visual sprites.
	Courtyard.add_solids(obstacles)
	obstacles.append(POND)
	for fence in FENCES:
		obstacles.append(fence)
	for tree in TREES:
		obstacles.append(Rect2(tree - Vector2(9, 10), Vector2(18, 16)))
	camera = Camera2D.new()
	camera.position = player
	camera.limit_left = -265
	camera.limit_top = -272
	camera.limit_right = int(MAP.x)
	camera.limit_bottom = int(MAP.y) + 138
	add_child(camera)
	camera.make_current()
	impact = ImpactFX.new()
	add_child(impact)
	if DisplayServer.get_name() != "headless":
		toolbelt.load_layout()
	_make_hud()
	_setup_music()
	_read_preferences()
	pc_options.apply_preferences()
	regions.listen(music_enabled and not unfocused)
	_update_hud()
	# First-time orientation is modal only in a real interactive window.
	if DisplayServer.get_name() != "headless" and not "--self-test" in OS.get_cmdline_user_args():
		_present_title()
	if "--self-test" in OS.get_cmdline_user_args():
		_run_self_test.call_deferred()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		unfocused = true
		if regions!=null: regions.listen(false)
		if porch != null and porch.visible: porch.set_listening(false)
		if outing != null and outing.visible: outing.set_listening(false)
		move_velocity = Vector2.ZERO
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		unfocused = false
		if regions!=null: regions.listen(music_enabled)
		if porch != null and porch.visible: porch.set_listening(music_enabled)
		if outing != null and outing.visible: outing.set_listening(music_enabled)

func _physics_process(delta: float) -> void:
	if unfocused or farm_camera.active or site_editor.active or dure_view.visible or yard_view.visible or wardrobe_view.visible:
		return
	if option_delay > 0.0:
		option_delay = maxf(0.0, option_delay-delta)
		if option_delay == 0.0:
			_save_preferences()
	if fish_album.visible or rumor_view.visible or paddy_view.visible or winter.visible or heirloom_view.visible or hearts.visible or pack.visible or stall.visible or skills_view.visible or regions.browsing(): return
	if outing.visible:
		if not outing.preview: _advance_clock(delta)
		if outing.visible: outing.advance(delta)
		return
	if home_view.visible and home_view._rooms.exploring():
		toolbelt_view.hide()
		_advance_clock(delta)
		if home_view.visible:home_view._rooms.advance(delta)
		return
	if porch.visible:
		_advance_clock(delta)
		if porch.visible: porch.advance(delta)
		return
	if ranch_visit.visible:
		toolbelt_view.hide()
		_advance_clock(delta)
		if ranch_visit.visible: ranch_visit.advance(delta)
		return
	if guardians_view.visible or angling.visible:
		return
	if regions.visible:
		toolbelt_view.hide()
		_advance_clock(delta)
		return
	# Active cave exploration/battles share the same lifestyle clock.
	if mine_view.visible:
		_advance_clock(delta)
		_update_hud()
		queue_redraw()
		return
	if _modal_open():
		walking = false
		move_velocity = Vector2.ZERO
		impact.advance(delta)
		camera.offset = Vector2.ZERO
		toolbelt_view.visible = toolbelt_view.editor_open and not (guide_panel.visible or book.visible or challenge.visible or mine_view.visible or title_screen.visible or atlas.visible or stream_challenge.visible or phone.visible or guardians_view.visible or regions.visible or angling.visible or ranch_view.visible or ranch_visit.visible or home_view.visible or porch.visible or outing.visible or pack.visible or stall.visible or skills_view.visible)
		return
	toolbelt_view.show()
	var direction := Vector2(
		int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	if direction.length_squared() > 0.0:
		direction = direction.normalized()
		facing = direction
	var speed: float = state.rider.speed(Input.is_physical_key_pressed(KEY_SHIFT))
	speed*=state.yard.speed(player)
	if not state.rider.mounted:speed*=state.wardrobe.speed(state.weather_name())
	move_velocity = move_velocity.move_toward(direction * speed, delta * 1150.0)
	var next := _move_with_collision(player, move_velocity * delta)
	walking = next.distance_squared_to(player) > 0.001
	if walking:
		walk_phase += delta * state.rider.animation_rate(Input.is_physical_key_pressed(KEY_SHIFT))
	else:
		walk_phase = 0.0
	snow_trail.advance(state.day,state.season_name()=="Winter",player,next,state.rider.mounted,delta)
	player = next
	if state.frontier:
		state.companion.home(delta,_is_blocked)
		pet_at=state.companion.follow(pet_at,player,"farm",speed,delta,_is_blocked)
	else:
		var follow := player - facing * 25.0 + facing.orthogonal() * 8.0
		if pet_at.distance_to(follow) > 90.0: pet_at = follow
		pet_at = pet_at.move_toward(follow, delta * 170.0)
	_advance_clock(delta * pc_options.farm_speed)
	ambience_phase = fmod(ambience_phase + delta, 3600.0)
	message_time = maxf(0.0, message_time - delta)
	meal_check_timer += delta
	if meal_check_timer >= 3.0:
		meal_check_timer = 0.0
		if message_time == 0.0 and state.minute_of_day >= 420 and state.minute_of_day < 1200:
			var suggested: String = state.meal_recommendation()
			if not suggested.is_empty():
				_notify("마을 소식 · 오늘 %s 어때요?  [J → 요리 수첩]" % GameState.Kitchen.RECIPES[suggested].label)
				message_time = 12.0
	impact.advance(delta)
	camera.offset = Vector2.ZERO if gentle else impact.shake()
	camera.zoom = Vector2.ONE * zoom_target if gentle else camera.zoom.lerp(Vector2.ONE * zoom_target, minf(1.0, delta * 12.0))
	camera.position = _camera_focus(player,camera.zoom.x)
	_update_hud()
	queue_redraw()

func _camera_focus(at:Vector2,lens:float)->Vector2:
	# At the widest setting, pan from the yard rather than cropping its
	# western corners when the player stands on the walk in front of the house.
	if not state.frontier or lens>=0.74:return at
	var center:=Courtyard.BASE_YARD.get_center()+Vector2(0,25)
	var distance:=(at-center).abs()
	var weight:=(1.0-smoothstep(0.62,0.74,lens))*(1.0-smoothstep(155,500,distance.x))*(1.0-smoothstep(70,250,distance.y))
	return at.lerp(center,weight)

func _advance_clock(delta: float) -> void:
	var serial: int = state.auto_sleep_serial
	state.tick(delta)
	if state.auto_sleep_serial != serial:
		_return_home_after_sleep()

func _return_home_after_sleep() -> void:
	if home_view.visible:home_view.close_view()
	field_view.close()
	outing.leave()
	porch.leave()
	ranch_visit.leave()
	regional_mine = false
	regions.close_region()
	angling.close_cast()
	state.rider.dismount()
	if mine_view.visible:
		mine_view.force_exit()
	player = _ranch_marker(19)
	pet_at = player
	move_velocity = Vector2.ZERO
	walking = false
	camera.position = player.round()
	camera.reset_smoothing()
	_notify("몸살 기운이 있어요. 동쪽 마을의 솔내병원에서 진료받거나 하루 쉬세요." if state.civic.sick else "새벽 2시 · 자동 취침 후 집에서 오전 6시에 일어났습니다.")
	_save_morning()
	queue_redraw()

func _take_rest() -> void:
	var serial: int = state.auto_sleep_serial
	var place:="bench" if _by_bench() else ("home" if _target()==19 else "outside")
	if place=="bench" and state.yard.flower_seat(player):place="flowers"
	var result:String=RestTimer.take(state,place)
	if state.auto_sleep_serial != serial:
		_return_home_after_sleep()
	else:
		_notify(result)

func _modal_open() -> bool:
	return dure_view.visible or yard_view.visible or wardrobe_view.visible or garden_task.visible or bills_view.visible or site_editor.active or farm_camera.active or country_album.visible or pc_options.visible or garden_view.visible or improvement_view.visible or household_view.visible or price_board.visible or fish_album.visible or rumor_view.visible or paddy_view.visible or winter.visible or heirloom_view.visible or hearts.visible or guide_panel.visible or book.visible or challenge.visible or mine_view.visible or title_screen.visible or atlas.visible or stream_challenge.visible or phone.visible or toolbelt_view.editor_open or guardians_view.visible or regions.visible or angling.visible or ranch_view.visible or ranch_visit.visible or home_view.visible or porch.visible or outing.visible or pack.visible or stall.visible or skills_view.visible

func dure_at_square()->bool:
	return regions.visible and regions.id=="village" and regions._farm==state and regions.at_dure()

func _dure_changed()->void:
	if dure_view.visible:return
	if regions.visible:
		regions.suspended=false
		regions.queue_redraw()
	_update_hud()
	queue_redraw()

func _wardrobe_changed()->void:
	if wardrobe_view.visible:return
	if regions.visible:
		regions.suspended=false
		regions.queue_redraw()
	_update_hud()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if dure_view.visible:
		get_viewport().set_input_as_handled()
		dure_view.handle(event)
		return
	if wardrobe_view.visible:
		get_viewport().set_input_as_handled()
		wardrobe_view.handle(event)
		return
	if yard_view.visible:
		get_viewport().set_input_as_handled()
		yard_view.handle(event)
		return
	if hearts.visible or fish_album.visible or rumor_view.visible or paddy_view.visible or winter.visible or heirloom_view.visible: return
	if toolbelt_view == null or title_screen == null or mine_view == null or mine_view.visible:
		return
	if title_screen.visible or stream_challenge.visible or atlas.visible or phone.visible or guardians_view.visible or regions.visible or angling.visible or ranch_view.visible or ranch_visit.visible or home_view.visible or porch.visible or outing.visible or pack.visible or stall.visible or skills_view.visible:
		return
	if site_editor.active or farm_camera.active or country_album.visible or pc_options.visible:return
	if garden_view.visible:
		garden_view.handle(event)
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if improvement_view.visible:
		improvement_view.handle(event)
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if garden_task.visible:return
	if bills_view.visible:
		bills_view.handle(event)
		get_viewport().set_input_as_handled()
		if not bills_view.visible:_update_hud()
		return
	if household_view.visible:
		household_view.handle(event)
		get_viewport().set_input_as_handled()
		return
	if price_board.visible:
		price_board.handle(event)
		get_viewport().set_input_as_handled()
		return
	if guide_panel.visible and not book.visible:
		guide_panel.handle(event)
		get_viewport().set_input_as_handled()
		return
	if state.frontier and not _modal_open() and field_view.input(self,event):
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if not (guide_panel.visible or book.visible or challenge.visible):
		if event is InputEventKey and event.pressed and not event.echo:
			var hotkey: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			if hotkey==KEY_F12 and (OS.has_environment("SteamAppId") or OS.has_environment("SteamGameId")):return
			if hotkey in [KEY_HOME,KEY_F4,KEY_F9,KEY_F12,KEY_BRACKETRIGHT,KEY_PERIOD,KEY_APOSTROPHE,KEY_SEMICOLON,KEY_END] and state.frontier and not _modal_open():
				get_viewport().set_input_as_handled()
				move_velocity=Vector2.ZERO
				walking=false
				if hotkey==KEY_HOME:bills_view.open_board()
				elif hotkey==KEY_F4:household_view.open_board()
				elif hotkey in [KEY_F12,KEY_BRACKETRIGHT]:improvement_view.open_board()
				elif hotkey==KEY_PERIOD:garden_view.open_board()
				elif hotkey==KEY_APOSTROPHE:yard_view.open_board()
				elif hotkey==KEY_SEMICOLON:wardrobe_view.open_board()
				elif hotkey==KEY_END:dure_view.open_board()
				else:price_board.open_board()
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F11 and state.frontier:
				get_viewport().set_input_as_handled()
				if state._season_index()!=3:
					_notify("겨울에 F11을 누르면 솔내공원 빙상장과 산마루 스키장으로 가요.")
					return
				move_velocity=Vector2.ZERO
				walking=false
				winter.open_view(state,false,music_enabled and not unfocused)
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F10 and state.frontier:
				get_viewport().set_input_as_handled()
				move_velocity=Vector2.ZERO
				walking=false
				heirloom_view.open_view(state,music_enabled and not unfocused)
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F8:
				get_viewport().set_input_as_handled()
				fish_album.open_view(state)
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F7:
				get_viewport().set_input_as_handled()
				rumor_view.open_view(state,"farm",player,music_enabled and not unfocused)
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F6 and state.frontier:
				get_viewport().set_input_as_handled()
				move_velocity=Vector2.ZERO
				walking=false
				paddy_view.open_view(state,music_enabled and not unfocused)
				return
			if not toolbelt_view.editor_open and hotkey==KEY_F5 and _by_pond():
				get_viewport().set_input_as_handled()
				_open_angling("산골 연못")
				return
			if hotkey==KEY_F2 and not toolbelt_view.editor_open:
				_open_hearts()
				get_viewport().set_input_as_handled()
				return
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
			if event.button_index == MOUSE_BUTTON_LEFT and event.position.y > 65 and event.position.y < 270:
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

func _read_preferences() -> void:
	if DisplayServer.get_name() == "headless" and options_path == "user://littlevillage_preferences_v1.cfg":
		return
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(options_path) or cfg.load(options_path) != OK:
		return
	var tune = cfg.get_value("play","music",true)
	var still = cfg.get_value("play","gentle",false)
	var zoom = cfg.get_value("play","zoom",0.74)
	if tune is bool:
		music_enabled = tune
	if still is bool:
		gentle = still
	if (zoom is float or zoom is int) and is_finite(float(zoom)):
		zoom_target = clampf(float(zoom),0.62,1.6)
		camera.zoom = Vector2.ONE * zoom_target
	music.stream_paused = not music_enabled
	book.set_music_enabled(music_enabled)
	book.set_gentle(gentle)
	title_screen.reduced = gentle

func _save_preferences() -> void:
	if DisplayServer.get_name() == "headless" and options_path == "user://littlevillage_preferences_v1.cfg":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("play","music",music_enabled)
	cfg.set_value("play","gentle",gentle)
	cfg.set_value("play","zoom",zoom_target)
	if cfg.save(options_path) != OK:
		_notify("환경 설정을 저장하지 못했습니다.")

func _exit_tree() -> void:
	if option_delay > 0.0:
		_save_preferences()
	MinhwaArt.clear_cache()

func _toggle_gentle() -> void:
	gentle = not gentle
	title_screen.reduced = gentle
	book.set_gentle(gentle)
	book.set_notice("화면 흔들림을 껐습니다." if gentle else "화면 흔들림을 켰습니다.")
	_save_preferences()

func _toggle_music() -> void:
	music_enabled = not music_enabled
	regions.listen(music_enabled and not unfocused)
	if music != null:
		music.stream_paused = not music_enabled
	book.set_music_enabled(music_enabled)
	_save_preferences()
	_notify("배경음악을 켰습니다." if music_enabled else "배경음악을 껐습니다.")
	if book.visible:
		book.set_notice("배경음악 켜짐" if music_enabled else "배경음악 꺼짐")

func _open_book(page: int) -> void:
	book.set_market_allowed(_target() == 5)
	book.set_seed_shop_allowed(_target() == 4)
	book.set_kitchen_allowed(_target() == 19)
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
	book.set_kitchen_allowed(_target() == 19)
	book.refresh()
	book.set_notice("불러오기를 완료했습니다." if ok else message)

func _unhandled_key_input(event: InputEvent) -> void:
	if garden_task.visible or bills_view.visible or dure_view.visible or yard_view.visible or wardrobe_view.visible:return
	if site_editor.active or farm_camera.active or country_album.visible or pc_options.visible or garden_view.visible:return
	if hearts.visible or fish_album.visible or rumor_view.visible or paddy_view.visible or winter.visible or heirloom_view.visible: return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if book.visible or challenge.visible or mine_view.visible or title_screen.visible or atlas.visible or stream_challenge.visible or phone.visible or toolbelt_view.editor_open or guardians_view.visible or regions.visible or angling.visible or ranch_view.visible or ranch_visit.visible or home_view.visible or porch.visible or outing.visible or pack.visible or stall.visible or skills_view.visible:
		return
	if key == KEY_F1:
		guide_panel.browse()
		get_viewport().set_input_as_handled()
		return
	if guide_panel.visible:
		return
	match key:
		KEY_O:
			_open_skills()
		KEY_I:
			move_velocity=Vector2.ZERO
			walking=false
			toolbelt_view.hide()
			pack.open_pack(state,toolbelt,book,toolbelt_view._layout_path)
		KEY_X:
			var target := _target()
			var task := state.contextual_tool(target)
			var before := state.snapshot()
			_notify(state.mechanize(target))
			if before!=state.snapshot() and target>=0: _play_work_effect(target,task,before)
		KEY_N:
			_go_out(false)
		KEY_P:
			if state.guardians.available(state.day):
				guardians_view.open_view(state)
			else:
				_notify("올해는 마을에서 여러 일을 배워 봐요. 두 번째 봄에는 새 친구가 찾아와요.")
		KEY_U:
			_notify(state.guardians.care(state.day))
		KEY_Z:
			_notify("달리기 켜짐" if state.rider.toggle_run() else "걷기 모드")
		KEY_H:
			if _target() in [7,11] and state.barn_upgraded and not state.rider.owned:
				state.rider.unlock()
				_notify("축사에서 조랑말을 얻었어요! H로 탑승하세요.")
			else: _notify(state.rider.toggle_mount())
		KEY_T:
			_open_call()
		KEY_G:
			atlas.open_map(player,state)
		KEY_Q:
			if _target() == 31:
				var previous: int = state.squirrel.stage
				_notify(state.squirrel.encounter(state))
				message_time = 7.0
				if state.squirrel.stage > previous:
					impact.strike(FORAGE_POINTS[2], "seed")
		KEY_ENTER, KEY_KP_ENTER:
			if _target()!=19 or not state.frontier:return
			_at_home(false,true)
		KEY_V:
			if _target() == 19: _at_home(false)
			else: _visit_house(_house_for_target(_target()))
		KEY_Y:
			if _target() == 19: _at_home(true)
			else: _notify("집 앞에서 Y를 누르면 툇마루에 앉아요. G 지도에서 집을 찾을 수 있어요.")
		KEY_E:
			_interact()
		KEY_R:
			_use_selected()
		KEY_F:
			_fertilize()
		KEY_C:
			_take_rest()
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
	if visiting and not path.is_empty() and path!=summer_manual:return false
	var error: String = SaveStore.save_game(state, player, manual_path if path.is_empty() else path)
	if not error.is_empty():
		_notify("수동 저장에 실패했습니다. 저장 공간과 폴더 권한을 확인해 주세요.")
		return false
	_notify("게임을 저장했습니다. L로 불러올 수 있습니다.")
	return true

func _open_call() -> void:
	if _modal_open():
		return
	var details := state.letter.details(state)
	if details.is_empty():
		_notify("부재중 전화가 없습니다. 춘분·하지·추분·동지에 할머니가 전화하세요.")
		return
	phone.present(details, GameState.SEASONS.find(state.season_name()))

func _answer_call() -> void:
	_notify(state.letter.claim(state))
	message_time = 7.0

func _defer_call() -> void:
	_notify("T로 오늘의 통화를 다시 볼 수 있어요." if state.letter.last_claim == state.day else "오늘 잠들기 전에 T를 누르면 음식을 받을 수 있어요.")

func _save_morning() -> void:
	snow_trail.clear()
	if state.letter.details(state).is_empty():
		_notify(("새벽 2시 취침 · " if message.begins_with("새벽 2시") else "") + HomesteadYear.morning(state))
		message_time = 7.0
	if state.frontier:
		if state.season_day()==26:
			_notify("모레 밤은 생활비 납부일이에요.  Home 살림 장부")
			message_time=7.0
		elif state.season_day()==1 and not state.bills.receipts.is_empty():
			var row:Dictionary=state.bills.receipts.front()
			if row.month*28+1==state.day:
				_notify("지난달 "+str(row.paid)+"원 납부"+(" · "+str(row.left)+"원 이월" if row.left else "")+"   Home 살림 장부")
				message_time=8.0
	if not state.letter.details(state).is_empty():
		_open_call()
	if state.hills.letter(state.day)!="":
		_notify(state.hills.letter(state.day))
		message_time=10.0
	if state.day == GameState.DAYS_PER_YEAR + 1:
		if state.guardians.starter.is_empty():
			_notify("두 번째 봄 · F1 주특기 선택 · P 아기 사방신 · 마을 F4 청년회")
		else:
			_notify("마을 청년회에서 새 식구를 받아요!  ·  마을 F4  ·  오전 9시~오후 6시")
		message_time=10.0
	elif state.frontier and state.day in [225,449,1009]:
		_notify({225:"서쪽 벌판에서 미경의 가게와 이장님의 땅을 인수할 수 있어요.",449:"큰밭과 가게에 확장 허가가 났어요.",1009:"서쪽 일터에서 직판장과 시설 농장 증축을 상담해요."}[state.day])
		message_time=10.0
	elif state.frontier and state.day%7==2 and (state.day<=23 or state.neighborhood.ready(state)):
		_notify("오늘은 온 마을의 잔칫날을 열어 볼까요?  ·  F1 → G" if state.neighborhood.ready(state) else "이웃을 도우면 마을의 신뢰가 쌓여요.  ·  F1 → G 품앗이 장부")
		message_time=8.0
	elif state.council.joined and state.day>=323 and posmod(state.day-1,112) in [98,105] and not state.council.chief(state.day) and state.council.last_vote<state.day-7:
		_notify("겨울 28일까지 이장 선거가 열려요.  ·  마을 F4에서 지지와 출마 조건 확인")
		message_time=10.0
	if state.frontier and state.buildings.visit>0 and state.day != GameState.DAYS_PER_YEAR + 1:
		_notify(GameState.FarmBuildings.VISITS[state.buildings.visit])
		message_time=9.0
	if DisplayServer.get_name() == "headless" and night_path == NightSave.DEFAULT_PATH:
		return
	var error := NightSave.save_game(state, player, night_path)
	_notify(message + "  ·  자동 저장 완료" if error.is_empty() else error)
	message_time = 6.0

func _refresh_land()->void:
	field_view.close()
	obstacles.clear()
	Courtyard.add_solids(obstacles,state.frontier,self)
	obstacles.append(POND)
	obstacles.append_array(_housing_rails("cow"))
	for tree in GameState.FieldPlan.GREEN if state.frontier else TREES:
		obstacles.append(Rect2(tree - Vector2(9,10),Vector2(18,16)))

func _load_game(path: String = "", from_night := false, previous := false, summer_template:=false) -> bool:
	if visiting and (previous or summer_template or (not path.is_empty() and path not in [summer_manual,summer_night])):return false
	var migrate:=state.frontier or title_screen.visible
	var result: Dictionary
	if summer_template:
		result=SaveStore._restore_file(state,"res://assets/solnae_summer.json")
	elif previous:
		result = SaveStore.load_previous_demo(state)
	elif from_night:
		result = NightSave.load_game(state, night_path if path.is_empty() else path)
	else:
		result = SaveStore.load_game(state, manual_path if path.is_empty() else path)
	if not result.get("ok", false):
		_notify(result.error if from_night or previous else "수동 저장을 읽을 수 없습니다. 저장 파일과 버전을 확인해 주세요.")
		return false
	if migrate and not state.frontier:state.start_farm(true)
	_refresh_land()
	snow_trail.clear()
	var restored_position: Vector2 = result.get("position", START_POSITION)
	var blocked := _is_blocked(restored_position)
	player = _open_spot(START_POSITION) if blocked else restored_position
	pet_at = player
	walking = false
	move_velocity = Vector2.ZERO
	walk_phase = 0.0
	camera.position = player.round()
	camera.reset_smoothing()
	pin_name = ""
	if blocked:
		_notify("불러오기 완료 · 저장 위치가 막혀 농장 입구로 이동했습니다.")
	elif previous:
		_notify("v0.0.7 백업에서 복구했습니다. K로 새 버전에 저장하세요." if result.get("recovered", false) else "v0.0.7 기록을 불러왔습니다. K로 새 버전에 저장하세요.")
	elif result.get("recovered", false):
		_notify("자동 저장을 읽을 수 없어 이전 아침의 백업에서 복구했습니다.")
	else:
		_notify("저장된 농장 진행 상황을 불러왔습니다.")
	_update_hud()
	queue_redraw()
	return true

const HomeWings=preload("res://scripts/home_wings.gd")

# Keep the doorstep fixed. Walls grow outwards and towards the mountain.
func _site(id:String)->Vector2:
	return state.site_plan.at(state,id)

func _by_bench()->bool:
	return state.frontier and (state.yard.near(player,"bench") or state.garden.bench_at(player-_site("bench")+state.garden.BENCH))

func _by_jars()->bool:
	return state.frontier and state.garden.jars_at(player-_site("jars")+state.garden.JARS)

func _open_spot(p:Vector2)->Vector2:
	if not _is_blocked(p):return p
	for radius in range(8,161,8):
		for dir in [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
			var candidate:Vector2=p+dir*radius
			if not _is_blocked(candidate) and Courtyard.BASE_YARD.has_point(p)==Courtyard.BASE_YARD.has_point(candidate):return candidate
	return _ranch_marker(19)

func _cow_offset()->Vector2:
	return _ranch_entrance("cow")-COW

func _home_body() -> Rect2:
	var size: Vector2 = HomeWings.BODY[HomeWings.level(state)-1]
	return Rect2(_ranch_marker(19)-Vector2(size.x*0.5,19+size.y),size)

func _home_bounds() -> Rect2:
	var size: Vector2 = HomeWings.ART[HomeWings.level(state)-1]
	return Rect2(_ranch_marker(19)-Vector2(size.x*0.5,19+size.y),size)

func _yard_coop(id:String)->bool:
	return id=="coop" and state.buildings.in_yard(state)

func _ranch_entrance(id:String)->Vector2:
	return _site(id) if state.frontier and id in RANCH_ENTRANCES else RANCH_ENTRANCES.get(id,START_POSITION)

func _ranch_marker(i:int)->Vector2:
	if i in [12,15,32,33]:return _ranch_entrance("coop")
	if state.frontier:
		if i>=39:return field_view.at(self,i)
		if i>=0 and i<4:return _site("plot"+str(i))
		if i>=21 and i<=28 and i-21<state.fields.beds.size():return _site("plot"+str(i-17))
		if i in [8,9]:return _site("forest"+str(i-8))
		if i==6:return _site("feed")
		if i==10:return _site("compost")
		if i==11:return BARN_STATION+_cow_offset()
		if i==19:return _site("home")
		if i in RANCH_TARGETS or i==7:return _ranch_entrance(_house_for_target(i))
	return TARGET_POINTS[i]

func _housing_body(id: String) -> Rect2:
	if _yard_coop(id):return Rect2(_ranch_entrance(id)-Vector2(31,54),Vector2(62,30))
	var extended := state.housing_level(id)>1
	if id == "cow":
		var body:=BARN if extended else Rect2(804,444,104,52)
		return Rect2(body.position+_cow_offset(),body.size)
	var p: Vector2 = _ranch_entrance(id)
	var size := Vector2(138,60) if extended else Vector2(104,47)
	return Rect2(p-Vector2(size.x*0.5,size.y+23),size)

func _housing_yard(id: String) -> Rect2:
	# Leave a 22 px lane between the front rail and the courtyard fence.
	# The doorway, navigation pin and interaction point remain at COURT.
	if _yard_coop(id):return Rect2(_ranch_entrance(id)-Vector2(40,23),Vector2(80,44))
	if id == "cow": return Rect2(Vector2(796,527)+_cow_offset(),Vector2(132,69))
	var p: Vector2 = _ranch_entrance(id)
	return Rect2(p-Vector2(96,20),Vector2(192,91))

func _housing_rails(id: String) -> Array[Rect2]:
	if id == "cow":
		var result: Array[Rect2] = []
		for rail in FENCES:result.append(Rect2(rail.position+_cow_offset(),rail.size))
		return result
	var r := _housing_yard(id)
	var mid := r.get_center().x
	return [
		Rect2(r.position,Vector2(5,r.size.y)),Rect2(Vector2(r.end.x-5,r.position.y),Vector2(5,r.size.y)),
		Rect2(r.position,Vector2(mid-r.position.x-22,5)),Rect2(Vector2(mid+22,r.position.y),Vector2(r.end.x-mid-22,5)),
		Rect2(Vector2(r.position.x,r.end.y-5),Vector2(mid-r.position.x-22,5)),Rect2(Vector2(mid+22,r.end.y-5),Vector2(r.end.x-mid-22,5))
	]

func _house_for_target(target: int) -> String:
	return GameState.Housing.group_for(target)

func _is_blocked(at: Vector2) -> bool:
	var feet := Rect2(at - Vector2(6, 5), Vector2(12, 7))
	if at.x < -255.0 or at.y < -154.0 or at.x > MAP.x - 10.0 or at.y > MAP.y - 8.0:
		return true
	if feet.intersects(_home_body()) or (state.housing_built("cow") and feet.intersects(_housing_body("cow"))):
		return true
	if state.frontier:
		for p in state.fields.wild:
			if feet.intersects(Rect2(p-Vector2(7,8),Vector2(14,10))):return true
		for i in range(2,state.fields.trees.size()):
			var row:Dictionary=state.fields.trees[i]
			if row.planted>0 and state.day>=row.planted+7 and feet.intersects(Rect2(_site("tree"+str(i))-Vector2(7,8),Vector2(14,10))):return true
	for obstacle in obstacles:
		if not state.housing_built("cow") and obstacle in FENCES:continue
		if feet.intersects(obstacle):
			return true
	for id in RANCH_ART:
		if not state.housing_built(id): continue
		if feet.intersects(_housing_body(id)): return true
		for rail in _housing_rails(id):
			if feet.intersects(rail): return true
	return false

func _move_with_collision(from: Vector2, amount: Vector2) -> Vector2:
	# Microsteps prevent fast mounts from clipping through rails.
	var at := from
	var count := clampi(ceili(amount.length()/4.0),1,4096)
	var part := amount/float(count)
	for i in range(count):
		var horizontal := at + Vector2(part.x,0)
		if not _is_blocked(horizontal): at = horizontal
		var vertical := at + Vector2(0,part.y)
		if not _is_blocked(vertical): at = vertical
	return at

func _target_at(at: Vector2) -> int:
	var best := -1
	var distance := REACH
	for i in range(TARGET_POINTS.size()):
		if i >= 34 and i <= 37 and not state.guardians.available(state.day): continue
		if state.frontier and (i in [4,5] or (i>=21 and i<=28 and i-21>=state.fields.beds.size())):continue
		if i in RANCH_TARGETS and not HOUSE_TARGETS.values().has(i): continue
		if i==11 and not state.housing_built("cow"):continue
		var point := _ranch_marker(i)
		var d := at.distance_to(point)
		if d < distance:
			if state.frontier and Courtyard.BASE_YARD.has_point(at)!=Courtyard.BASE_YARD.has_point(point): continue
			best = i
			distance = d
	return field_view.nearest(self,at,best,distance) if state.frontier else best

func _by_pond()->bool:
	return player.distance_to(player.clamp(POND.position,POND.end))<39 or _target()==38

func _target() -> int:
	return _target_at(player)

func _adjust_zoom(direction: int) -> void:
	zoom_target = clampf(zoom_target + float(direction) * 0.15, 0.62, 1.6)
	option_delay = 0.65

func _use_selected() -> void:
	var target := _target()
	var tool: String = toolbelt.selected_tool()
	if tool=="rod" and _by_pond():
		_open_angling("산골 연못")
		return
	if state.frontier:
		if field_view.use(self,target,tool):return
		if target==-1 and tool=="hoe":
			field_view.apply(self,state.fields.snap(player),0)
			return
	if tool == "hand":
		_interact()
		return
	_apply_work(target, tool, false)

func _apply_work(target: int, tool: String, contextual: bool) -> void:
	var before: Dictionary = state.snapshot()
	var result: String = state.perform_action(target) if contextual else WorkTools.use(state,tool,target)
	var localized := {
		"Select a tool first.": "도구를 먼저 선택하세요.",
		"This tool cannot be used here right now.": "지금은 이곳에서 해당 도구를 사용할 수 없어요.",
		"Use the pickaxe on a mine vein.": "곡괭이는 광산의 광맥에서 사용하세요.",
		"Unknown tool.": "알 수 없는 도구입니다."
	}
	_notify(_work_message(localized.get(result, result), before, target, tool))
	if before != state.snapshot() and target >= 0 and target < TARGET_POINTS.size():
		_play_work_effect(target, tool, before)

func _work_message(result: String, before: Dictionary, target: int, tool: String) -> String:
	var after: Dictionary = state.snapshot()
	var skill := "farm" if state.plot_index(target) >= 0 else ("forest" if target in [8, 9] else ("ranch" if target == 7 or target in RANCH_TARGETS else ""))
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
	if before.get("life",{})!=after.get("life",{}) and not skill.is_empty():
		var old_count:=int(before.get("life",{}).get("practice",{}).get(skill,0))
		var new_count:=int(after.get("life",{}).get("practice",{}).get(skill,0))
		if new_count>=4 and old_count/4<new_count/4:
			suffix=" · %s +1  [O]" % GameState.LifeSkills.INFO[skill].title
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
				gained_items.append("%s +%d" % [book._item_name(id), delta])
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
		if result.contains("carrot"): return "사료를 만들려면 당근 1개가 필요해요."
		if result.contains("feed"): return "사료가 부족합니다."
		if result.contains("manure"): return "분뇨가 부족합니다."
		if result.contains("compost"): return "퇴비가 부족합니다."
	if result.contains("growing"): return "아직 성장 중입니다."
	if result.contains("resting"): return "가축이 쉬고 있습니다."
	if result.contains("already"): return "이미 작업을 완료했습니다."
	return "지금은 이 작업을 할 수 없습니다."

func _play_work_effect(target: int, tool: String, before: Dictionary = {}) -> void:
	var at: Vector2 = _ranch_marker(target)
	var direction := at - player
	if direction.length_squared() > 1.0:
		facing = direction.normalized()
	impact.strike(at, tool)
	if not gentle and before.has("inventory"):
		var gains := PackedStringArray()
		var inventory: Dictionary = state.snapshot().inventory
		for item in inventory:
			var amount := int(inventory[item]) - int(before.inventory.get(item,0))
			if amount > 0:
				gains.append("%s +%d" % [book._item_name(item),amount])
				if gains.size() >= 2:
					break
		if not gains.is_empty():
			impact.pickup(at,"  ·  ".join(gains))
	queue_redraw()

func _interact() -> void:
	if _by_jars():
		heirloom_view.open_view(state,music_enabled and not unfocused)
		return
	var exit_id := _near_exit()
	if not exit_id.is_empty():
		regions.open_region(state,exit_id)
		move_velocity = Vector2.ZERO
		return
	var target := _target()
	if state.frontier and field_view.use(self,target,"hand"):return
	if target == 38:
		_open_angling("산골 연못")
		return
	if target >= 34 and target <= 37:
		if not state.guardians.available(state.day): return
		if state.frontier and state.guardians.starter.is_empty():
			guardians_view.open_view(state,target-34)
		else:
			_notify(GUARDIAN_LORE[target - 34] if state.guardians.starter.is_empty() else state.guardians.trial(GameState.GuardianPet.IDS[target-34],state))
		return
	if target == 20:
		state.rider.dismount()
		walking = false
		if not mine_view.open_mine(state):
			_notify("체력이 부족해요. 솔내병원 진료나 음식, 휴식으로 회복하세요.")
		return
	if target in [29,30,31]:
		var before: Dictionary = state.snapshot()
		_notify(state.collect_seed(target - 29))
		if before != state.snapshot():
			_play_work_effect(target, "basket", before)
		return
	if target == 4:
		_open_book(7)
		return
	if target == 5:
		_open_book(5)
		return
	if target == 19:
		_sleep_at_home()
		return
	var house := _house_for_target(target)
	if not house.is_empty():
		_open_house(house)
		return
	_apply_work(target, WorkTools.recommended(state,target), true)

func _sleep_at_home()->void:
	state.rider.dismount()
	var previous_day: int = state.day
	state.sleep_until_morning()
	_notify("몸살 기운이 있어요. 동쪽 마을의 솔내병원에서 진료받거나 하루 쉬세요." if state.civic.sick else "새로운 하루가 밝았습니다 · %s %d일" % [FarmBook.SEASONS.get(state.season_name(), state.season_name()), state.season_day()] if state.day > previous_day else "더 이상 날짜를 진행할 수 없습니다.")
	if state.day > previous_day:
		_save_morning()
	_update_hud()
	queue_redraw()

func _open_skills() -> void:
	if skills_view.visible or stall.visible: return
	if regions.visible:
		if regions.suspended or not regions._shop.is_empty(): return
		regions.suspended=true
	move_velocity=Vector2.ZERO
	walking=false
	toolbelt_view.hide()
	skills_view.open_view(state)

func _skill_message(note:String) -> void:
	if regions.visible: regions.message=note
	_notify(note)

func _close_skills() -> void:
	if regions.visible:
		regions.suspended=false
		regions.queue_redraw()
	else:
		_housing_closed()

func _open_stall() -> void:
	if not regions.visible or regions.suspended or regions.id!="village": return
	if not regions.market_day() or not regions._near(RegionMap.SHOPS[3][1]): return
	regions.suspended=true
	stall.open_stall(state,book)

func _close_stall() -> void:
	regions.suspended=false
	regions.queue_redraw()
	_update_hud()

func _sale_message(note: String) -> void:
	regions.message=note
	_notify(note)

func _go_out(demo: bool) -> void:
	if outing.visible: return
	if not demo and state.season_name()=="Winter" and state.weather_name()!="Snow":
		_notify("눈 오는 날엔 마당에서 눈을 굴려 보자. 오늘은 뽀드득한 눈이 부족하다.")
		return
	if not demo:
		move_velocity=Vector2.ZERO
		walking=false
		state.rider.dismount()
		if regions.visible: regions.suspended=true
	toolbelt_view.hide()
	outing.enter(state,demo,gentle,music_enabled and not unfocused)
	music.volume_db=-13.0

func _finish_outing() -> void:
	music.volume_db=-3.0
	if title_screen.visible:
		title_screen.restore_focus()
	elif regions.visible:
		regions.suspended=false
	else:
		_housing_closed()

func _outing_music() -> void:
	_toggle_music()
	outing.set_listening(music_enabled and not unfocused)

func _at_home(sitting: bool, walk_inside:=false) -> void:
	walking = false
	move_velocity = Vector2.ZERO
	state.rider.dismount()
	toolbelt_view.hide()
	if sitting:
		porch.enter(state,gentle,music_enabled)
		if porch.has_ambience(): music.volume_db = -26.0
	else:
		home_view._rooms.cooking.listening=music_enabled and not unfocused
		if walk_inside:home_view.walk_in(state)
		else:home_view.open_home(state)

func _porch_music() -> void:
	_toggle_music()
	porch.set_listening(music_enabled and not unfocused)

func _on_rise() -> void:
	music.volume_db = -3.0
	_housing_closed()

func _home_changed(note: String) -> void:
	if _is_blocked(player):
		player = _ranch_marker(19)
		pet_at = player
		camera.position = player
		camera.reset_smoothing()
	_notify(note)
	_update_hud()
	queue_redraw()

func _open_house(id: String) -> void:
	walking = false
	move_velocity = Vector2.ZERO
	state.rider.dismount()
	ranch_view.open_house(state,id)

func _visit_house(id: String) -> void:
	if not RanchVisit.ENTRIES.has(id) or not state.housing_built(id): return
	if ranch_view.visible: ranch_view.close_view()
	state.rider.dismount()
	move_velocity = Vector2.ZERO
	walking = false
	toolbelt_view.hide()
	ranch_visit.enter(state,id,gentle)

func _housing_changed(note: String) -> void:
	# If an older saved position was within an empty footprint, construction
	# must not leave the farmer trapped underneath a new wall.
	if _is_blocked(player):
		var house := _house_for_target(_target())
		player = _ranch_entrance(house)
		pet_at = player
		camera.position = player
		camera.reset_smoothing()
	_notify(note)
	_update_hud()
	queue_redraw()

func _housing_closed() -> void:
	toolbelt_view.show()
	_update_hud()
	queue_redraw()

func _catch_fish(skill: bool, outcome: int = 0, site:String="creek", rig:String="") -> void:
	var known := state.fishing.discovered().size()
	var result: Dictionary = state.fishing.attempt(state, skill, outcome,site,rig)
	var first := state.fishing.discovered().size() > known
	if result.ok:
		impact.strike(FISHING_SPOT + Vector2(0,-19), "water")
		if result.caught and not result.get("released",false) and not gentle:
			impact.pickup(FISHING_SPOT + Vector2(0,-19),book._item_name(result.item) + " +1")
	_notify(("도감 등록  ·  " if first else "") + str(result.message))

func _complete_cast(success: bool) -> void:
	if not fishing_pending:
		return
	fishing_pending = false
	if _target() == 38 and not _modal_open():
		_catch_fish(success)
		_update_hud()

func _cancel_cast() -> void:
	fishing_pending = false
	_notify("낚시를 거두었습니다. 기력과 횟수는 그대로입니다.")

func _ready_member(entrance:int)->Vector2i:
	var house:=GameState.Housing.group_for(entrance)
	if house!="":
		for species in GameState.Housing.SPECS[house].targets:
			var ready:=state._housing_member_indexes(species,GameState.CowState.READY)
			if not ready.is_empty():return Vector2i(species,ready[0])
	return Vector2i(-1,-1)

func _garden_abort()->void:
	garden_work={}
	_notify("일손을 멈췄어요. 씨앗과 물은 그대로예요.")

func _garden_stamp(target:int)->Dictionary:
	var p:=GameState.plot_index(target)
	return {"target":target,"tool":state.contextual_tool(target),"day":state.day,
		"crop":state.selected_crop if state.crop_ids[p]=="" else state.crop_ids[p],
		"stage":state.crop_states[p],"round":state.harvest_round(p)}

func _garden_start(target:int)->bool:
	var p:=GameState.plot_index(target)
	if not state.frontier or p<0 or state.contextual_tool(target) not in ["seed","water","sickle"]:return false
	var pending:=_garden_stamp(target)
	var tool:String=pending.tool
	if not state.vitals.can_spend(state.work_cost(target)):
		_notify("기력이 부족해요. 잠깐 쉴까요?")
	elif tool=="sickle" and state.vitals.mana<GameState.SKILL_MANA_COST:
		_notify("손수 수확하려면 마나 5가 필요해요. E로 바로 거둘 수 있어요.")
	elif tool=="seed" and (not state.can_plant(pending.crop) or not state.item_count(GameState.CROPS[pending.crop].seed)):
		_notify("제철에 맞는 씨앗을 골라 주세요.")
	elif tool=="water" and state.fields.water==0:
		_notify("우물이나 연못에서 물을 떠 오세요.")
	else:
		garden_work=pending
		walking=false
		move_velocity=Vector2.ZERO
		garden_task.start(state,pending.crop,{"seed":"sow","water":"water","sickle":"harvest"}[tool],music_enabled and not unfocused)
	return true

func _garden_finish(points:int)->void:
	if garden_work.is_empty():return
	var pending:=garden_work
	garden_work={}
	var target:int=pending.target
	if _target()!=target or _garden_stamp(target)!=pending:
		_notify("밭 상태가 달라졌어요. 다시 살펴보세요.")
		return
	var before:Dictionary=state.snapshot()
	var result:String=state.hands_on(target,pending.tool,points)
	_notify(_work_message(result,before,target,pending.tool))
	if before!=state.snapshot():_play_work_effect(target,pending.tool,before)
	_update_hud()
	queue_redraw()

func _start_challenge() -> void:
	if _modal_open() or fishing_pending:
		return
	if _target() == 38:
		_open_angling("산골 연못")
		return
	if challenge.visible or challenge_target >= 0:return
	if _garden_start(_target()):return
	var target := _target()
	var pick:=_ready_member(target)
	if pick.x<0 and not state.harvest_ready(target):return
	if state.vitals.mana < 5:
		_notify("마나가 부족합니다 · 숙련 작업에는 마나 5가 필요합니다.")
		return
	var kind := ""
	if state.plot_index(target) >= 0:
		kind = "crop"
	elif target == 7 or (target in RANCH_TARGETS):
		kind = "animal"
	elif target == 8 or target == 9:
		kind = "forest"
	if kind.is_empty():
		return
	challenge_target = target
	challenge_animal=pick
	walking = false
	challenge.start_challenge(kind)

func _challenge_completed(success: bool) -> void:
	# Consume the pending target before awarding anything; duplicate callbacks
	# are harmless, and an interrupted or moved player cannot harvest remotely.
	var target := challenge_target
	var pick:=challenge_animal
	challenge_animal=Vector2i(-1,-1)
	challenge_target = -1
	if target < 0:
		return
	var ready:=state.harvest_ready(target) if pick.x<0 else (GameState.Housing.group_for(target)==GameState.Housing.group_for(pick.x) and pick.y in state._housing_member_indexes(pick.x,GameState.CowState.READY))
	if target == _target() and ready:
		var tool: String = "collect" if pick.x>=0 else state.contextual_tool(target)
		var before: Dictionary = state.snapshot()
		var result: String = state.challenge_animal(pick.x,pick.y,success) if pick.x>=0 else state.skill_harvest(target, success)
		_notify(_work_message(result, before, target, tool))
		if before != state.snapshot():
			_play_work_effect(target, tool, before)
	else:
		_notify("이미 수확했거나 아직 수확할 수 없습니다.")
	_update_hud()
	queue_redraw()

func _challenge_cancelled() -> void:
	challenge_animal=Vector2i(-1,-1)
	challenge_target = -1
	_notify("숙련 작업 취소 · E로 수확하거나 Space로 다시 도전하세요.")
	_update_hud()
	queue_redraw()

func _fertilize() -> void:
	_apply_work(_target(), "fertilizer", false)

func _notify(text: String) -> void:
	message = text
	message_time = 4.0

func _near_exit() -> String:
	for id in EXITS:
		if player.distance_to(EXITS[id]) <= 32.0: return id
	return ""

func _return_region(exit_id: String) -> void:
	var home_entry: String = {"coast":"village","reservoir":"creek","range":"backmountain","plain":"westfield"}.get(exit_id,exit_id)
	player = EXITS.get(home_entry,START_POSITION)
	pet_at = player
	camera.position = player.round()
	move_velocity = Vector2.ZERO
	var parcel:String=state.travel.receive(state)
	_notify(parcel if parcel!="" else "농장으로 돌아왔습니다.")
	toolbelt_view.show()

func _region_mine() -> void:
	state.rider.dismount()
	regional_mine = mine_view.open_mine(state)
	if not regional_mine:
		regions.open_region(state,"range")
		regions.message = "체력이 부족합니다."

func _open_angling(location: String) -> void:
	var site:=location if location in ["creek","coast","reservoir","boat","rocks","island","river","fishery"] else "pond"
	var ticket:bool=site in state.fishing.Lengths.FEES
	if state.fishing.remaining(state.day) <= 0 and not ticket:
		_notify("오늘의 낚시 횟수를 모두 사용했어요.")
	elif not state.vitals.can_spend(3 if ticket else GameState.StreamFishing.STAMINA_COST):
		_notify("기력이 부족해요. C로 쉬어 가세요.")
	elif state.fishing._active_pool(state,site).is_empty():
		_notify("지금은 물고기가 활동하지 않는 시간입니다.")
	else:
		state.rider.dismount()
		angling_region = regions.visible
		regions.suspended = angling_region
		var label:String={"fishery":"산울 낚시터","river":"솔내강","pond":"산골 연못","creek":"산골 계곡","reservoir":"호수와 댐","coast":"동해 방파제","boat":"동해 앞바다","rocks":"동해 갯바위","island":"달숨섬"}[site]
		angling.open_cast(state,label,site,true,music_enabled and not unfocused)
		return
	if regions.visible: regions.message = message

func _resolve_angling(outcome: int) -> void:
	_catch_fish(outcome == 1,outcome,angling.site_id,angling.rig_id)
	var log_:=state.fishing.logbook
	if log_.spot!="":
		if not angling.timed_out and log_.seconds>0 and state.vitals.can_spend(3):
			var rig:String=angling.rig_id
			_open_angling(log_.spot)
			if angling.active:
				angling._select_rig(angling._choices.find(rig))
				return
		_notify(log_.end())
	if angling_region:
		regions.suspended = false
		regions.message = message
	angling_region = false
	_update_hud()

func _cancel_angling() -> void:
	_notify(state.fishing.logbook.end() if state.fishing.logbook.spot!="" else "낚싯대를 거두었습니다. 기력과 횟수는 그대로입니다.")
	if angling_region:
		regions.suspended = false
		regions.message = message
	angling_region = false

func _choose_guardian(id: String) -> void:
	if state.guardians.choose(id,state.day):
		_notify("마당에 아기 %s의 자리가 생겼어요. U로 돌보고 P로 가호를 확인해요." % GameState.GuardianPet.SPECS[id].name)
		_update_hud()

func _adopted()->void:
	pet_at=state.companion.follow(player,player,"farm",100,0.01,_is_blocked)
	if new_farm_orientation:
		_first_orientation()
	else:
		_notify("%s와 한 식구가 됐어요." % state.companion.display_name())
	new_farm_orientation=false
	_update_hud()

func _first_orientation() -> void:
	pin = Vector2.ZERO
	pin_name = ""
	_notify("%s와 첫 아침이에요.  F1 수첩   ·   Home 살림 장부" % state.companion.display_name())
	message_time = 7.0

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
	# Keep the horizon free between the two compact corner displays.
	_panel(root, Rect2(10, 8, 159, 42), Color("#173a33d9"), Color("#a1b49a"))
	hud_pet = _label(root,Vector2(17,10),11,Color("#fff1c5"),"")
	hud_pet.size = Vector2(145,37)
	hud_pet.clip_text = true
	_panel(root, Rect2(450,300,180,52), Color("#173a33e2"),Color("#a1b49a"))
	_panel(root, Rect2(394, 8, 236, 57), Color("#173a33dc"), Color("#a1b49a"))
	hud_clock = _label(root, Vector2(403, 11), 12, Color("#fff1c5"), "")
	hud_stats = _label(root, Vector2(403, 29), 11, Color("#ffdb86"), "")
	hud_tip = _label(root, Vector2(403, 45), 10, Color("#bde3c9"), "")
	for line in [hud_clock,hud_stats,hud_tip]:
		line.size.x = 217.0
		line.clip_text = true
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_route = _label(root, Vector2(183, 15), 12, Color("#ffea9c"), "")
	hud_route.size.x = 205
	hud_route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_route.add_theme_color_override("font_outline_color",Color("#1b3331"))
	hud_route.add_theme_constant_override("outline_size",5)
	for i in range(3):
		var y := 302 + i * 16
		var label := _label(root, Vector2(457, y), 11, Color("#f7e7af"), "")
		hud_vital_labels.append(label)
		var bar := ProgressBar.new()
		bar.position = Vector2(527, y+5)
		bar.size = Vector2(94, 6)
		bar.max_value = [100.0, 30.0, 40.0][i]
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var back := StyleBoxFlat.new()
		back.bg_color = Color("#16271d")
		back.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("background", back)
		var fill := StyleBoxFlat.new()
		fill.bg_color = [Color("#dfbd6f"), Color("#de867a"), Color("#86aed8")][i]
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill", fill)
		root.add_child(bar)
		bar.size = Vector2(94,6)
		hud_vital_bars.append(bar)
	hud_hint_panel = _panel(root, Rect2(10, 272, 430, 44), Color("#233d32e8"), Color("#b0b789"))
	hud_action = _label(root, Vector2(20, 275), 12, Color("#fff3c7"), "")
	hud_action.size.x = 408.0
	hud_action.clip_text = true
	hud_action.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud_message = _label(root, Vector2(20, 293), 11, Color("#bde3b3"), "")
	hud_message.size.x = 408.0
	hud_message.clip_text = true
	hud_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud_message.size.y = 19.0
	toolbelt_view = ToolbeltView.new()
	root.add_child(toolbelt_view)
	toolbelt_view.setup(toolbelt)
	toolbelt_view.set_compact(true)
	_make_guide(root)
	book = FarmBook.new()
	root.add_child(book)
	book.resume_requested.connect(_close_book)
	book.save_requested.connect(_book_save)
	book.load_requested.connect(_book_load)
	book.toast_requested.connect(_notify)
	book.music_toggle_requested.connect(_toggle_music)
	book.motion_toggle_requested.connect(_toggle_gentle)
	book.quit_requested.connect(_book_quit)
	challenge = WorkChallenge.new()
	root.add_child(challenge)
	challenge.completed.connect(_challenge_completed)
	challenge.cancelled.connect(_challenge_cancelled)
	mine_view = MineView.new()
	root.add_child(mine_view)
	mine_view.returned.connect(_returned_from_mine)
	mine_view.set_toolbelt(toolbelt)
	stream_challenge = StreamChallenge.new()
	root.add_child(stream_challenge)
	stream_challenge.completed.connect(_complete_cast)
	stream_challenge.cancelled.connect(_cancel_cast)
	atlas = FarmAtlas.new()
	root.add_child(atlas)
	atlas.selected.connect(_set_pin)
	phone = SeasonalCall.new()
	root.add_child(phone)
	phone.accepted.connect(_answer_call)
	phone.deferred_call.connect(_defer_call)
	guardians_view = GuardianView.new()
	root.add_child(guardians_view)
	guardians_view.chosen.connect(_choose_guardian)
	guardians_view.adopted.connect(_adopted)
	guardians_view.changed.connect(_notify)
	regions = RegionMap.new()
	root.add_child(regions)
	regions.returned.connect(_return_region)
	regions.rest_slept.connect(_return_home_after_sleep)
	regions.wild_rescued.connect(func(): _notify("산지기가 도와줬어요. 체력이 1 남아 농장으로 돌아왔습니다."))
	regions.mining_requested.connect(_region_mine)
	regions.fishing_requested.connect(_open_angling)
	regions.picnic_requested.connect(_go_out.bind(false))
	regions.stall_requested.connect(_open_stall)
	root.move_child(mine_view,root.get_child_count()-1)
	angling = CreekAngling.new()
	root.add_child(angling)
	root.add_child(paddy_view)
	root.add_child(winter)
	regions.winter_requested.connect(func(snow:bool):
		winter.open_view(state,snow,music_enabled and not unfocused))
	winter.closed.connect(func():
		if regions.visible:
			regions.suspended=false
			regions.queue_redraw())
	root.add_child(heirloom_view)
	regions.sam_requested.connect(func():
		heirloom_view.open_view(state,music_enabled and not unfocused,regions.id,regions.avatar))
	heirloom_view.closed.connect(func():
		if regions.visible:
			regions.suspended=false
			regions.queue_redraw())
	heirloom_view.pin_requested.connect(func(where:String,at:Vector2):
		regions.sam_markers.pin(where,at)
		if not regions.visible:_notify(("뒷산" if where=="backmountain" else "깊은 산")+"에 삼밭 표식을 남겼어요. 산에 들어가면 방향이 보여요."))
	root.add_child(rumor_view)
	root.add_child(fish_album)
	angling.resolved.connect(_resolve_angling)
	angling.cancelled.connect(_cancel_angling)
	ranch_view = RanchHousingView.new()
	root.add_child(ranch_view)
	ranch_view.closed.connect(_housing_closed)
	ranch_view.changed.connect(_housing_changed)
	ranch_view.visit_requested.connect(_visit_house)
	ranch_visit = RanchVisit.new()
	root.add_child(ranch_visit)
	ranch_visit.left.connect(_housing_closed)
	ranch_visit.manage.connect(_open_house)
	home_view = HomeView.new()
	root.add_child(home_view)
	home_view.closed.connect(_housing_closed)
	home_view.sleep_requested.connect(_sleep_at_home)
	home_view.changed.connect(_home_changed)
	porch = Porch.new()
	root.add_child(porch)
	porch.closed.connect(_on_rise)
	porch.toggle_sound.connect(_porch_music)
	regions.kitchen_day.toggle_sound.connect(_toggle_music)
	_make_title(root)
	outing = SeasonOuting.new()
	root.add_child(outing)
	outing.closed.connect(_finish_outing)
	outing.toggle_sound.connect(_outing_music)
	title_screen.preview_requested.connect(_go_out.bind(true))
	pack=Pack.new()
	root.add_child(pack)
	pack.closed.connect(_housing_closed)
	pack.changed.connect(_notify)
	stall=Stall.new()
	root.add_child(stall)
	stall.closed.connect(_close_stall)
	stall.changed.connect(_sale_message)
	skills_view=SkillsView.new()
	root.add_child(skills_view)
	skills_view.changed.connect(_skill_message)
	skills_view.closed.connect(_close_skills)
	regions.skills_requested.connect(_open_skills)
	root.add_child(hearts)
	regions.heart_requested.connect(_open_hearts)
	hearts.closed.connect(_close_hearts)
	root.add_child(garden_view)
	garden_view.setup(self)
	add_child(yard_view)
	yard_view.setup(self)
	root.add_child(dure_view)
	dure_view.setup(self)
	dure_view.visibility_changed.connect(_dure_changed)
	regions.dure_requested.connect(func():
		if not dure_at_square():return
		regions.suspended=true
		dure_view.open_board(true))
	root.add_child(wardrobe_view)
	wardrobe_view.setup(self)
	wardrobe_view.visibility_changed.connect(_wardrobe_changed)
	regions.wardrobe_requested.connect(func():
		regions.suspended=true
		wardrobe_view.open_board(true))
	root.add_child(country_album)
	country_album.setup(self)
	root.add_child(pc_options)
	pc_options.setup(self)
	add_child(farm_camera)
	farm_camera.setup(self)
	add_child(site_editor)
	site_editor.setup(self)

func _open_hearts(index:int=-1)->void:
	if hearts.visible or unfocused: return
	if regions.visible:
		if regions.id!="village" or regions.suspended: return
		regions.heart_open=true
		regions.suspended=true
	elif _modal_open(): return
	walking=false
	move_velocity=Vector2.ZERO
	toolbelt_view.hide()
	hearts.open_view(state,regions,index,music_enabled,gentle)

func _close_hearts(person:int)->void:
	if regions.heart_open:
		regions.heart_open=false
		regions.suspended=false
		regions.message=""
		if person>=0: regions.heart_guide(person)
		regions.queue_redraw()
	else: toolbelt_view.show()
	toolbelt_view.refresh()
	_update_hud()
	queue_redraw()

func _waypoint() -> Vector2:
	var yard := Courtyard.bounds(state.frontier)
	var inside := yard.has_point(player)
	var gate := Courtyard.gate(state.frontier)
	if inside != yard.has_point(pin) and (absf(player.x-gate.x)>18 or absf(player.y-gate.y)>20):
		return gate
	return pin

func _set_pin(destination: Vector2, place: String) -> void:
	pin_name = place
	pin = destination
	_notify("목적지  ·  %s    G로 변경  ·  도착하면 안내가 끝납니다." % place)

func _has_files(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".rollback") or FileAccess.file_exists(path+".bak")

func _present_title() -> void:
	var slot := NightSave.inspect_slot(night_path)
	var previous := manual_path == SaveStore.DEFAULT_PATH and SaveStore.previous_demo_available()
	var prefer_manual: bool = FileAccess.file_exists(manual_path) and (not slot.ok or (not slot.recovered and FileAccess.get_modified_time(manual_path) > FileAccess.get_modified_time(night_path)))
	title_screen.present(_has_files(manual_path), slot, _has_files(night_path), previous, prefer_manual)

func _make_title(root: Control) -> void:
	title_screen = DawnMenu.new()
	root.add_child(title_screen)
	title_notice = title_screen.notice
	title_screen.visit_requested.connect(_visit_solnae)
	title_screen.start_new.connect(_start_from_title.bind(false))
	title_screen.resume_manual.connect(_start_from_title.bind(true))
	title_screen.resume_night.connect(_start_from_title.bind(true, true))
	title_screen.resume_previous.connect(_start_from_title.bind(true, false, true))
	title_screen.leave.connect(func(): get_tree().quit())
	title_screen.hide()

func _visit_solnae()->void:
	if not title_screen.visible or outing.visible or visiting:return
	var has_manual:=_has_files(summer_manual)
	var has_night:=_has_files(summer_night)
	var has_progress:=has_manual or has_night
	var night_first:=has_night and (not has_manual or _latest_copy(summer_night)>_latest_copy(summer_manual))
	var loaded:=false
	if has_progress:
		var path:=summer_night if night_first else summer_manual
		loaded=_load_game(path,night_first)
		if not loaded and has_night and has_manual:
			title_notice.text="별채의 최신 기록을 읽지 못했어요. 별채 백업을 확인하세요."
			return
	else:
		loaded=_load_game("",false,false,true)
	if not loaded:
		title_notice.text="별채 농장을 열지 못했어요. 본편 저장은 그대로입니다."
		return
	manual_path=summer_manual
	night_path=summer_night
	visiting=true
	title_screen.hide()
	toolbelt_view.show()
	_notify("솔내 별채  ·  본편과 따로 저장해요. 다음에도 제목 화면에서 V를 두 번 누르세요.")
	message_time=7.0

func _latest_copy(path:String)->int:
	for ext in ["",".rollback",".bak"]:
		if FileAccess.file_exists(path+ext):return FileAccess.get_modified_time(path+ext)
	return 0

func _start_from_title(continue_game: bool, use_night := false, previous := false) -> void:
	if continue_game and not _load_game("", use_night, previous):
		title_notice.text = message
		return
	if not continue_game:
		state.start_farm()
		_refresh_land()
	title_screen.hide()
	toolbelt_view.show()
	new_farm_orientation = not continue_game
	if state.frontier and state.companion.kind.is_empty():
		guardians_view.adopt_view(state)
	elif not continue_game:
		_first_orientation()
		new_farm_orientation = false

func _returned_from_mine() -> void:
	if regional_mine:
		regional_mine = false
		if state.vitals.health > 0:
			regions.open_region(state,"range")
			regions.avatar = RegionMap.MINE + Vector2(0,27)
			regions.message = "광산에서 돌아왔습니다."
			return
	if state.vitals.health == 0:
		player = _ranch_marker(19)
		camera.position = player.round()
		_notify("체력이 다해 귀가했어요. 동쪽 솔내병원이나 집에서 회복하세요.")
	else:
		_notify("광산에서 귀환했습니다 · J: 공방 · K: 저장")
	_update_hud()
	queue_redraw()

func _make_guide(root: Control) -> void:
	guide_panel = preload("res://scripts/first_year_guide.gd").new()
	root.add_child(guide_panel)
	guide_panel.setup(self)
	price_board=preload("res://scripts/market_board.gd").new()
	root.add_child(price_board)
	price_board.setup(self)
	household_view=preload("res://scripts/household_view.gd").new()
	root.add_child(household_view)
	household_view.setup(self)
	bills_view=preload("res://scripts/bills_view.gd").new()
	root.add_child(bills_view)
	bills_view.setup(self)
	garden_task=preload("res://scripts/crop_enterprise_task.gd").new()
	root.add_child(garden_task)
	garden_task.completed.connect(_garden_finish)
	garden_task.cancelled.connect(_garden_abort)
	improvement_view=preload("res://scripts/improvement_view.gd").new()
	root.add_child(improvement_view)
	improvement_view.setup(self)

func _panel(parent: Control, bounds: Rect2, color: Color, border: Color) -> Panel:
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
	return panel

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
	if toolbelt_view!=null and toolbelt_view.farm!=state: toolbelt_view.farm=state
	if toolbelt_view!=null and toolbelt_view.grade!=state.tool_grade:
		toolbelt_view.grade=state.tool_grade
		toolbelt_view.refresh()
	var term_name := SeasonalLight.term(state.day)
	var date_text := "%d년 %s %d일" % [floori(float(state.day - 1) / GameState.DAYS_PER_YEAR) + 1, FarmBook.SEASONS.get(state.season_name(), state.season_name()), state.season_day()]
	if visiting:date_text="별채 "+date_text
	elif not term_name.is_empty():
		date_text += " · " + term_name
	hud_clock.text = "%s  ·  %s  ·  %s" % [date_text, FarmBook.WEATHER.get(state.weather_name(), state.weather_name()), state.time_text().right(5)]
	var sun := SeasonalLight.sun_times(state.day)
	hud_tip.text = "Lv.%d   일출 %s   일몰 %s   O 성장" % [state.career.level(),SeasonalLight.format_time(sun.x), SeasonalLight.format_time(sun.y)]
	if state.life.active!="": hud_tip.text="O  "+str(GameState.LifeSkills.INFO[state.life.active].skill)+" 사용 중     G 지도"
	var crop: Dictionary = GameState.CROPS[state.selected_crop]
	hud_stats.text = "%s원    ·    %s 씨앗 × %s" % [_quantity(state.coins), crop.label, _stock(crop.seed)]
	if state.frontier:hud_stats.text="%s원   %s ×%s   물 %d/%d"%[_quantity(state.coins),crop.label,_stock(crop.seed),state.fields.water,state.can_capacity()]
	if state.frontier and state.life.active=="":hud_tip.text="F5 낚시  F6 논  F7 설화  F8 어탁  F9 시세"
	if state.frontier and state._season_index()==3 and state.life.active=="":hud_tip.text="F9 시세   F10 삼·장   F11 겨울 운동"
	if state.frontier and state.day<=GameState.DAYS_PER_YEAR and state.life.active=="":
		hud_tip.text="F1 진로   F4 살림  F9 시세  ] 개량"
	if state.frontier and state.day>112 and state.life.active=="":
		hud_tip.text="F1 주특기   F4 살림  F9 시세  ] 개량"
	if state.frontier and state.minute_of_day%30<8 and state.life.active=="":hud_tip.text=". 꾸미기    Ins 재배치    [ 사진    , 설정"
	if state.day%5==0: hud_tip.text="오일장 · 마을 좌판 +20%    F9 시세·소문"
	hud_route.text = ""
	if GameState.SeasonalLetter.CALLS.has(SeasonalLight.year_day(state.day)) and state.letter.last_claim != state.day:
		hud_tip.text = "T  할머니 전화  ·  음식 받기     G 지도"
	if state.civic.sick: hud_tip.text="몸살 · 동쪽 마을 솔내병원에서 진료"
	if not pin_name.is_empty():
		var delta_pin := _waypoint() - player
		if delta_pin.length() < REACH and _target_at(pin) == _target():
			_notify("%s에 도착했어요." % pin_name)
			pin_name = ""
		else:
			var octant := posmod(roundi(delta_pin.angle() / (PI / 4.0)), 8)
			var direction_name: String = ["동","남동","남","남서","서","북서","북","북동"][octant]
			hud_route.text = "%s  ·  %s쪽  %d걸음" % [pin_name+" · 대문" if _waypoint()!=pin else pin_name,direction_name,ceili(delta_pin.length() / 16.0)]
	var values: Array = [state.vitals.stamina,state.vitals.health,state.vitals.mana]
	for i in range(3):
		hud_vital_bars[i].max_value = [state.vitals.max_stamina,state.vitals.max_health,state.vitals.max_mana][i]
		hud_vital_bars[i].value = values[i]
		hud_vital_labels[i].text = "%s  %d" % [["기력","체력","마나"][i],values[i]]
	var id: String = state.guardians.active
	if not id.is_empty():
		hud_pet.text = "%s · %s · P" % [GameState.GuardianPet.SPECS[id].name,state.guardians.stage_name(id)]
	elif state.guardians.available(state.day):
		hud_pet.text = "P 아기 사방신 만나기"
	else:
		hud_pet.text = "%s와 함께" % state.companion.display_name() if not state.companion.kind.is_empty() else "첫해의 산골살이"
	hud_pet.text += "\n%s(Z) · H 탈것" % ("탑승" if state.rider.mounted else ("달리기" if state.rider.running else "걷기"))
	if not id.is_empty(): hud_pet.text += " · U 돌봄"
	var target := _target()
	hud_action.text = _world_hint(target)
	if target == 20:
		hud_action.text = "E 지하·지상 각 99층 · 입구에서 V 동굴과 승강기"
	elif target == 5:
		hud_action.text = "E: 판매소 · 판매할 품목과 수량 선택"
	elif _ready_member(target).x>=0:
		hud_action.text += "  |  Space "+GameState.Housing.NAMES[_ready_member(target).x]+" 숙련 수확"
	elif state.frontier and GameState.plot_index(target)>=0 and state.contextual_tool(target) in ["seed","water","sickle"]:
		hud_action.text+="   ·   Space 손수 하기"
	elif state.harvest_ready(target):
		hud_action.text += "  |  Space: 숙련 수확 (+1 · 마나 5)"
	if _by_jars():hud_action.text="E  장독대 살피기   ·   반짝이는 독은 다음 차례가 됐어요."
	if _by_bench():hud_action.text="C 꽃쉼터에서 10분 쉬기 · 기력 보너스" if state.yard.flower_seat(player) else "C 평상에서 10분 쉬기   ·   마침표(.) 마당 꾸미기"
	if field_view.mode>=0:hud_action.text=field_view.hint(self)
	var contextual := _by_jars() or _by_bench() or field_view.mode>=0 or target >= 0 or not _near_exit().is_empty()
	hud_action.visible = contextual
	hud_message.text = message if message_time > 0.0 else "WASD 이동 · E 작업 · R 도구 · I 가방 · F3 개간 · . 마당 · G 지도 · J 수첩"
	if state.frontier and message_time<=0.0:
		if state.dure.ready(state.day) and (target==19 or 360<=state.minute_of_day and state.minute_of_day<450):
			hud_message.text=state.dure.Names[state.dure.pending()]+"의 답례가 도착했어요   ·   End  두레 소식"
		elif state.dure.latest()<0 and target==19:
			hud_message.text="End  샘물마당 두레 소식   ·   솔내마을에서 M → J로 찾아가요."
	if _measured_message!=hud_message.text:
		_measured_message = hud_message.text
		var pixels := 12
		while pixels>9 and world_font.get_string_size(hud_message.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>hud_message.size.x:
			pixels -= 1
		if hud_message.get_theme_font_size("font_size")!=pixels:
			hud_message.add_theme_font_size_override("font_size",pixels)
	# A nearby action and fresh notification share two rows; otherwise the
	# single unobtrusive footer leaves the painted farm visible.
	hud_message.visible = not contextual or message_time > 0.0
	var two_lines := hud_action.visible and hud_message.visible
	hud_hint_panel.position.y = 272.0 if two_lines else 292.0
	hud_hint_panel.size.y = 44.0 if two_lines else 24.0
	hud_action.position.y = hud_hint_panel.position.y + 3.0
	hud_message.position.y = hud_hint_panel.position.y + (21.0 if two_lines else 3.0)

func _world_hint(target: int) -> String:
	if not _near_exit().is_empty(): return "%s  ·  E 이동" % EXIT_NAMES[_near_exit()]
	if state.frontier and target>=39:return field_view.context(self,target)
	if state.frontier and target==38:return "E 낚시 · 물조리개를 들고 R 물 뜨기"
	if target == 38: return "E/Space 낚시  ·  기력 6  ·  오늘 %d/3회 남음" % state.fishing.remaining(state.day)
	if target >= 34 and target <= 37:
		if not state.guardians.available(state.day): return ""
		return "E: %s 인연 맺기" % GUARDIAN_NAMES[target - 34]
	if state.plot_index(target) >= 0: return state.action_hint(target)
	if target == 4: return "E: 씨앗 상점 · 씨앗 종류와 수량 선택"
	if target == 31:
		var seed := "E 산더덕 씨앗" if state.forage_available(2) else "잣나무 숲"
		return "%s  ·  Q 황금 다람쥐  ·  인연 %d/4" % [seed, state.squirrel.stage]
	if target in [29,30]:
		return ("E: %s 씨앗 채집" % ("산더덕" if target == 31 else "냉이")) if state.forage_available(target - 29) else "오늘은 채집할 씨앗이 없습니다."
	if target == 19: return "Enter 집 안 · V 증축 · E 취침 · Y 툇마루 · C 휴식 · J 요리 · F2 가족" if state.frontier else "Y 툇마루 · V 증축 · C 10분 휴식 · E 취침 · J 요리 · F2 가족"
	if target == 6: return "E: 당근 1개로 사료 %d개 제작" % (2 + state.item_count("separator"))
	if target == 10: return "E: 분뇨 1개로 퇴비 제작" if state.compost_built else "E: 목재 2개로 퇴비통 설치"
	if target == 11: return "축사 강화 완료 · H 조랑말" if state.barn_upgraded else "E: 목재 2개로 축사 강화"
	if target in [8, 9]:
		match state.tree_states[target - 8]:
			GameState.TreeState.EMPTY: return "E: 묘목 심기"
			GameState.TreeState.GROWING: return "나무 성장 중 · %d초" % ceili(GameState.production_real_seconds(state.tree_timers[target - 8]))
			GameState.TreeState.MATURE: return "E: 목재와 묘목 수확"
	var house := _house_for_target(target)
	if not house.is_empty():
		var spec: Dictionary = GameState.Housing.SPECS[house]
		if state.frontier and not state.housing_built(house):
			return "E %s 건설 · %d원과 목재 %d개"%[spec.label,state.buildings.charge(house,false),spec.wood]
		if house=="coop" and state.buildings.torn:return "E 닭장 관리 · 철망을 고쳐주세요"
		if RanchVisit.ENTRIES.has(house) and state.housing_built(house):
			return "E %s 관리 · V 들어가기 · %d/%d마리" % [spec.label,state.housing_count(house),state.housing_capacity(house)]
		return "E: %s 관리 · %d/%d마리" % [spec.label,state.housing_count(house),state.housing_capacity(house)] if state.housing_built(house) else "E: %s 건설 · 목재 %d개" % [spec.label,spec.wood]
	if not state.guardians.available(state.day): return "G 지도 · E 이동 · J 수첩 · F2 인연과 가족"
	return "G 지도 · E 이동 · P 사방신 · F2 인연과 가족"

# Pixel-art primitives
func _r(x: float, y: float, w: float, h: float, tint: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(tint))

func _at(origin: Vector2, x: int, y: int, w: int, h: int, tint: String) -> void:
	_r(origin.x + x, origin.y + y, w, h, tint)

func _shadow(at: Vector2, width: float, depth: float = 7.0, alpha: float = 0.17) -> void:
	# Two flattened ink washes seat painted objects and animals on the ground.
	for k in range(2):
		var points := PackedVector2Array()
		for i in range(20):
			var angle := TAU * float(i) / 20.0
			points.append(at + Vector2(cos(angle)*width*(0.5-0.075*k),sin(angle)*depth*(0.5-0.06*k)))
		draw_colored_polygon(points,Color(0.12,0.17,0.13,alpha*(0.7 if k==0 else 0.5)))

func _object(index: int, bounds: Rect2, tint: Color = Color.WHITE) -> bool:
	return MinhwaArt.sprite(self,"world_objects",index,bounds,tint,true)

func _animal_picture(index: int, bounds: Rect2, tint: Color = Color.WHITE) -> bool:
	return MinhwaArt.sprite(self,"animals",index,bounds,tint,true)

func _crop_picture(index: int, bounds: Rect2, tint: Color = Color.WHITE) -> bool:
	return MinhwaArt.sprite(self,"crops",index,bounds,tint,true)

func _surface(index: int, bounds: Rect2, tint: Color = Color.WHITE, unit: float = 96.0) -> bool:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return false
	return MinhwaArt.tile(self,index,bounds,tint,unit)

func _ground_tint() -> Color:
	match state.season_name():
		"Summer": return Color("#f2f5dd")
		"Autumn": return Color("#eacd9a")
		"Winter": return Color("#d1e0d8")
	return Color("#e7ebdb")

func _tree_tint(season: String, pine: bool) -> Color:
	match season:
		"Autumn": return Color("#ecddc1") if pine else Color("#ffca87")
		"Winter": return Color("#bbcbd1")
	return Color("#f5f1e5")

func _path_edges(bounds: Rect2, horizontal: bool, along: float, border: float) -> Vector2:
	var half := (bounds.size.y if horizontal else bounds.size.x) * 0.5
	var center := (bounds.get_center().y if horizontal else bounds.get_center().x)
	# Keep variation within the old lane footprint: the road is decoration
	# and never changes the accessible collision map.
	var wiggle := minf(4.0,half*0.19)
	var skew := (sin(along*0.048+center*0.019)*0.68+sin(along*0.12)*0.32)*wiggle
	var swell := (sin(along*0.031+center*0.083)*0.65+sin(along*0.084)*0.35)*wiggle
	return Vector2(center-half+skew+swell-border,center+half+skew-swell+border)

func _path_vertex(horizontal: bool, along: float, across: float) -> Vector2:
	return Vector2(along,across) if horizontal else Vector2(across,along)

func _path(bounds: Rect2, border: float = 2.0) -> void:
	# Natural earthen ribbon edges rather than a rectangular paved grid.
	if not bounds.has_area(): return
	var tex := MinhwaArt.world_texture("terrain")
	var source := MinhwaArt.world_source_box("terrain",1)
	if tex == null or not source.has_area():
		draw_rect(bounds.grow(border),Color(0.69,0.59,0.42,0.58))
		draw_rect(bounds,Color("#d9c585"))
		return
	var horizontal := bounds.size.x >= bounds.size.y
	var first := bounds.position.x if horizontal else bounds.position.y
	var last := bounds.end.x if horizontal else bounds.end.y
	var size_tex := tex.get_size()
	var cursor := first
	var step := 25.0
	var repeat := 100.0
	var tint := Color("#f4e5cb")
	while cursor < last-0.01:
		var phase := fposmod(cursor,repeat)
		var next := minf(last,minf(cursor+step,cursor+repeat-phase))
		var e0 := _path_edges(bounds,horizontal,cursor,0.0)
		var e1 := _path_edges(bounds,horizontal,next,0.0)
		var fringe := maxf(2.0,border)+2.0
		var bank := Color(0.70,0.59,0.43,0.55)
		var clear := Color(bank,0.0)
		draw_polygon(PackedVector2Array([
			_path_vertex(horizontal,cursor,e0.x-fringe),_path_vertex(horizontal,next,e1.x-fringe),
			_path_vertex(horizontal,next,e1.x),_path_vertex(horizontal,cursor,e0.x)]),PackedColorArray([clear,clear,bank,bank]))
		draw_polygon(PackedVector2Array([
			_path_vertex(horizontal,cursor,e0.y),_path_vertex(horizontal,next,e1.y),
			_path_vertex(horizontal,next,e1.y+fringe),_path_vertex(horizontal,cursor,e0.y+fringe)]),PackedColorArray([bank,bank,clear,clear]))
		# UVs are normalized within the dirt tile; at the tile seam the
		# ribbon continues without changing width or lane direction.
		var t0 := phase/repeat
		var t1 := (phase+next-cursor)/repeat
		var f0 := Vector2(t0,0.10) if horizontal else Vector2(0.10,t0)
		var f1 := Vector2(t1,0.10) if horizontal else Vector2(0.10,t1)
		var f2 := Vector2(t1,0.90) if horizontal else Vector2(0.90,t1)
		var f3 := Vector2(t0,0.90) if horizontal else Vector2(0.90,t0)
		var pts := PackedVector2Array([
			_path_vertex(horizontal,cursor,e0.x),_path_vertex(horizontal,next,e1.x),
			_path_vertex(horizontal,next,e1.y),_path_vertex(horizontal,cursor,e0.y)])
		var uv := PackedVector2Array([(source.position+source.size*f0)/size_tex,(source.position+source.size*f1)/size_tex,(source.position+source.size*f2)/size_tex,(source.position+source.size*f3)/size_tex])
		draw_polygon(pts,PackedColorArray([tint]),uv,tex)
		cursor = next

func _ground_wash(center: Vector2, radius: Vector2, index: int, tint: Color, opacity: float) -> void:
	# Four overlapping fan wedges feather small areas of other original
	# grass textures into the meadow. Deterministic layout: nothing flickers.
	var tex := MinhwaArt.world_texture("terrain")
	var box := MinhwaArt.world_source_box("terrain",index)
	if tex == null or not box.has_area(): return
	var tex_size := tex.get_size()
	var middle := box.get_center()/tex_size
	var soft := Color(tint,0.0)
	var strong := Color(tint,opacity)
	for part in range(8):
		var a := TAU*float(part)/8.0
		var b := TAU*float(part+1)/8.0
		var direction_a := Vector2(cos(a),sin(a))
		var direction_b := Vector2(cos(b),sin(b))
		var u0 := (box.get_center()+direction_a*box.size*0.46)/tex_size
		var u1 := (box.get_center()+direction_b*box.size*0.46)/tex_size
		draw_polygon(PackedVector2Array([center,center+direction_a*radius,center+direction_b*radius]),PackedColorArray([strong,soft,soft]),PackedVector2Array([middle,u0,u1]),tex)

func _animal_phase(target: int) -> float:
	return ambience_phase * (0.82 if target in [12,15,32,33] else 0.58) + target*1.79

func _animal_feet(target: int, center: Vector2) -> Vector2:
	# Pure presentation: the action point, pen and gameplay state stay fixed.
	# Wide-bodied animals only move a few pixels so they never cross a rail.
	if gentle or not state.animal_owned(target): return center
	var phase := _animal_phase(target)
	var bird := target in [12,15,32,33]
	var amplitude := 14.0 if bird else (13.0 if target == 7 else 10.0)
	return center + Vector2(sin(phase)*amplitude,cos(phase*0.72+target)*4.0)

func _animal_breath(target: int) -> float:
	if gentle or not state.animal_owned(target): return 0.0
	return sin(ambience_phase*2.5+target*2.13)*0.65

func _draw() -> void:
	if mine_view!=null and mine_view.visible:return
	seasonal_scenery.sync(state.day, state.minute_of_day, state.weather_name(), ambience_phase, gentle)
	var half_view := get_viewport_rect().size / camera.zoom * 0.5
	var visible_world := Rect2(camera.get_screen_center_position() - half_view, half_view * 2.0).grow(32.0)
	_draw_land()
	if visible_world.intersects(Courtyard.bounds(state.frontier).grow(100)): Courtyard.ground(self)
	seasonal_scenery.draw_ground(self, visible_world)
	var night:=SeasonalLight.darkness(state.day,state.minute_of_day)>0.22
	YardArt.draw(self,state.yard,visible_world,ambience_phase,night,0)
	if state.season_name()=="Winter": snow_trail.draw_underfoot(self)
	seasonal_scenery.draw_air(self, visible_world)
	# The front walk includes the doorstep.
	_draw_pond()
	_draw_fishing_spot()
	_draw_pasture()
	_draw_forestry()
	if state.mushroom_day>0:
		var ready := state.day>=state.mushroom_day+3
		var mushroom:=_site("shiitake") if state.frontier else Vector2(572,495)
		MinhwaArt.sprite(self,"market_life",6 if ready else 5,Rect2(mushroom-Vector2(29,25),Vector2(58,39)),Color.WHITE,true)
		if player.distance_to(mushroom)<60:
			_station_label(mushroom-Vector2(0,28),"J 공방 · 표고 수확" if ready else "표고 · %d일 뒤" % (state.mushroom_day+3-state.day),"#fff3b7")
	_draw_feed_mill()
	_draw_compost_bin()
	_draw_barn_station()
	_draw_ranch()
	for i in range(PLOTS.size()):
		_draw_plot(_ranch_marker(i), i)
	var extra:Array=state.fields.beds if state.frontier else WEST_PLOTS
	for i in extra.size():
		_draw_plot(_ranch_marker(21+i), 4 + i)
	for i in range(FORAGE_POINTS.size()):
		_draw_forage(FORAGE_POINTS[i], i)
	if state.squirrel.eligible(state):
		_draw_squirrel(FORAGE_POINTS[2] + Vector2(-18,-6))
	if state.guardians.available(state.day):
		for i in range(GUARDIAN_POINTS.size()):
			_draw_guardian_stone(GUARDIAN_POINTS[i], i)
	_draw_jangseung(Vector2(569, 390), false)
	_draw_jangseung(Vector2(601, 390), true)
	YardArt.draw(self,state.yard,visible_world,ambience_phase,night,1)
	# Feet and building foundations use the same depth ordering. The collision
	# map remains unchanged; an actor south of a roof appears in front of it.
	var entities: Array[Dictionary] = [
		{"y":_home_body().end.y,"position":_home_body().position,"building":"home","player":false},
		{"y":_housing_body("cow").end.y,"position":_housing_body("cow").position,"building":"barn","player":false},
		{"y":MINE_GATE.y,"position":MINE_GATE,"building":"mine","player":false},
		{"y":SEEDS.y,"position":SEEDS,"building":"seeds","player":false},
		{"y":SELL.y,"position":SELL,"building":"sales","player":false},
	]
	if state.frontier:
		entities=entities.filter(func(e):return e.building not in ["seeds","sales"])
		field_view.queue(self,entities)
	if visible_world.intersects(Courtyard.bounds(state.frontier).grow(160)):
		Courtyard.queue_entities(entities,state.frontier,self)
		FamilyYard.queue(self,entities)
	for tree in GameState.FieldPlan.GREEN if state.frontier else TREES:
		entities.append({"y": tree.y, "position": tree, "player": false})
	for id in RANCH_ART:
		if state.housing_built(id):
			var body := _housing_body(id)
			entities.append({"y":body.end.y,"position":body.position,"housing":id,"player":false})
	for id in HOUSE_TARGETS:
		if not state.housing_built(id): continue
		entities.append({"y":_housing_yard(id).end.y-2,"front_rail":id,"player":false})
		var member_index := 0
		for target in GameState.Housing.SPECS[id].targets:
			for member in state.animal_members(target):
				var feet := _housing_member_feet(id,target,member_index)
				entities.append({"y":feet.y,"position":feet,"member":target,"member_index":member_index,"status":member.state,"house":id,"player":false})
				member_index+=1
	if not state.guardians.active.is_empty():
		var spirit:Vector2=state.companion.spirit_at if state.frontier else pet_at
		entities.append({"y":spirit.y,"position":spirit.round(),"pet":true,"player":false})
	if state.frontier and not state.companion.kind.is_empty():
		entities.append({"y":pet_at.y,"position":pet_at.round(),"friend":true,"player":false})
	entities.append({"y": player.y, "position": player, "player": true})
	entities.sort_custom(func(a, b): return a["y"] < b["y"])
	for entity in entities:
		if entity["player"]:
			_draw_player(entity["position"])
		elif entity.has("orchard"):field_view.draw_tree(self,entity.position,entity.orchard)
		elif entity.has("kin"):
			FamilyYard.draw(self,entity)
		elif entity.get("friend",false):
			FriendArt.draw(self,entity.position,state.companion)
		elif entity.get("pet",false):
			var face:int=state.companion.spirit_face if state.frontier else (1 if facing.x>=0 else -1)
			GuardianArt.draw_pet(self,entity.position,state.guardians.active,state.guardians.stage(state.guardians.active),ambience_phase*2.0,face,1.0)
		elif entity.has("yard") or entity.has("grove"):
			Courtyard.prop(self,entity)
		elif entity.has("front_rail"):
			var id: String = entity.front_rail
			for rail in _housing_rails(id):
				if rail.position.y >= _housing_yard(id).end.y-5: Courtyard.fence(self,rail,state.season_name()=="Winter")
		elif entity.has("member"):
			_draw_housing_member(entity.member,entity.position,entity.status,entity.member_index,entity.house)
		elif entity.has("housing"):
			_draw_housing_building(entity.housing)
			Courtyard.vent(self,entity.housing)
		elif entity.has("building"):
			match str(entity.building):
				"home":
					_draw_cottage()
					if state.winter_log.lanterns>0:_draw_snow_lantern()
					seasonal_scenery.draw_cottage(self,_home_bounds())
				"barn":
					_draw_barn()
					Courtyard.vent(self,"cow")
				"mine": _draw_mine_gate()
				"seeds": _draw_crate(SEEDS,true)
				"sales": _draw_crate(SELL,false)
		else:
			_draw_tree(entity["position"])
	_draw_atmosphere()
	if not pin_name.is_empty():
		var tip := _waypoint() + Vector2(0,-43 + roundi(2.5*sin(ambience_phase*4.0)))
		for row in range(8):
			_at(tip,row-8,row,17-2*row,1,"#614730")
			_at(tip,row-7,row,15-2*row,1,"#ffdb73")
		_at(tip,-7,-2,15,2,"#614730")
	_draw_station_labels()
	_draw_ranch_labels()
	for id in EXITS:
		var at: Vector2 = EXITS[id]
		var near := player.distance_to(at)
		draw_circle(at,9,Color("#355547b0") if near<45.0 else Color("#35554766"))
		var arrow := (MAP*0.5-at).normalized()*-1.0
		var tip := at+arrow*5.0
		draw_colored_polygon(PackedVector2Array([tip,at-arrow*3.0+arrow.orthogonal()*3.5,at-arrow*3.0-arrow.orthogonal()*3.5]),Color("#f1e4b9"))
		_station_label(at+Vector2(0,-19),EXIT_NAMES[id],"#fff1c5",184.0)
	var target := _target()
	if target >= 0 and field_view.mode<0:
		var location: Vector2 = _ranch_marker(target)
		# Small corner brackets leave the artwork and nearby actor visible.
		for side in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			var corner: Vector2 = location + side*18.0
			draw_line(corner,corner-Vector2(side.x*6.0,0),Color("#fff0ad"),1.1,true)
			draw_line(corner,corner-Vector2(0,side.y*6.0),Color("#fff0ad"),1.1,true)
		# Readable interaction badge follows the closest station, not the player.
		if _house_for_target(target).is_empty():
			_station_label(location + Vector2(18, -25), "E", "#ffe29a",0.0)
	if state.frontier:field_view.overlay(self)

func _draw_atmosphere() -> void:
	var darkness := SeasonalLight.darkness(state.day, state.minute_of_day)
	var twilight := SeasonalLight.twilight(state.day, state.minute_of_day)
	if twilight > 0.0:
		draw_rect(Rect2(-265,-272,MAP.x+265,MAP.y+410), Color(1.0, 0.69, 0.30, twilight * 0.10))
	if darkness > 0.0:
		draw_rect(Rect2(-265,-272,MAP.x+265,MAP.y+410), Color(0.13, 0.22, 0.42, darkness * 0.34))
	if darkness > 0.12:
		var bounds := _home_bounds()
		var lights: Array = [[0.72],[0.26,0.71],[0.15,0.35,0.63,0.82]][state.home_level-1]
		for fraction in lights:
			var window := bounds.position + bounds.size * Vector2(float(fraction),0.67)
			for radius in [31.0,22.0,14.0]:
				draw_circle(window,radius,Color(1,0.70,0.27,0.047*darkness))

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
	# Continue the hillside under the HUD so edge destinations remain in view.
	_r(-265, -272, MAP.x + 265, MAP.y + 410, ground)
	var meadow := Rect2(-265,-164,MAP.x+265,MAP.y+164)
	var textured := _surface(0,meadow,_ground_tint(),148.0)
	var snow := season == "Winter"
	if textured:
		# Broad irregular texture blends interrupt repetitious grass stamps.
		# The pseudo-random placements are fixed across all sessions.
		var screen_center := camera.get_screen_center_position()
		for i in range(60):
			var center := Vector2(22+posmod(i*137+31,int(MAP.x)-44),20+posmod(i*83+17,int(MAP.y)-40))
			if absf(center.x-screen_center.x)>530.0 or absf(center.y-screen_center.y)>350.0: continue
			var radius := Vector2(44+posmod(i*47,57),28+posmod(i*29,47))
			var variant := 4 if i%4==0 else (7 if i%3==0 else 0)
			_ground_wash(center,radius,variant,_ground_tint().lerp(Color("#d9cb98"),0.11 if i%2==0 else 0.0),0.52 if variant!=0 else 0.29)
		# Seasonal washes preserve the tile's brushwork while changing the palette.
		if snow:
			draw_rect(meadow,Color(0.84,0.90,0.95,0.64))
		elif season == "Autumn":
			draw_rect(meadow,Color(0.83,0.65,0.39,0.20))
	var autumn := season == "Autumn"
	for side in [-1, 1]:
		if side == -1 and player.y > 290 or side == 1 and player.y < 345:
			continue
		var edge := -164 if side < 0 else int(MAP.y)
		var hillside := Rect2(-265,edge-108 if side < 0 else edge,MAP.x+265,108 if side < 0 else 138)
		draw_rect(hillside,Color("#a7bec4" if snow else ("#947742" if autumn else "#426c53")))
		if textured:
			_surface(6,hillside,Color("#bdc4c4" if snow else ("#c6a47d" if autumn else "#9fae99")),104.0)
			# Mountain border is scenery only. Keep travel entrances at existing map coordinates.
			for row in range(1 if state.frontier else 2):
				for x in range(-285+row*43,int(MAP.x)+40,110 if state.frontier else 82):
					if absf(float(x)-player.x) > 780:
						continue
					var h := 54.0+float(posmod(x*7+row*21,30))
					var foot := float(edge+((row-1)*48+4 if side<0 else 74+row*52))
					var tint := _tree_tint(season,true).darkened(0.12 if row==0 else 0.0)
					_object(4,Rect2(float(x)-37.0,foot-h,74.0,h),tint)
			continue
		for row in range(3):
			var shade: String = (["#869ea7","#729394","#456d72"] if snow else (["#9f6732","#80533a","#674539"] if autumn else ["#457759","#365f53","#264e46"]))[row]
			for x in range(-280, int(MAP.x)+25, 36):
				if absf(float(x)-player.x) > 780:
					continue
				var h := 26 + posmod(x * 7 + row * 17, 31)
				var foot := edge + ((row-2)*36 + 7 if side < 0 else 58+row*36)
				var center := x + (row%2)*17
				for j in range(7):
					var half := 3 + j*3
					var top := foot-h+floori(h*j/7.0)
					_r(center-half,top,half*2,10,shade)
					if j in [1,3,5]:
						_r(center-half,top,half+3,3,"#dce9df" if snow else ("#c6803f" if autumn else "#5a8c65"))
				_r(center-3,foot+2,6,7,"#614b38")
	if textured:
		# Moss, low wildflowers and small stones, away from interaction centres.
		for p in [Vector2(73,93),Vector2(200,76),Vector2(476,128),Vector2(668,104),Vector2(846,118),Vector2(910,227),Vector2(1355,112),Vector2(104,574),Vector2(245,591),Vector2(402,601),Vector2(615,541),Vector2(906,551),Vector2(1357,568)]:
			_ground_wash(p,Vector2(25,15),4,_ground_tint(),0.77)
			_object(7,Rect2(p-Vector2(16,22),Vector2(32,25)),Color("#e8e5d7"))
		for p in [Vector2(21,107),Vector2(46,284),Vector2(-136,204),Vector2(132,-46),Vector2(476,183),Vector2(669,162),Vector2(821,217),Vector2(909,87),Vector2(1407,206),Vector2(334,544),Vector2(573,585),Vector2(836,567),Vector2(918,613),Vector2(1400,513)]:
			var shrub_color := Color("#d0d7d2") if snow else _ground_tint()
			_object(12,Rect2(p-Vector2(18,25),Vector2(36,29)),shrub_color)
	else:
		for y in range(-164, int(MAP.y), 16):
			for x in range(-265, int(MAP.x), 16):
				var v := (x * 41 + y * 67 + (x * y) / 256) as int
				if posmod(v, 11) < 3:
					_r(x + 2, y + 9, 2, 3, grass)
					_r(x + 5, y + 7, 1, 4, grass)
				if posmod(v, 37) == 0:
					_r(x + 10, y + 3, 2, 2, flower)
	# Paths with dark edging and a light worn center.
	_path(Rect2(348,Courtyard.gate(state.frontier).y-11,48,45),3.0)
	_path(Rect2(-265,375,MAP.x+265,46),2.0)
	_path(Rect2(569,417,41,73),3.0)
	_path(Rect2(569,473,198,31),2.0)
	if not textured:
		for x in range(12,int(MAP.x),36):
			_r(x,389+(x%19),3,2,"#c5b178")
	# A footpath winds north beside the pond towards the ore cave.
	var fork := 618 if state.frontier else 596
	_path(Rect2(fork,179,28,203),1.5)
	_path(Rect2(fork+12,179,762-fork,28),1.5)
	# Wide shared gates link each building to the central ranch road.
	for id in RANCH_ART:
		if _yard_coop(id):continue
		var p: Vector2 = _ranch_entrance(id)
		if p.y+66<382:_path(Rect2(p.x-19,p.y+66,38,382-p.y-66),1.0)
		elif p.y>488:_path(Rect2(p.x-19,418,38,p.y-488),1.0)
	# Compact dirt lanes connect the barn, feed mill, compost bin and forest.
	var mill:=_ranch_marker(6)
	var post:=_ranch_marker(11)
	_path(Rect2(minf(mill.x,post.x),mill.y,absf(mill.x-post.x)+6,20),1.0)
	_path(Rect2(post.x-6,minf(post.y,mill.y)+6,21,absf(post.y-mill.y)+26),1.0)
	_path(Rect2(321,419,26,59),1.0)
	_path(Rect2(347,454,191,31),1.0)
	# West field connects to the road by a small gravel track.
	_path(Rect2(137,420,20,24),1.0)
	if textured:
		# A shared soft ground seam around the clearly separated farmland
		# parcels. The plot edges themselves remain visible for exact work.
		_ground_wash(Vector2(147,474),Vector2(111,61),4,Color("#d0c7a0"),0.64)
	else:
		_r(50,425,194,98,"#688e52")
		_r(53,428,188,92,"#8ca66a")
		_r(392,249,112,105,"#799665")
		_r(397,253,102,96,"#6e9757")
	for x in range(36, 930, 52):
		_r(x, 574 + (x % 13), 3, 4, "#f1d685")
		_r(x + 3, 578 + (x % 13), 2, 3, "#608f49")

func _draw_ranch() -> void:
	for id in RANCH_ART:
		var p:=_ranch_entrance(id)
		var r := _housing_yard(id)
		if not _yard_coop(id):_ground_wash(p+Vector2(0,4),Vector2(109,91),0,Color("#e5e9ce"),0.56)
		if not state.housing_built(id):
			_draw_ranch_site(_housing_body(id).merge(r),p)
			continue
		var coop: bool = id == "coop"
		var pasture: bool = id == "grazing"
		draw_rect(r,Color("#a58a5c" if coop else "#82965f"))
		_surface(1 if coop else 0,r.grow(-2),_ground_tint(),76.0)
		if not coop:
			_ground_wash(r.get_center(),Vector2(37,70),1,Color("#f0dcbe"),0.76)
		for rail in _housing_rails(id):
			if rail.position.y < r.end.y-5: Courtyard.fence(self,rail,state.season_name()=="Winter")
		if coop:
			# The raised coop includes a ramp and hanging drinker. This low
			# green grain pan is outside, between the two feeding groups.
			var pan := r.position+(Vector2(16,10) if _yard_coop(id) else Vector2(38,14))
			_shadow(pan,21,5)
			_at(pan,-10,-6,20,6,"#395848")
			_at(pan,-9,-3,18,4,"#638460")
			_at(pan,-9,-5,18,3,"#d7ab60")
			_at(pan,-10,-3,20,1,"#a8bd7c")
			for rib in [-6,0,6]: _at(pan,rib,-6,1,6,"#45654c")
		else:
			var trough := r.position+Vector2(32,7)
			_at(trough,0,0,18,9,"#795438")
			_at(trough,1,1,16,6,"#c1925c")
			_at(trough,2,2,14,4,"#6293a5")
			_at(trough,3,3,10,1,"#c7e7df")
		if pasture:
			# A pair of orchard trees frames the hanok and leaves its gate clear.
			for side in [-1,1]:
				var at := p+Vector2(side*85,-23)
				var size := Vector2(70,91) if side==1 else Vector2(56,66)
				var bounds := Rect2(at-Vector2(size.x*0.5,size.y),size)
				_shadow(at,size.x*0.73,8)
				var spring := state.season_name()=="Spring"
				if not spring or not MinhwaArt.sprite(self,"ranch_front",3,bounds,Color.WHITE,true,side<0):
					_object(5,bounds,_tree_tint(state.season_name(),false))
			for offset in [Vector2(9,68),Vector2(163,16),Vector2(115,81)]:
				_object(13,Rect2(r.position+offset-Vector2(6,9),Vector2(17,13)),_ground_tint())
	for p in [Vector2(611,397),Vector2(902,397),Vector2(1123,397)]:
		_road_post(p)
		_station_label(p + Vector2(0,-28),"축사 →" if p.x<1000 else "동쪽 목장","#fff1c0",124.0)

func _draw_ranch_site(site: Rect2,p: Vector2) -> void:
	# Low survey stakes and a paper elevation distinguish a buildable plot.
	draw_rect(site,Color(0.78,0.69,0.43,0.11))
	for corner in [site.position,site.end,Vector2(site.position.x,site.end.y),Vector2(site.end.x,site.position.y)]:
		_shadow(corner,9,4)
		_at(corner,-2,-10,5,11,"#79583b")
		_at(corner,-1,-10,2,10,"#d0a767")
		_at(corner,-2,-10,5,3,"#f3c283")
	for x in range(int(site.position.x)+5,int(site.end.x)-6,14):
		_at(Vector2(x,site.position.y),0,-4,7,1,"#e6cd92")
		_at(Vector2(x,site.end.y),0,-4,7,1,"#e6cd92")
	for y in range(int(site.position.y)+3,int(site.end.y)-7,14):
		_at(Vector2(site.position.x,y),0,0,1,7,"#e6cd92")
		_at(Vector2(site.end.x,y),0,0,1,7,"#e6cd92")
	var board := p-Vector2(0,35)
	_shadow(board,48,9)
	for x in [-14,11]:
		_at(board,x,-16,4,17,"#735536")
		_at(board,x,-16,2,16,"#cb9d5d")
	_at(board,-20,-35,40,25,"#704832")
	_at(board,-19,-34,38,22,"#c29159")
	_at(board,-17,-32,34,18,"#eddbb0")
	_at(board,-8,-24,16,8,"#59807a")
	_at(board,-6,-23,12,6,"#eddbb0")
	_at(board,-2,-21,4,5,"#59807a")
	for i in range(6): _at(board,-11+2*i,-24-i,22-4*i,1,"#59807a")
	for i in range(4):
		var log_at := board+Vector2(-48+(i%2)*5,7-i*5)
		_at(log_at,0,0,27,5,"#805438")
		_at(log_at,0,0,25,2,"#d3a367")
		_at(log_at,23,0,4,4,"#edc38a")

func _draw_housing_building(id: String) -> void:
	var body := _housing_body(id)
	var p := body.get_center()
	var level := state.housing_level(id)
	var size := Vector2(184,112) if level>1 else Vector2(124,89)
	if _yard_coop(id):size=Vector2(78,51)
	var bounds := Rect2(Vector2(p.x-size.x*0.5,body.end.y-size.y),size)
	_shadow(Vector2(p.x,body.end.y),size.x*0.91,16)
	if not MinhwaArt.ranch_sprite(self,id,level,bounds):
		if _yard_coop(id):
			draw_rect(body,Color("#c2a077"))
			draw_rect(Rect2(body.position-Vector2(3,5),Vector2(68,10)),Color("#a05b49"))
			_at(body.position,22,10,18,20,"#6c563c")
			return
		# Complete original fallback: use distinct roof styles and a communal door.
		_at(body.position,0,8,138,52,"#c2a077")
		_at(body.position,0,53,138,7,"#857960")
		for x in range(5,134,11): _at(body.position,x,16,2,37,"#a98761")
		var roof := str(RANCH_COLORS[id])
		var poly := PackedVector2Array([body.position+Vector2(-7,13),body.position+Vector2(22,-25),body.position+Vector2(117,-25),body.position+Vector2(145,13)])
		draw_colored_polygon(poly,Color(roof))
		draw_polyline(poly,Color("#675343"),2.0,true)
		for x in range(10,137,11):
			draw_line(body.position+Vector2(x,10),body.position+Vector2(25+x*0.68,-23),Color("#d0af83"),0.8,true)
		_at(body.position,51,26,36,34,"#6c563c")
		_at(body.position,55,28,28,32,"#514c3b")
		_at(body.position,15,25,20,19,"#6a6b4b")
		_at(body.position,102,25,20,19,"#6a6b4b")

# Feed in two ranks around an open aisle. In the other yards, stagger
# species and alternate the two sides of the gate as residents move in.
const FEEDING_SLOTS := [Vector2(26,34),Vector2(108,33),Vector2(29,12),Vector2(105,55),Vector2(24,56),Vector2(106,11)]
const GRAZING_SLOTS := [Vector2(62,33),Vector2(166,63),Vector2(25,74),Vector2(130,39),Vector2(64,65),Vector2(168,31),Vector2(24,42),Vector2(128,71)]
const ROAMING_SLOTS := [Vector2(58,41),Vector2(158,68),Vector2(133,29),Vector2(23,61),Vector2(65,69),Vector2(169,40),Vector2(21,30),Vector2(119,57)]

func _housing_member_feet(id: String,target: int,index: int) -> Vector2:
	var cow := id=="cow"
	var bird := id=="coop"
	var slots := FEEDING_SLOTS if cow else (ROAMING_SLOTS if bird else GRAZING_SLOTS)
	if _yard_coop(id):slots=[Vector2(18,28),Vector2(61,24)]
	var feet: Vector2 = _housing_yard(id).position+slots[index]
	if not gentle:
		var phase := ambience_phase*(0.9 if bird else 0.49)+float(index)*2.4+float(target)
		var stride := 1.2 if cow else (3.0 if bird else 2.0)
		feet += Vector2(sin(phase),cos(phase*0.77)*0.65)*stride
	return feet

func _housing_member_size(id: String) -> Vector2:
	if _yard_coop(id):return Vector2(20,17)
	var count := state.housing_count(id)
	if id=="cow": return Vector2(37,32) if count<=2 else Vector2(25,19)
	var size := Vector2(27,22) if id=="coop" else Vector2(31,28)
	return size+Vector2(4,3) if count<=4 else size

func _draw_housing_member(target: int,p: Vector2,status: int,index: int,id: String) -> void:
	var cow := id=="cow"
	var bird := id=="coop"
	var size := _housing_member_size(id)
	var phase := ambience_phase*(0.90 if bird else 0.49)+float(index)*2.4+target
	var inward: bool = p.x < _housing_yard(id).get_center().x
	var flip := inward if cow or gentle else cos(phase)>0.0
	if not gentle:
		size.y += sin(phase*2.1)*0.6
		if bird: size.y -= maxf(0.0,sin(phase*3.3)-0.69)*6.0
	_shadow(p,size.x*0.8,5,0.21)
	if not MinhwaArt.sprite(self,"animals",int(MINHWA_RANCH_ICONS.get(target,0)),Rect2(p-Vector2(size.x/2,size.y-1),size),Color.WHITE,true,flip):
		if target==7: _draw_cow(p)
		else: _draw_ranch_animal(target,p)
	if status==GameState.CowState.READY:
		var cue := p+Vector2((1 if inward else -1)*size.x*0.46,-size.y*0.74)
		draw_circle(cue,3.5,Color("#f8df91"))
		draw_circle(cue,2.0,Color("#43865c"))

func _road_post(p: Vector2) -> void:
	_shadow(p+Vector2(0,13),19,4,0.15)
	draw_line(p+Vector2(0,-10),p+Vector2(0,12),Color("#73563b"),4.0,true)
	draw_line(p+Vector2(-1,-10),p+Vector2(-1,11),Color("#bd9969"),1.0,true)
	# A compact wooden directional board remains visible even with no label.
	var board := PackedVector2Array([p+Vector2(-12,-12),p+Vector2(8,-12),p+Vector2(14,-7),p+Vector2(8,-2),p+Vector2(-12,-2)])
	draw_colored_polygon(board,Color("#694d36"))
	var face := PackedVector2Array([p+Vector2(-10,-11),p+Vector2(7,-11),p+Vector2(12,-7),p+Vector2(7,-3),p+Vector2(-10,-3)])
	draw_colored_polygon(face,Color("#c0a078"))
	draw_line(p+Vector2(-7,-10),p+Vector2(7,-10),Color("#e3c99d"),0.8,true)
	draw_line(p+Vector2(-5,-7),p+Vector2(6,-7),Color("#604d37"),1.4,true)
	draw_line(p+Vector2(3,-10),p+Vector2(7,-7),Color("#604d37"),1.0,true)
	draw_line(p+Vector2(3,-4),p+Vector2(7,-7),Color("#604d37"),1.0,true)

func _draw_ranch_animal(target: int, p: Vector2) -> void:
	var owned := state.animal_owned(target)
	var bird := target in [12,15,32,33]
	var w := 38.0 if bird else (42.0 if target == 16 else 58.0)
	var h := 34.0 if bird else (36.0 if target == 16 else 49.0)
	_shadow(p, w*0.85, 8,0.22 if owned else 0.12)
	var breath := _animal_breath(target)
	var painted := MinhwaArt.sprite(self,"animals",int(MINHWA_RANCH_ICONS.get(target,0)),Rect2(p-Vector2(w*0.5,h+breath-2.0),Vector2(w,h+breath)),Color.WHITE if owned else Color(0.7,0.76,0.64,0.62),true,owned and not gentle and cos(_animal_phase(target)) < -0.08)
	if not painted:
		_at(p, -17, -2, 34, 6, "#719b61")
		match target:
			12: _draw_chicken(p)
			13: _draw_sheep(p)
			14: _draw_goat(p)
			15: _draw_duck(p)
			16: _draw_angora(p)
			17: _draw_alpaca(p)
			18: _draw_pig(p)
			32: _draw_silkie(p)
			33: _draw_pheasant(p)
	if not state.animal_owned(target):
		# Muted preview plus lock icon: no animal is active until the pen is built.
		if not painted: draw_rect(Rect2(p - Vector2(24, 41), Vector2(48, 44)), Color(0.57, 0.66, 0.47, 0.5))
		if player.distance_to(_ranch_marker(target)) > 106.0: return
		_at(p, -7, 9, 14, 11, "#4d674e")
		_at(p, -5, 5, 10, 5, "#4d674e")
		_at(p, -3, 6, 6, 4, "#9cb480")
		_at(p, -1, 12, 2, 4, "#ddc782")
		return
	var info: Dictionary = GameState.LIVESTOCK[target]
	var animal_status := state.animal_state(target)
	if animal_status != 2 and player.distance_to(_ranch_marker(target)) > 105.0: return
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
	_at(p, -11, -15, 20, 13, "#916244")
	_at(p, -8, -17, 16, 15, "#be8a55")
	_at(p, -14, -17, 6, 8, "#594b39")
	_at(p, 5, -20, 8, 10, "#be8a55")
	_at(p, 6, -23, 3, 6, "#aa5342")
	_at(p, 10, -22, 3, 5, "#b64f40")
	_at(p, 12, -16, 5, 3, "#e7ad52")
	_at(p, 9, -18, 2, 2, "#524538")
	_at(p, -2, -3, 2, 5, "#c58942")
	_at(p, 4, -3, 2, 5, "#c58942")
	_at(p, -5, -11, 8, 5, "#a36c45")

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
	_at(p, -16, -19, 29, 15, "#434442")
	_at(p, -14, -21, 25, 15, "#5b5a53")
	_at(p, -18, -21, 5, 7, "#434442")
	_at(p, 9, -22, 10, 14, "#4a4c48")
	_at(p, 9, -27, 3, 7, "#7d7163")
	_at(p, 16, -28, 3, 7, "#7d7163")
	_at(p, 14, -20, 2, 2, "#e9d4a7")
	_at(p, 17, -13, 5, 4, "#66615b")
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
	_at(p, -17, -17, 32, 14, "#464245")
	_at(p, -14, -20, 28, 15, "#5a5755")
	_at(p, -10, -21, 17, 5, "#6d6a64")
	_at(p, 10, -19, 12, 13, "#575453")
	_at(p, 9, -24, 5, 8, "#736464")
	_at(p, 18, -23, 5, 7, "#736464")
	_at(p, 15, -16, 2, 2, "#e3d2b4")
	_at(p, 18, -12, 8, 6, "#856d68")
	_at(p, 20, -10, 2, 2, "#785e5a")
	_at(p, 24, -10, 1, 2, "#785e5a")
	_at(p, -20, -17, 4, 3, "#61554f")
	_at(p, -21, -20, 3, 4, "#61554f")
	for x in [-13, -5, 6, 12]:
		_at(p, x, -5, 4, 7, "#4a4343")

func _draw_silkie(p: Vector2) -> void:
	_at(p, -14,-14,25,13,"#342f39")
	_at(p, -12,-18,21,15,"#514956")
	_at(p, -16,-18,7,11,"#4e4350")
	_at(p, 4,-24,11,13,"#5e5360")
	_at(p, 5,-28,9,8,"#655c69")
	_at(p, 10,-20,2,2,"#ecdab2")
	_at(p, 14,-17,5,3,"#74616a")
	_at(p, -7,-12,9,6,"#716473")
	_at(p, -5,-2,4,4,"#514552")
	_at(p, 3,-2,4,4,"#514552")

func _draw_pheasant(p: Vector2) -> void:
	_at(p,-29,-8,22,3,"#865e3e")
	_at(p,-23,-11,19,3,"#b68d57")
	_at(p,-13,-16,26,13,"#b17c45")
	_at(p,-10,-18,19,13,"#d5a35d")
	_at(p,-7,-13,12,7,"#986342")
	for x in [-6,-1,4]:
		_at(p,x,-12,2,3,"#e6bc78")
	_at(p,8,-23,9,13,"#5d6957")
	_at(p,8,-17,10,3,"#f4e4c3")
	_at(p,13,-22,4,5,"#a84f45")
	_at(p,14,-21,2,2,"#312d2a")
	_at(p,17,-19,5,3,"#c8ac68")
	_at(p,-3,-3,2,5,"#9a784b")
	_at(p,4,-3,2,5,"#9a784b")

func _draw_ranch_labels() -> void:
	var active := _house_for_target(_target())
	for id in HOUSE_TARGETS:
		var p:=_ranch_entrance(id)
		var built := state.housing_built(id)
		var spec: Dictionary = GameState.Housing.SPECS[id]
		if player.distance_to(p)>115.0: continue
		var label: String = "%s · %d/%d마리" % [spec.label,state.housing_count(id),state.housing_capacity(id)] if built else "%s 부지 · 목재 %d" % [spec.label,spec.wood]
		if id=="coop" and state.buildings.torn:label="철망 손상 · 수리 필요"
		elif id=="coop" and state.buildings.reinforced:label+=" · 보강"
		if active==id: label = "E  " + label
		var at := _housing_body(id).get_center()-Vector2(0,51 if _yard_coop(id) else 33)
		if absf(player.x-at.x)<64 and player.y>at.y-6 and player.y<at.y+60:
			at.y = player.y-65
		_station_label(at,label,"#fff1c0",0.0)

func _draw_pasture() -> void:
	var yard := _housing_yard("cow")
	if not state.housing_built("cow"):
		_draw_ranch_site(_housing_body("cow").merge(yard),_ranch_entrance("cow"))
		return
	draw_rect(yard,Color("#997a53"))
	_surface(1,yard.grow(-1),Color("#ead5b7"),78)
	# Open through-lane, flanked by concrete feed curbs and loose straw.
	var lane := Rect2(yard.position+Vector2(48,0),Vector2(34,69))
	_surface(1,lane,Color("#ecdfc5"),63)
	for x in [int(lane.position.x)+5,int(lane.end.x)-6]:
		_r(x,int(lane.position.y)+1,3,68,"#8965423f")
		_r(x+1,int(lane.position.y)+1,1,68,"#f5d09c80")
	for x in [int(lane.position.x)-6,int(lane.end.x)]:
		var top := int(yard.position.y)
		_r(x,top,6,69,"#766749")
		_r(x+1,top,4,69,"#bdac88")
		_r(x+1,top,1,69,"#e3d5b0")
		var edge: int = x-4 if x<lane.position.x else x+9
		_r(edge-3,top+4,7,60,"#c79651")
		for j in range(28):
			var straw := Vector2(edge+(j*7)%11-5,top+5+(j*13)%57)
			_at(straw,0,0,3,2,"#f0ce7f" if j%3 else "#987342")
	for rail in _housing_rails("cow"):
		if rail.position.y < yard.end.y-5: Courtyard.fence(self,rail,state.season_name()=="Winter")

func _draw_barn() -> void:
	if not state.housing_built("cow"):return
	var p := BARN.position+_cow_offset()
	var level := state.housing_level("cow")
	var size := Vector2(179,106) if level>1 else Vector2(124,86)
	var bounds := Rect2(Vector2(BARN.get_center().x-size.x*0.5,BARN.end.y-size.y)+_cow_offset(),size)
	_shadow(p+Vector2(66,68),size.x*0.9,15)
	if MinhwaArt.ranch_sprite(self,"cow",level,bounds) or _object(1,bounds):
		if state.barn_upgraded:
			var seal := p+Vector2(115,48)
			draw_circle(seal,5,Color("#e4cf93"))
			draw_circle(seal,3,Color("#54887a"))
		return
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
	var p := _ranch_marker(6)
	_shadow(p+Vector2(0,4),36,8)
	if _object(10,Rect2(p-Vector2(19,38),Vector2(38,43))):
		return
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
	_shadow(p,49,8)
	var breath := _animal_breath(7)
	var painted := MinhwaArt.sprite(self,"animals",0,Rect2(p-Vector2(28,39+breath),Vector2(56,42+breath)),Color.WHITE,true,not gentle and cos(_animal_phase(7))< -0.08)
	if not painted:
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
	if state.cow_state!=2 and player.distance_to(_ranch_entrance("cow"))>108.0: return
	if painted: p.y -= 12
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
	_ground_wash(Vector2(469,466),Vector2(82,40),4,_ground_tint(),0.67)
	for i in range(FOREST_PLOTS.size()):
		var p: Vector2 = _ranch_marker(8+i)
		_at(p, -23, -18, 46, 36, "#697a4c")
		_at(p, -20, -15, 40, 30, "#a07850")
		_at(p,-18,-13,36,26,"#b48e5b")
		_surface(2,Rect2(p-Vector2(18,13),Vector2(36,26)),Color("#ecd2aa"),54.0)
		_at(p,-13,5,6,2,"#8d6f48")
		_at(p, 7, -6, 8, 2, "#957149")
		match state.tree_states[i]:
			0:
				if not _object(14,Rect2(p-Vector2(15,14),Vector2(30,19))):
					_at(p, -2, -4, 4, 4, "#72513c")
					_at(p, 4, 1, 4, 3, "#a98b59")
			1:
				if not _object(4,Rect2(p-Vector2(14,29),Vector2(28,31)),_tree_tint(state.season_name(),true)):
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
	var p := _ranch_marker(10)
	_shadow(p+Vector2(0,7),54,15,0.31)
	if not state.compost_built:
		# Only a ribboned marker, loose leaves, timber and a borrowed spade.
		# The interaction label appears on approach in _draw_station_labels.
		_at(p,-19,-20,4,25,"#50372a")
		_at(p,-18,-19,2,23,"#b9824c")
		_at(p,-18,-19,2,2,"#f2c686")
		_at(p,-19,-16,12,4,"#ac3d2d")
		_at(p,-16,-16,8,2,"#ef6640")
		_at(p,-9,-14,4,4,"#ce462f")
		_at(p,-20,-16,4,3,"#f18c52")
		_at(p,-12,-3,29,10,"#62422a")
		_at(p,-7,-7,16,4,"#6d502e")
		for leaf in [Vector2(-10,-2),Vector2(-5,-6),Vector2(1,-8),Vector2(6,-5),Vector2(11,-2),Vector2(4,1),Vector2(18,8),Vector2(-1,12)]:
			_at(p+leaf,0,0,6,3,"#8b5222")
			_at(p+leaf,0,-1,4,3,"#d48834")
			_at(p+leaf,1,-1,3,1,"#ffcc60")
		# The steel blade is sunk into the leaf pile.
		_at(p,9,-6,11,12,"#403b33")
		_at(p,10,-5,9,9,"#747776")
		_at(p,11,-5,3,8,"#bec9bf")
		_at(p,9,-1,2,6,"#694425")
		_at(p,17,2,5,4,"#694425")
		_at(p,13,-17,4,15,"#4f3629")
		_at(p,14,-16,2,12,"#e8ad68")
		_at(p,10,-24,10,3,"#533125")
		_at(p,11,-23,8,1,"#ff9964")
		_at(p,10,-21,3,5,"#ad452d")
		_at(p,17,-21,3,5,"#ad452d")
		_at(p,11,-17,8,2,"#873923")
		for i in 3:
			var plank := p+Vector2(-23+i*2,7-i*4)
			_at(plank,0,0,26,5,"#54351f")
			_at(plank,1,1,24,3,"#b07039")
			_at(plank,1,1,21,1,"#efbb78")
			_at(plank,21,1,2,2,"#f6d18f")
			_at(plank,6,0,2,4,"#685138")
			_at(plank,7,0,1,4,"#ded19c")
		return
	# Those same boards form a slatted box once built.
	_at(p,-20,-20,40,30,"#4d3426")
	_at(p,-19,-19,38,3,"#c3874f")
	_at(p,-18,-19,36,1,"#e0b773")
	_at(p,-16,-13,32,12,"#574229")
	_at(p,-11,-15,16,5,"#665031")
	for leaf in [Vector2(-15,-10),Vector2(-11,-14),Vector2(-5,-9),Vector2(0,-14),Vector2(7,-11),Vector2(10,-6)]:
		_at(p+leaf,0,0,6,3,"#6e793f")
		_at(p+leaf,1,-1,4,2,"#b9b659")
		_at(p+leaf,4,-2,2,1,"#dfb267")
	for x in [-20,15]:
		_at(p,x,-22,5,32,"#4b2e1e")
		_at(p,x+1,-21,3,30,"#99613b")
		_at(p,x+1,-21,3,3,"#edc088")
	for y in [-5,0,5]:
		_at(p,-19,y,38,4,"#a66738")
		_at(p,-19,y,38,1,"#db9d60")
		_at(p,-10,y+2,8,1,"#8a4830")
		_at(p,8,y+2,5,1,"#7b452b")
	for x in [-18,13]:
		_at(p,x,-7,5,18,"#5a341f")
		_at(p,x+1,-7,3,17,"#cd9253")
		_at(p,x+1,-7,3,2,"#f2c88e")
		_at(p,x+2,-3,1,2,"#574334")
		_at(p,x+2,6,1,2,"#574334")

func _draw_barn_station() -> void:
	if not state.housing_built("cow"):return
	# A low upgrade marker leaves the through-lane in front of the barn open.
	var p := _ranch_marker(11)
	_shadow(p+Vector2(0,4),22,6)
	_at(p,-10,-5,20,11,"#70533d")
	_at(p,-9,-5,18,9,"#be935f")
	_at(p,-8,-4,16,7,"#527f87" if state.barn_upgraded else "#926c43")
	_at(p,-4,-2,8,2,"#ecd197")
	_at(p,-1,-3,2,5,"#ecd197")
	for x in [-9,7]: _at(p,x,-4,2,7,"#d3b886")

func _station_label(p: Vector2, text: String, tint: String = "#fff1c0", radius: float = 120.0) -> void:
	var alpha := 1.0
	if radius > 0.0:
		alpha = clampf((radius-player.distance_to(p))/(radius*0.32),0.0,1.0)
		if alpha <= 0.0: return
	var font: Font = world_font
	var size := 10
	var w := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x) + 8.0
	var x := roundf(p.x - w * 0.5)
	# Understated translucent ink wash; text outline keeps it legible
	# against detailed grass without opaque billboard-like labels.
	draw_rect(Rect2(x,p.y,w,13),Color(0.10,0.21,0.17,alpha*0.56))
	var at := Vector2(x+4,p.y+10)
	draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,2,Color(0.08,0.16,0.12,alpha*0.94))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(Color(tint),alpha))

func _draw_mine_gate() -> void:
	var p := MINE_GATE
	_shadow(p,75,10)
	if _object(11,Rect2(p-Vector2(43,67),Vector2(86,69))):
		return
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
	_station_label(Vector2(147, 415), "서쪽 경작지", "#c9ea9d",112.0)
	_station_label(Vector2(482, 213), "텃밭", "#c9ea9d",102.0)
	_station_label(Vector2(632 if state.frontier else 610, 324), "광산 ↑", "#a1e9ee",115.0)
	_station_label(MINE_GATE + Vector2(0, 11), "광산", "#9ceadf",136.0)
	if _target()==19 and not (farm_camera.active or site_editor.active):
		var title:String=state.interior.FINISH[state.interior.finish] if state.frontier and state.interior.finish>0 else HomeWings.NAMES[HomeWings.level(state)-1]
		_station_label(_ranch_marker(19)+Vector2(52,-5),title,"#ffe29a")
	if state.frontier:_station_label(_site("well")+Vector2(0,8),"우물","#b3edff",95.0)
	else:
		_station_label(SEEDS + Vector2(0, 12), "씨앗 상점", "#c9ea9d")
		_station_label(SELL + Vector2(0, 12), "판매소", "#ffcd8f")
	_station_label(_ranch_marker(6) + Vector2(0, 12), "사료 작업대")
	if _target()==11:
		_station_label(_ranch_marker(11) + Vector2(0,-65), "축사 강화" if not state.barn_upgraded else "강화 축사", "#fff1c0",0.0)
	_station_label(_ranch_marker(10) + Vector2(0, -38), "퇴비통" if state.compost_built else "퇴비통 설치")
	for i in range(FOREST_PLOTS.size()):
		var p: Vector2 = _ranch_marker(8+i)
		_station_label(p + Vector2(0, 12), "나무 %d" % (i + 1), "#c9ea9d",84.0)

func _draw_snow_lantern()->void:
	var b:=_home_bounds()
	var p:=(b.end-Vector2(28,43)).round()
	draw_circle(p,19.0+1.5*sin(ambience_phase*2),Color("ffe59d34"))
	_at(p,-1,-18,2,12,"#583522")
	_at(p,-7,-7,14,14,"#9b3f36")
	_at(p,-5,-8,10,16,"#ff9664")
	_at(p,-3,-6,6,12,"#ffce7b")
	_at(p,-1,-5,2,10,"#fff5cb")
	_at(p,-4,-1,8,2,"#fff5cb")
	_at(p,-5,-10,10,3,"#564354")
	_at(p,-5,7,10,3,"#564354")
	_at(p,-1,10,2,6,"#e86949")

func _draw_cottage() -> void:
	var p := HOUSE.position+_ranch_marker(19)-SLEEP
	var bounds := _home_bounds()
	_shadow(Vector2(_ranch_marker(19).x,bounds.end.y),bounds.size.x*0.94,16)
	if state.frontier and state.interior.finish>0:
		preload("res://scripts/villa.gd").paint(self,bounds,state.interior.finish)
		return
	if HomeWings.level(state)>3:
		HomeWings.facade(self,HomeWings.level(state),bounds,ambience_phase)
		return
	if MinhwaArt.sprite(self,"homesteads",state.home_level-1,bounds) or _object(0,bounds):
		if state.home_level>=2:
			_object(15,Rect2(bounds.end-Vector2(9,22),Vector2(30,22)))
		if state.home_level>=3:
			MinhwaArt.sprite(self,"porch_objects",3,Rect2(bounds.position.x+12,bounds.end.y-24,28,26))
		return
	# 강원 산촌 기와집: 자연석 기단, 회벽과 목구조, 곡선 처마, 한지 창호.
	_at(p,-11,8,174,72,"#789360")
	_at(p,-5,61,162,14,"#746f61")
	for x in range(-4,153,12):
		_at(p,x,64,10,7,"#a49b84")
		_at(p,x+1,64,7,2,"#c9c0a8")
	_at(p,0,23,152,40,"#e5d2aa")
	for x in [1,38,75,112,149]:
		_at(p,x,22,4,42,"#715741")
		_at(p,x+1,24,1,38,"#bc9a71")
	_at(p,1,28,150,4,"#967754")
	_at(p,1,60,150,4,"#967754")
	# Dark slate roof band and raised ends.
	for y in range(-30,28,4):
		var t := float(y+30)/58.0
		var width := roundi(118+58*t)
		var left := 76-width/2.0
		_r(p.x+left,p.y+y,width,4,"#434d53" if y%8==2 else "#59666a")
		for x in range(0,width,8):
			_r(p.x+left+x,p.y+y,2,4,"#343d45")
	_at(p,14,-34,124,6,"#323c46")
	_at(p,11,-35,10,5,"#77817d")
	_at(p,131,-35,10,5,"#77817d")
	_at(p,-15,20,182,7,"#303e47")
	_at(p,-17,17,10,7,"#48585c")
	_at(p,159,17,10,7,"#48585c")
	_at(p,-12,26,176,3,"#a98b64")
	for x in [17,55,94,132]:
		_at(p,x-12,36,24,22,"#6c5840")
		_at(p,x-10,38,20,18,"#f2e6c9")
		for j in [0,6,12,18]:
			_at(p,x-10+j,38,1,18,"#9a815e")
		for j in [0,6,12]:
			_at(p,x-10,38+j,20,1,"#9a815e")
	_at(p,55,67,42,8,"#aa987d")
	_at(p,57,74,38,4,"#756e60")
	# 장독대 beside the house, with small ceramic jars.
	_at(p,155,56,28,11,"#9b9177")
	for i in range(3):
		var x := 156 + i*9
		_at(p,x,45-i%2*3,8,13,"#66483c")
		_at(p,x+1,46-i%2*3,6,10,"#9b6c50")
		_at(p,x-1,43-i%2*3,10,3,"#513c36")
		_at(p,x+2,42-i%2*3,4,2,"#79604b")

func _draw_fishing_spot() -> void:
	var p := FISHING_SPOT
	_at(p, -18,-20,36,18,"#6d513d")
	_at(p, -17,-19,34,15,"#b28b59")
	for x in range(-14, 16, 7):
		_at(p, x,-18,1,13,"#795b43")
	_at(p,-20,-23,4,21,"#584635")
	_at(p,16,-23,4,21,"#584635")
	_at(p,-13,-28,2,14,"#695640")
	_at(p,-13,-29,17,2,"#cebc83")
	_at(p,3,-29,1,11,"#eee0b4")
	_at(p,2,-19,3,3,"#ec796e")
	_station_label(p + Vector2(0, 12), "낚시터")

func _painted_outline(bounds: Rect2, index: int, tint: Color, variation: float) -> bool:
	var tex := MinhwaArt.world_texture("terrain")
	var box := MinhwaArt.world_source_box("terrain",index)
	if tex == null or not box.has_area(): return false
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var tex_size := tex.get_size()
	var center := bounds.get_center()
	# Rounded-corner irregular bank/soil bed with fixed, stable contour.
	var segments := 16 if bounds.size.length()<80.0 else 32
	for i in range(segments):
		var theta := TAU*float(i)/float(segments)
		var c := cos(theta)
		var t := sin(theta)
		var perimeter := Vector2(signf(c)*pow(absf(c),0.48),signf(t)*pow(absf(t),0.48))
		var jitter := 1.0+variation*(sin(theta*5.0)*0.48+sin(theta*3.0+0.9)*0.52)
		var at := center+perimeter*bounds.size*0.5*jitter
		pts.append(at)
		var normalized := ((at-bounds.position)/bounds.size).clamp(Vector2.ZERO,Vector2.ONE)
		uv.append((box.position+box.size*normalized)/tex_size)
	draw_polygon(pts,PackedColorArray([tint]),uv,tex)
	return true

func _draw_pond() -> void:
	var p := POND.position
	var winter := state.season_name()=="Winter"
	if _painted_outline(POND.grow(6.0),5,Color("#b7bba1"),0.032):
		_painted_outline(POND.grow(1.0),5,Color("#dac99a"),0.026)
		_painted_outline(POND.grow(-6.0),3,Color("#bddbcc" if not winter else "#c2d9e1"),0.039)
		_painted_outline(POND.grow(-14.0),3,Color("#d9f3ed" if not winter else "#d9eaf0"),0.038)
		for i in range(10):
			var a := p+Vector2(21+fposmod(float(i*43)+ambience_phase*4,137),20+posmod(i*31,85))
			draw_line(a,a+Vector2(5+i%3*4,0),Color(0.95,0.99,0.87,0.30+0.13*sin(ambience_phase*1.8+i)),0.8,true)
		for o in [Vector2(3,28),Vector2(158,21),Vector2(150,121),Vector2(17,114)]:
			_object(13,Rect2(p+o-Vector2(13,23),Vector2(30,26)))
		# Small painted stones mark the collision shore without sharp edges.
		for o in [Vector2(17,9),Vector2(176,60),Vector2(34,121),Vector2(132,4)]:
			_object(7,Rect2(p+o-Vector2(10,8),Vector2(20,12)),Color("#dfdeca"))
		return
	_at(p,-4,-4,192,134,"#6c9b6e")
	_at(p,0,0,184,126,"#9ab675")
	_at(p,6,6,172,114,"#5f9cbc")
	_at(p,11,11,162,104,"#77b4c8")
	_at(p,16,16,152,94,"#85c1cd" if not winter else "#9abfce")
	# Original pixel water: slight moving glints, never alter collision.
	for i in range(8):
		var glint_x := 19 + posmod(i * 29 + floori(ambience_phase * 5.0), 138)
		var glint_y := 23 + posmod(i * 17, 78)
		_at(p, glint_x, glint_y, 5 + (i % 3) * 3, 1, "#deebe1")
	_at(p, 90, 111, 4, 2, "#d6e6dc")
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
	var phase: int = state.crop_states[i]
	var bed := Rect2(p-Vector2(20,20),Vector2(40,40))
	var painted := _painted_outline(bed,2 if state.tilled[i] else 4,Color("#ad967b" if state.tilled[i] else "#b9bb95"),0.04)
	if not painted:
		_at(p,-20,-20,40,40,"#695942")
		_at(p,-18,-18,36,36,"#9d7047")
		_at(p,-16,-16,32,32,"#b5814d")
	if not state.tilled[i]:
		if _painted_outline(bed.grow(-3),7,_ground_tint(),0.04): return
		_at(p,-16,-16,32,32,"#839554")
		for o in [Vector2(-8,-8),Vector2(7,4),Vector2(-6,10)]:
			_at(p+o,0,0,5,2,"#577748")
			_at(p+o,2,-3,2,5,"#71914e")
		return
	var moist := phase == GameState.CropState.WATERED and not state.crop_needs_care(i)
	if not _painted_outline(bed.grow(-3),2,Color("#b6a497" if moist else "#e8d6b8"),0.036):
		if moist: _at(p,-16,-16,32,32,"#79604a")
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
	if phase == GameState.CropState.PLANTED and state.harvest_round(i) <= 1:
		for o in [Vector2(-7,3), Vector2(7,-3)]:
			_at(p + o, -2, -2, 4, 3, str(spec.color))
		return
	var ratio: float = state.crop_growth_ratio(i)
	var stage := 2 if phase == GameState.CropState.RIPE else (1 if ratio >= 0.5 or state.harvest_round(i) > 1 else 0)
	if stage != 2 or not _ripe_plant(p,id):
		for o in [Vector2(-8,5), Vector2(8,-3)]:
			_draw_crop_sprite(p + o, id, stage, Color(spec.color))
	if phase == GameState.CropState.PLANTED:
		_at(p,12,-18,3,6,"#a1e3ff")
		_at(p,11,-15,5,2,"#c4f2ff")
	elif phase == GameState.CropState.WATERED:
		_at(p,-13,-22,26,4,"#43584a")
		_at(p,-12,-21,clampi(roundi(24.0*ratio),0,24),2,"#9cd58c")
		if state.crop_needs_care(i):
			_at(p,13,-19,3,5,"#79bfe1")
			_at(p,12,-15,5,2,"#bbdfeb")
	elif phase == GameState.CropState.RIPE:
		_at(p,14,-19,2,6,"#fff4ae")
		_at(p,12,-17,6,2,"#fff4ae")

# Keep buried roots below the furrow. The book and harvested goods still
# show the complete botanical illustration.
func _ripe_plant(p: Vector2,id: String) -> bool:
	if id=="onion":
		preload("res://scripts/onion_art.gd").field(self,p,2)
		return true
	var index := MINHWA_CROP_IDS.find(id)
	var buried := {"potato":0.79,"carrot":0.50,"moonroot":0.61}
	if not buried.has(id):
		return _crop_picture(index,Rect2(p-Vector2(17,29),Vector2(34,38)))
	var tex := MinhwaArt.world_texture("crops")
	var source := MinhwaArt.world_source_box("crops",index)
	if tex==null or not source.has_area(): return false
	source.size.y *= float(buried[id])
	var size_px := Vector2(34,34*source.size.y/source.size.x)
	var foot := p+Vector2(0,6)
	_at(foot,-11,-1,22,4,"#604134")
	_at(foot,-8,3,16,1,"#bf8750")
	draw_texture_rect_region(tex,Rect2(foot-Vector2(17,size_px.y),size_px),source)
	if id=="carrot":
		_at(foot,-3,-1,7,3,"#dd682a")
		_at(foot,-2,-1,3,1,"#ffc362")
	_at(foot,-6,2,5,2,"#92633e")
	_at(foot,3,1,4,2,"#905932")
	return true

func _draw_crop_sprite(p: Vector2, id: String, stage: int, tint: Color) -> void:
	if id=="onion":
		preload("res://scripts/onion_art.gd").field(self,p,stage)
		return
	var index := 14 if stage == 0 else (15 if stage == 1 else MINHWA_CROP_IDS.find(id))
	var picture_width := 19.0 if stage < 2 else 25.0
	if index >= 0 and _crop_picture(index,Rect2(p-Vector2(picture_width*0.5,19),Vector2(picture_width,24))):
		return
	var bright := "#" + tint.lightened(0.22).to_html(false)
	var base := "#" + tint.to_html(false)
	var deep := "#" + tint.darkened(0.25).to_html(false)
	_at(p, -5, 3, 10, 3, "#68543f")
	_at(p, -1, -5-stage*2, 2, 10+stage*2, "#477b45")
	_at(p, -5-stage, -4-stage*2, 5+stage, 4, "#72ad5b")
	_at(p, 1, -7-stage*2, 5+stage, 4, "#9dce72")
	if stage == 0: return
	match id:
		"tomato":
			for fruit in [Vector2(-4,-4),Vector2(3,-1),Vector2(0,-8)]:
				_at(p+fruit,-3,-2,6,5,deep)
				_at(p+fruit,-2,-3,4,5,base if stage == 2 else "#9ab749")
				_at(p+fruit,-2,-2,2,2,bright)
				_at(p+fruit,-1,-4,3,2,"#427246")
		"lettuce":
			for leaf in [Vector2(-4,0),Vector2(4,-1),Vector2(0,2)]:
				_at(p+leaf,-4,-5,8,7,deep)
				_at(p+leaf,-3,-7,6,8,base)
				_at(p+leaf,-2,-6,4,3,bright)
				_at(p+leaf,-1,-3,2,4,"#d5e692")
		"pepper":
			for i in [-1,1]:
				_at(p,i*4-2,-6,4,7,deep)
				_at(p,i*4-1,-6,2,8,bright)
				_at(p,i*4-2,1,3,2,base)
				_at(p,i*4-3,3,2,1,deep)
				_at(p,i*4-1,-8,2,2,"#ffe8b0")
		"cucumber","zucchini":
			var w := 3 if id == "cucumber" else 5
			for i in [-1,1]:
				_at(p,i*4-2,-7,w+1,10,deep)
				_at(p,i*4-1,-7,w-1,9,base)
				_at(p,i*4-1,-6,1,6,bright)
				_at(p,i*4-1,3,3,2,"#ffcd57")
		"potato":
			_at(p,-6,-1,12,7,deep)
			_at(p,-5,-3,8,7,base)
			_at(p,2,1,5,5,bright)
		"corn":
			_at(p,-2,-16,4,20,"#4a884c")
			_at(p,1,-13,5,10,base)
			_at(p,2,-12,2,7,bright)
			_at(p,-7,-4,6,4,"#85ad5e")
		"buckwheat":
			_at(p,-5,-13,5,4,bright)
			_at(p,1,-16,5,5,base)
			_at(p,5,-9,4,4,bright)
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

func _draw_squirrel(p: Vector2) -> void:
	_shadow(p,28,5)
	if _animal_picture(11,Rect2(p-Vector2(17,32)+Vector2(0,sin(ambience_phase*4.5)*1.5),Vector2(34,34))):
		draw_line(p+Vector2(-14,-32),p+Vector2(-14,-24),Color("#fff0a8"),1.0,true)
		draw_line(p+Vector2(-18,-28),p+Vector2(-10,-28),Color("#fff0a8"),1.0,true)
		return
	_at(p,-10,-1,20,3,"#647346")
	var bob := roundi(sin(ambience_phase*4.5))
	var tail := p + Vector2(-9,bob*2)
	_at(tail,-4,-16,11,12,"#965331")
	_at(tail,-2,-18,8,14,"#e98c29")
	_at(tail,-2,-16,5,8,"#ffdc6b")
	_at(tail,2,-15,3,5,"#ffeaa6")
	_at(tail,1,-6,8,4,"#df7b28")
	p.y += bob
	_at(p,-4,-10,11,10,"#a35a2a")
	_at(p,-3,-10,9,9,"#f5a028")
	_at(p,2,-8,5,7,"#fff1ae")
	_at(p,1,-18,3,5,"#a35a2a")
	_at(p,6,-18,3,5,"#a35a2a")
	_at(p,0,-15,10,8,"#ffc23e")
	_at(p,6,-11,6,4,"#ffedaa")
	_at(p,6,-13,2,3,"#422e2d")
	_at(p,11,-11,2,2,"#422e2d")
	_at(p,6,-6,4,3,"#ad642a")
	_at(p,7,-7,2,2,"#f2bc4f")
	_at(p,-7,-24,1,7,"#ffffae")
	_at(p,-10,-21,7,1,"#ffffae")

func _draw_forage(p: Vector2, site: int) -> void:
	if MinhwaArt.world_texture("terrain")!=null:
		_ground_wash(p,Vector2(17,13),4,_ground_tint(),0.72)
	else:
		_at(p,-15,-11,30,22,"#698c53")
		_at(p,-12,-8,24,16,"#8fa76b")
	if state.forage_available(site):
		if not _crop_picture(8 if site == 2 else 4,Rect2(p-Vector2(13,20),Vector2(26,27))):
			for offset in [Vector2(-7,2),Vector2(5,-3)]:
				_at(p+offset,-2,-8,4,11,"#3d784b")
				_at(p+offset,-6,-6,6,4,"#9ec67a")
				_at(p+offset,2,-9,6,4,"#b6d895")
		_at(p,10,-12,2,6,"#ffe3a0")
		_at(p,8,-10,6,2,"#ffe3a0")
	else:
		_at(p,-3,-2,6,4,"#64834c")
	_station_label(p + Vector2(0,13),"산더덕 씨앗" if site == 2 else "냉이 씨앗","#dcebb4" if state.forage_available(site) else "#9eae91")

func _draw_guardian_stone(p: Vector2, index: int) -> void:
	_shadow(p+Vector2(0,2),35,8)
	if _object(9,Rect2(p-Vector2(23,40),Vector2(46,46))):
		draw_circle(p+Vector2(0,0),4,Color("#faf0cd"))
		draw_circle(p+Vector2(0,0),2.8,Color(GUARDIAN_COLORS[index]))
		_station_label(p+Vector2(0,13),GUARDIAN_NAMES[index])
		return
	_at(p,-13,0,26,6,"#626858")
	_at(p,-10,-5,20,7,"#a2a292")
	_at(p,-8,-32,16,29,"#777d70")
	_at(p,-6,-30,12,25,"#b8b7a6")
	_at(p,-4,-28,8,3,GUARDIAN_COLORS[index])
	_at(p,-3,-25,6,12,GUARDIAN_COLORS[index])
	_at(p,-5,-19,10,3,GUARDIAN_COLORS[index])
	_at(p,-3,-10,6,3,GUARDIAN_COLORS[index])
	_station_label(p + Vector2(0,13), GUARDIAN_NAMES[index])

func _draw_jangseung(p: Vector2, right: bool) -> void:
	# Original pixel-art village guardian post, not a quest trigger.
	_at(p,-6,-30,12,34,"#76563e")
	_at(p,-5,-27,10,28,"#a47b54")
	_at(p,-7,-32,14,12,"#8a6041")
	_at(p,-5,-30,10,9,"#ba9369")
	_at(p,-4,-27,2,2,"#3f3a31")
	_at(p,2,-27,2,2,"#3f3a31")
	_at(p,-3,-24,6,2,"#6e4533")
	_at(p,-2,-22,4,2,"#f0d6a7")
	_at(p,-3,-14,6,12,"#e3c59a")
	_at(p,-1,-12,2,8,"#5c5140")
	if right: _at(p,-5,-32,10,3,"#615248")

func _draw_crate(p: Vector2, is_seed: bool) -> void:
	_shadow(p+Vector2(0,4),48,8)
	if _object(2 if is_seed else 8,Rect2(p-Vector2(26,47),Vector2(52,54))):
		return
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
	_shadow(p,49,10)
	var pine := int(p.x)%3 == 0
	var fruit := state.season_name() == "Autumn" and int(p.x)%2 == 0
	if _object(4 if pine else (6 if fruit else 5),Rect2(p-Vector2(31,66),Vector2(62,68)),seasonal_scenery.tree_tint(_tree_tint(state.season_name(),pine),p,pine)):
		return
	_at(p, -14, -5, 28, 7, "#6f995c")
	_at(p, -5, -17, 10, 19, "#71513e")
	_at(p, -2, -16, 3, 17, "#a4774d")
	var season: String = state.season_name()
	if int(p.x) % 3 == 0:
		# Evergreen Korean mountain pine, irregular horizontal branches.
		_at(p,-3,-43,6,44,"#785941")
		_at(p,-18,-29,36,8,"#35624c")
		_at(p,-22,-24,34,9,"#47785b")
		_at(p,-12,-40,29,10,"#315a46")
		_at(p,-16,-36,33,8,"#598568")
		_at(p,-8,-49,18,11,"#39674f")
		_at(p,-13,-45,27,6,"#4b7b60")
		if season == "Winter":
			_at(p,-13,-46,24,3,"#e3e8e1")
			_at(p,-20,-28,27,3,"#d8e3db")
		return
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
	if season == "Autumn" and int(p.x) % 2 == 0:
		for o in [Vector2(-12,-32),Vector2(4,-41),Vector2(13,-26)]:
			_at(p+o,0,0,5,5,"#e89240")
			_at(p+o,1,-1,3,1,"#704f35")
	if season == "Winter":
		_at(p, -13, -53, 26, 5, "#e8f0e8")
		_at(p, -17, -42, 14, 4, "#dcebe5")
		_at(p, 5, -37, 17, 4, "#e8f0e8")

func _draw_player(p: Vector2) -> void:
	RuralActor.draw_actor(self,p,facing,walking,walk_phase,state.rider.mounted,state.rider.running or Input.is_physical_key_pressed(KEY_SHIFT),state.wardrobe.look())
	if impact != null and impact.remaining > 0.0:
		var phase := 1.0 - impact.remaining / ImpactFX.DURATION
		var aim := facing.angle()
		var swing := lerpf(-1.1,0.58,smoothstep(0.0,0.78,phase))
		var tilt := aim+swing*(1.0 if facing.x>=0.0 else -1.0)
		var handle := p-Vector2(0,15)+Vector2.from_angle(tilt)*6
		# One set of ink drawings is shared by the slot and the held tool.
		var work := impact.tool
		if Toolbelt.art_index(work)>=0 or work in ["axe","sickle","build","pickaxe","hoe","water","seed","feed","collect","sapling","fertilizer","compost","mill","hand"]:
			var flip := -1.0 if facing.x<0.0 else 1.0
			var rotation := tilt+1.04 if flip>0.0 else tilt-1.04-PI
			if work in ["milk_pail","grain_scoop","basket","woodpack","egg_basket","water","seed","feed","collect","sapling","fertilizer","compost","mill","hand"]:
				rotation = (swing*0.36+0.16)*flip
			draw_set_transform(handle,rotation,Vector2(flip,1.0)*1.1)
			toolbelt_view._icon(work,Vector2(-5,-14) if work in ["axe","sickle","build","pickaxe","hoe"] else Vector2(-6,-9),self)
			draw_set_transform(Vector2.ZERO)
			draw_circle(handle,2.15,Color("#e4ae74"))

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
	var remaining := TARGET_POINTS.size() - (RANCH_TARGETS.size()-4)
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
	var failures := PackedStringArray()
	if not _targets_accessible() or TARGET_POINTS.size() != 39:
		failures.append("map target reachability")
	if not _is_blocked(HOUSE.get_center()) or not _is_blocked(POND.get_center()) or _is_blocked(START_POSITION):
		failures.append("collision")
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		_interact()
		_interact()
		if state.crop_states[i] != GameState.CropState.WATERED:
			failures.append("plant and water")
	for i in range(3):
		state.sleep_until_morning()
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		if not state.harvest_ready(i):
			failures.append("three-day crop growth")
		_interact()
	if state.item_count("carrot") < 4:
		failures.append("harvest yields")
	player = FORAGE_POINTS[0]
	_interact()
	if state.item_count("springbell_seed") < 1:
		failures.append("forage seed")
	player = WEST_PLOTS[0]
	_interact()
	if not state.tilled[4]:
		failures.append("hoe new field")
	for i in range(4):
		player = GUARDIAN_POINTS[i]
		var previous: Dictionary = state.snapshot()
		_interact()
		if _target() != 34+i or message != GUARDIAN_LORE[i] or state.snapshot() != previous:
			failures.append("guardian stone lore and no rewards")
	player = SEEDS
	_interact()
	if not book.visible:
		failures.append("seed store")
	_close_book()
	var path := "user://integration_%d.json" % OS.get_process_id()
	var before: Dictionary = state.snapshot()
	if not _save_game(path):
		failures.append("save")
	state.coins += 100
	if not _load_game(path) or state.snapshot() != before:
		failures.append("save roundtrip")
	for end in ["", ".tmp", ".bak", ".rollback"]:
		if FileAccess.file_exists(path + end):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + end))
	if failures.is_empty():
		print("LittleVillage integration self-test PASS: 34 unique targets, collision, planting, growth, harvest, forage, tillage, store, save.")
	else:
		for failure in failures:
			printerr("FAIL: ", failure)
	get_tree().quit(0 if failures.is_empty() else 1)
