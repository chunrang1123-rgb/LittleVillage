extends RefCounted
## Dialogue busts in a 56 × 60 pixel grid. The frame and dialogue belong to the caller.
## Each canvas keeps its own small atlas, released with the scene.

const W := 56
const H := 60
const INK := Color("#392334")
const CHEEK := Color("#ed8369")
const LINEN := Color("#fff3d8")
const IVORY := Color("#fff9e7")
const GOLD := Color("#f9bc56")
const ACCENTS := {
	"player": "51678b", "village": "63866b", "seeds": "bc7842",
	"smith": "4b5068", "food": "53a66b", "grandma": "b84c65",
	"farmer": "537598", "mail": "537cad", "cook": "f1d9b0",
	"child": "f9b53c", "market": "cc5141", "doctor": "41918a",
	"nurse": "66b4b1", "barista": "996143", "teacher": "e9a749",
	"officer": "455e97", "elder": "825672", "customer": "b66048"
}

# Keep the identity separate from the shared cut of hair and clothing.
# Each lane resident has a personal palette, accessory and speaking rhythm.
# Values are base silhouette, coat, hair, detail, syllables per second.
const LOOKS:={
	"lane_0":["farmer","739241","523223","bread",8.8],
	"lane_1":["grandma","a36a8f","c4b6ae","sunhat",7.4],
	"lane_2":["doctor","41659a","24273a","trek",10.3],
	"lane_3":["customer","a84231","4b332a","kerchief",8.6],
	"lane_4":["seeds","cc643e","774437","braid",10.5],
	"lane_5":["smith","374067","2e2028","zip",7.1],
	"lane_6":["food","b34243","65332f","ribbon",10.8],
	"lane_7":["child","365fc9","271d2e","cycle",11.3],
	"lane_8":["barista","e58c7b","693721","peach",8.3],
	"lane_9":["child","4482b2","35202a","knapsack",9.6],
	"lane_10":["customer","9e4366","52222d","piano",9.1],
	"lane_11":["teacher","2c5a71","2d242e","scarf",7.9],
	"lane_12":["doctor","349489","25232e","pace",10.7],
	"lane_13":["child","597ac3","54372a","visor",11.0],
	"firefighter":["officer","d65429","302631","rescue",8.4],
}
const MOODS:=["warm","surprise","think","happy","concern","grin","resolved"]

static func paint(c: CanvasItem, id: String, rect: Rect2, t: float, speaking: bool, left: bool, mood: String = "warm") -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	if not id in ACCENTS and not LOOKS.has(id):
		id = "customer"
	if not mood in MOODS:
		mood = "warm"
	var blink := fposmod(t + float(id.hash() % 231) * 0.01, 3.89) < 0.125
	var pace:float=LOOKS[id][4] if LOOKS.has(id) else 9.5
	var syllable: int = [0, 1, 2, 1, 0, 1, 0, 2][int(absf(t) * pace) % 8] if speaking else 0
	var key := "%s/%s/%d/%d" % [id, mood, int(blink), syllable]
	if not c.has_meta(&"folk_frames"):
		c.set_meta(&"folk_frames", {})
	var cache: Dictionary = c.get_meta(&"folk_frames")
	if not cache.has(key):
		var art := new()
		art._portrait(id, blink, syllable, mood)
		cache[key] = ImageTexture.create_from_image(art.img)
	var size := (Vector2(W, H) * minf(rect.size.x / W, rect.size.y / H)).floor()
	var at := (rect.position + Vector2((rect.size.x - size.x) * 0.5, rect.size.y - size.y)).floor()
	c.draw_texture_rect(cache[key], Rect2(at, Vector2(-size.x if left else size.x, size.y)), false)

var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
var hair := Color("#4a3030")
var h_light := Color("#87534a")
var h_dark := Color("#301e27")
var skin := Color("#ffcca0")
var shadow := Color("#d87e59")
var cloth: Color
var old := false
var detail:=""

func _box(x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, W, H)), col)

func _oval(x: int, y: int, w: int, h: int, col: Color) -> void:
	for j in range(-h, h + 1):
		var d := roundi(w * sqrt(maxf(0, 1.0 - pow(j / (h + 0.28), 2))))
		_box(x - d, y + j, d * 2 + 1, 1, col)

