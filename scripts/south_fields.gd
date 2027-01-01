extends RefCounted
## The south path passes through the villagers' own rice strips, the family
## terrace, then the sloping buckwheat fields. Only the middle three steps
## belong to the player. All procedural paint is local to the map instance.
const Art=preload("res://scripts/minhwa_art.gd")
const SOIL:=Color("633d30")
const WOOD:=Color("a86939")
const WHEAT:=Color("f1b85b")
const CREAM:=Color("ffebba")
const INK:=Color("3c3033")
const SNOW:=Color("e9f3ee")
# x, y, width, depth, slope, lean, kind. The river's low towpath is kept clear.
# Negative values are buckwheat. Zero denotes neighbouring farmers' fields.
const LEVELS:=[
	[148,1898,281,72,-12,-38,-1],[137,1991,182,85,-21,-25,-1],
	[642,2066,486,85,-28,-30,0],[568,2175,521,57,-37,52,0],
	[914,1968,409,52,-48,-21,0],[986,1866,339,61,-22,18,0],
	[1942,1919,374,57,-15,19,0],[1967,1999,385,81,-31,-18,0],
	[2781,1889,155,101,19,31,-1],[2769,2015,207,46,41,11,-1],
	[1996,2180,385,51,-20,-10,3],[1926,2251,452,53,-16,-21,2],[1841,2324,566,54,-5,-25,1],
	[2982,2207,128,140,-17,-15,-1],[3637,2197,146,113,-16,10,-1],
	[4316,1864,445,101,32,16,-1],[4335,1988,414,109,5,-40,-1],
	[4405,2238,345,84,-23,43,0],[4542,2342,356,46,-38,30,0],
	[5543,2072,310,132,-37,-54,-1],[5550,2222,311,138,-25,-19,-1],
	[6308,2107,453,78,-16,42,-1],[6362,2211,467,129,17,40,-1],
	[7491,2107,335,96,-93,-19,0],[7487,2218,282,48,-59,17,0],
	[7526,1881,332,44,-52,20,-1],[8310,1945,117,199,5,-18,-1]
]
enum { CLAY, PLANT, GREEN, GOLD, CUT, ICE, BLOOMS, LEAVES, FALLOW, DEEP, DRY }
const SHADE:=[Color("955b3a"),Color("639793"),Color("64863c"),Color("ba8936"),Color("a87336"),Color("bcccd4"),Color("4e6536"),Color("586f32"),Color("838640"),Color("467c82"),Color("805236")]
const LIGHT:=[Color("c48f56"),Color("b4d9bd"),Color("9ab348"),Color("ecc050"),Color("d39c4a"),Color("eef7f6"),Color("99ae60"),Color("acbb55"),Color("c5bf70"),Color("82b9a9"),Color("c49b51")]

static func stamp(img:Image,x:int,y:int,w:int,h:int,hue:Color)->void:
	var r:=Rect2i(x,y,w,h)
	img.fill_rect(r,hue)
	if x<0:img.fill_rect(Rect2i(x+128,y,w,h),hue)
	elif x+w>128:img.fill_rect(Rect2i(x-128,y,w,h),hue)
	if y<0:img.fill_rect(Rect2i(x,y+96,w,h),hue)
	elif y+h>96:img.fill_rect(Rect2i(x,y-96,w,h),hue)

