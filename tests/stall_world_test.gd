extends SceneTree
## Exercise the real input stack from the title to the fields, village and back.
const Scene := preload("res://scenes/main.tscn")
const State := preload("res://scripts/game_state.gd")
const Art := preload("res://scripts/minhwa_art.gd")
var world
var farm: State
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func tap(code: int, shift := false) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		event.shift_pressed = shift
		root.push_input(event,true)

func run() -> void:
	world = Scene.instantiate()
	var base := "user://qa_stall_%d_%d_" % [OS.get_process_id(),Time.get_ticks_usec()]
	world.options_path = base+"options.cfg"
	world.manual_path = base+"manual.json"
	world.night_path = base+"morning.json"
	root.add_child(world)
	world.set_physics_process(false)
	world.toolbelt_view._layout_path = base+"belt.json"
	world._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if world.guardians_view.choosing_friend:tap(KEY_ENTER)
	farm = world.state
	check(not world._modal_open(),"new game enters farm")
	# A migrated farm keeps its eight existing western plots.
	farm.fields.start(true)
	farm.fields.fill(farm)
	world.player = world.TARGET_POINTS[21]
	check(world._target()==21,"western field target")
	var before := farm.snapshot()
	tap(KEY_X)
	check(farm.snapshot()==before,"starter tools cannot mechanize")
	farm.tool_grade = 3
	farm.tilled[0] = false
	tap(KEY_I)
	await process_frame
	pack_and_field()
	village()
	await process_frame
	sale()
	for path in [world.options_path,world.manual_path,world.night_path,world.toolbelt_view._layout_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	world.queue_free()
	await process_frame
	world=null
	farm=null
	Art.clear_cache()
	print("STALL WORLD ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func pack_and_field() -> void:
	var before := farm.snapshot()
	var position: Vector2 = world.player
	var row: int = world.toolbelt.active_row
	var slot: int = world.toolbelt.selected_index
	check(world.pack.visible and world._modal_open() and not world.toolbelt_view.visible,"I opens backpack alone")
	check(world.pack.tab==0,"inventory is first")
	for tab in [1,2,0]:
		tap(KEY_TAB)
		check(world.pack.tab==tab and world.toolbelt.active_row==row,"Tab changes only the pack tab %d" % tab)
	tap(KEY_TAB,true)
	check(world.pack.tab==2,"Shift+Tab cycles backwards")
	tap(KEY_TAB)
	for key in [KEY_9,KEY_E,KEY_X,KEY_R,KEY_N,KEY_F,KEY_F1,KEY_P,KEY_B]:
		tap(key)
	world._physics_process(60.0)
	check(world.pack.visible and not world.stall.visible and world.toolbelt.selected_index==slot,"pack captures work and menu keys")
	check(farm.snapshot()==before and world.player==position,"pack pauses clock and field work")
	tap(KEY_ESCAPE)
	check(not world._modal_open() and world.toolbelt_view.visible,"Esc restores farm HUD")
	tap(KEY_I)
	tap(KEY_I)
	check(not world._modal_open() and world.toolbelt_view.visible,"second I closes backpack")
	tap(KEY_X)
	check(farm.tilled.slice(State.LEGACY_PLOT_COUNT).count(true)==8,"X tills all eight western plots")
	check(not farm.tilled[0],"X leaves separate courtyard untouched")
	check(world.toolbelt.selected_index==slot and world.toolbelt.active_row==row,"power action leaves belt selection intact")
	var tilled := farm.snapshot()
	tap(KEY_X)
	check(farm.snapshot()==tilled,"power tool never plants without explicit seed action")
	tap(KEY_E)
	check(farm.contextual_tool(21)=="water","normal farm controls resume")
	tap(KEY_X)
	check(farm.crop_states[4]==State.CropState.WATERED and farm.crop_states[5]==State.CropState.EMPTY,"power watering skips empty plots")

func village() -> void:
	var region = world.regions
	world.player=world.EXITS.village
	tap(KEY_E)
	check(region.visible and region.id=="village","east exit enters village")
	var counter: Vector2 = region.SHOPS[3][1]
	region.avatar=counter
	tap(KEY_F)
	check(not world.stall.visible and not region.suspended,"closed day refuses stall")
	farm.day=5
	region.avatar=region.SHOPS[0][1]
	tap(KEY_F)
	check(not world.stall.visible and region.workplace.visible and region.workplace.site==12,"F at mart opens its lobby, never the market stall")
	tap(KEY_ESCAPE)
	check(not region.workplace.visible and not region.suspended,"return from mart before going to market")
	region.avatar=Vector2(462,180)
	tap(KEY_F)
	check(not world.stall.visible and not region.suspended,"F away from the market and other doors is harmless")
	region.avatar=counter
	farm.add_item("carrot",3)
	tap(KEY_F)
	check(world.stall.visible and region.suspended and region.visible,"F directly opens stall over village")

func sale() -> void:
	var region = world.regions
	var stall = world.stall
	var before := farm.snapshot()
	var point: Vector2 = region.avatar
	var cash := farm.coins
	var unit := int(farm.stall_prices()["carrot"])
	var row: int = world.toolbelt.active_row
	check(stall.selected_id()=="carrot" and stall.quantity==1,"produce selected at counter")
	for key in [KEY_I,KEY_N,KEY_F,KEY_E,KEY_X,KEY_2,KEY_TAB]:
		tap(key)
	world._physics_process(70.0)
	check(stall.visible and region.suspended and region.avatar==point and not world.pack.visible and not world.outing.visible,"stall suppresses background shortcuts")
	check(farm.snapshot()==before and world.toolbelt.active_row==row,"counter pauses village clock and purchases")
	tap(KEY_ENTER)
	check(stall.pending and farm.snapshot()==before,"sale requires explicit confirmation")
	tap(KEY_ESCAPE)
	check(stall.visible and not stall.pending and region.suspended and farm.snapshot()==before,"Esc cancels confirmation only")
	tap(KEY_ENTER)
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(farm.item_count("carrot")==2 and farm.coins==cash+unit and unit>int(farm.sale_prices()["carrot"]),"one carrot sold at market premium")
	check(stall.visible and not stall.pending and region.suspended and region.message==world.message,"receipt reaches world and village")
	tap(KEY_ESCAPE)
	check(not stall.visible and not region.suspended and region.visible and region.avatar==point,"Esc returns to same spot")
	world._physics_process(2.0)
	check(farm.minute_of_day!=before.minute_of_day,"village clock resumes")
	tap(KEY_E)
	check(region._shop=="market" and not stall.visible,"E enters regular shopping mode")
	tap(KEY_F)
	check(stall.visible and region.suspended and region._shop.is_empty(),"F switches shop to selling")
	tap(KEY_ESCAPE)
	check(region.visible and not region.suspended and region._shop.is_empty(),"Esc resumes village without stale shop")
	tap(KEY_ESCAPE)
	check(not world._modal_open() and world.player==world.EXITS.village,"Esc returns to eastern farm road")
	tap(KEY_I)
	check(world.pack.visible and not stall.visible,"farm shortcuts restored")
	tap(KEY_ESCAPE)
