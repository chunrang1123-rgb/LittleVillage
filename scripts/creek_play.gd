extends RefCounted
## A pool above the fishing pier. This scene never reads the farm inventory,
## calls a fishing attempt, or awards anything for a longer skip.
const Art = preload("res://scripts/minhwa_art.gd")
const TOES := Vector2(165,247)
const HAND := Vector2(168,166)
# Anchor the same boulder beneath all three silhouettes, even with legs out.
const SEAT_X := [106.0,122.0,124.0]
const SPLASH_LIFE := 1.10
const REACH := [107.0,76.0,63.0,52.0,43.0,34.0]
const FLIGHT := [0.90,0.72,0.61,0.53,0.46,0.40]
const GRAVITY := 486.0
const WINDOW := 0.24

var game := false
var flying := false
var skips := 0
var _kick := 0.0
var _funded := 0
var _timed := false
var _start := Vector2.ZERO
var _end := Vector2.ZERO
var _elapsed := 0.0
var _splashes: Array[Dictionary] = []
var _cool := 0.0

func reset() -> void:
	game = false
	flying = false
	skips = 0
	_kick = 0.0
	_funded = 0
	_timed = false
	_elapsed = 0.0
	_start = Vector2.ZERO
	_end = Vector2.ZERO
	_splashes.clear()
	_cool = 0.0

func toggle() -> void:
	var next := not game
	reset()
	game = next

func skip_window() -> bool:
	return flying and not _timed and _funded < FLIGHT.size() and FLIGHT[skips] - _elapsed <= WINDOW

func act() -> void:
	if not game:
		if _kick <= 0.0: _kick = 0.62
	elif not flying:
		skips = 0
		_funded = 2
		flying = true
		_launch(HAND)
	elif skip_window():
		_timed = true
		_funded += 1

func _launch(origin: Vector2) -> void:
	_timed = false
	_start = origin
	_end = Vector2(origin.x + REACH[skips], 239.0 - 3.25*skips)
	_elapsed = 0.0

# Each arc meets a different point on the receding stream surface. Sampling
# by elapsed time, including any remainder of a frame, avoids missed bounces.
func stone_at(seconds: float) -> Vector2:
	if not flying: return _end
	var duration: float = FLIGHT[skips]
	var offset := clampf(seconds, 0.0, duration)
	var path := _start.lerp(_end, offset / duration)
	path.y -= GRAVITY * 0.5 * offset * (duration - offset)
	return path

func _splash(where: Vector2, age: float, kick: bool) -> void:
	if age >= SPLASH_LIFE: return
	_splashes.append({"at":where, "age":age, "kick":kick})
	_cool = maxf(_cool, SPLASH_LIFE - age)

func advance(delta: float) -> void:
	if delta <= 0: return
	_cool = maxf(0, _cool - delta)
	for i in range(_splashes.size()-1, -1, -1):
		_splashes[i].age += delta
		if _splashes[i].age >= SPLASH_LIFE: _splashes.remove_at(i)
	if _kick > 0:
		var then := _kick
		_kick = maxf(0.0, _kick - delta)
		if then > 0.49 and _kick <= 0.49:
			_splash(TOES, delta - (then - 0.49), true)
	while flying and delta > 0.0:
		var remaining: float = FLIGHT[skips] - _elapsed
		if delta < remaining:
			_elapsed += delta
			return
		delta -= remaining
		_splash(_end, delta, false)
		skips += 1
		if skips >= _funded:
			flying = false
		else:
			_launch(_end)

func hint() -> String:
	if not game:
		if _cool > 0.0: return "아, 차가워! 피라미들이 쏜살같이 흩어진다."
		return "발끝을 담그니 등줄기의 땀이 식는다."
	if not flying:
		if skips > 0: return "퐁당!  %d번 튀었다. 납작한 돌을 하나 더 골라 볼까." % skips
		return "돌을 던지고 물에 닿기 직전 금빛 고리가 뜨면 한 번 더!"
	if skip_window(): return "지금 한 번 더!   Space"
	if _timed: return "좋아, 한 번 더 튀겠어!"
	if _funded == FLIGHT.size(): return "물 건너 저쪽까지 갈 것 같아!"
	return "수면에 금빛 고리가 뜨면 Space를 눌러 봐."

