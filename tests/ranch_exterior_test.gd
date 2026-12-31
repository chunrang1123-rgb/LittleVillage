extends SceneTree
## Exterior geometry uses the real scene, housing inventory and collision map.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, note: String) -> void:
	if not ok and not failures.has(note): failures.append(note)

func _run() -> void:
	var world = Scene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var farm = world.state
	farm.add_item("wood",90)
	farm.coins = 100000
	for id in world.HOUSE_TARGETS:
		if not farm.housing_built(id): farm.housing_build(id)
		farm.housing_upgrade(id)
		var targets: Array = farm.Housing.SPECS[id].targets
		var capacity: int = farm.housing_capacity(id)
		for i in range(capacity-farm.housing_count(id)):
			farm.housing_buy(targets[i%targets.size()])
		check(capacity>0 and farm.housing_count(id)==capacity,id+" full occupancy")
		var yard: Rect2 = world._housing_yard(id)
		var center: Vector2 = world.RANCH_ENTRANCES[id]
		check(world._target_at(center)==world.HOUSE_TARGETS[id],id+" entrance ID")
		var first_step := maxi(int(yard.position.y),int(world._housing_body(id).end.y)+5)
		for y in range(first_step,int(yard.end.y)):
			check(not world._is_blocked(Vector2(center.x,y)),id+" gate and central walk")
		var size: Vector2 = world._housing_member_size(id)
		var residents: Array[int] = []
		for target in targets:
			for member in farm.animal_members(target): residents.append(target)
		var before: Dictionary = farm.snapshot()
		for step in range(64):
			world.gentle = step==0
			world.ambience_phase = 0.31*step
			var occupied: Array[Rect2] = []
			for i in range(residents.size()):
				var feet: Vector2 = world._housing_member_feet(id,residents[i],i)
				var bounds := Rect2(feet-Vector2(size.x/2,size.y-1),size)
				check(yard.grow(-5).has_point(feet),id+" feet inside rails")
				check(not bounds.has_point(center),id+" entrance remains visible")
				for neighbor in occupied:
					check(not bounds.intersects(neighbor),id+" resident silhouettes stay separate")
				occupied.append(bounds)
				if id=="cow":
					check(bounds.end.x<244 or bounds.position.x>278,"cow feed alley stays clear")
		check(farm.snapshot()==before,id+" movement leaves save data unchanged")
	print("RANCH EXTERIOR: ", "PASS" if failures.is_empty() else str(failures))
	world.queue_free()
	await process_frame
	Art.clear_cache()
	quit(0 if failures.is_empty() else 1)
