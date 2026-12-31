extends RefCounted
## Small, world-space details of a mountain farm. The farm owns the clock and the draw order.

const Light = preload("res://scripts/seasonal_light.gd")
const AUTUMN_FIRST_FROST := 79
const AIR_BOUNDS := Rect2(0, -108, 1460, 886)

const FLOWER_PATCHES := [
	Rect2(311, 219, 31, 15), Rect2(397, 222, 43, 17), Rect2(468, 210, 39, 20),
	Rect2(533, 153, 33, 15), Rect2(632, 211, 54, 24), Rect2(848, 225, 62, 31),
	Rect2(651, 429, 59, 19), Rect2(307, 511, 40, 24), Rect2(50, 541, 46, 15),
]
const PUDDLES := [
	Rect2(348, 251, 19, 6), Rect2(532, 368, 25, 7), Rect2(456, 410, 29, 8),
	Rect2(637, 401, 24, 7), Rect2(815, 411, 26, 8), Rect2(943, 384, 34, 9),
	Rect2(1163, 413, 31, 8), Rect2(168, 406, 23, 6), Rect2(335, 440, 19, 5),
]
const PETAL_PATCHES := [
	Rect2(443, 164, 84, 84), Rect2(689, 105, 78, 110), Rect2(828, 151, 84, 111),
	Rect2(215, 74, 70, 99), Rect2(500, 473, 70, 80),
]
const FIREFLY_PATCHES := [
	Rect2(625, 238, 30, 119), Rect2(826, 242, 61, 120), Rect2(660, 416, 116, 39),
]
const LEAF_PATCHES := [
	Rect2(77, 343, 44, 19), Rect2(207, 100, 46, 16), Rect2(722, 141, 52, 17),
	Rect2(838, 190, 48, 19), Rect2(834, 438, 52, 19), Rect2(728, 505, 42, 17),
	Rect2(232, 551, 46, 16), Rect2(504, 531, 52, 17), Rect2(465, 202, 39, 10),
]
const SNOW_BANKS := [
	Rect2(308, 205, 39, 11), Rect2(455, 195, 48, 13), Rect2(621, 291, 24, 10),
	Rect2(839, 353, 48, 14), Rect2(651, 427, 57, 13), Rect2(310, 522, 43, 11),
	Rect2(109, 526, 50, 15), Rect2(773, 188, 43, 13), Rect2(881, 537, 45, 16),
	Rect2(1139, 427, 39, 12),
]
const MAPLE_TINTS := [Color("#ff885b"), Color("#f4b075"), Color("#fa9d85")]
const PETAL_COLORS := [Color("#eed9d4"), Color("#f7e3ca"), Color("#e7b6b2")]
const LEAF_COLORS := [Color("#a64e3e"), Color("#cc7045"), Color("#dd9a57"), Color("#915144")]

var frost := 0.0
var dew := 0.0
var bloom := 0.0
var thaw := 0.0
var fireflies := 0.0
var foliage := 0.0
var snow_cover := 0.0
var hearth := 0.0
var _weather := "Clear"
var _phase := 0.0
var _gentle := false


func sync(day: int, minute: int, weather: String, phase: float, gentle: bool) -> void:
	var date := float(Light.year_day(day))
	var time := float(posmod(minute, 1440))
	var sun := Light.sun_times(day)
	var morning := 1.0 - smoothstep(float(sun.x + 25), float(sun.x + 132), time)
	var spring := date <= 28.0
	var summer := date >= 29.0 and date <= 56.0
	var autumn := date >= 57.0 and date <= 84.0
	var winter := date >= 85.0
	var autumn_frost := autumn and date >= AUTUMN_FIRST_FROST

	_weather = weather
	_phase = phase
	_gentle = gentle
	thaw = 1.0 - smoothstep(1.0, 6.0, date) if spring else 0.0
	frost = morning * (1.0 if autumn_frost else thaw * 0.79) if weather != "Rain" else 0.0
	dew = morning * (1.0 - thaw) if spring and weather != "Rain" else 0.0
	bloom = smoothstep(2.0, 12.0, date) * (1.0 - 0.45 * smoothstep(23.0, 28.0, date)) if spring else 0.0
	fireflies = 0.0
	if summer and weather == "Clear":
		var evening := smoothstep(float(sun.y - 26), float(sun.y + 28), time)
		fireflies = evening * smoothstep(45.0, 51.0, date)
	foliage = lerpf(0.46, 1.0, smoothstep(57.0, 69.0, date)) if autumn else 0.0
	snow_cover = lerpf(0.72, 1.0, smoothstep(85.0, 93.0, date)) if winter else 0.0
	var breakfast := 1.0 - smoothstep(468.0, 564.0, time)
	var supper := smoothstep(982.0, 1070.0, time)
	var cold := 1.0 if winter else (0.70 if autumn_frost else thaw * 0.56)
	hearth = cold * lerpf(0.23, 1.0, maxf(breakfast, supper))