func _line(coords: Array, col: Color, width: int = 1) -> void:
	for i in range(2, coords.size(), 2):
		var a := Vector2(coords[i - 2], coords[i - 1])
		var b := Vector2(coords[i], coords[i + 1])
		var delta := (b - a).abs()
		var steps := maxi(1, ceili(maxf(delta.x, delta.y)))
		for k in range(steps + 1):
			var p := a.lerp(b, float(k) / steps)
			_box(roundi(p.x), roundi(p.y), width, width, col)

func _shape(coords: Array, col: Color, edge: Color = Color.TRANSPARENT) -> void:
	var top := H
	var base := 0
	for i in range(1, coords.size(), 2):
		top = mini(top, coords[i])
		base = maxi(base, coords[i])
	var hits := PackedInt32Array()
	for y in range(maxi(0, top), mini(H, base)):
		hits.clear()
		for i in range(0, coords.size(), 2):
			var ay: int = coords[i - 1]
			var by: int = coords[i + 1]
			if (ay > y) != (by > y):
				hits.append(roundi(coords[i - 2] + float(y - ay) * (coords[i] - coords[i - 2]) / (by - ay)))
		hits.sort()
		for j in range(0, hits.size() - 1, 2):
			_box(hits[j], y, 1 + hits[j + 1] - hits[j], 1, col)
	if edge.a > 0:
		_line(coords + [coords[0], coords[1]], edge)

func _flower(x: int, y: int, col: Color) -> void:
	_box(x - 2, y - 1, 5, 3, col)
	_box(x - 1, y - 2, 3, 5, col)
	_box(x, y, 1, 1, GOLD)

func _portrait(id: String, blink: bool, mouth: int, mood: String) -> void:
	if LOOKS.has(id):
		var look:Array=LOOKS[id]
		cloth=Color(look[1])
		hair=Color(look[2])
		h_light=hair.lerp(Color("#f7bf75"),0.31)
		h_dark=hair.darkened(0.39)
		detail=look[3]
		id=look[0]
	else:
		cloth=Color(ACCENTS[id])
	old = id in ["village", "grandma", "market", "elder"]
	if old and detail=="":
		hair = Color("#c4b3a1") if id != "market" else Color("#8e7a77")
		h_light = Color("#fff1d8") if id != "market" else Color("#c7ada1")
		h_dark = Color("#715361") if id != "market" else Color("#523946")
	elif detail=="" and id in ["smith", "player", "officer", "doctor", "mail"]:
		hair = Color("#352731")
		h_light = Color("#714543")
		h_dark = Color("#291d2c")
	if id in ["farmer", "village", "smith"]:
		skin = Color("#efae74")
		shadow = Color("#bf6046")
	var hat := id in ["player", "farmer"]
	if hat:
		_oval(27, 22, 26, 9, Color("#814629"))
		_oval(27, 21, 25, 9, Color("#be7936"))
	if id == "village":
		_oval(22, 6, 7, 5, h_dark)
		_oval(22, 6, 6, 4, hair)
		_line([18, 5, 20, 3, 24, 3], h_light)
		_box(16, 6, 11, 2, Color("#45635b"))
	if id in ["elder", "nurse", "cook", "barista"]:
		_oval(16, 10, 10, 8, h_dark)
		_oval(17, 9, 8, 6, hair)
		_line([10, 9, 12, 6, 17, 5, 21, 7], h_light, 2)
		_line([9, 11, 14, 9, 17, 6], h_light)
	if id in ["teacher", "food", "cook", "grandma", "seeds", "customer"]:
		_oval(12, 40, 8, 12, h_dark)
		_oval(13, 39, 7, 10, hair)
		if id in ["teacher", "customer", "seeds"]:
			_oval(40, 36, 7, 11, h_dark)
	if id in ["grandma", "village"]:
		_oval(10, 29, 9, 8, h_dark)
		_oval(10, 28, 8, 7, hair)
		_line([4, 30, 7, 26, 11, 25, 15, 27], h_light, 2)
		_line([5, 31, 9, 28, 14, 27], h_dark)
		_line([4, 31, 15, 27], GOLD, 2)
		_oval(4, 31, 2, 2, GOLD)
	_clothes(id)
	_oval(28, 24, 20, 18, h_dark)
	_oval(28, 23, 19, 17, hair)
	_shape([17, 22, 27, 14, 39, 14, 46, 20, 47, 27, 48, 31, 47, 37, 43, 42, 37, 45, 29, 45, 21, 42, 16, 37, 14, 29], shadow, INK)
	_shape([20, 26, 29, 18, 39, 16, 45, 20, 46, 27, 47, 31, 46, 37, 42, 41, 37, 44, 30, 44, 24, 41, 20, 36], skin)
	_oval(16, 33, 5, 5, INK)
	_oval(16, 33, 4, 4, skin)
	_line([14, 33, 15, 32, 17, 32, 18, 34, 16, 35], shadow)
	if id in ["seeds", "grandma", "teacher", "food", "cook", "barista"]:
		_oval(16, 38, 1, 1, GOLD)
		_box(16, 37, 1, 1, IVORY)
	_hair(id)
	_face(id, blink, mouth, mood)
	if detail!="rescue":_headwear(id)
	_personal_detail()
	if mood=="concern":
		_line([44,33,45,35,45,36,44,36,44,35], Color("#76b5cd"))
		_box(44,35,1,1,IVORY)
	# Single pixel contour at the transparent edge, including hair wisps.
	var src := img.duplicate()
	for y in range(H):
		for x in range(W):
			if src.get_pixel(x, y).a == 0 and ((x > 0 and src.get_pixel(x - 1, y).a) or (x < W - 1 and src.get_pixel(x + 1, y).a) or (y > 0 and src.get_pixel(x, y - 1).a) or (y < H - 1 and src.get_pixel(x, y + 1).a)):
				img.set_pixel(x, y, INK)

