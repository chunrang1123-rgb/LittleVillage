extends RefCounted
## Presentation only. Particle positions are functions of the shared draw clock,
## so a paused village is still, and none of this consumes simulation randomness.
const PLAY := Rect2(24,53,592,246)
const PUDDLES := [Vector2(206,211),Vector2(538,142),Vector2(640,330),Vector2(992,150)]
const BANKS := [Vector2(226,46),Vector2(650,63),Vector2(993,39),Vector2(303,384),Vector2(371,385)]
const FIREFLIES := {
	"village":[Vector2(78,233),Vector2(552,272)],
	"creek":[Vector2(194,177),Vector2(482,256)],
	"reservoir":[Vector2(96,196),Vector2(505,266)],
	"backmountain":[Vector2(189,197),Vector2(500,191)],
	"range":[Vector2(92,182),Vector2(532,191)],
	"westfield":[Vector2(97,230),Vector2(477,155)],
	"plain":[Vector2(110,149),Vector2(448,224)],
	"meadow":[Vector2(157,181),Vector2(378,198)]
}
# Left and right shops, home and its two neighbours.
const EAVES := [Vector2(226,4),Vector2(998,-8),Vector2(361,362),Vector2(89,-163),Vector2(1135,-166)]
const LIGHTS_OUT := [1250,1350,1300,1230,1270]
const PETALS := [Color("#ffcdc9"),Color("#fff0dc"),Color("#ffc2dd")]
const LEAVES := [Color("#c34d25"),Color("#f79437"),Color("#eab529")]

static func _hearth(minute: int, season: String) -> float:
	var breakfast := 1.0-smoothstep(453.0,533.0,minute)
	var supper := smoothstep(979.0,1066.0,minute)*(1.0-smoothstep(1190.0,1280.0,minute))
	var cooking := maxf(breakfast,supper) if minute>=360 else 0.0
	return maxf(cooking,0.58 if season=="Winter" else 0.0)

static func _smoke(c: CanvasItem, mouth: Vector2, t: float, heat: float, windy: bool, steam := false) -> void:
	if heat<=0.0: return
	var height := 23 if steam else 39
	for i in range(7):
		var rise := fposmod(t*(0.47 if steam else 0.26)+float(i)/7,1.0)
		var lift := rise*height
		var shift := sin(5.5*rise+t*1.75)*rise*5.0+lift*(0.98 if windy else 0.22)
		var p := (mouth+Vector2(shift,-lift)).round()
		var w := roundf(2.0+rise*(5.0 if steam else 9.0))
		var amount := heat*sin(rise*PI)*0.58
		c.draw_rect(Rect2(p-Vector2(w*0.5,0),Vector2(w,3)),Color(0.74,0.77,0.78,amount*0.68))
		c.draw_rect(Rect2(p-Vector2(w*0.5-1,1),Vector2(w-1,2)),Color(1,0.98,0.91,amount))

static func _puddle(c: CanvasItem, p: Vector2, t: float) -> void:
	c.draw_rect(Rect2(p-Vector2(10,2),Vector2(20,5)),Color("#49586665"))
	c.draw_rect(Rect2(p-Vector2(13,1),Vector2(25,3)),Color("#83a8b2b5"))
	c.draw_rect(Rect2(p-Vector2(6,3),Vector2(14,5)),Color("#96b8be71"))
	var rip := fposmod(t*1.33+p.x*0.0063,1.0)
	var w := roundf(2+11*rip)
	var glint := Color(0.91,0.99,1,0.76*sin(rip*PI))
	c.draw_rect(Rect2(p-Vector2(w/2,1),Vector2(w,1)),glint)
	c.draw_rect(Rect2(p-Vector2(w/2-2,1-rip*3),Vector2(w-1,1)),glint)

static func ground(c: CanvasItem, id: String, minute: int, season: String, weather: String, t: float, market: bool) -> void:
	if id!="village": return
	if weather=="Rain":
		for p: Vector2 in PUDDLES: _puddle(c,p,t)
	elif season=="Winter":
		for p: Vector2 in BANKS:
			c.draw_rect(Rect2(p-Vector2(13,1),Vector2(26,3)),Color("#88a2b29e"))
			c.draw_rect(Rect2(p-Vector2(12,2),Vector2(23,3)),Color("#e7efef"))
			c.draw_rect(Rect2(p-Vector2(9,4),Vector2(12,3)),Color("#fffdf7"))
			c.draw_rect(Rect2(p+Vector2(12,0),Vector2(4,2)),Color("#e7efef"))
	# The cooking fire is busiest around breakfast and supper.
	var flue := Vector2(310,327)
	c.draw_rect(Rect2(flue,Vector2(7,10)),Color("#685249"))
	c.draw_rect(Rect2(flue+Vector2(1,1),Vector2(3,7)),Color("#a88770"))
	c.draw_rect(Rect2(flue-Vector2(1,1),Vector2(9,3)),Color("#4a4241"))
	_smoke(c,flue+Vector2(3,0),t,_hearth(minute,season),weather=="Wind")
	if market and minute>=420 and minute<1080:
		c.draw_rect(Rect2(855,282,12,9),Color("#644134"))
		c.draw_rect(Rect2(855,280,12,6),Color("#373b3c"))
		c.draw_rect(Rect2(853,279,16,2),Color("#565049"))
		c.draw_rect(Rect2(859,287,4,3),Color("#fc9952"))
		_smoke(c,Vector2(861,279),t,1.0,weather=="Wind",true)

