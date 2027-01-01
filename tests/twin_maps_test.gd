extends SceneTree
const Maps = preload("res://scripts/twin_maps.gd")
const ORES := "CIQBHJXabcdefghij"
const STEPS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var failures := 0
var checks := 0
var layouts := {}
var label := ""
var elapsed := 0
var max_cost := 0

func check(ok: bool, why: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 15: printerr("FAIL ", label, why)

func review(n: int, sky: bool) -> void:
	label = ("sky " if sky else "mine ") + str(n) + " "
	var start := Time.get_ticks_usec()
	var data := Maps.build(n, sky)
	var cost := Time.get_ticks_usec() - start
	max_cost = maxi(max_cost,cost)
	elapsed += cost
	check(data == Maps.build(n, sky), "unstable landing, patrol or ore")
	var rows: Array = data.rows
	var homes: Array = data.homes
	var goal: Vector2i = data.exit
	var tier := [19,39,59,79,99].find(n)
	var special := tier >= 0
	var rare := ("fghij" if sky else "abcde")[tier] if special else ""
	var width: int = rows[0].length()
	var height := rows.size()
	var walls := ""
	var count := {}
	var minerals := 0
	var open := {}
	var deposits: Array[Vector2i] = []
	var valuable := 0
	check(width >= 31 and width <= 83 and height >= 17 and height <= 49, "bounds")
	check(rows[1][1] == "S" and rows[goal.y][goal.x] == ("Z" if n == 99 else "D"), "stairs")
	for y in height:
		var row: String = rows[y]
		check(row.length() == width, "row size")
		for x in width:
			var symbol := row[x]
			if symbol == "#":
				walls += "#"
				continue
			walls += "."
			check(x > 0 and x < width-1 and y > 0 and y < height-1, "edge")
			check(".SDZTL".contains(symbol) or ORES.contains(symbol), "unknown " + symbol)
			var p := Vector2i(x,y)
			count[symbol] = count.get(symbol,0) + 1
			if ORES.contains(symbol):
				minerals += 1
				deposits.append(p)
				if ORES.find(symbol) >= 4: valuable += 1
				if ORES.find(symbol) >= 7: check(symbol == rare, "wrong special ore")
			elif symbol != "T" and p not in homes: open[p] = true
	check(not layouts.has(walls), "duplicate layout")
	layouts[walls] = true
	check(count.get("S") == 1 and count.get("D",0) + count.get("Z",0) == 1, "stairs count")
	check(count.get("L",0) >= 3 and count.get("T",0) >= 2, "torch and traps")
	if special:
		check(rows[2][6] == rare and count.get(rare,0) == 4+tier, "signature vein")
		check(homes[0] == Vector2i(10,2), "first encounter")
		check(minerals == 38+8*tier and homes.size() == 14+3*tier, "special counts")
		for x in range(1,10):
			check(rows[2][x] == (rare if x == 6 else "."), "entrance path")
	elif n >= 10:
		check(width*height > 31*17 and minerals > 19 and homes.size() > 6, "step up from B9")
	if n >= 70: check(valuable == minerals, "top ore mix")
	for p in homes:
		check(rows[p.y][p.x] == "." and homes.count(p) == 1 and (p.x>7 or p.y>6), "invalid patrol")
		check(goal.distance_squared_to(p) >= 16, "exit camping")
	# Treat every vein, trap and patrol start as blocked to prove independent access.
	var pending: Array[Vector2i] = [Vector2i.ONE]
	var dist := {Vector2i.ONE:0}
	var i := 0
	while i < pending.size():
		var p := pending[i]
		i += 1
		for d in STEPS:
			var dest: Vector2i = p + d
			if open.has(dest) and not dist.has(dest):
				pending.append(dest)
				dist[dest] = dist[p] + 1
	check(dist.size() == open.size(), "isolated chamber")
	for p in deposits + homes:
		var access := false
		for step in STEPS:
			if dist.has(p+step): access = true
		check(access, "unreachable " + str(p))
	check(dist.get(goal, -1) >= 30, "remote exit")
	if special or n in [1,10,18,20,98]:
		print(label, width, "×",height," ore=",minerals, " patrols=",homes.size()," special=",count.get(rare,0)," steps=",dist.get(goal,-1))

func _initialize() -> void:
	for n in [0,100]:
		for sky in [true,false]: check(Maps.build(n,sky).is_empty(),"invalid number")
	check(Maps.build(9,false).is_empty(),"old galleries preserved")
	for sky in [true,false]:
		for n in range(1 if sky else 10,100):
			review(n,sky)
	check(layouts.size() == 189, "distinct new floors")
	print("TWIN MAPS ", checks, " checks, ", failures, " failures, ", layouts.size(), " layouts in ", elapsed/1000.0, "ms. Max ",max_cost/1000.0,"ms")
	quit(int(failures > 0))
