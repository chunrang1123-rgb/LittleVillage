extends RefCounted
## 샘물마당 · a ring of pale granite around a mountain spring.
## Scenic art is painted once per season. Local seeded noise never consumes farm RNG.
const CENTER := Vector2(1495,-449)
const BENCHES := [Vector2(1429,-481),Vector2(1568,-477)]
const ORIGIN := Vector2i(148,106)
const BOUNDS := Rect2(CENTER-Vector2(ORIGIN),Vector2(296,198))
const LAMPS := [Vector2(-99,-22),Vector2(86,33)]
const FLOWERBEDS := [
	Vector2i(-80,-54),Vector2i(-40,-49),Vector2i(-19,-54),
	Vector2i(47,-46),Vector2i(70,-50),Vector2i(103,-8),
	Vector2i(-89,38),Vector2i(-71,47),Vector2i(-51,54),
	Vector2i(71,46),Vector2i(50,54)
]
const WATER := Vector2(0,-8)
const INK := Color("3e4f54")
const LIME := Color("fff2d3")

static func blocked(p:Vector2)->bool:
	return ((p-CENTER)/Vector2(31,15)).length_squared()<1.0

static func _rect(im:Image,x:int,y:int,w:int,h:int,col:Color)->void:
	im.fill_rect(Rect2i(ORIGIN+Vector2i(x,y),Vector2i(w,h)),col)

static func _oval(im:Image,x:int,y:int,w:int,h:int,col:Color)->void:
	for dy in range(-h,h+1):
		var dx:=roundi(w*sqrt(1.0-pow(dy/(h+0.35),2)))
		_rect(im,x-dx,y+dy,2*dx+1,1,col)

static func _pave(im:Image,rng:RandomNumberGenerator)->void:
	# The low curb disappears at the two level entrances. The south stair
	# fans out one course at a time, with a contrasting nosing for each tread.
	for i in 6:
		var x:=-142+i*8
		var y:=i-3
		_oval(im,x,y,5,5,Color("867c68"))
		_oval(im,x,y-1,5,4,Color("e4cfa9") if i%2 else Color("cbb998"))
	for i in 6:
		var x:=18+i*4
		var y:=-60-i*6
		_oval(im,x,y,10,3,Color("827e72"))
		_oval(im,x,y-1,10,3,Color("decda9") if i%2 else Color("c7b296"))
	_oval(im,3,6,119,65,Color("38443955"))
	_oval(im,0,4,119,65,Color("697069"))
	_oval(im,0,2,119,65,Color("aca383"))
	var shades:=[Color("ded0b6"),Color("e4dbc8"),Color("d1c5ac"),Color("cabb9d"),Color("ded0af"),Color("d9c9ae")]
	var rings:=[]
	for i in 15:
		var row:=[]
		for j in 54:
			var tile:Color=shades[rng.randi_range(0,5)]
			if i in [4,12]: tile=tile.lerp(Color("668589"),0.57)
			elif i==14: tile=tile.lerp(Color("faf1d6"),0.5)
			row.append(tile)
		rings.append(row)
	for y in range(-65,66):
		for x in range(-119,120):
			var pt:=Vector2(x,y*1.83)
			var r:=pt.length()
			if r>119.5:continue
			var angle:=pt.angle()/TAU+0.5
			var band:float=(r+0.43*sin(pt.x*0.29+pt.y*0.18))/8.0
			var row:=int(band)
			var place:=fposmod(angle*(row*3+8)+row*0.39+0.04*sin(pt.y*0.35),float(row*3+8))
			var col:Color=rings[row][int(place)]
			var joint:=fposmod(place,1.0)
			var edge:=fposmod(band,1.0)
			if edge<0.155 or joint<0.055: col=col.lerp(Color("807966"),0.42)
			elif edge>0.83 or joint>0.94: col=col.lerp(LIME,0.58)
			elif rng.randi()%27==0: col=col.darkened(0.062)
			im.set_pixel(ORIGIN.x+x,ORIGIN.y+y,col)
	for i in 4:
		var w:=23+2*i
		var y:=59+4*i
		_rect(im,-w,y,2*w,5,Color("81796d"))
		_rect(im,-w,y,2*w,3,Color("d5c9b2"))
		_rect(im,-w,y,2*w,1,LIME)
		for j in range(-w+5+i%2*7,w,15):_rect(im,j,y,1,3,Color("b1a58f"))

static func _bench(im:Image,x:int,y:int,s:int)->void:
	_oval(im,x+2,y+1,22,4,Color("998972"))
	for side in [-18,15]:
		_rect(im,x+side,y-20,4,22,INK)
		_rect(im,x+side+1,y-19,2,20,Color("577a69"))
		_rect(im,x+side-1,y,6,2,INK)
	for d in [-21,-16,-9,-6]:
		_rect(im,x-20,y+d,41,4,Color("683929"))
		_rect(im,x-19,y+d,39,3,Color("bd6b3c"))
		_rect(im,x-19,y+d,39,1,Color("f5b56c"))
		for side in [-17,16]:_rect(im,x+side,y+d+1,2,1,INK)
	for side in [-21,19]:
		_rect(im,x+side,y-10,3,8,INK)
		_rect(im,x+side-1,y-12,5,3,Color("345749"))
		_rect(im,x+side,y-12,3,1,Color("8aaf83"))
	if s==3:
		_rect(im,x-19,y-22,38,2,Color("f5feff"))
		_rect(im,x-18,y-9,10,2,Color("e6f2f7"))

