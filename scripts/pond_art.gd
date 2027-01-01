extends RefCounted
## The submerged bed is baked once per scene and season, while the surface
## moves independently. A private random stream keeps fishing rolls intact.
const CACHE:=&"_solnae_pond_bed"
const DECK:=[Color("583936"),Color("904f35"),Color("ad6740"),Color("bf8051"),Color("da9960"),Color("f1b874")]
const SHORE:=[Color("0b504f"),Color("157067"),Color("43936e"),Color("79b476"),Color("afca78")]
const ROCK:=[Color("123f4d"),Color("226060"),Color("327a70"),Color("56927c"),Color("80b494"),Color("acca9e")]
const CLEARS:=[Color("124568"),Color("0b6680"),Color("188b97"),Color("33a9a1"),Color("67c6ab"),Color("a7d398"),Color("e1da99")]
const LEAF:=[Color("164944"),Color("20704a"),Color("41964b"),Color("77b750"),Color("b3cf55"),Color("d9df85")]
const FALL:=[Color("513e37"),Color("914a37"),Color("bd6137"),Color("d6813d"),Color("f4ae57"),Color("ffdf8b")]
const ICE:=[Color("214258"),Color("306377"),Color("42808c"),Color("6fa6ac"),Color("afcdd2"),Color("e2f2f6")]
const FLOWERS:=[Vector2(54,93),Vector2(89,65),Vector2(596,229),Vector2(529,282),Vector2(137,274),Vector2(475,50)]
const REEDS:=[Vector2(5,196),Vector2(14,215),Vector2(34,243),Vector2(60,280),Vector2(177,315),Vector2(435,318),Vector2(580,306),Vector2(612,123),Vector2(634,152),Vector2(628,178)]
var _bed:Image
var _rng:=RandomNumberGenerator.new()
var _leaves:Array
var _season:String

static func paint(c,t:float,season:String,weather:String)->void:
	var plate:Dictionary=c.get_meta(CACHE,{})
	if plate.get("season","")!=season:
		var painter= new()
		var texture:ImageTexture=ImageTexture.create_from_image(painter._build(season))
		plate={"season":season,"texture":texture}
		c.set_meta(CACHE,plate)
	c.draw_texture(plate.texture,Vector2.ZERO)
	_surface(c,t,season,weather)
	_pier(c)

func _box(x:int,y:int,w:int,h:int,color:Color)->void:
	_bed.fill_rect(Rect2i(x,y,w,h),color)

func _oval(x:int,y:int,w:int,h:int,color:Color)->void:
	for row in range(-h,h+1):
		var span:=roundi(w*sqrt(maxf(0,1.0-pow(float(row)/(h+.2),2.0))))
		_box(x-span,y+row,span*2+1,1,color)

func _rand(a:int,b:int)->int:
	return _rng.randi_range(a,b)

func _bed_color(value:float)->Color:
	var h:=clampf(value,0,5.99)
	var i:=floori(h)
	return CLEARS[i].lerp(CLEARS[i+1],h-i)