func _ring(c: CanvasItem, p: Vector2, radius: float, tone: Color) -> void:
	var rim := PackedVector2Array()
	for i in range(25):
		var theta := TAU * i / 24.0
		rim.append(p + Vector2(cos(theta),sin(theta)*0.24)*radius)
	c.draw_polyline(rim,tone,1.45)

# The moving waterline shades only submerged pixels. A little of each foot,
# the front of the rock and the lower third of the melon stay under water.
func _wade(c: CanvasItem, frame: int, area: Rect2, water: float) -> void:
	if not Art.sprite(c,"outings",frame,area): return
	var pixel := Art.uses_world_pixels(c)
	var atlas := Art.world_texture("outings") if pixel else Art.texture("outings")
	var uv := Art.world_source_box("outings",frame) if pixel else Art.source_box("outings",frame)
	var ratio := minf(area.size.x/uv.size.x,area.size.y/uv.size.y)
	var extent := uv.size*ratio
	var depth := clampf(area.end.y-water,0.0,extent.y)
	var dest := Rect2(area.get_center().x-extent.x*0.5,water,extent.x,depth)
	var slice := Rect2(uv.position.x,uv.end.y-depth/ratio,uv.size.x,depth/ratio)
	c.draw_texture_rect_region(atlas,dest,slice,Color("#55c5d5eb"))
	for i in range(3):
		var x := dest.position.x+extent.x*(0.13+i*0.27)
		c.draw_line(Vector2(x,water+i%2),Vector2(x+extent.x*0.18,water+i%2),Color("#d1fffaab"),1.6)

func _water(c: CanvasItem, t: float, gentle: bool) -> void:
	for i in range(5):
		var beat := 0.57*t + i*1.44
		var alarm := 0.0 if gentle else (1.0 - smoothstep(0.72,1.10,_cool))*_cool*41.0
		var p := Vector2(317+121*sin(beat),264+sin(beat*2.0+i)*20)
		p += Vector2(cos(beat),0.5*sin(beat))*alarm
		var w := float(24+4*(i%3))
		Art.sprite(c,"outings",5,Rect2(p.x-w*0.5,p.y-6,w,12),Color(0.67,0.88,0.9,0.69),true,cos(beat)<0)
	for i in range(24):
		var p := Vector2(189 + fposmod(i*163.66+t*8.0,300), 198+i*37%93).round()
		var shine := pow(maxf(0,sin(2.72*t+i*2.34)),5.0)
		if shine < 0.07: continue
		var tint := Color(0.94,1,0.94,shine*0.89)
		c.draw_rect(Rect2(p-Vector2(4,0), Vector2(8,1)),tint)
		if shine>0.7: c.draw_rect(Rect2(p-Vector2(0,2), Vector2(1,5)),tint)
	var melon := Vector2(507+sin(t*0.86)*2.8,280+sin(t*2.14)*1.5)
	_ring(c,melon,37+sin(t*1.8)*4.0,Color("#b7fbffad"))
	_wade(c,3,Rect2(melon.x-35,melon.y-52,70,67),melon.y)
	_ring(c,melon,29,Color("#e8ffffc7"))