func tree_tint(base: Color, feet: Vector2, pine: bool) -> Color:
	if pine or foliage <= 0.0:
		return base
	var tone := posmod(floori(feet.x * 0.173 + feet.y * 0.193), MAPLE_TINTS.size())
	return base.lerp(MAPLE_TINTS[tone], foliage * 0.87)


func draw_ground(canvas: CanvasItem, visible: Rect2) -> void:
	if _weather == "Rain":
		for patch: Rect2 in PUDDLES:
			if visible.intersects(patch):
				_draw_puddle(canvas, patch)
	if thaw > 0.0:
		# The last scraps cling beside the stone foundations.
		for index in [0, 1, 7]:
			var patch: Rect2 = SNOW_BANKS[index]
			if visible.intersects(patch):
				_draw_bank(canvas, Rect2(patch.position, patch.size * Vector2(0.65, 0.68)), thaw * 0.71)
	if snow_cover > 0.0:
		for patch: Rect2 in SNOW_BANKS:
			if visible.intersects(patch):
				_draw_bank(canvas, patch, snow_cover)
	if thaw > 0.0 or bloom > 0.0 or frost > 0.0 or dew > 0.0:
		for patch: Rect2 in FLOWER_PATCHES:
			if visible.intersects(patch):
				_draw_meadow(canvas, patch)
	if foliage > 0.0:
		for patch: Rect2 in LEAF_PATCHES:
			if visible.intersects(patch):
				_draw_leaf_litter(canvas, patch)


func draw_air(canvas: CanvasItem, visible: Rect2) -> void:
	if fireflies > 0.0:
		_draw_fireflies(canvas, visible)
	if _gentle:
		return
	if bloom > 0.04 and _weather != "Rain":
		_draw_petals(canvas, visible)
	if _weather != "Clear":
		_draw_precipitation(canvas, visible)


func draw_cottage(canvas: CanvasItem, house: Rect2) -> void:
	if hearth < 0.06:
		return
	# The little stone flue is outside the left wall of the cottage atlas sprite.
	var chimney := house.position + Vector2(house.size.x * 0.078, house.size.y * 0.09)
	for i in range(4, -1, -1):
		var lift := float(i) / 5.0
		if not _gentle:
			lift = fposmod(lift + _phase * 0.24, 1.0)
		var alpha := hearth * smoothstep(0.0, 0.13, lift) * (1.0 - smoothstep(0.37, 1.0, lift))
		var drift := 21.0 if _weather == "Wind" else 13.0
		var p := (chimney + Vector2(-lift * drift, -lift * 33.0)).round()
		var width := 3.0 + floorf(lift * 10.0)
		_mark(canvas, p - Vector2(width * 0.5, 1), Vector2(width, 3), Color(0.42, 0.49, 0.49, alpha * 0.30))
		_mark(canvas, p - Vector2(width * 0.5 - 1.0, 2), Vector2(width - 1.0, 2), Color(0.92, 0.91, 0.83, alpha * 0.69))