func _build(season:String)->Image:
	_bed=Image.create(640,360,false,Image.FORMAT_RGBA8)
	_season=season
	_leaves=FALL if season=="Autumn" else (ICE if season=="Winter" else LEAF)
	_rng.seed=774111
	# Sunlight breaks over two shelves and a cooler channel between them.
	for y in range(0,360,2):
		var ripple:=sin(y*.055)*4.0+cos(y*.097)*3.5
		for x in range(0,640,2):
			var u:=x+ripple+6*sin(y*.03+x*.091)
			var v:=y+sin(x*.032)*5+cos(x*.063+y*.075)*2
			var w:=pow(absf((u-307)/315.0),2.0)+pow(absf((v-170)/162.0),2.0)
			var level:=1.85+minf(w,1.5)*1.6+.45*sin(u*.024+v*.014)+.25*cos(v*.046-u*.01)
			level+=.24*sin(v*.071+u*.046)*sin(u*.032-v*.027)
			level+=.95*clampf(1.0-absf(u+.64*v-278)/110,0,1)
			level+=.23*sin(v*.023+u*.113)*cos(u*.034+v*.147)
			level+=.15*cos(v*.11-u*.098)+.12*sin(v*.061+u*.18)
			level+=_rand(-4,4)*.022
			var color:=_bed_color(roundf(level*5)*.2)
			if season=="Winter":color=color.lerp(Color("7dbae1"),.43)
			elif season=="Autumn":color=color.lerp(Color("c0a46f"),.12)
			_box(x,y,2,2,color)
	for i in 135:
		var x:=_rand(0,639)
		var y:=_rand(0,359)
		var edge:=minf(mini(x,640-x),mini(y-20,340-y)*1.6)
		if edge>112 and i%4!=0:continue
		var tint:=_bed.get_pixel(x,y)
		for j in _rand(6,25):
			var px:=x+_rand(-23,23)
			var py:=y+_rand(-14,14)
			var r:=_rand(1,3) if edge<80 else 1
			_oval(px,py+1,r,1,tint.darkened(.13))
			_box(px-r,py-1,r*2,1,tint.lightened(.14))
	# Rounded mountain scree and submerged moss, outside the fishing lane.
	for v in [Vector3i(2,75,48),Vector3i(130,9,34),Vector3i(174,22,24),Vector3i(471,5,32),
			Vector3i(544,11,36),Vector3i(637,56,61),Vector3i(638,213,32),Vector3i(574,310,51),
			Vector3i(452,333,39),Vector3i(345,352,21),Vector3i(154,318,52),Vector3i(2,284,55),
			Vector3i(6,155,18)]:
		_bank(v.x,v.y,v.z)
	for i in 63:
		var p:=Vector2i(_rand(0,639),_rand(0,339))
		if p.x>68 and p.x<572 and p.y>61 and p.y<276:continue
		for j in _rand(3,10):_weed(p.x+_rand(-9,9),p.y+_rand(-6,6),_rand(5,23))
	if season!="Winter":
		for origin in FLOWERS:
			for i in 7:
				var a:=i*TAU/7+.42
				var px:=roundi(origin.x+cos(a)*_rand(9,26))
				var py:=roundi(origin.y+sin(a)*_rand(6,18))
				_lily(px,py,_rand(4,10))
			_lily(roundi(origin.x),roundi(origin.y),10)
			if season!="Autumn":_blossom(roundi(origin.x),roundi(origin.y)-3)
	# Reflections of trees shade the bank. Small open gaps keep the water visible.
	for v in [Vector3i(3,58,39),Vector3i(60,24,25),Vector3i(212,17,19),Vector3i(561,22,22),
			Vector3i(631,54,45),Vector3i(633,269,36),Vector3i(18,309,39),Vector3i(100,327,24)]:
		_crown(v)
	return _bed

func _bank(x:int,y:int,r:int)->void:
	for n in 34:
		var a:=_rng.randf()*TAU
		var shift:=_rng.randf_range(.64,1.5)
		var rad:=_rand(3,10)
		if n>26:rad=_rand(10,maxi(13,r-6))
		_stone(x+roundi(cos(a)*r*shift),y+roundi(sin(a)*r*shift*.76),rad)
	_stone(x,y,r)

func _stone(x:int,y:int,r:int)->void:
	var h:=maxi(2,roundi(r*_rng.randf_range(.54,.82)))
	_oval(x+roundi(.16*r),y+roundi(.26*h),r+2,h+2,SHORE[0])
	var snowy:=_season=="Winter"
	var mossy:=_rand(0,2)==1
	var seed_angle:=_rng.randf()*TAU
	var color:Color=ROCK[3]
	for layer in 5:
		var radius:=maxi(1,roundi(r*(1.0-float([0.0,.05,.15,.28,.43][layer]))))
		var rise:=maxi(1,roundi(h*(1.0-layer*.162)))
		var cx:=x-roundi(r*.067*layer)
		var cy:=y-roundi(h*.138*layer)
		color=ROCK[layer]
		if mossy and layer>=2:color=SHORE[layer-1]
		if snowy and layer>=3:color=ICE[layer+1]
		for dy in range(-rise,rise+1):
			var k:=float(dy)/rise
			var dx:=roundi(radius*pow(1.0-pow(absf(k)*.97,2.4),.42))
			var offset:=roundi(radius*(.08*sin(k*5+seed_angle)-.11*k))
			var start:=cx-dx+offset
			var end:=cx+dx+offset
			_box(start,cy+dy,end-start+1,1,color)
			if k<-.23 and layer==4:_box(start,cy+dy,mini(3,dx),1,color.lightened(.29))
	if r>9:
		for j in range(r):
			var px:=x+_rand(-r*2,r*2)/3
			var py:=y+_rand(-h*2,h)/3
			_box(px,py,_rand(1,3),1,ROCK[_rand(2,4)])
		if r>18:
			var px:=x+_rand(-5,4)
			for j in range(1,h):
				px+=_rand(-1,1)
				_box(px,y+j,1,1,ROCK[1])
				if j%3:_box(px+1,y+j,1,1,ROCK[3])

func _weed(x:int,y:int,h:int)->void:
	var angle:=_rng.randf_range(-.24,.42)
	var leaf_color:Color=SHORE[_rand(1,3)]
	for i in h:
		var left:=roundi(x+angle*i+sin(float(i)/h*5)*2.0)
		_box(left,y-i,1,1,SHORE[0])
		if i%3==0:
			var side:=1 if i%2 else -1
			_box(left-1+side,y-i,3,1,leaf_color)
			_box(left+2*side-1,y-i-1,2,1,leaf_color.lightened(.16))