static func _lantern(c: CanvasItem, p: Vector2, strength: float, t: float) -> void:
	if strength<=0.0: return
	var power := strength*(0.95+0.05*sin(t*3.5+p.x))
	for r in [18,13,8,5]:
		c.draw_circle(p,r,Color(1,0.65,0.16,power*(0.05 if r>10 else 0.18)))
	c.draw_rect(Rect2(p-Vector2(1,8),Vector2(2,5)),Color("#534237"))
	c.draw_rect(Rect2(p-Vector2(3,5),Vector2(6,10)),Color("#713324"))
	c.draw_rect(Rect2(p-Vector2(4,3),Vector2(8,6)),Color("#d55831"))
	c.draw_rect(Rect2(p-Vector2(2,3),Vector2(4,6)),Color(1.0,0.89,0.49,power))

static func _glowbugs(c: CanvasItem, id: String, t: float, dark: float) -> void:
	for patch: Vector2 in FIREFLIES.get(id,[]):
		for i in range(5):
			var a := i*4.11+patch.x*0.13
			var p := patch+Vector2(15*(i-2)+sin(t*0.7+a)*8,sin(t*0.83+a*1.4)*8+cos(a)*6)
			var pulse := dark*smoothstep(-0.62,0.88,sin(1.63*t+a))
			c.draw_circle(p.round(),4.0,Color(0.83,0.98,0.21,pulse*0.18))
			c.draw_rect(Rect2(p.round(),Vector2(2,2)),Color(1,0.99,0.47,pulse))

static func _air_point(i: int, t: float, weather: String) -> Vector2:
	var spread := Vector2(i*131.891+i*i*7.13,i*82.93+i*i*4.85)
	var dx := 5.0+float(i%5)
	var dy := 9.0+float(i%7)
	match weather:
		"Rain":
			dx=-44.0
			dy=187.0+float(i%5)*21.0
		"Snow":
			spread.x+=sin(t*1.2+i)*8
			dy+=9.0
		"Wind":
			dx=64.0+float(i%5)*7.0
			spread.y+=sin(t*2.1+i)*9
		_:
			spread.x+=sin(t*1.45+i)*6
	# Margins include line endings, streaks and fluttering leaves.
	return (Vector2(29,55)+(spread+Vector2(dx,dy)*t).posmodv(Vector2(574,234))).round()

static func _drift(c: CanvasItem, season: String, t: float, wind: bool) -> void:
	var palette := LEAVES if season=="Autumn" else PETALS
	for i in range(30 if wind else 15):
		var p := _air_point(i,t,"Wind" if wind else "Clear")
		if wind and (i%3==0 or season in ["Summer","Winter"]):
			c.draw_line(p,p+Vector2(5+i%7,1),Color("#fff9dc7b"),1)
			continue
		var tone: Color=palette[i%3]
		var flutter := roundf(sin(t*3.35+i))
		c.draw_rect(Rect2(p,Vector2(3,1)),tone)
		c.draw_rect(Rect2(p+Vector2(1,flutter),Vector2(2,1)),tone.lightened(0.22))

static func sky(c: CanvasItem, id: String, minute: int, season: String, weather: String, t: float, market: bool, dark: float, origin:=Vector2.ZERO) -> void:
	if weather=="Rain":
		c.draw_rect(Rect2(Vector2(24,53)-Vector2(24,53)/c._zoom,Vector2(640,360)/c._zoom) if id=="village" and "_zoom" in c else PLAY,Color("#3656832a"))
		for i in range(95):
			var p := _air_point(i,t,weather)
			if id=="village" and "pause_seat" in c and c.pause_seat.sitting and c.pause_seat.roof and Rect2(c.pause_seat.foot-origin-Vector2(28,38),Vector2(56,37)).has_point(p):continue
			c.draw_line(p,p+Vector2(-2,5+i%4),Color("#d6f4ff87"),1)
	elif weather=="Snow":
		for i in range(95):
			var p := _air_point(i,t,weather)
			var size := 2 if i%3==0 else 1
			c.draw_rect(Rect2(p+Vector2.DOWN,Vector2(size,size)),Color("#7c9aab85"))
			c.draw_rect(Rect2(p,Vector2(size,size)),Color("#fffef5ee"))
	elif weather=="Wind" or season in ["Spring","Autumn"]:
		_drift(c,season,t,weather=="Wind")
	elif season=="Summer" and dark>0.15 and minute>=1080:
		_glowbugs(c,id,t,dark)
	if id=="village":
		var light := smoothstep(0.09,0.61,dark)
		if weather=="Rain": light=maxf(light,0.58)
		for i in range(EAVES.size()):
			if minute>=360 and minute<LIGHTS_OUT[i]:
				_lantern(c,EAVES[i]-origin,light,t)
		if market and minute>=360 and minute<1250:
			_lantern(c,Vector2(936,255)-origin,light,t)