func _draw_meadow(canvas: CanvasItem, patch: Rect2) -> void:
	for i in range(10):
		var p := _patch_point(patch, i)
		if i < 3 + floori(bloom * 6.0) and (thaw > 0.0 or bloom > 0.0):
			_mark(canvas, p + Vector2(0, 1), Vector2(1, 3), Color("#496b49b0"))
			_mark(canvas, p + Vector2(-1, 2), Vector2(1, 1), Color("#95ac64bd"))
			if i < floori(bloom * 8.0):
				_mark(canvas, p + Vector2(-1, 0), Vector2(3, 1), PETAL_COLORS[i % PETAL_COLORS.size()])
				_mark(canvas, p, Vector2.ONE, Color("#dab582"))
		if frost > 0.02:
			_mark(canvas, p + Vector2(-1, 4), Vector2(4 + i % 3, 2), Color(0.73, 0.84, 0.86, frost * 0.42))
			_mark(canvas, p + Vector2(0, 3), Vector2(2, 1), Color(0.98, 0.99, 0.94, frost * 0.85))
		elif dew > 0.04 and i % 2 == 0:
			_mark(canvas, p + Vector2(1, 3), Vector2(2, 1), Color(0.85, 0.95, 0.92, dew * 0.82))


func _draw_puddle(canvas: CanvasItem, patch: Rect2) -> void:
	_draw_pool(canvas, patch, Color("#5e665786"))
	_draw_pool(canvas, patch.grow(-1.0), Color("#7d9a9fb8"))
	var center := patch.get_center().round()
	_mark(canvas, center + Vector2(-patch.size.x * 0.25, -1), Vector2(roundf(patch.size.x * 0.36), 1), Color("#b8d3cf94"))
	_mark(canvas, center + Vector2(2, 1), Vector2(roundf(patch.size.x * 0.17), 1), Color("#586e798a"))
	if _gentle:
		return
	var ripple := fposmod(_phase * 0.85 + patch.position.x * 0.071, 1.0)
	var width := roundf(lerpf(2.0, patch.size.x * 0.45, ripple))
	var shimmer := Color(0.86, 0.95, 0.91, 0.65 * sin(ripple * PI))
	_mark(canvas, center - Vector2(width * 0.5 + 1.0, 1), Vector2(width, 1), shimmer)
	_mark(canvas, center + Vector2(-width * 0.33, 1), Vector2(width * 0.68, 1), shimmer)


func _draw_bank(canvas: CanvasItem, patch: Rect2, strength: float) -> void:
	_draw_pool(canvas, patch, Color(0.53, 0.66, 0.70, strength * 0.74))
	var rise := Rect2(patch.position + Vector2(1, -1), patch.size * Vector2(0.91, 0.83))
	_draw_pool(canvas, rise, Color(0.90, 0.94, 0.91, strength * 0.94))
	_mark(canvas, patch.position + Vector2(patch.size.x * 0.22, 1), Vector2(patch.size.x * 0.36, 2), Color(0.99, 0.98, 0.90, strength * 0.92))
	_mark(canvas, patch.position + Vector2(patch.size.x * 0.68, patch.size.y * 0.68), Vector2(patch.size.x * 0.19, 1), Color(0.68, 0.79, 0.81, strength * 0.76))


func _draw_leaf_litter(canvas: CanvasItem, patch: Rect2) -> void:
	for i in range(4 + floori(foliage * 7.0)):
		var p := _patch_point(patch, i)
		var color: Color = LEAF_COLORS[i % LEAF_COLORS.size()]
		_mark(canvas, p, Vector2(3 if i % 3 == 0 else 2, 1 + i % 2), color)
		if i % 3 == 0:
			_mark(canvas, p + Vector2(1, 0), Vector2.ONE, color.lightened(0.27))


