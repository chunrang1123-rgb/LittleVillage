extends RefCounted
## A walk under the trees. Nothing here changes the day, inventory or friendships.
const Art = preload("res://scripts/minhwa_art.gd")
const LEFT := 72.0
const RIGHT := 568.0
const GROUND := 278.0
const SCOOP := 0.32
const THROW := 0.83
const PINK := [Color("#ffbbd9"),Color("#fff4ef"),Color("#ff92bf"),Color("#ffdfeb")]
const FALL := [Color("#f09922"),Color("#e04d22"),Color("#ffdb43"),Color("#bb311b")]
var spring := true
var x := 297.0
var facing := 1.0
var elapsed := 10.0
var stride := 0.0
var walking := false
var spin := 0.0
var slow_spin := 0.0
var attraction := 0.0
var origin := Vector2.ZERO
var breeze := 1.0
var chip_start := 0.0
var chip_end := 0.0

func reset(quarter: int) -> void:
	spring = quarter == 0
	x = 297.0
	facing = 1.0
	elapsed = 10.0
	stride = 0.0
	walking = false
	spin = 0.0
	slow_spin = 0.0
	attraction = 0.0
	origin = Vector2.ZERO
	breeze = 1.0
	chip_start = 0.0
	chip_end = 0.0

func act() -> void:
	if elapsed < (0.28 if spring else THROW): return
	if not spring:
		# The squirrel runs from its last resting spot when invited again.
		chip_start = _chip_x() if elapsed < 6.0 else (675.0 if x < 320.0 else -35.0)
		chip_end = x + 68.0 * facing
		walking = false
	origin = Vector2(x + facing * 28.0, GROUND - (71.0 if spring else 61.0))
	breeze = facing
	elapsed = 0.0

func advance(delta: float, direction: float) -> void:
	var old := elapsed
	elapsed += delta
	# Integrate an exponentially slowing wheel so it coasts at any frame rate.
	if spring:
		var angle := 0.42 * delta + 13.0 * (exp(-old) - exp(-elapsed))
		spin = fposmod(spin+angle,TAU)
		slow_spin = fposmod(slow_spin+angle*0.25,TAU)
		# A second gust keeps the butterflies close instead of sending them back.
		var approach := clampf(4.1-old,0.0,delta)
		attraction = minf(1.0,attraction+approach/1.16)
		attraction = maxf(0.0,attraction-(delta-approach)/2.3)
	var step := delta if spring else clampf(elapsed - THROW,0.0,delta)
	var next := clampf(x + clampf(direction,-1.0,1.0) * 100.0 * step,LEFT,RIGHT)
	walking = not is_equal_approx(next,x)
	if walking:
		facing = signf(next - x)
		stride = fposmod(stride + absf(next - x) * 0.15,TAU)
		x = next

func hint() -> String:
	if spring:
		if elapsed < 1.2: return "꽃잎이 바람개비를 따라 빙글 돈다."
		if elapsed < 4.1 and not walking: return "밀짚모자에 나비가 살며시 내려앉았다."
		return "A/D 산책  ·  꽃나무 아래서 바람을 일으켜 보자."
	if elapsed < SCOOP: return "바스락. 잘 마른 잎을 두 손에 가득 모았다."
	if elapsed < 1.7: return "어디선가 다람쥐 한 마리가 뛰어온다!"
	if elapsed < 5.3: return "다람쥐 앞발에 동그란 도토리가 보인다."
	return "A/D 산책  ·  낙엽이 발밑에서 바스락거린다."

func _shadow(c: CanvasItem, p: Vector2, w: float) -> void:
	c.draw_set_transform(p,0.0,Vector2(1.0,0.21))
	c.draw_circle(Vector2.ZERO,w,Color(0.18,0.08,0.06,0.17))
	c.draw_circle(Vector2.ZERO,w*0.7,Color(0.18,0.08,0.06,0.20))
	c.draw_set_transform(Vector2.ZERO)

func _leaf(c: CanvasItem, p: Vector2, phase: float, i: int, size: float, alpha: float = 1.0) -> void:
	if p.x < 1 or p.x > 639 or p.y < 42 or p.y > 307: return
	var shade: Color = (PINK if spring else FALL)[i%4]
	shade.a = alpha
	var across := Vector2.from_angle(phase) * size
	var up := across.orthogonal() * (0.20 + 0.48 * absf(cos(phase * 1.3)))
	if spring:
		c.draw_colored_polygon(PackedVector2Array([p-across,p-up,p+across,p+up]),shade)
		c.draw_line(p-across,p,Color(1,0.97,0.92,alpha*0.72),1.0)
	else:
		c.draw_colored_polygon(PackedVector2Array([p-across,p-up,p+across*0.4-up*1.25,
			p+across*0.46-up*0.47,p+across*1.3,p+across*0.46+up*0.47,
			p+across*0.4+up*1.25,p+up]),shade)
		c.draw_line(p-across*1.3,p+across*0.42,Color(0.48,0.18,0.08,alpha*0.68),1.0)