static func texture(c,kind:int)->Texture2D:
	if not c.has_meta("terrace_brush"):c.set_meta("terrace_brush",{})
	var cache:Dictionary=c.get_meta("terrace_brush")
	if cache.has(kind):return cache[kind]
	var img:=Image.create(128,96,false,Image.FORMAT_RGBA8)
	var low:Color=SHADE[kind]
	var high:Color=LIGHT[kind]
	img.fill(low.lerp(high,.38))
	var wet:=kind in [PLANT,DEEP]
	var flower:=kind in [BLOOMS,LEAVES,FALLOW]
	for i in 740:
		var x:=posmod(71*i+19*i*i,128)
		var y:=posmod(63*i+13*i*i+int(i/7),96)
		stamp(img,x,y,2+(i%9),1+i%3 if not wet else 1,low.lerp(high,(i%11)*.085))
	if kind==CLAY:
		for y in 96:
			for x in range(0,128,16):
				stamp(img,(x+int(y/3))%128,y,5+(y*43+x)%4,1,low)
				stamp(img,(x+int(y/3)+7)%128,y,3+(x+y)%2,1,high)
	elif kind!=ICE:
		for j in 8:
			for i in 8:
				var x:=i*16+(j*4)%16
				var y:=posmod(j*12+2+(i*4 if flower else 0),96)
				var n:=(i*7+j*13+i*j)%11
				var dark:=Color("53632b") if kind not in [CUT,GOLD] else Color("90612c")
				if wet:stamp(img,x-6,y+1,12,2,Color("4f8079"))
				if kind==CUT:
					for d in [-3,0,3]:stamp(img,x+d,y-3-n%3,2,5,Color("ecc472"))
					continue
				if flower:
					for t in 5:
						var dx:=x+t*3-5+((t+n)%3-1)
						var dy:=y+((t*5+n)%11)-4
						stamp(img,dx-3,dy,9,4,dark)
						stamp(img,dx-1,dy-6,3,9,Color("638042"))
						stamp(img,dx-3,dy-4,7,3,high)
						if kind==BLOOMS and (t+2*n)%5!=3:
							var honey:=Color("f2c7bb") if (t+n)%6==1 else Color("d3d39b")
							stamp(img,dx-2,dy-8,6,5,honey)
							stamp(img,dx-2,dy-8,4,3,Color("fffef1"))
							stamp(img,dx,dy-10,4,3,Color("f8f6dc"))
						elif t==3 and n%3==0:stamp(img,dx-1,dy-6,4,3,Color("fff6aa"))
					continue
				var blade:Color=Color("98c940") if wet else Color("a6c640")
				if kind==GOLD:blade=Color("edbd47")
				var h:=(6 if wet else 11)+n%4
				for k in range(-2,3):
					for b in 3:
						var dx:=x+k*b+k
						var dy:=int(y-b*h/3.0)-3
						stamp(img,dx-1,dy,4,5,dark)
						stamp(img,dx,dy,2,4,blade.lerp(high,.22*absf(k)))
					if kind==GOLD and k>=0:
						stamp(img,x+k*4-1,y-h,6,5,Color("d69935"))
						stamp(img,x+k*4-2,y-h-1,6,3,Color("f8d65c"))
						stamp(img,x+k*4+1,y-h,3,5,Color("fff19b"))
	var tile:=Image.create(640,288,false,Image.FORMAT_RGBA8)
	for row in 3:
		for col in 5:tile.blit_rect(img,Rect2i(0,0,128,96),Vector2i(col*128,row*96))
	var brush:=ImageTexture.create_from_image(tile)
	cache[kind]=brush
	return brush

static func crop(c,kind:int,season:int)->int:
	var p=c._farm.paddy
	var d:int=c._farm.season_day()
	if season==3:return ICE
	if kind<0:return [FALLOW,LEAVES,BLOOMS][season]
	if kind==0:
		if not season:return PLANT if d>6 else DEEP
		if season==1:return GREEN if d<25 else GOLD
		return GOLD if d<=20 else CUT
	if kind>p.tier:return FALLOW
	if not p.stage:return CLAY if p.tilled else FALLOW
	if p.stage==1:return DEEP if p.leveled else CLAY
	if p.bundled or p.stage>=3:return CUT
	if p.date(c._farm)>=p.READY[p.variety]-8:return GOLD
	var gate:int=p.actual(c._farm.weather_name()=="Rain")
	if not gate:return DRY
	if gate==2:return DEEP
	return PLANT if p.date(c._farm)-p.planted<11 else GREEN

static func wall(c,edge:PackedVector2Array,snow:bool,seed_:int)->void:
	var down:=Vector2(0,10)
	var top:=Color("f4f8e7") if snow else Color("ccbb78")
	var shadow:=Color("584b3d")
	for i in edge.size()-1:
		var a:=edge[i]
		var b:=edge[i+1]
		c.draw_line(a+down,b+down,Color("42362749"),9)
		c.draw_line(a+down*.5,b+down*.5,shadow,12)
		var span:=maxi(1,roundi(a.distance_to(b)/11))
		for j in span:
			var stone:=a.lerp(b,float(j)/span).round()
			var shift:=posmod(i*17+j*73+seed_,11)
			var base:=Color("766958").lerp(Color("b1a283"),float(shift)*.076)
			c.draw_rect(Rect2(stone+Vector2(0,4),Vector2(10,6)),base.darkened(.18))
			c.draw_rect(Rect2(stone+Vector2(-3,1),Vector2(11,5)),base)
			c.draw_rect(Rect2(stone+Vector2(-2,1),Vector2(8,2)),base.lightened(.16))
			if shift%3==0:c.draw_rect(Rect2(stone+Vector2(3,4),Vector2(4,5)),Color("586333"))
		c.draw_line(a,b,top,3)