func _draw_fireflies(canvas: CanvasItem, visible: Rect2) -> void:
	for patch: Rect2 in FIREFLY_PATCHES:
		if not visible.intersects(patch):
			continue
		for i in range(6):
			var seed := float(i) * 3.78 + patch.position.x * 0.023
			var motion := seed if _gentle else seed + _phase * 0.91
			var p := _patch_point(patch, i) + Vector2(sin(motion) * 5.0, cos(motion * 0.71) * 3.0)
			var pulse := 0.58 if _gentle else lerpf(0.20, 0.96, smoothstep(-0.4, 1.0, sin(motion * 1.31)))
			var glow := pulse * fireflies
			canvas.draw_circle(p.round(), 4, Color(0.80, 0.88, 0.33, glow * 0.19))
			_mark(canvas, p, Vector2(2, 2), Color(1.0, 0.96, 0.58, glow))


func _draw_petals(canvas: CanvasItem, visible: Rect2) -> void:
	for patch: Rect2 in PETAL_PATCHES:
		if not visible.intersects(patch):
			continue
		for i in range(2 + floori(bloom * 3.0)):
			var seed := _patch_point(patch, i) - patch.position
			var pace := 6.0 if _weather == "Wind" else 2.4
			var phase := _phase * 0.87 + float(i) + patch.position.x * 0.015
			var shift := Vector2(_phase * pace + 5.0 * sin(phase), _phase * 7.0 + 3.0 * cos(phase))
			var p := patch.position + (seed + shift).posmodv(patch.size)
			var petal: Color = PETAL_COLORS[i % PETAL_COLORS.size()]
			_mark(canvas, p, Vector2(2, 1 + i % 2), Color(petal, bloom * 0.88))


func _draw_precipitation(canvas: CanvasItem, visible: Rect2) -> void:
	var rain := _weather == "Rain"
	var snow := _weather == "Snow"
	var count := 120 if rain else (104 if snow else 31)
	for i in range(count):
		var seed := Vector2(posmod(i * i * 29 + i * 281, 1453), posmod(i * i * 43 + i * 197, 881))
		var speed := 89.0 + float(i % 4) * 13.0 if rain else (8.0 + float(i % 4) * 4.0 if snow else 8.0)
		var wind := -24.0 if rain else (5.0 + float(i % 4) * 1.7 if snow else 48.0)
		var motion := Vector2(_phase * wind, _phase * speed)
		if snow:
			motion.x += 6.0 * sin(_phase * 0.65 + float(i))
		var p := (AIR_BOUNDS.position + (seed + motion).posmodv(AIR_BOUNDS.size)).round()
		if not visible.has_point(p):
			continue
		if rain:
			canvas.draw_line(p, p + Vector2(-2, 6 + i % 3), Color("#bce0e086"), 1.0)
		elif snow:
			var size := 2.0 if i % 4 == 0 else 1.0
			_mark(canvas, p + Vector2(0, 1), Vector2(size, 1), Color("#819da084"))
			_mark(canvas, p, Vector2(size, size), Color("#fffbe9d8"))
		else:
			_mark(canvas, p, Vector2(4 + i % 5, 1), Color("#f1e7bd48"))


static func _draw_pool(canvas: CanvasItem, patch: Rect2, color: Color) -> void:
	# A sloped, irregular lip where the road or grass meets water and packed snow.
	var p := patch.position
	var w := patch.size.x
	var h := patch.size.y
	var contour := PackedVector2Array([
		p + Vector2(0, h * 0.62), p + Vector2(w * 0.15, h * 0.25),
		p + Vector2(w * 0.30, h * 0.24), p + Vector2(w * 0.49, 0),
		p + Vector2(w * 0.77, h * 0.16), p + Vector2(w, h * 0.55),
		p + Vector2(w * 0.90, h * 0.82), p + Vector2(w * 0.58, h),
		p + Vector2(w * 0.32, h * 0.87), p + Vector2(w * 0.09, h * 0.91),
	])
	canvas.draw_colored_polygon(contour, color)


static func _mark(canvas: CanvasItem, point: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_rect(Rect2(point.round(), size), color)


static func _patch_point(patch: Rect2, index: int) -> Vector2:
	var seed := index + floori(patch.position.x + patch.position.y * 11.0)
	var offset := Vector2(posmod(seed * seed * 3 + seed * 31, 103) / 103.0, posmod(seed * seed * 7 + seed * 42, 107) / 107.0)
	return (patch.position + offset * patch.size).round()