func _draw_splash(c: CanvasItem, entry: Dictionary, gentle: bool) -> void:
	var age: float = entry.age
	var where: Vector2 = entry.at
	var kick: bool = entry.kick
	var force := 1.0 if kick else 0.64
	var total := 21 if kick else 11
	if gentle:
		force *= 0.60
		total = 6
	var fade := 1.0 - age/SPLASH_LIFE
	for delay in [0.0,0.19,0.35]:
		var since: float = age-delay
		if since < 0.0: continue
		var center := where+Vector2(since*8,0)
		_ring(c,center,6+force*since*58,Color(0.81,1.0,1.0,fade*0.90))
	if age > 0.76: return
	for i in range(total):
		var v := Vector2(-53.0+float(i*87%204), -85.0-float(i*71%137))*force
		if not kick: v.x -= 36.0
		var offset := v*age+Vector2(0,302.0*age*age)
		if offset.y>0.0: continue
		var tip := (where+offset).round()
		var tail := tip-(v+Vector2(0,604*age))*0.024
		c.draw_line(tail,tip,Color("#4fc6e6ed"),2.4)
		c.draw_circle(tip,1.1+0.25*(i%3),Color("#e2ffff"))

# The far arm sits behind the torso and knees. At release the stone and
# fingertips share a single origin. The arm then comes back to the lap.
func _throw_arm(c: CanvasItem) -> void:
	var release := flying and skips==0
	var amount := 1.0 - smoothstep(0.05,0.39,_elapsed) if release else 0.0
	var shoulder := Vector2(119,165)
	var elbow := Vector2(131,187).lerp(Vector2(143,173),amount)
	var fingers := Vector2(147,183).lerp(HAND,amount)
	var forearm := elbow.lerp(fingers,0.54)
	var outline := Color("#513728")
	c.draw_line(elbow, fingers, outline, 10)
	c.draw_line(elbow, fingers, Color("#eda572"), 7)
	c.draw_line(elbow, forearm, Color("#ffc18e"), 4)
	c.draw_circle(fingers,5.7,outline)
	c.draw_circle(fingers,4.5,Color("#ffca96"))
	c.draw_line(shoulder,elbow,outline,15)
	c.draw_line(shoulder,elbow,Color("#efd7a9"),12)
	c.draw_line(shoulder-Vector2(0,2),elbow-Vector2(0,2),Color("#fff1cd"),5)
	if not flying:
		c.draw_circle(fingers-Vector2(0,5),4,Color("#4d3833"))
		c.draw_circle(fingers-Vector2(0,6),3,Color("#c9a480"))

func _draw_stone(c: CanvasItem, gentle: bool) -> void:
	var p := stone_at(_elapsed)
	if skip_window() or _timed:
		var ring: float = 10.0 if gentle else 9.0+32.0*(FLIGHT[skips]-_elapsed)
		_ring(c,_end,ring+2,Color("#774317cc"))
		_ring(c,_end,ring,Color("#ffe674") if not _timed else Color("#a6ffee"))
	if not gentle:
		for i in range(1,6):
			if _elapsed>i*0.021:
				c.draw_circle(stone_at(_elapsed-i*0.021),1.5,Color(1,0.96,0.76,0.7-i*0.1))
	c.draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("#282f39"),5.0)
	c.draw_line(p-Vector2(2,1),p+Vector2(2,1),Color("#e7c69e"),2.0)

func draw(c: CanvasItem, t: float, gentle: bool) -> void:
	var phase := 0.0 if gentle else t
	_water(c,phase,gentle)
	var frame := 0
	if _kick>0: frame = 2 if _kick<=0.49 and _kick>0.21 else 1
	var waterline := TOES.y + 1.5*sin(phase*2.23)
	if game: _throw_arm(c)
	_wade(c,frame,Rect2(SEAT_X[frame]-88,100,176,166),waterline)
	if frame==0:
		_ring(c,TOES,12+sin(phase*2.0)*4.0,Color("#b3effbba"))
	for entry in _splashes: _draw_splash(c,entry,gentle)
	if flying: _draw_stone(c,gentle)
	var insect := Vector2(419+93*sin(phase*0.84),129+sin(phase*1.68)*16+sin(phase*5.73)*3)
	var heading := Vector2(78.12*cos(phase*0.84),26.88*cos(phase*1.68)+17.19*cos(phase*5.73))
	c.draw_set_transform(insect,heading.angle()+PI*0.5)
	Art.sprite(c,"outings",4,Rect2(-19,-12,38,25))
	c.draw_set_transform(Vector2.ZERO)
