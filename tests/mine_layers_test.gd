extends SceneTree
## Map authoring checks shared by all deep galleries. Combat and save behavior
## are tested separately. A completed collection should never be needed to pass.
const Layers = preload("res://scripts/mine_layers.gd")
const ORES := "CIQBHJX"
const LEGEND := "#.SDTRLAV" + ORES
const STEPS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const START := Vector2i.ONE
const CAVE := Vector2i(4, 1)
const FINAL := Vector2i(28, 14)

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10: printerr("FAIL ", label)

func route(ground: Dictionary, exclude: Array = []) -> Dictionary:
	var queue: Array[Vector2i] = [START]
	var steps := {START: 0}
	var idx := 0
	while idx < queue.size():
		var point := queue[idx]
		idx += 1
		for offset in STEPS:
			var next: Vector2i = point + offset
			if not ground.has(next) or steps.has(next) or next in exclude: continue
			queue.append(next)
			steps[next] = steps[point] + 1
	return steps

func review(i: int) -> void:
	var label := "B%d " % [i + 4]
	var rows: Array = Layers.MAPS[i]
	var patrols: Array = Layers.HOMES[i]
	var ground := {}
	var counts := {}
	var exit_tile := FINAL
	check(rows.size() == 17, label + "height")
	for y in rows.size():
		var line: String = rows[y]
		check(line.length() == 31, label + "width")
		for x in line.length():
			var p := Vector2i(x, y)
			var tile := line[x]
			check(LEGEND.contains(tile), label + "unknown symbol " + tile)
			if x in [0, 30] or y in [0, 16]: check(tile == "#", label + "open boundary")
			if tile == "#": continue
			counts[tile] = counts.get(tile, 0) + 1
			if tile == "D": exit_tile = p
			if tile != "T": ground[p] = tile
	check(ground.get(START) == "S" and counts.get("S") == 1, label + "stairs up")
	check(counts.get("D", 0) == 1, label + "stairs down")
	if i == 5: check(ground.get(FINAL) == "X", label + "deepest deposit")
	check(counts.get("V", 0) == int(i < 3), label + "side entrance count")
	check(counts.get("T", 0) in range(2, 6), label + "marked traps")
	check(counts.get("L", 0) >= 3, label + "lights")
	var veins := 0
	var tip := mini(3 + i, 6)
	for rank in ORES.length():
		var count: int = counts.get(ORES[rank], 0)
		if rank > tip: check(count == 0, label + "premature high grade ore")
		if rank == tip: check(count >= 2, label + "highest ore")
		veins += count
	check(veins == 14 + i, label + "deposit count")
	var reachable := route(ground)
	check(reachable.size() == ground.size() and ground.size() >= 300, label + "disconnected untrapped land")
	if i < 3: check(ground.get(CAVE) == "V" and reachable.get(CAVE) == 3, label + "peaceful cave approach")
	check(patrols.size() == 4 + (i >> 1), label + "patrol count")
	for p in patrols:
		check(patrols.count(p) == 1 and ground.get(p) == ".", label + "unique unobstructed spawn")
		check((p.x >= 17 or p.y >= 10) and exit_tile.distance_to(p) >= 3.0, label + "patrol placement")
	var distance: int = reachable.get(exit_tile, -1)
	check(distance >= 40 and route(ground, patrols).has(exit_tile), label + "guard-free detour")
	# Blocking any one walkable square on a route still leaves an alternative.
	# It suffices to test only cells on one known path.
	if distance > 0:
		var at: Vector2i = exit_tile
		while at != START:
			var before := at
			for step in STEPS:
				var adjacent: Vector2i = at + step
				if reachable.get(adjacent, -1) == reachable[at] - 1:
					at = adjacent
					break
			if at == before:
				check(false, label + "broken path")
				break
			if at != START: check(route(ground, [at]).has(exit_tile), label + "single choke " + str(at))
	print(label, "walkable=", ground.size(), " ore=", veins, " patrols=", patrols.size(), " distance=", distance)

func _initialize() -> void:
	check(Layers.MAPS.size() == 6 and Layers.HOMES.size() == 6, "six deep galleries")
	for i in range(6): review(i)
	print("MINE LAYERS ", checks, " checks, ", failures, " failures")
	quit(int(failures > 0))
