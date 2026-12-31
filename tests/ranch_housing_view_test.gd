extends SceneTree
## Exercises the building panel's real keyboard controls and button callbacks.
const View = preload("res://scripts/ranch_housing_view.gd")
const State = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var failures := 0
var checks := 0
var change_count := 0
var close_count := 0
var visits: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",description)

func press_key(code: int) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		root.push_input(key,true)

func press_button(button: Button) -> void:
	button.grab_focus()
	press_key(KEY_ENTER)

func click_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move,true)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		root.push_input(click,true)

func run() -> void:
	var farm = State.new()
	var view = View.new()
	root.add_child(view)
	view.changed.connect(func(_message: String): change_count += 1)
	view.closed.connect(func(): close_count += 1)
	view.visit_requested.connect(func(id: String): visits.append(id))
	await process_frame
	check(not view.visible,"panel initially hidden")
	farm.coins = 2000
	farm.add_item("feed",8)
	view.open_house(farm,"coop")
	await process_frame
	check(view.visible and view._heading.text.contains("닭장"),"opens chicken building")
	check(view._occupancy.text.contains("1 / 4") and view._rows[0].name.text.contains("1마리"),"starter flock occupancy reflected")
	check(view._rows[0].feed.has_focus(),"initial focus is ready care, not purchase")
	check(view._visit_button.visible and not view._visit_button.disabled,"built coop has a visit action")
	check(not view._visit_button.get_rect().intersects(view._close_button.get_rect()) and not view._visit_button.get_rect().intersects(view._subtitle.get_rect()),"visit button avoids all header controls")
	var before: Dictionary = farm.snapshot()
	press_key(KEY_V)
	check(visits==["coop"] and view.visible and close_count==0,"V requests entry while leaving panel for the host")
	var repeated := InputEventKey.new()
	repeated.physical_keycode = KEY_V
	repeated.pressed = true
	repeated.echo = true
	root.push_input(repeated,true)
	check(visits==["coop"] and before==farm.snapshot(),"holding V cannot duplicate a visit or spend items")
	click_button(view._visit_button)
	check(visits==["coop","coop"] and before==farm.snapshot(),"mouse enters without buying or feeding")
	for i in range(4):
		for kind in ["buy","feed","collect"]:
			var button: Button = view._rows[i][kind]
			check(button.visible and View.FRAME.encloses(button.get_rect()),"visible adjacent action in panel")
		check(view._rows[i].buy.get_rect().end.x <= view._rows[i].feed.position.x and view._rows[i].feed.get_rect().end.x <= view._rows[i].collect.position.x,"buttons do not overlap")
	press_button(view._rows[0].buy)
	check(farm.animal_count(12)==2 and view._occupancy.text.contains("2 / 4"),"Enter buys and updates count")
	check(view._rows[0].states.text.contains("배고픔 2"),"both hungry")
	press_button(view._rows[0].feed)
	check(farm.item_count("feed")==6 and view._rows[0].states.text.contains("생산 2"),"one feeding action serves both")
	check(view._rows[0].feed.disabled and view._rows[0].collect.disabled,"no duplicate feed or premature collect")
	press_key(KEY_ESCAPE)
	check(not view.visible and close_count==1,"Escape exits once")
	press_key(KEY_V)
	check(visits.size()==2,"closed panel ignores V")
	farm.tick(State.production_real_seconds(4.0))
	view.open_house(farm,"coop")
	check(view._rows[0].collect.has_focus() and view._rows[0].states.text.contains("완료 2"),"ready animals highlighted after time passes")
	press_key(KEY_ENTER)
	check(farm.item_count("egg")==4 and farm.item_count("manure")==2,"collect yields both outputs")
	check(view._rows[0].collect.disabled and change_count==3,"no double collection and action notifications emitted")
	view.close_view()
	view.open_house(farm,"rabbit")
	check(view._build.disabled and view._rows[0].buy.disabled and not view._rows[1].buy.visible,"locked building and no invalid rows")
	view.close_view()
	farm.add_item("wood",10)
	view.open_house(farm,"rabbit")
	check(view._build.has_focus() and not view._build.disabled,"build available with inventory")
	press_key(KEY_ENTER)
	check(farm.housing_built("rabbit") and farm.housing_count("rabbit")==0 and not view._rows[0].buy.disabled,"build separately from animal purchase")
	press_button(view._rows[0].buy)
	check(farm.animal_count(16)==1 and view._rows[0].name.text.contains("1마리"),"rabbit purchased through building")
	press_button(view._build)
	check(farm.housing_level("rabbit")==2 and view._build.disabled and view._occupancy.text.contains("1 / 6"),"expansion doubles space and disables repeat")
	press_key(KEY_V)
	check(visits.size()==2 and not view._visit_button.visible,"rabbit house has management only")
	view.close_view()
	farm.add_item("wood",30)
	view.open_house(farm,"grazing")
	press_key(KEY_V)
	check(visits.size()==2 and not view._visit_button.visible,"no entry before pasture construction")
	press_button(view._build)
	check(farm.housing_built("grazing") and view._visit_button.visible and not view._build.has_focus(),"building unlocks visits without accidental upgrade focus")
	before = farm.snapshot()
	press_button(view._visit_button)
	check(visits.back()=="grazing" and visits.size()==3 and farm.snapshot()==before,"Enter enters newly built pasture without spending")
	view.close_view()
	view.open_house(farm,"pig")
	press_button(view._build)
	press_key(KEY_V)
	check(farm.housing_built("pig") and visits.size()==3 and not view._visit_button.visible,"pig house has management only")
	view.close_view()
	view.open_house(farm,"cow")
	before = farm.snapshot()
	var logical := InputEventKey.new()
	logical.keycode = KEY_V
	logical.pressed = true
	root.push_input(logical,true)
	check(view._visit_button.visible and visits.back()=="cow" and visits.size()==4 and before==farm.snapshot(),"logical V enters cowshed without purchase")
	view.close_view()
	view.queue_free()
	await process_frame
	view = null
	Art.clear_cache()
	print("RANCH HOUSING VIEW: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