func _clothes(id: String) -> void:
	var base := cloth
	match id:
		"player": base = Color("#dda24c")
		"farmer": base = Color("#d87234")
		"smith": base = Color("#353346")
		"cook", "child": base = Color("#bc4633")
		"market": base = Color("#e98780")
		"grandma": base = Color("#90ac89")
		"food", "doctor", "nurse", "seeds", "barista": base = LINEN
	if detail!="":base=cloth.lightened(0.28) if id in ["farmer","seeds","barista"] else cloth
	var seam := base.darkened(0.33)
	_shape([4, 60, 6, 53, 12, 48, 23, 43, 34, 43, 44, 48, 49, 54, 51, 60], seam)
	_shape([6, 60, 9, 52, 19, 47, 24, 46, 34, 45, 43, 49, 47, 54, 49, 60], base)
	_line([10, 52, 19, 48, 22, 48], base.lightened(0.35), 2)
	_line([13, 54, 15, 57, 15, 60], seam)
	_line([44, 53, 42, 57, 42, 60], seam)
	_shape([22, 39, 35, 39, 36, 47, 32, 53, 28, 53, 21, 46], shadow, INK)
	_shape([25, 44, 32, 46, 35, 46, 32, 51, 29, 51], skin)
	if id in ["grandma", "village", "elder"]:
		_shape([16, 46, 21, 43, 39, 59, 31, 62], LINEN, INK)
		_shape([38, 44, 42, 47, 31, 60, 22, 60], LINEN, INK)
		_shape([30, 55, 43, 51, 42, 57, 31, 57, 22, 60, 19, 54], cloth, INK)
		_box(29, 54, 5, 5, cloth.darkened(0.28))
		_box(30, 54, 3, 4, cloth.lightened(0.2))
		if id == "grandma":
			_flower(12, 54, LINEN)
			_flower(18, 50, Color("#ed8c82"))
	elif id in ["player", "farmer", "cook", "market", "seeds", "smith", "barista"]:
		_shape([22, 43, 30, 51, 24, 53, 18, 46], LINEN, seam)
		_shape([36, 44, 39, 47, 36, 52, 32, 51], LINEN, seam)
		if id == "market":
			_flower(11, 54, LINEN)
			_flower(46, 56, LINEN)
		var apron := cloth.darkened(0.33)
		_shape([15, 47, 20, 46, 23, 54, 37, 54, 39, 46, 43, 48, 42, 61, 17, 61], apron, INK)
		_shape([16, 48, 19, 47, 22, 55, 37, 55, 40, 47, 42, 49, 41, 60, 19, 60], cloth)
		for x in [20, 39]:
			_oval(x, 56, 1, 1, GOLD)
			_box(x, 55, 1, 1, LINEN)
		_line([25, 58, 34, 58], cloth.lightened(0.34))
		if id == "smith":
			_line([9, 54, 12, 53, 13, 54, 15, 54, 16, 52, 18, 53, 18, 56, 16, 57, 18, 60, 14, 60, 13, 58, 10, 57, 9, 54], INK, 2)
			_line([10, 55, 12, 56, 16, 56, 17, 54, 15, 56, 16, 59], Color("#bbcad4"), 2)
	else:
		_shape([21, 45, 31, 52, 37, 45, 40, 50, 37, 61, 24, 61], cloth, INK)
		_shape([22, 43, 31, 51, 23, 54, 17, 47], LINEN, seam)
		_shape([36, 44, 42, 47, 38, 54, 32, 51], LINEN, seam)
		_line([31, 52, 31, 60], cloth.darkened(0.3))
		_box(32, 55, 2, 2, LINEN)
		if id == "mail":
			_line([13, 49, 25, 60], INK, 5)
			_line([14, 49, 26, 60], Color("#bb7640"), 3)
			_box(35, 55, 6, 4, LINEN)
			_line([35, 55, 38, 57, 40, 55], Color("#c04d37"))
		if id == "officer":
			_line([11, 50, 17, 47], Color("#617db0"), 2)
			_oval(39, 56, 3, 3, INK)
			_oval(39, 56, 2, 2, GOLD)
			_box(39, 55, 1, 3, LINEN)
		if id in ["nurse", "doctor", "teacher"]:
			_line([17, 46, 18, 53, 23, 60], INK, 2)
			_line([39, 46, 41, 52, 40, 58], INK, 2)
			_oval(40, 57, 2, 2, INK)
			_oval(40, 57, 1, 1, Color("#a8d7d8"))
			if id == "teacher":
				_box(20, 56, 9, 4, INK)
				_box(21, 57, 7, 3, IVORY)