func _lily(x:int,y:int,r:int)->void:
	var h:=roundi(r*.7)
	var color:Color=_leaves[_rand(2,4)]
	_oval(x+1,y+3,r+1,h,Color("0d5258"))
	_oval(x,y+1,r,h,Color("1a6249"))
	_oval(x,y,r,h,color)
	var side:=1 if _rand(0,1) else -1
	for i in range(1,r+1):
		_box(x+i*side,y+roundi(i*.21),1,1+i/5,Color("14605b"))
		if i%2==0:_box(x-i*side,y-roundi(i*.3),1,1,color.lightened(.21))
	_box(x-2,y-h,4,1,color.lightened(.37))
	_box(x-r+1,y-2,1,2,color.lightened(.37))

func _blossom(x:int,y:int)->void:
	var shade:=Color("923c61")
	var rose:=Color("e16a94")
	var blush:=Color("ffbed0")
	var milk:=Color("fff1da")
	_oval(x,y+2,6,3,shade)
	for side in [-1,1]:
		for i in 6:
			_box(x+side*i-1,y+1-roundi(i*.67),3,4,rose)
			_box(x+side*i-1,y-roundi(i*.67),3,2,blush)
			_box(x+side*roundi(i*.42)-1,y-i,3,2,milk)
		_box(x+side*6,y,2,2,blush)
		_box(x+side*3-1,y+1,3,2,milk)
	_box(x-1,y-6,3,4,blush)
	_box(x-1,y-7,2,2,milk)
	_box(x-2,y,5,3,Color("ffc159"))
	_box(x-1,y,3,1,Color("fff8a8"))

func _crown(v:Vector3i)->void:
	for j in 33:
		var dx:=_rand(-v.z,v.z)
		var dy:=_rand(-v.z,v.z)
		if dx*dx+dy*dy>v.z*v.z:continue
		var x:=v.x+dx
		var y:=v.y+dy
		var rad:=_rand(6,14)
		var n:=_rand(1,3)
		_oval(x+2,y+4,rad+1,rad,_leaves[0])
		_oval(x,y,rad,rad-1,_leaves[n])
		for i in 14:
			var off:=_rand(-rad,rad)
			var z:=_rand(-rad,roundi(rad*.5))
			if off*off+z*z>rad*rad:continue
			_box(x+off,y+z,_rand(2,5),2,_leaves[n+1])
			_box(x+off+2,y+z-1,2,1,_leaves[n+2])

# Sunlit crests join along the shallows. The centre remains quiet.
static func _caustics(c,t:float)->void:
	for region in 3:
		var origin:Vector2=[Vector2(134,80),Vector2(398,46),Vector2(419,211)][region]
		var points:=PackedVector2Array()
		for j in 28:
			var i:=j+region*41
			var wave:=Vector2(sin(t*.81+i*.77)*4+cos(i*3.1)*6,cos(t*.72+i)*3+sin(i*5.76)*4)
			points.append((origin+Vector2(j%7*24-floorf(j/7.0)*9,floorf(j/7.0)*15)+wave).round())
		for j in 21:
			if j%7==6:continue
			var weight:=maxf(0,sin(.91*t+j*1.73+region))
			if weight<=.1:continue
			var p:=points[j]
			var color:=Color(.85,1,.78,weight*.095)
			for next in [points[j+1],points[j+7]]:
				var mid:=p.lerp(next,.48).round()+Vector2(-2,1)
				c.draw_line(p,mid,color,1.45)
				c.draw_line(mid,next,color,1.2)
			c.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),Color(.88,1,.83,weight*.24))

