extends SceneTree
const Main = preload("res://scenes/main.tscn")
var failures := 0
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool,label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)
func run() -> void:
	var w = Main.instantiate()
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	w.state.guardians.choose("cheongryong",w.state.day)
	for id in w.EXITS:
		w.player = w.EXITS[id]
		check(not w._is_blocked(w.player),"farm gate reachable "+id)
		w._interact()
		check(w.regions.visible and w.regions.id==id,"farm gate enters "+id)
		w.regions.returned.emit(id)
		w.regions.close_region()
		check(w.player==w.EXITS[id],"returns "+id)
	w.player = w.EXITS["creek"]
	w._interact()
	w.regions.avatar = w.RegionMap.FISHING["creek"]
	w.regions.interact()
	check(w.angling.visible and w.regions.suspended,"regional angling overlay")
	w.angling._finish(1,"catch")
	w.angling._deliver()
	check(w.regions.visible and not w.regions.suspended and w.state.fishing.remaining(1)==2,"returns one result")
	w._physics_process(1200)
	check(not w.regions.visible and w.player==w.SLEEP and w.state.day==2,"forced sleep returns farm")
	w.queue_free()
	await process_frame
	print("REGION WORLD ", "PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