func _hair(id: String) -> void:
	var curls := id in ["market", "seeds"]
	var bangs := id in ["child", "food", "player", "mail", "officer"]
	var sweep := id in ["grandma", "elder", "nurse", "cook", "barista", "teacher", "customer"]
	if curls:
		for pair in [[10, 24], [12, 17], [18, 12], [25, 10], [33, 10], [40, 12], [44, 17], [20, 20], [27, 16], [36, 14], [11, 39]]:
			var x: int = pair[0]
			var y: int = pair[1]
			_oval(x, y, 6, 6, h_dark)
			_oval(x, y - 1, 6, 5, hair)
			_line([x - 4, y, x - 4, y - 2, x - 2, y - 4, x + 2, y - 4, x + 4, y - 2], h_light)
			_box(x - 3, y - 3, 3, 2, h_light)
		_line([13, 26, 16, 25, 18, 29, 17, 31], h_dark, 2)
	elif sweep:
		_shape([10, 22, 14, 14, 24, 8, 35, 8, 43, 13, 47, 21, 40, 17, 37, 14, 33, 19, 27, 23, 22, 25, 19, 32, 16, 28, 11, 29], hair)
		_line([17, 29, 19, 31, 21, 25, 28, 23, 33, 19, 37, 14, 42, 19, 47, 21], h_dark, 1)
		_line([13, 23, 17, 17, 25, 12, 31, 11], h_light, 2)
		_line([16, 24, 22, 18, 27, 16, 33, 12], h_light)
		_line([19, 13, 24, 10, 30, 9], h_light)
		_line([39, 12, 42, 14, 44, 17], h_light, 2)
		_line([23, 21, 29, 18, 33, 14], h_dark)
		if id in ["teacher", "customer"]:
			_shape([11, 23, 13, 38, 10, 43, 5, 44, 9, 38, 7, 26], hair, h_dark)
			_line([10, 29, 11, 36, 9, 40], h_light)
		if id == "teacher":
			_line([11, 23, 17, 19], GOLD, 2)
			_line([12, 25, 18, 21], GOLD)
		if id in ["nurse", "barista"]:
			_line([19, 29, 19, 35, 21, 38, 20, 40], h_dark)
			_box(15, 38, 3, 3, GOLD)
	elif bangs:
		_shape([9, 25, 10, 19, 15, 13, 24, 9, 36, 9, 42, 12, 48, 21, 47, 26, 43, 20, 40, 23, 37, 19, 33, 24, 33, 20, 27, 24, 29, 18, 24, 21, 20, 30, 17, 26, 13, 29], hair)
		_line([15, 28, 18, 27, 20, 30, 22, 25, 23, 21, 29, 18, 27, 24, 33, 20, 33, 24, 37, 19, 40, 23, 43, 20, 47, 25], h_dark)
		_line([12, 22, 15, 17, 20, 14, 24, 13], h_light, 2)
		_line([28, 13, 33, 12, 38, 13], h_light, 2)
		_line([17, 19, 21, 17], h_light)
		_box(35, 15, 2, 2, h_light)
		if id == "food":
			_line([8, 36, 9, 43, 7, 48], h_light, 2)
			_line([10, 24, 16, 21], Color("#ef905c"), 2)
		if id == "child":
			_line([25, 7, 22, 4, 20, 4], h_dark, 2)
			_line([25, 6, 26, 3, 29, 2], h_dark, 2)
	else:
		_shape([8, 25, 10, 17, 16, 11, 25, 8, 36, 9, 45, 15, 47, 23, 41, 18, 35, 16, 31, 19, 25, 20, 19, 26, 18, 30, 16, 28, 12, 28], hair)
		_line([14, 28, 18, 30, 20, 25, 26, 20, 32, 19, 36, 16, 42, 19, 47, 23], h_dark)
		_line([13, 21, 17, 16, 24, 13, 30, 12], h_light, 2)
		_line([15, 22, 21, 18], h_light)
		_line([38, 14, 43, 17], h_light, 2)
		if id == "smith":
			_shape([7, 21, 12, 12, 9, 10, 19, 11, 20, 5, 24, 8, 31, 3, 31, 6, 39, 4, 37, 9, 45, 10, 47, 14, 43, 13, 38, 11, 27, 11, 24, 14, 14, 17], hair)
			_line([26, 10, 31, 7], h_light, 2)
			_line([23, 17, 30, 16, 34, 13, 32, 21], h_dark, 2)

