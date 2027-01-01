extends RefCounted
## One-based floor numbers. The same inputs must always reconstruct the same
## veins and ordered patrol homes, even after a save is loaded on another PC.
## Keep this generator and its local number stream stable across versions.
const GREAT := [19, 39, 59, 79, 99]
const HALLS := [Vector2i(10,6), Vector2i(11,7), Vector2i(13,7), Vector2i(14,8), Vector2i(16,9)]
const ORES := "CIQBHJX"
const SIDE := 5
var _state: int
var _grid: Vector2i
var _rows: Array[String] = []

static func build(n: int, sky: bool) -> Dictionary:
	if n > 99 or n < (1 if sky else 10): return {}
	return new()._generate(n, sky)

func _roll(limit: int) -> int:
	_state = (_state * 48271) % 2147483647
	return _state % limit

func _mix(items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _roll(i + 1)
		var old: Variant = items[j]
		items[j] = items[i]
		items[i] = old

# Seams divide the great halls into banks, a walled courtyard, long rifts,
# four wings and finally concentric terraces. Sky faults run the other way.
func _district(p: Vector2i, style: int, sky: bool) -> int:
	if sky: p.x = _grid.x - 1 - p.x
	var x := mini(p.x, _grid.x - 1 - p.x)
	var y := mini(p.y, _grid.y - 1 - p.y)
	match style:
		0: return int(p.x * _grid.y > p.y * _grid.x)
		1: return int(mini(x, y) >= 2)
		2: return floori(p.y / 2.0) if sky else floori(p.x / 3.0)
		3: return int(p.x * 2 >= _grid.x) + int(p.y * 2 >= _grid.y) * 2
		_: return mini(x, y)

func _root(groups: Array[int], id: int) -> int:
	while groups[id] != id:
		groups[id] = groups[groups[id]]
		id = groups[id]
	return id

# Join every room before decorating. A pair of parallel lanes stays clear
# through each door. Extra loops let the player skirt a pack of enemies.
func _connect(style: int, sky: bool) -> void:
	var groups: Array[int] = []
	var inner: Array[Vector2i] = []
	var seams: Array[Vector2i] = []
	for y in _grid.y:
		for x in _grid.x:
			var p := Vector2i(x, y)
			var id := groups.size()
			groups.append(id)
			for step in [Vector2i.RIGHT, Vector2i.DOWN]:
				var next: Vector2i = p + step
				if next.x >= _grid.x or next.y >= _grid.y: continue
				var edge := Vector2i(id, next.y * _grid.x + next.x)
				if _district(p, style, sky) == _district(next, style, sky):
					inner.append(edge)
				else: seams.append(edge)
	_mix(inner)
	_mix(seams)
	for edges in [inner, seams]:
		var chance := 45 if is_same(edges, inner) else 11
		for edge: Vector2i in edges:
			var a := _root(groups, edge.x)
			var b := _root(groups, edge.y)
			if a == b and _roll(100) >= chance: continue
			groups[a] = b
			var base := Vector2i(edge.x % _grid.x, floori(float(edge.x) / _grid.x)) * SIDE
			var horizontal := edge.y - edge.x == 1
			var along := Vector2i.RIGHT if horizontal else Vector2i.DOWN
			var cross := Vector2i.DOWN if horizontal else Vector2i.RIGHT
			var start := 1 + _roll(2)
			var finish := 4 + _roll(2)
			for j in range(start, finish):
				for i in range(4, 7):
					var p := base + along * i + cross * j
					_rows[p.y][p.x] = "."

# Every room has a clear 2×2 core. Only its side pockets can receive ore,
# traps or patrols, so no loot or fight is required to traverse the map.
func _carve(p: Vector2i, pockets: Array[Vector2i]) -> void:
	var base := p * SIDE
	for y in range(1,5):
		for x in range(1,5):
			var cell := base + Vector2i(x,y)
			if _rows[cell.y][cell.x] == ".": continue
			var sides := int(x == 1 or x == 4) + int(y == 1 or y == 4)
			if sides == 2: continue
			if sides == 1 and _roll(5) == 0: continue
			_rows[cell.y][cell.x] = "."
			if sides == 1: pockets.append(cell)
	for y in [1,4]:
		for x in [1,4]:
			var cell := base + Vector2i(x,y)
			if _rows[cell.y][cell.x] == ".": continue
			var inner := base + Vector2i(clampi(x,2,3),clampi(y,2,3))
			# A corner opens off just one clear side lane.
			if _rows[inner.y][cell.x] == "." and not pockets.has(Vector2i(cell.x,inner.y)) or \
					_rows[cell.y][inner.x] == "." and not pockets.has(Vector2i(inner.x,cell.y)):
				if _roll(4) != 0:
					_rows[cell.y][cell.x] = "."
					pockets.append(cell)

func _generate(n: int, sky: bool) -> Dictionary:
	_state = 17239 + 829 * n + (125971 if sky else 0)
	var tier := GREAT.find(n)
	var special := tier >= 0
	_grid = HALLS[tier] if special else Vector2i(6 + floori((n+5)/15.0), 4 + floori((n+1)/30.0))
	for y in _grid.y * SIDE + 1:
		_rows.append("#".repeat(_grid.x * SIDE + 1))
	_connect(tier if special else _roll(5), sky)
	var pockets: Array[Vector2i] = []
	for y in _grid.y:
		for x in _grid.x:
			var room: Array[Vector2i] = []
			_carve(Vector2i(x,y), room)
			if y > 0 or x > 2: pockets.append_array(room)
	_mix(pockets)
	var finish := _grid - Vector2i.ONE
	if not special:
		if _roll(2) == 0: finish.x -= _roll(3)
		else: finish.y -= _roll(2)
	var goal := finish * SIDE + Vector2i(3,3)
	_rows[goal.y][goal.x] = "Z" if n == 99 else "D"
	_rows[1][1] = "S"
	_rows[1][2] = "."
	_rows[2][1] = "."
	for x in range(2, 13 if special else 8):
		_rows[2][x] = "."
		_rows[3][x] = "."
	_rows[3][5] = "L"

	var homes: Array[Vector2i] = []
	var count := 4 + floori(n/4.0) if n < 10 else 6 + floori(n/10.0)
	var deposits := 13 + floori(n*2/3.0) if n < 10 else 20 + floori((n-10)/3.0)
	var rare := ""
	var gems := 0
	if special:
		count = 14 + 3 * tier
		deposits = 38 + 8 * tier
		rare = ("fghij" if sky else "abcde")[tier]
		gems = 4 + tier
		_rows[2][6] = rare
		homes.append(Vector2i(10,2))
	# At most one patrol anchor per room. Keep the landing and exit clear.
	var occupied := {finish:true}
	for p in pockets.duplicate():
		if homes.size() == count: break
		var room: Vector2i = p / SIDE
		if occupied.has(room) or (p.x <= 7 and p.y <= 6): continue
		if special and p.x < 15 and p.y <= 9: continue
		if p.distance_squared_to(goal) < 16: continue
		occupied[room] = true
		homes.append(p)
		pockets.erase(p)
	var grade := mini(6, 1 + floori(n*2/3.0))
	var base := mini(5, floori((n+10)/20.0))
	var symbols := rare.repeat(maxi(0,gems-1))
	for i in deposits - gems:
		symbols += ORES[grade - i % (1 + grade - base)]
	symbols += "T".repeat(2 + floori(n/21.0) + 2 * int(special))
	symbols += "L".repeat(3 + floori(n/24.0) + 2 * int(special))
	for i in symbols.length():
		var p := pockets[i]
		_rows[p.y][p.x] = symbols[i]
	return {"rows":_rows, "homes":homes, "exit":goal}