static func _planter(im:Image,rng:RandomNumberGenerator,x:int,y:int,s:int)->void:
	_oval(im,x+1,y+1,14,5,Color("6b6657"))
	_oval(im,x,y-1,13,5,Color("a78164"))
	_oval(im,x,y-3,13,5,Color("f8dcb5"))
	_oval(im,x,y-3,11,4,Color("496345"))
	var base:Color=[Color("328257"),Color("29765d"),Color("9c5433"),Color("427673")][s]
	var hi:Color=[Color("a7c95c"),Color("6cb558"),Color("ef9a37"),Color("f2f6f6")][s]
	var flowers:Array=[["d05372","ff8fa1","fff4de"],["635ba6","9a93e3","e3efff"],["c0432f","ff9a38","ffee8d"],["872f43","df4c4d","ffd6a5"]][s]
	for k in 9:
		var dx:=rng.randi_range(-10,10)
		var dy:=rng.randi_range(-11,-7)
		_oval(im,x+dx,y+dy,5,4,base.darkened(0.27))
		_oval(im,x+dx,y+dy-2,4,3,base)
	if s==3:
		_oval(im,x,y-12,12,4,Color("c9d8e5"))
		_oval(im,x-2,y-14,10,4,Color("f3fcff"))
	for k in (26 if s==3 else 62):
		var a:=rng.randf()*TAU
		var r:=sqrt(rng.randf())
		var dx:=roundi(cos(a)*r*14)
		var dy:=roundi(sin(a)*r*6)
		_rect(im,x+dx,y-10+dy,2,2,base.lerp(hi,rng.randf_range(0.1,0.91)))
	for k in (7 if s==3 else 14):
		var x0:=x+rng.randi_range(-12,12)
		var y0:=y+rng.randi_range(-15,-6)
		_rect(im,x0-1,y0,3,2,Color(flowers[0]))
		_rect(im,x0-1,y0-1,3,2,Color(flowers[1 if k%3 else 2]))
		_rect(im,x0,y0-2,1,2,LIME)
	for j in 5:
		var x0:=x-7+j*4
		_rect(im,x0,y+1,2,1,Color("dcb78c"))
	if s==3:_rect(im,x-4,y-16,7,2,Color("f3fcff"))

static func _lantern(im:Image,x:int,y:int)->void:
	_rect(im,x-4,y-3,9,4,INK)
	_rect(im,x-3,y-5,7,4,Color("746a53"))
	_rect(im,x-1,y-30,3,28,INK)
	_rect(im,x-1,y-25,1,21,Color("bc8a52"))
	_rect(im,x-4,y-33,9,10,INK)
	_rect(im,x-3,y-32,7,8,Color("eea03e"))
	_rect(im,x-2,y-32,4,7,Color("fff6ba"))
	_rect(im,x,y-32,1,8,Color("b8622c"))
	_rect(im,x-6,y-34,13,2,INK)
	_rect(im,x-4,y-36,9,2,Color("4b726f"))
	_rect(im,x-2,y-37,5,2,INK)
	_rect(im,x-1,y-39,3,2,Color("d19a4e"))

static func _spring(im:Image,s:int)->void:
	# Granite courses with hand-cut voussoirs. The finial has curved
	# blue-green eaves and two red beams in the local pavilion style.
	_oval(im,2,2,35,16,Color("8d8274"))
	_oval(im,0,1,33,15,INK)
	_oval(im,0,-1,33,15,Color("9ba7a8"))
	_oval(im,0,-4,32,15,Color("648287"))
	for i in 11:
		var x:=roundi(cos(i*PI/10)*32)
		var y:=roundi(sin(i*PI/10)*15)
		_rect(im,x,y-5,1,5,Color("536c76"))
	_oval(im,0,-6,34,16,INK)
	_oval(im,0,-7,34,16,Color("c6d0c8"))
	_oval(im,0,-8,33,16,Color("fff2d0") if s!=3 else Color("ffffff"))
	for i in 18:
		var a:=i*TAU/18
		for j in 6:
			_rect(im,roundi(cos(a)*(28+j)),-8+roundi(sin(a)*(13+j*0.5)),1,2,Color("b5b7a6"))
	_oval(im,0,-8,28,13,Color("356278"))
	_oval(im,0,-7,27,12,Color("197e9b"))
	_oval(im,0,-6,26,11,Color("21adc4"))
	_oval(im,1,-5,23,10,Color("56d8db"))
	_oval(im,1,-7,15,6,Color("2ba1b7"))
	_oval(im,0,-7,10,5,INK)
	_oval(im,0,-9,10,4,Color("aac6c0"))
	_rect(im,-5,-21,11,13,INK)
	_rect(im,-4,-21,8,12,Color("6c9097"))
	_rect(im,-4,-19,2,9,Color("d9e0cb"))
	_oval(im,0,-21,13,5,INK)
	_oval(im,0,-23,14,5,Color("e7dcc4"))
	_oval(im,0,-23,11,4,Color("33bdcc"))
	_rect(im,-4,-34,9,11,Color("8c4030"))
	_rect(im,-2,-34,5,10,Color("f9ab52"))
	_rect(im,-1,-30,3,5,Color("fff3ac"))
	for x in range(-13,14):
		var y:=-32-roundi(abs(x/13.0)*abs(x/13.0)*3)
		_rect(im,x,y,1,2,Color("ae492b"))
		_rect(im,x,y-2,1,3,Color("297271"))
		var h:=maxi(1,8-abs(x))
		_rect(im,x,y-1-h,1,h,INK if x%3 else Color("627b80"))
		_rect(im,x,y-2-h,1,1,Color("abb5ac") if s!=3 else Color("ffffff"))
	_rect(im,-1,-44,3,4,Color("805b40"))
	_oval(im,0,-45,2,2,Color("eea738"))
	_rect(im,-1,-46,2,1,LIME)