func _eye(x: int, y: int, blink: bool, mood: String, lash: bool, small: bool) -> void:
	var happy := mood == "happy"
	var wonder := mood == "surprise"
	var ponder := mood in ["think","concern"]
	if blink:
		_line([x - 3, y, x - 1, y + 1, x + 2, y + 1, x + 3, y], INK)
	elif happy:
		_line([x - 3, y + 1, x - 2, y - 1, x, y - 2, x + 2, y - 1, x + 3, y + 1], INK, 2)
		_line([x - 1, y + 2, x + 2, y + 2], shadow)
	else:
		var h := (3 if small else 4) + (1 if wonder else 0) - (1 if ponder else 0)
		_oval(x, y, 3, h, IVORY)
		var px := x + (-1 if mood=="concern" else 0 if ponder else 1)
		_oval(px, y, 2, h, INK)
		_box(px - 1, y, 3, h, Color("#834133"))
		_box(px - 1, y + h - 1, 2, 1, Color("#d38346"))
		_box(px - 1, y - 2, 3, 3, Color("#2e1b29"))
		_line([x - 3, y - h + 2, x - 1, y - h, x + 2, y - h, x + 3, y - h + 1], INK)
		if lash:
			_box(x - 2, y - h, 5, 2, INK)
			_box(x - 4 if x < 34 else x + 3, y - h, 2, 1, INK)
		_box(px - 2, y - h + 1, 2, 2, IVORY)
		_box(px + 1, y + 1, 1, 1, IVORY)
	var by := y - (8 if wonder else 6)
	var lift := 1 if ponder and x < 34 else 0
	if mood=="concern":
		_line([x-3,by+2,x-1,by+1,x+2,by-1] if x<34 else [x-3,by-1,x,by+1,x+2,by+2],h_dark,2)
		return
	if mood=="resolved":
		_line([x-3,by,x+2,by+2] if x<34 else [x-3,by+2,x+2,by],h_dark,2)
		return
	_line([x - 3, by + 1, x, by - lift, x + 2, by + lift], h_dark if not old else h_light, 2 if small else 1)
	if old:
		_line([x - 3, by + 2, x, by + 1, x + 2, by + 1], shadow)