static func terrace(c,r:Array,kind:int,s:int)->void:
	var x:int=r[0]
	var y:int=r[1]
	var w:int=r[2]
	var h:int=r[3]
	var rise:int=r[4]
	var lean:int=r[5]
	var edge:=PackedVector2Array()
	var bottom:=PackedVector2Array()
	var n:=maxi(5,int(w/32))
	for i in n+1:
		var u:=float(i)/n
		var bend:=sin(PI*u)*(sin(TAU*u+x)*6+sin(TAU*u*1.5+y)*4)
		var p:=Vector2(x+u*w,y+rise*u+bend)
		var end:=i==0 or i==n
		var pad:=17 if i==0 else -17 if i==n else 0
		edge.push_back((p+Vector2(pad,2 if end else 0)).round())
		bottom.push_back((p+Vector2(lean+pad,h+bend*.46)).round())
	var poly:=edge.duplicate()
	poly.push_back(Vector2(x+w+lean*.35,y+rise+h*.32))
	poly.push_back(Vector2(x+w+lean*.78,y+rise+h*.8))
	for j in range(n,-1,-1):poly.push_back(bottom[j])
	poly.push_back(Vector2(x+lean*.65,y+h*.7))
	poly.push_back(Vector2(x+lean*.2,y+h*.24))
	poly.push_back(edge[0])
	c.draw_polyline(poly,Color("526038") if s<3 else Color("808b91"),17)
	c.draw_polyline(poly,Color("b3a85e") if s<3 else Color("e8ebde"),12)
	c.draw_polyline(poly,Color("776339") if s<3 else Color("93a1ad"),5)
	poly.resize(poly.size()-1)
	var uv:=PackedVector2Array()
	for pt in poly:
		uv.push_back((pt-Vector2(x+mini(lean,0)-2,y+mini(rise,0)-19))/Vector2(640,288))
	var colors:=PackedColorArray()
	for i in poly.size():colors.append(Color.WHITE.lerp(Color("e9c6b6"),.17+.16*sin(i*2.5+x)))
	c.draw_polygon(poly,colors,uv,texture(c,kind))
	wall(c,bottom,s==3,x)
	var t:float=c._clock
	var water:=kind in [PLANT,DEEP,ICE]
	for j in int(w/9):
		var u:=.08+fposmod(j*.4317,.83)
		var v:=.22+.56*absf(sin(j*71.22+x))
		var at:=Vector2(x+w*u+lean*v,y+rise*u+h*v)
		if water:
			c.draw_rect(Rect2(at+Vector2(2*sin(t*2+j),0),Vector2(5+j%9,1)),Color(.9,.97,.94,.23+sin(t*3+j)*.2))
		elif kind==BLOOMS or kind==GOLD:
			var dx:=sin(t*2+j*.7)
			c.draw_rect(Rect2(at+Vector2(dx*2,-1),Vector2(3,2)),Color("fffcd8") if kind==BLOOMS else Color("ffed9e"))
		else:c.draw_rect(Rect2(at,Vector2(3+j%4,2)),Color(.31,.29,.17,.19))
	if r[6]==1 and c._farm.paddy.ducks:
		for i in 3:
			var at:=Vector2(x+w*.5+sin(t*.6)*78+22*i,y+21+6*sin(t+i))
			Art.sprite(c,"animals",4,Rect2(at,Vector2(22,19)),Color.WHITE,true,cos(t*.6)<0)

static func timber(c,a:Vector2,b:Vector2,width:int)->void:
	c.draw_line(a,b,INK,width+3)
	c.draw_line(a,b,WOOD,width)
	c.draw_line(a-Vector2(1,1),b-Vector2(1,1),Color("e5aa62"),maxf(1,width*.25))

