extends SceneTree
## Play through the real farm and mine handlers. Only the walk between farm
## stations is skipped here; accessibility_test verifies those paths.
const Scene = preload("res://scenes/main.tscn")
const DIRS := {Vector2i.UP:KEY_UP,Vector2i.RIGHT:KEY_RIGHT,Vector2i.DOWN:KEY_DOWN,Vector2i.LEFT:KEY_LEFT}
var world
var farm
var view
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, note: String) -> void:
	if not ok:
		printerr("FAIL: ",note)
		failures += 1

func key(code: int, mine_input := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	if mine_input:
		view._input(event)
		event.pressed = false
		view._input(event)
	else:
		world._unhandled_key_input(event)

func station(id: int) -> void:
	world.player = world.TARGET_POINTS[id]
	key(KEY_E,false)

func walk_to(symbol: String) -> bool:
	var m = farm.mine
	var todo: Array[Vector2i] = [m.pos]
	var paths: Dictionary = {m.pos: []}
	while not todo.is_empty():
		var p: Vector2i = todo.pop_front()
		if m.tile(p) == symbol:
			for code in paths[p]:
				key(code)
			check(m.pos == p, "movement via directional keys")
			return true
		for d in DIRS:
			var n: Vector2i = p + d
			if not paths.has(n) and m.tile(n) not in ["#", "T"]:
				paths[n] = paths[p] + [DIRS[d]]
				todo.append(n)
	return false

func run() -> void:
	world = Scene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	farm = world.state
	view = world.mine_view
	var before: Dictionary = farm.snapshot()
	farm.forge("saw")
	check(before == farm.snapshot(), "no free gear")
	for cycle in range(2):
		station(8)
		station(9)
		farm.tick(farm.production_real_seconds(10.0))
		station(8)
		station(9)
	check(farm.item_count("wood") == 8, "natural wood supply")
	station(19) # sleep restores work stamina before this multi-floor expedition
	station(20)
	check(view.visible, "gate opens")
	before = farm.snapshot()
	world._physics_process(1.0)
	key(KEY_E,false)
	check(before != farm.snapshot() and view.visible and farm.minute_of_day == int(before.minute_of_day) + 1 and farm.vitals.snapshot() == before.vitals, "mine advances clock but blocks farm input")
	# Pack enough trail food for the expanded mining route.
	farm.add_item("rice_ball",12)
	for floor_id in range(3):
		check(farm.mine.floor_index == floor_id, "correct floor")
		for marker in ["C","I","Q"]:
			for attempt in range(10):
				if not walk_to(marker):
					break
				if farm.vitals.stamina < 6:
					key(KEY_H)
				key(KEY_E)
				check(not farm.mine.fighting,"ore does not trigger combat")
		if floor_id < 2:
			check(walk_to("D"),"accessible stair")
			key(KEY_E)
	key(KEY_ESCAPE)
	check(not view.visible and farm.item_count("prism") == 0,"safe return without fighting")
	world._open_book(6)
	for id in ["irrigator","separator","saw"]:
		world.book._forge(id)
		check(farm.item_count(id)==1,"noncombat gear "+id)
		before = farm.snapshot()
		world.book._forge(id)
		check(before==farm.snapshot(),"no duplicate gear")
	world._close_book()
	station(19) # clear weather day 3, full stamina
	station(0)
	check(farm.crop_states[0]==2,"automatic irrigation in clear weather")
	farm.tick(farm.production_real_seconds(float(farm.CROPS["carrot"].grow_seconds)))
	station(0)
	station(6)
	check(farm.item_count("feed")==3,"feed mill upgrade")
	station(8)
	farm.tick(farm.production_real_seconds(10.0))
	station(8)
	check(farm.item_count("wood")==5,"saw extra wood")
	station(20)
	check(walk_to("G"),"optional guardian")
	key(KEY_E)
	check(view._seal_open and not farm.mine.fighting,"inspect the seal before battle")
	key(KEY_E)
	for code in [KEY_1,KEY_2,KEY_1]:
		key(code)
	check(farm.item_count("prism")==1 and not farm.mine.fighting,"turn victory")
	key(KEY_ESCAPE)
	farm.forge("prism_pick")
	check(farm.item_count("prism_pick")==1,"rare tool")
	station(19)
	station(20)
	var count: int = farm.item_count("copper")
	check(walk_to("C"),"new day renews ore")
	key(KEY_E)
	check(farm.item_count("copper")==count+3,"upgraded mining")
	key(KEY_ESCAPE)
	# Forced sleep must also eject explorers safely and refill all three pools.
	station(20)
	var overnight_day: int = farm.day
	farm.minute_of_day = 119
	farm.vitals.stamina = 7
	farm.vitals.health = 3
	farm.vitals.mana = 2
	world._physics_process(1.0)
	check(not view.visible and farm.mine.exited and farm.day == overnight_day + 1 and farm.minute_of_day == 360 and farm.vitals.snapshot() == {"stamina":100,"health":30,"mana":40},"forced sleep from mine refills all pools and exits")
	if failures == 0:
		print("PASS: mine return, no-combat industry upgrades and turn reward via world handlers")
	quit(0 if failures == 0 else 1)