static func _surface(c,t:float,season:String,weather:String)->void:
	var windy:=weather=="Wind"
	var rainy:=weather=="Rain"
	var snowy:=weather=="Snow"
	var light:=Color("fffeed")
	var breeze:=t*(1.6 if windy else .92)
	if not rainy and not snowy:
		for i in 7:
			var x:=190+i*29+int(i>3)*243+roundi(12*sin(i*4.8+t*.29))
			var w:=8+i%4*12
			var end:=x-147+roundi(7*cos(t*.65+i))
			c.draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+w,0),
				Vector2(end+w*1.7,325),Vector2(end,325)]),Color(light,.035+.02*sin(t*.8+i)))
		_caustics(c,t)
	# Reflect a broken lattice of light on the shallows.
	for i in 152:
		var x:=i*107%632
		var y:=i*193%293+19
		var phase:=breeze+i*1.19
		var amount:=sin(phase*.8+i)
		if amount<-.62:continue
		var alpha:=clampf(.12+amount*.17,.018,.34)
		if x>125 and x<495 and y>77 and y<251:alpha*=.47
		var p:=Vector2(x+roundf(5*sin(phase)),y+roundf(2*cos(phase*.71)))
		var span:=4+(i%10)
		c.draw_rect(Rect2(p,Vector2(span,1)),Color(light,alpha))
		c.draw_rect(Rect2(p+Vector2(-3,1),Vector2(3,1)),Color(light,alpha*.8))
		if i%3==0:c.draw_rect(Rect2(p+Vector2(4,3),Vector2(3,1)),Color(Color("15546c"),alpha))
		if amount>.82 and i%3==2:
			c.draw_rect(Rect2(p+Vector2(2,-2),Vector2(1,5)),Color(light,alpha*2.1))
			c.draw_rect(Rect2(p,Vector2(5,1)),Color(light,alpha*2))
	for i in 7:
		var left:=173+i*70
		var shift:=fposmod(t*.44+i*.37,1.0)
		var p:=Vector2(left+sin(i*3.3+t*1.6)*4,58+i*73%215-shift*27).round()
		c.draw_circle(p,1.6,Color(light,sin(shift*PI)*.34),false,1)
	# Weather and small seasonal details stay behind the fish.
	if rainy or snowy:
		c.draw_rect(Rect2(0,0,640,360),Color("283a6229" if rainy else "a2ceeb23"))
		for i in 41:
			var f:=fposmod(t*(1.07 if rainy else .22)+i*.047,1)
			var p:=Vector2(i*163%635,37+i*37%275)
			if rainy:
				c.draw_arc(p,1+f*8,0,TAU,15,Color(light,.30*(1-f)),1)
				var drop:=p+Vector2(5*(1-f),-76*(1-f))
				c.draw_line(drop,drop+Vector2(-1,5),Color(light,.32),1)
			else:
				p.y=fposmod(p.y+f*360,360)
				p.x+=sin(f*TAU+i)*12
				c.draw_rect(Rect2(p.round(),Vector2(2,2)),Color(light,.69))
	elif season in ["Spring","Autumn"]:
		for i in 13:
			var drift:=fposmod(breeze*6+i*83,685)-27
			var p:=Vector2(drift,37+i*113%256+11*sin(drift*.023+i)+3*cos(breeze+i)).round()
			var color:=Color("fcddd6") if season=="Spring" else Color("ffad56")
			c.draw_rect(Rect2(p+Vector2(1,2),Vector2(4,2)),Color("1744575c"))
			c.draw_rect(Rect2(p,Vector2(3,2)),color)
			c.draw_rect(Rect2(p+Vector2(3,roundf(sin(i+breeze))),Vector2(1,1)),Color("fff7d8"))
	_sedges(c,breeze,season)

static func _sedges(c,breeze:float,season:String)->void:
	var leaves:=ICE if season=="Winter" else (FALL if season=="Autumn" else LEAF)
	for p in REEDS:
		for j in 17:
			var base:Vector2=p+Vector2((j*13)%22-11,(j*7)%9-4)
			var sway:=roundi(sin(breeze*2.4+p.x*.01+j*.31)*2)
			var tip:=base+Vector2((j*9)%28-14+sway,-7-j*13%31)
			var elbow:=base.lerp(tip,.6).round()+Vector2(1,0)
			c.draw_line(base+Vector2.DOWN,tip+Vector2.DOWN,leaves[0],2)
			c.draw_line(base,elbow,leaves[1+j%3],2)
			c.draw_line(elbow,tip,leaves[3+j%3],1)
			if j%6==0:
				c.draw_rect(Rect2(tip-Vector2(1,4),Vector2(3,7)),Color("713e2f"))
				c.draw_rect(Rect2(tip-Vector2(1,4),Vector2(1,6)),Color("e9b268"))

static func _pier(c)->void:
	c.draw_rect(Rect2(249,306,142,54),Color("1039486b"))
	c.draw_rect(Rect2(253,299,134,61),Color("3a302e"))
	for i in 5:
		var y:=300+12*i
		c.draw_rect(Rect2(254,y,132,11),DECK[2+i%2])
		c.draw_rect(Rect2(254,y,132,2),DECK[4])
		c.draw_rect(Rect2(254,y,132,1),DECK[5])
		c.draw_rect(Rect2(254,y+10,132,1),DECK[1])
		for k in 11:
			c.draw_rect(Rect2(257+(i*17+k*19)%105,y+3+k%6,6+k%9,1),DECK[3-k%3])
		for x in [271,367]:c.draw_rect(Rect2(x,y+5,2,2),DECK[0])
	for x in [259,380]:
		c.draw_rect(Rect2(x-7,298,15,16),DECK[0])
		c.draw_rect(Rect2(x-5,299,10,12),DECK[1])
		c.draw_rect(Rect2(x-6,303,13,3),Color("ead799"))
		for i in 4:c.draw_circle(Vector2(x,298),8-i*2,DECK[[0,5,3,4][i]])