static func mill(c,s:int)->void:
	var t:float=c._clock
	var p:=Vector2(3762,2011)
	# Water comes from the hillside sluice behind the mill, via a raised flume.
	for j in 17:
		var y:=1875+j*4
		var x:=3635+roundi(cos(float(j)*.18)*20)
		c.draw_rect(Rect2(x-4,y,24,8),Color("7a6947"))
		c.draw_rect(Rect2(x,y,17,5),Color("a1bbb3") if s==3 else Color("649e99"))
		if (int(t*7)-j)%4==0:c.draw_rect(Rect2(x+3,y,11,2),Color("d4ead0"))
	for j in 14:
		var x:=3628+30*sin(j*1.25)
		var y:=1902+21*cos(j*1.25)
		c._object(13,Vector2(x+29,y-7),Vector2(23,16))
	var tint:=Color("f5cca4") if s==2 else Color("d4e4ea") if s==3 else Color.WHITE
	c._object(4,Vector2(3649,1899),Vector2(88,82),tint)
	c._object(5,Vector2(3689,1905),Vector2(83,92),tint)
	c._object(4,Vector2(3717,1890),Vector2(64,73),tint)
	for j in 4:
		c._object(13,Vector2(3595+j*6,1968+j*17),Vector2(25,17))
	timber(c,Vector2(3606,1921),Vector2(3606,1986),8)
	timber(c,Vector2(3628,1921),Vector2(3628,1986),8)
	timber(c,Vector2(3600,1927),Vector2(3634,1927),6)
	for j in 4:
		c.draw_rect(Rect2(3608,1928+j*4,18,3),WOOD)
	c.draw_circle(Vector2(3617,1938),6,INK)
	c.draw_circle(Vector2(3617,1938),4,WHEAT)
	c.draw_circle(Vector2(3617,1938),2,SOIL)

	c._ellipse_shadow(p+Vector2(-31,44),166,30)
	for i in 12:
		var a:=Vector2(3751+i*9,2059-5*sin(i*.55))
		c.draw_rect(Rect2(a,Vector2(12,9)),Color("5b7470"))
		c.draw_rect(Rect2(a,Vector2(11,6)),Color("85bdb1"))
		c.draw_rect(Rect2(a+Vector2(3*sin(t*3+i),2),Vector2(7,1)),Color("e0f8de"))
	for i in 4:
		var x:=3619+32*i
		timber(c,Vector2(x,1960),Vector2(x,2020+i*4),6)
		timber(c,Vector2(x,1988),Vector2(x+26,1964),3)
	for j in range(0,141,4):
		var x:=3610+j
		var y:=1943+int(j*.11)
		c.draw_rect(Rect2(x,y,5,19),INK)
		c.draw_rect(Rect2(x,y+1,5,17),WOOD)
		c.draw_rect(Rect2(x,y+2,5,3),WHEAT)
		c.draw_rect(Rect2(x,y+4,5,7),Color("69ada6"))
		c.draw_rect(Rect2(x,y+12,5,2),Color("edb471"))
		if (int(t*40)-j+37)%23<4:c.draw_rect(Rect2(x,y+7,6,2),Color("ddffea"))
	if s!=3:
		for j in 7:
			var dx:=3746+int(j*.6)
			c.draw_rect(Rect2(dx,1960+j*3,12,3),Color("72c0bc"))
			c.draw_rect(Rect2(dx+int(t*13+j*2)%8,1960+j*3,4,3),Color("e8fff0"))
	var phase:=0.0 if s==3 else -t*.62
	for back in [true,false]:
		var center:=p+Vector2(9,-5) if back else p
		for j in 16:
			var a:=center+Vector2.from_angle(phase+TAU*j/16)*39
			var b:=center+Vector2.from_angle(phase+TAU*(j+1)/16)*39
			if back:c.draw_line(a,a+Vector2(-11,6),SOIL,9)
			timber(c,a,b,5)
			if j%2==0:timber(c,center,a,4)
			if not back:
				var tip:=center+(a-center)*1.13
				timber(c,a,tip,6)
				c.draw_rect(Rect2(a.round()-Vector2(2,2),Vector2(4,4)),Color("c3d1be"))
	for sign_ in [-1,1]:timber(c,p,p+Vector2(sign_*25,46),6)
	c.draw_circle(p,11,INK)
	c.draw_circle(p,8,WHEAT)
	c.draw_circle(p,5,SOIL)
	c.draw_circle(p,2,CREAM)
	if s!=3:
		for j in 24:
			var v:=fposmod(j*.123+t*1.6,1.0)
			var k:=Vector2(3749+j*2+sin(j*4)*v*11,2058-16*sin(v*PI)*absf(cos(6.5*j)))
			c.draw_rect(Rect2(k.round(),Vector2(3,3)),Color(1,1,.89,1.0-v))
	for i in range(4):c._object(13,Vector2(3718+i*23,2065+(i%2)*7),Vector2(22,15))