func _face(id: String, blink: bool, mouth: int, mood: String) -> void:
	var mature := old or id in ["farmer", "smith", "officer", "doctor"]
	var lash := id in ["barista", "food", "seeds", "teacher", "nurse", "cook", "customer"]
	var rosy := skin.lerp(CHEEK, 0.72 if mood in ["happy","grin"] else 0.42)
	_oval(25, 35, 4, 2, rosy)
	_oval(44, 35, 2, 2, rosy)
	for x in [23, 26, 43]:
		_line([x, 36, x + 1, 35], CHEEK)
	_eye(27, 30, blink, mood, lash, mature)
	_eye(41, 30, blink, mood, lash, mature)
	_line([35, 32, 36, 33, 35, 34], shadow)
	_box(35, 32, 1, 1, LINEN)
	if old:
		_line([20, 32, 22, 31], shadow)
		_line([21, 34, 23, 33], shadow)
		_line([28, 37, 27, 39], shadow)
		_line([30, 21, 35, 21], skin.darkened(0.12))
	if id in ["village", "elder"]:
		_shape([20, 36, 25, 39, 32, 40, 39, 40, 44, 38, 44, 42, 41, 46, 36, 49, 35, 47, 33, 50, 27, 47, 23, 43], hair, h_dark)
		_shape([23, 39, 29, 42, 38, 42, 43, 40, 40, 45, 37, 47, 36, 45, 33, 48, 29, 45], h_light)
	if mood == "surprise":
		_oval(35, 39, 2, 2 + mini(mouth, 1), INK)
		_box(34, 40, 2, 1, CHEEK)
	elif mood=="concern":
		if mouth>0:_oval(35,39,2,mouth,INK)
		else:_line([31,40,33,38,36,38,38,40],INK)
	elif mood=="resolved" and not mouth:
		_line([32,39,36,39,38,38],INK,2)
	elif mouth or mood in ["happy","grin"]:
		if mood=="grin":
			_line([29,37,31,39,34,40,38,39,40,37],INK,1)
			if mouth:
				_oval(34,39,4,mouth+1,INK)
				_box(31,38,7,1,IVORY)
				_box(32,39+mouth,5,1,Color("#ec7567"))
		else:
			var h := maxi(mouth, 1)
			var span := 4 if mood == "happy" else 3
			_oval(34, 38 + h - 1, span, h + 1, INK)
			_box(35 - span, 38 + h, 2 * span - 1, h, Color("#f27267"))
			_box(35 - span, 37, 2 * span - 1, 1, IVORY)
	elif mood == "think":
		_line([32, 39, 35, 38, 37, 39], INK)
	else:
		_line([31, 38, 33, 39, 36, 39, 38, 38], INK)
		_box(33, 40, 3, 1, shadow)
	if id in ["village", "elder"]:
		_shape([25, 38, 29, 35, 33, 34, 35, 35, 38, 34, 43, 38, 39, 38, 35, 36, 30, 38], h_light, h_dark)
	if id in ["seeds", "teacher", "doctor"]:
		for x in [27, 41]:
			var r := 6 if id == "seeds" else 5
			_line([x - r, 29, x - r + 2, 26, x, 25, x + r - 2, 26, x + r, 29, x + r, 32, x + r - 2, 35, x, 36, x - r + 2, 35, x - r, 32, x - r, 29], INK)
			_line([x - r + 1, 29, x - r + 2, 27], LINEN)
		_line([18, 29, 22, 30], INK)
		_line([32, 30, 34, 29, 36, 30], INK)