func _drift(c: CanvasItem,t: float,gentle: bool) -> void:
	for i in range(6 if gentle else 23):
		var y := fposmod(float(i*97) + (10.0+i%8)*t,242.0)
		var phase := t*1.52 + i*4.1
		var px := fposmod(i*137.0 + y*0.31 + sin(phase)*10.0,640.0)
		_leaf(c, Vector2(px,y+44.0),phase,i,2.0+i%3,1.0-smoothstep(217.0,242.0,y))

func _farmer(c: CanvasItem,gentle: bool) -> void:
	var hop := 0.0 if gentle or not walking else absf(sin(stride))*3.0
	var feet := Vector2(x,GROUND-hop)
	_shadow(c,Vector2(x,GROUND),23.0)
	var pose := 11 if spring else 8
	var height := 92.0
	var offset := 4.0 if spring else 0.0
	if not spring and elapsed < THROW:
		if elapsed < SCOOP:
			pose = 9
			height = 77.0
			offset = 16.0
		else:
			pose = 10
			height = 95.0
			if not gentle: feet.y -= 6.0 * sin(PI*(elapsed-SCOOP)/(THROW-SCOOP))
	Art.sprite(c,"outings",pose,Rect2(feet.x-50+facing*offset,feet.y-height,100,height),Color.WHITE,true,facing<0.0)
	if spring:
		# Rotate only the paper wheel around the pin painted in the farmer's hand.
		var pin := feet + Vector2(25*facing,-71)
		c.draw_set_transform(pin,slow_spin if gentle else spin)
		Art.sprite(c,"outings",12,Rect2(-16,-16,32,32))
		c.draw_set_transform(Vector2.ZERO)

func _butterflies(c: CanvasItem, t: float, gentle: bool) -> void:
	for i in range(3):
		var phase := t*1.92 + 2.8*i
		var start := Vector2(105.0 + i*212.0 + 51*cos(phase*0.47),149+31*sin(phase))
		var perch := Vector2(x,GROUND-94)
		if i > 0: perch += Vector2((43+i*13)*cos(phase),24*sin(phase)-16)
		var toward := smoothstep(0.05*i,1.0,attraction)
		var at := start.lerp(perch,toward)
		at.y -= 36.0*sin(PI*toward)
		var w := 18.0 if i==0 else 26.0
		var flap := 1.0 if gentle else 0.35+0.65*absf(sin(t*9.2+i))
		Art.sprite(c,"outings",7 if i==0 else 6,Rect2(at.x-w*flap*0.5,at.y-12,w*flap,13),Color.WHITE,false)

func _burst(c: CanvasItem, gentle: bool) -> void:
	# Each airborne leaf has a brief upward impulse, then flutters down.
	var age := elapsed if spring else elapsed-SCOOP
	if age < 0.0 or age > 2.45: return
	for i in range(11 if gentle else 41):
		var a := float(i)*2.39996
		var u := age / (1.25 + 0.11*(i%11))
		if u >= 1.0: continue
		var reach := 0.60 if gentle else 1.0
		var end_x := origin.x + reach * (breeze*(54.0 if spring else 20.0) + cos(a)*144.0)
		var p := origin.lerp(Vector2(end_x,GROUND+float(i%19)-6.0),u)
		p.y -= sin(PI*pow(u,0.62))*reach*(59.0+i%8*9.0)
		p.x += reach * (sin(a)*82.0*sin(PI*u) + 11.0*sin(12*u+a)*u)
		_leaf(c,p,a+u*6.0,i,3.0+i%4,1.0-smoothstep(0.85,1.0,u))

func _chip_x() -> float:
	var approach := smoothstep(0.08,1.16,elapsed)
	var escape := smoothstep(5.1,6.0,elapsed)
	return lerpf(lerpf(chip_start,chip_end,approach),675.0 if chip_end>320.0 else -35.0,escape)

func _chipmunk(c: CanvasItem, t: float, gentle: bool) -> void:
	if elapsed >= 6.0: return
	var px := _chip_x()
	var leap := 0.0
	if not gentle:
		var jump := clampf((elapsed-0.84)/0.63,0,1)
		leap = 32.0*sin(PI*jump)
		if elapsed < 0.84 or elapsed > 5.1: leap += absf(sin(17*elapsed))*5.0
		else: leap += 0.7*sin(t*6.0)
	var right := chip_end>chip_start if elapsed<1.1 else px<x
	if elapsed>5.1: right = chip_end>320.0
	_shadow(c,Vector2(px,289),14.0)
	Art.sprite(c,"outings",14,Rect2(px-24,256-leap,48,33),Color.WHITE,true,right)

func draw(c: CanvasItem, t: float, gentle: bool) -> void:
	var phase := t*0.18 if gentle else t
	_drift(c,phase,gentle)
	if not spring:
		for px in [122,451,571]:
			Art.sprite(c,"outings",13,Rect2(px-43,228,86,37))
	_farmer(c,gentle)
	if spring: _butterflies(c,phase,gentle)
	else: _chipmunk(c,phase,gentle)
	_burst(c,gentle)