static func bale(c,p:Vector2,s:int)->void:
	c._ellipse_shadow(p,34,10)
	for j in range(7,0,-1):
		var q:=p+Vector2(j*1.4,-9-j*.7)
		c.draw_circle(q,12,SOIL if j==7 else WOOD if j%3 else Color("ce8e42"))
	c.draw_circle(p-Vector2(0,9),12,SOIL)
	for i in [11,9,7,5,3]:
		c.draw_circle(p-Vector2(0,9),i,WHEAT if i%4==3 else WOOD)
	if s==3:c.draw_rect(Rect2(p-Vector2(6,21),Vector2(23,5)),SNOW)

static func scare(c,p:Vector2)->void:
	var t:float=c._clock
	c._ellipse_shadow(p,39,11)
	timber(c,p,p-Vector2(0,51),4)
	timber(c,p-Vector2(23,36),p+Vector2(23,-36),3)
	c.draw_rect(Rect2(p-Vector2(10,41),Vector2(21,26)),INK)
	c.draw_rect(Rect2(p-Vector2(9,40),Vector2(19,24)),Color("ae4c39"))
	c.draw_rect(Rect2(p-Vector2(2,40),Vector2(3,24)),Color("f19c57"))
	for d in [-1,1]:
		c.draw_rect(Rect2(p+Vector2(d*13-5,-39),Vector2(10,10)),Color("cf6140"))
		c.draw_rect(Rect2(p+Vector2(d*6-3,-17),Vector2(6,6)),WHEAT)
	var head:=p-Vector2(0,46)
	c.draw_circle(head,10,SOIL)
	c.draw_circle(head,9,Color("f3d393"))
	for d in [-1,1]:c.draw_rect(Rect2(head+Vector2(4*d-1,-1),Vector2(2,3)),INK)
	c.draw_rect(Rect2(head-Vector2(15,6),Vector2(31,4)),SOIL)
	c.draw_rect(Rect2(head-Vector2(14,8),Vector2(29,4)),WHEAT)
	c.draw_rect(Rect2(head-Vector2(9,14),Vector2(18,7)),WOOD)
	c.draw_rect(Rect2(head-Vector2(7,14),Vector2(15,3)),WHEAT)
	for i in 8:
		var y:=8+3*sin(i*.75-t*5)
		c.draw_rect(Rect2(head+Vector2(4+i*3,y).round(),Vector2(4,4)),Color("4d7ca3"))

static func draw(c,view:Rect2)->void:
	if view.end.y<1790:return
	var s:int=c._farm._season_index()
	for region in LEVELS:
		var clip:=Rect2(region[0]+mini(0,region[5]),region[1]+mini(0,region[4]),region[2]+absi(region[5]),region[3]+absi(region[4]))
		if not view.grow(30).intersects(clip):continue
		terrace(c,region,crop(c,region[6],s),s)
	if view.intersects(Rect2(3568,1786,285,310)):mill(c,s)
	for site in [Vector2(255,2133),Vector2(1356,2231),Vector2(2172,2052),Vector2(2814,2306),Vector2(3954,2272),Vector2(4914,2227),Vector2(5702,2296),Vector2(7104,2342),Vector2(7718,2185)]:
		if view.grow(70).has_point(site):scare(c,site)
	for site in [Vector2(764,2034),Vector2(1611,2188),Vector2(2074,2356),Vector2(2988,2094),Vector2(3690,2095),Vector2(3943,2029),Vector2(4969,2243),Vector2(6144,2170),Vector2(7333,2334),Vector2(7807,2011)]:
		if not view.grow(80).has_point(site):continue
		for j in (3 if s>=2 else 1):bale(c,site+Vector2(24*(j%2)+11*(j/2),-16*(j/2)),s)