func _headwear(id: String) -> void:
	if id in ["player", "farmer"]:
		var wheat := Color("#eda74e")
		var straw := Color("#ffda7a")
		var burnt := Color("#b06230")
		_shape([8, 15, 10, 9, 15, 5, 21, 2, 31, 2, 37, 5, 42, 11, 24, 13], wheat, burnt)
		_shape([13, 10, 18, 5, 26, 3, 35, 5, 39, 8, 30, 7, 21, 8], straw)
		for x in range(14, 37, 4):
			_line([x, 10, x + 1, 8], burnt)
		var band := Color("#ae3c35") if id == "farmer" else Color("#796444")
		_line([8, 14, 17, 12, 32, 9, 41, 10], band.darkened(0.3), 4)
		_line([9, 14, 17, 12, 32, 9, 41, 10], band, 2)
		_shape([1, 22, 5, 18, 13, 14, 24, 11, 35, 10, 46, 11, 53, 15, 53, 19, 49, 17, 39, 15, 31, 15, 20, 17, 10, 21, 2, 25], wheat, INK)
		_line([2, 22, 10, 17, 23, 13, 36, 11, 47, 13, 51, 16], straw, 2)
		for x in range(8, 49, 4):
			var y := 13 + roundi(pow((x - 34) / 11.5, 2))
			_line([x, y + 1, x + 1, y], burnt)
		if id == "player":
			_line([14, 13, 11, 10, 8, 10], Color("#537846"), 2)
			_flower(16, 12, IVORY)
	elif id in ["mail", "officer"]:
		var cap := Color("#527391") if id == "mail" else Color("#35436c")
		_shape([8, 22, 5, 16, 7, 11, 14, 6, 25, 4, 39, 5, 45, 9, 46, 16, 24, 18, 12, 23], cap, INK)
		_line([8, 16, 10, 12, 17, 8, 26, 6], cap.lightened(0.28), 2)
		_shape([12, 21, 24, 15, 42, 12, 51, 14, 52, 16, 47, 17, 37, 15, 22, 18], cap.darkened(0.44), INK)
		_line([12, 19, 23, 15, 35, 13, 45, 13], GOLD if id == "officer" else cap.lightened(0.22))
		_oval(33, 10, 3, 3, INK)
		_oval(33, 10, 2, 2, GOLD)
		_box(32, 9, 2, 1, LINEN)
	elif id == "cook":
		_shape([7, 24, 6, 16, 11, 9, 22, 4, 33, 4, 42, 8, 46, 15, 38, 12, 26, 13, 14, 19, 10, 26], Color("#c54c3f"), INK)
		_line([9, 17, 14, 11, 23, 7, 34, 6], Color("#f58c65"), 2)
		for p in [[14, 15], [21, 10], [30, 8], [39, 10]]:
			_flower(p[0], p[1], LINEN)
		_shape([10, 22, 3, 20, 4, 25, 8, 29, 4, 34, 11, 33, 14, 27], Color("#d75740"), INK)
		_flower(10, 27, LINEN)
	elif id == "nurse":
		_line([8, 22, 12, 15, 19, 11, 25, 10], cloth, 3)
		_flower(12, 18, LINEN)

func _band(tone:Color)->void:
	_shape([7,22,11,16,21,11,34,9,43,11,46,16,37,13,27,14,16,18,9,25],tone,INK)
	_line([10,19,16,15,26,12,36,11,42,12],tone.lightened(0.38))

func _strap(x:int,tone:Color)->void:
	_line([x,48,x+3,53,x+4,59],INK,5)
	_line([x+1,48,x+4,53,x+5,59],tone,3)
	_line([x+3,54,x+6,53],LINEN,2)