static func _bake(s:int)->Texture2D:
	var rng:=RandomNumberGenerator.new()
	rng.seed=418
	var im:=Image.create(296,198,false,Image.FORMAT_RGBA8)
	_pave(im,rng)
	for i in 38:
		var a:=rng.randf()*TAU
		var r:=rng.randf_range(78.0,116.0)
		var x:=roundi(cos(a)*r)
		var y:=roundi(sin(a)*r*0.55)
		var col:Color=[Color("ffedeb"),Color("99a550"),Color("df8542"),Color("f5f7ff")][s]
		_rect(im,x,y,2,1,col)
		if i%3==0:_rect(im,x+1,y-1,2,1,col)
	for p in FLOWERBEDS:
		_planter(im,rng,p.x,p.y,s)
	for bench in BENCHES:
		var p:Vector2=bench-CENTER
		_bench(im,int(p.x),int(p.y),s)
	for p in LAMPS:_lantern(im,int(p.x),int(p.y))
	_spring(im,s)
	return ImageTexture.create_from_image(im)

static func ground(c,view:Rect2)->void:
	if not BOUNDS.intersects(view):return
	var season:int=c._farm._season_index()
	if c.get_meta(&"square_season",-1)!=season:
		c.set_meta(&"square_image",_bake(season))
		c.set_meta(&"square_season",season)
	c.draw_texture(c.get_meta(&"square_image"),BOUNDS.position)
	var t:float=c._clock
	if season<2 and c._farm.weather_name()=="Clear" and c._farm.minute_of_day>=405 and c._farm.minute_of_day<1080:
		for i in 2:
			var b:=Vector2(FLOWERBEDS[2+i*7])
			var at:Vector2=CENTER+b+Vector2(cos(t*0.67+i)*17,-22+sin(t*2.8+i)*4).round()
			var wing:Color=Color("fffbd6") if i==0 else Color("ffb731")
			c.draw_rect(Rect2(at,Vector2(1,3)),INK)
			var h:=1 if sin(t*17+i)>0 else 3
			c.draw_rect(Rect2(at-Vector2(2,h-1),Vector2(2,h)),wing)
			c.draw_rect(Rect2(at+Vector2(1,1-h),Vector2(2,h)),wing)
	for sign_x in [-1,1]:
		for i in 15:
			var f:=float(i)/14.0
			var x:float=sign_x*(10+9*f)
			var y:float=-23+f*f*18
			var k:=fposmod(f-t*1.7,1.0)
			var col:=Color("e5fffd") if k<0.42 else Color("77d8ed")
			c.draw_rect(Rect2(CENTER+Vector2(x,y).round(),Vector2(2,2)),col)
		for j in 4:
			var f:=fposmod(j*0.25+t*1.8,1.0)
			var offset:=Vector2(19*sign_x+(j-1.5)*6*f,-4-15*f*(1-f))
			c.draw_rect(Rect2(CENTER+offset.round(),Vector2(2,1)),Color.WHITE)
	for j in 13:
		var a:=t*0.55+TAU*j/13.0
		var point:=CENTER+WATER+Vector2(cos(a)*23,sin(a)*10).round()
		if point.x>CENTER.x-14 and point.x<CENTER.x+14 and point.y<CENTER.y:continue
		var glow:=sin(t*4+j*4.6)
		c.draw_rect(Rect2(point-Vector2(1,0),Vector2(3,1)),Color(1,1,1,glow*0.4+0.55))
		if glow>0.83:c.draw_rect(Rect2(point-Vector2(0,1),Vector2(1,3)),Color.WHITE)

static func front(c,view:Rect2)->void:
	if not BOUNDS.intersects(view):return
	var minute:int=c._farm.minute_of_day
	if minute>=1080 or minute<405:
		for lamp in LAMPS:
			var light:Vector2=CENTER+lamp-Vector2(0,28)
			for k in 5:
				c.draw_circle(light,5+k*3.6+sin(c._clock*3),Color(1.0,0.76,0.31,0.165-k*0.029))