func _personal_detail()->void:
	match detail:
		"bread":
			# An ear of grain tucked into the delivery man's hat band.
			_line([14,13,12,9,9,6],INK,2)
			_line([14,13,12,9,9,6],LINEN)
			for x in [10,12,14]:_box(x-2,x-4,3,2,GOLD)
		"sunhat":
			_shape([3,19,9,11,15,6,29,3,40,7,47,14,53,17,54,21,47,18,35,15,17,18,6,24],Color("#e7aa79"),INK)
			_line([6,18,18,13,34,11,44,14],cloth,3)
			_line([5,21,16,16,32,13,45,15,52,19],LINEN,2)
			_flower(12,16,Color("#ef6580"))
			_flower(17,13,IVORY)
		"trek":
			_strap(12,Color("#dc772c"))
			_shape([17,44,30,50,40,45,35,54,30,58,22,52],Color("#eb802e"),INK)
			_line([21,48,30,52,36,49],GOLD)
		"kerchief":
			_shape([6,20,10,12,21,5,35,5,44,10,27,11,15,18,10,24,4,31],Color("#edc473"),INK)
			_line([7,24,11,15,19,10,28,8,38,8],LINEN,2)
			_flower(10,18,cloth)
			for i in [11,16,21,40,45]:_line([i,51,i+2,58],Color("#fdbd81"))
		"braid":
			for i in range(3):
				_oval(9+i%2,38+i*4,3,3,h_dark)
				_oval(9+i%2,37+i*4,2,2,hair)
				_box(7+i%2,37+i*4,2,1,h_light)
			_flower(10,48,Color("#fd6540"))
			_box(27,55,7,4,LINEN)
		"zip":
			_line([12,47,18,45,28,52,32,55,42,46],Color("#94819a"),3)
			_line([32,54,32,59],LINEN)
			_box(32,54,3,3,Color("#b2c7c8"))
			_box(37,55,5,2,Color("#c9c9d7"))
		"ribbon":
			_shape([6,15,13,17,19,12,20,20,14,20,9,23,5,22],Color("#ed4965"),INK)
			_oval(13,18,2,2,GOLD)
			_strap(14,Color("#694345"))
		"cycle","rescue":
			var cap:=Color("#ed8d22") if detail=="rescue" else Color("#4da8cd")
			_shape([7,22,6,16,10,9,20,4,34,3,43,7,47,14,48,17,33,13,23,15,12,22],cap,INK)
			_line([7,19,15,13,26,10,37,10,46,14],LINEN,2)
			_line([14,20,21,16,32,14,42,15,49,18],cap.darkened(0.4),2)
			if detail=="cycle":
				for x in [15,23,31]:_line([x,9,x+4,6],INK,2)
				_line([13,22,13,29,16,38,25,44,31,45],INK,2)
			else:
				_shape([28,7,37,7,36,13,33,16,29,13],GOLD,INK)
				_box(31,9,4,4,Color("#bf4228"))
				_line([11,52,23,57],GOLD,3)
		"peach":
			_band(Color("#ed8c9b"))
			_flower(13,17,LINEN)
			_flower(17,14,GOLD)
			_box(24,56,12,4,LINEN)
		"knapsack":
			_strap(13,Color("#348779"))
			_line([40,48,39,54,39,60],INK,4)
			_line([41,48,40,54,40,60],Color("#50ab75"),2)
			for x in [23,26,41]:_box(x,35,1,1,shadow)
		"piano":
			_oval(11,15,6,6,INK)
			_oval(11,15,5,5,cloth)
			_line([10,16,10,12,14,11,14,15],LINEN)
			_box(8,16,3,2,LINEN)
			_box(12,15,3,2,LINEN)
			_strap(13,Color("#cc8858"))
		"scarf":
			_shape([14,44,24,48,35,49,42,44,43,51,34,56,26,55,20,60,16,58,22,52],Color("#be6349"),INK)
			_line([19,47,28,51,36,51,41,48],GOLD)
		"pace":
			_band(cloth)
			_line([11,20,8,26,9,34,12,36],INK,3)
			_oval(13,33,4,5,INK)
			_oval(13,32,3,4,Color("#5b6790"))
			_line([11,32,13,30,14,32],LINEN)
		"visor":
			_band(Color("#e4ac35"))
			_shape([16,18,27,14,38,12,48,15,53,18,49,19,41,17,31,16,21,19],Color("#ffe390"),INK)
			_flower(15,17,LINEN)
