extends RefCounted
## The projecting signs sit on the eaves opposite each freestanding shop motif.
## Everything is animated by the shared village clock, without save or RNG state.
const Food = preload("res://scripts/eateries.gd")
const Light = preload("res://scripts/seasonal_light.gd")

# Offset of the lower edge from the foot of each building, face, trim, lettering.
const LAMPS := [
	[Vector2(62,-36), "씨앗", "#106247", "#ffc846", "#fff8d7"],
	[Vector2(60,-9), "철물", "#244768", "#ff9948", "#ffefcc"],
	[Vector2(-61,-5), "편의점", "#116069", "#6be8c7", "#fffacc"],
	[Vector2(81,-23), "통닭", "#b73120", "#ffba35", "#fff4c7"],
	[Vector2(61,-22), "호프", "#31294d", "#df729e", "#fff3a9"],
	[Vector2(54,-6), "어묵", "#872938", "#ffa348", "#fff4cb"],
	[Vector2(85,-21), "찌개", "#68412b", "#c79257", "#ffedbe"],
	[Vector2(77,-22), "손짜장", "#88202c", "#ffb749", "#fff1b7"],
	[Vector2(-70,-12), "커피", "#2c5648", "#c38b53", "#fff2cb"]
]
const INK:=Color("#3c2a2e")
const MILK:=Color("#fff5d4")
const GOLD:=Color("#ffbf46")
const AMBER:=Color("#cc6e2a")
const CHERRY:=Color("#c63b2d")
const MINT:=Color("#6be9c1")
const PALE:=Color("#fdf5ec")

static func _block(c,p:Vector2,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),col)

static func _clear_caption(c,r:Rect2)->void:
	c._npc_obstacles.append(Rect2(c.PLAY.position+(r.position-c.view.position)*c._zoom,r.size*c._zoom))

static func _lamp_pos(c,d,i:int)->Vector2:
	if i<3:
		var house:Rect2=c.BLOCKERS.village[i]
		return (Vector2(house.get_center().x,house.end.y)+LAMPS[i][0]).round()
	return d.DINERS[i-3]+LAMPS[i][0]

static func _on(c,i:int)->bool:
	return Food.is_open(i-3,c._farm) if i>=3 else true

static func _board(p:Vector2,i:int)->Rect2:
	return Rect2(p-Vector2(11,26+14*LAMPS[i][1].length()),Vector2(22,26+14*LAMPS[i][1].length()))

# Miniature enamel emblems on the projecting lamps. Each uses the same 16 px grid.
static func _emblem(c,p:Vector2,i:int)->void:
	match i:
		0: # sprout on a mound of earth
			_block(c,p,-1,-4,2,10,MILK)
			_block(c,p,-7,-4,6,4,MINT)
			_block(c,p,-5,-1,5,2,MINT)
			_block(c,p,1,-5,5,4,MINT)
			_block(c,p,4,-7,3,4,MINT)
			_block(c,p,-6,5,12,2,GOLD)
			_block(c,p,-3,3,6,2,GOLD)
		1:
			c.draw_line(p+Vector2(-4,7),p+Vector2(2,-4),AMBER,4)
			c.draw_line(p+Vector2(-5,6),p+Vector2(1,-4),GOLD,2)
			c.draw_line(p+Vector2(-4,-6),p+Vector2(7,0),Color("#a7d8ec"),5)
			c.draw_line(p+Vector2(-3,-7),p+Vector2(7,-2),MILK,2)
		2:
			c._t("24",p+Vector2(-10,4),20,12,PALE,HORIZONTAL_ALIGNMENT_CENTER)
			_block(c,p,-7,6,8,2,GOLD)
			_block(c,p,1,6,6,2,CHERRY)
		3:
			_block(c,p,-6,-4,11,8,MILK)
			_block(c,p,-4,-6,6,12,MILK)
			_block(c,p,-4,-7,7,2,Color("#ff7846"))
			_block(c,p,-2,-8,2,2,GOLD)
			_block(c,p,3,0,5,2,GOLD)
			_block(c,p,2,1,4,2,AMBER)
			_block(c,p,0,-2,2,2,INK)
			_block(c,p,1,4,3,3,Color("#ff794c"))
		4:
			_block(c,p,2,-3,5,8,MILK)
			_block(c,p,3,-1,2,4,Color("#372650"))
			_block(c,p,-6,-4,10,11,MILK)
			_block(c,p,-5,-2,8,8,GOLD)
			_block(c,p,-4,-2,2,6,Color("#ffffa2"))
			_block(c,p,-7,-5,11,4,PALE)
			_block(c,p,-5,-7,5,3,PALE)
			_block(c,p,1,-6,3,3,PALE)
		5:
			for j in 2:
				var a:=p+Vector2(j*7-4,-2*j)
				_block(c,a,-1,-6,2,15,MILK)
				for u in 3:
					_block(c,a,-3,-5+4*u,6,4,AMBER)
					_block(c,a,-3,-5+4*u,5,2,GOLD)
		6,7:
			_block(c,p,-7,-1,14,4,MILK)
			_block(c,p,-5,2,10,3,MILK)
			_block(c,p,-3,5,6,2,GOLD)
			_block(c,p,-6,-2,12,3,CHERRY if i==6 else INK)
			_block(c,p,-3,-3,3,2,MINT)
			if i==6:
				for k in [-4,2]:
					_block(c,p,k,-6,2,3,MILK)
					_block(c,p,k+1,-8,2,2,MILK)
			else:
				for k in [0,4]:
					c.draw_line(p+Vector2(-1+k,0),p+Vector2(3+k,-8),GOLD,1.5)
		8:
			_block(c,p,3,-2,5,6,MILK)
			_block(c,p,4,-1,2,3,Color("#30483b"))
			_block(c,p,-6,-2,11,6,MILK)
			_block(c,p,-5,-2,9,2,AMBER)
			_block(c,p,-7,5,14,2,GOLD)
			_block(c,p,-3,-7,2,3,PALE)
			_block(c,p,1,-6,2,2,PALE)

static func _letters(c,r:Rect2,i:int,col:Color)->void:
	var text:String=LAMPS[i][1]
	for j in text.length():
		c._t(text[j],r.position+Vector2(0,32+14*j),r.size.x,13,col,HORIZONTAL_ALIGNMENT_CENTER)

static func _lamp(c,r:Rect2,i:int,live:bool,snow:bool)->void:
	var color:=Color(LAMPS[i][2])
	var trim:=Color(LAMPS[i][3])
	if not live:
		color=color.lerp(Color("#4d4750"),0.55)
		trim=trim.lerp(Color("#716359"),0.50)
	var p:=r.position
	var h:=int(r.size.y)
	var left:bool=LAMPS[i][0].x<0
	for y in [7,h-11]:
		_block(c,p,20 if left else -11,y,13,4,INK)
		_block(c,p,22 if left else -11,y,11,1,Color("#a58269"))
	# Stepped corners and a dark return edge give depth against the grass.
	_block(c,p,0,1,24,h,INK)
	_block(c,p,1,3,22,h-3,trim.darkened(0.47))
	_block(c,p,1,0,20,h,INK)
	_block(c,p,1,2,20,h-4,trim)
	_block(c,p,3,1,16,h-2,trim)
	_block(c,p,3,4,16,h-8,color)
	_block(c,p,5,3,12,h-6,color)
	_block(c,p,4,19,14,1,trim)
	if i==2:
		_block(c,p,1,h-4,20,2,GOLD)
		_block(c,p,1,h-2,20,2,CHERRY)
	if i==7:
		for j in [5,15]:
			_block(c,p,j,h,3,6,CHERRY)
			_block(c,p,j-1,h,5,2,GOLD)
	var hop:=roundf(sin(c._clock*3.0+i)*0.92) if live and i in [0,1,3] else 0.0
	_emblem(c,p+Vector2(11,11+hop),i)
	_letters(c,r,i,Color(LAMPS[i][4]))
	if not live:
		c.draw_rect(r,Color("#292c3d61"))
	if snow:
		_block(c,p,-1,-2,24,3,Color("#d9ecf2"))
		_block(c,p,2,-3,18,2,PALE)
		_block(c,p,5,0,3,2,PALE)
	_clear_caption(c,r)

# Smiling carrot air dancer next to the seed stand. Wind shifts its upper body,
# rain and snow keep the fabric stowed and leave a produce board in its place.
static func _dancer(c,p:Vector2,wind:bool)->void:
	var t:float=c._clock*3.0
	var body:=PackedVector2Array()
	for k in 20:
		var f:=k/19.0
		var sway:=f*(8*sin(t-2*f)+5*sin(t*1.8-5*f)+(4 if wind else 0))
		body.append((p+Vector2(sway,-7-2*k+f*3*sin(t+2))).round())
	c._ellipse_shadow(p,26,7)
	for s in [-1,1]:
		var a:Vector2=body[12]
		var b:=a+Vector2(11*s,2*sin(t+2*s)-2)
		var hand:=b+Vector2(4*s+2*sin(t),8*sin(t+2*s)-4)
		for pair in [[INK,6],[GOLD,4]]:
			c.draw_polyline(PackedVector2Array([a,b.round(),hand.round()]),pair[0],pair[1])
		_block(c,hand.round(),-2,-2,5,4,MILK)
	for j in 2:
		for k in body.size():
			var a:=body[k]
			var w:=4+floori(k/6.0)
			if j==0:
				_block(c,a,-w-1,-2,w*2+3,6,INK)
			else:
				_block(c,a,-w,-1,w*2+1,4,AMBER)
				_block(c,a,-w,-1,w*2-2,3,Color("#ff9131"))
				_block(c,a,-w+1,-1,2,2,GOLD)
				if k in [4,8,10]: _block(c,a,w-4,-1,4,1,CHERRY)
	var head:Vector2=body[19]
	for s in [-1,0,1]:
		var top:=head+Vector2(8*s+3*sin(t+s),-10+absf(s)*3)
		c.draw_line(head,top,Color("#335236"),5)
		c.draw_line(head,top,Color("#8acb4d"),3)
		_block(c,head,3*s-1,3 if s!=0 else 8,2,3 if s!=0 else 1,INK)
	_block(c,head,-2,7,5,2,MILK)
	_block(c,head,-1,9,3,1,INK)
	_block(c,p,-8,-8,16,8,INK)
	_block(c,p,-7,-7,14,5,Color("#247058"))
	_block(c,p,-6,-6,12,1,MINT)
	for j in 4: _block(c,p,-5+3*j,-4,2,2,INK)

static func _easel(c,p:Vector2,text:String,face:Color)->void:
	c._ellipse_shadow(p,36,6)
	for s in [-1,1]:
		var a:=p+Vector2(13*s,-30)
		var b:=p+Vector2(16*s,0)
		c.draw_line(a,b,INK,4)
		c.draw_line(a,b,Color("#cd905d"),2)
	_block(c,p,-16,-29,32,25,INK)
	_block(c,p,-15,-28,30,23,Color("#d28c50"))
	_block(c,p,-13,-26,26,19,face)
	_block(c,p,-16,-29,32,2,Color("#f9bc75"))
	c._t(text,p+Vector2(-13,-13),26,11,MILK,HORIZONTAL_ALIGNMENT_CENTER)
	_clear_caption(c,Rect2(p-Vector2(16,29),Vector2(32,25)))

static func _market(c,p:Vector2,festival:bool,snow:bool,wind:bool)->void:
	var face:=Color("#11655e") if festival else Color("#495d56")
	var roof:=Color("#32505f")
	var edge:=Color("#82b4ae")
	for s in [-1,1]:
		var a:=p+Vector2(s*57,0)
		c._ellipse_shadow(a,17,5)
		_block(c,a,-4,-84,8,84,INK)
		_block(c,a,-3,-82,6,82,Color("#a74629"))
		_block(c,a,-2,-80,2,75,Color("#ef8c4c"))
		_block(c,a,-6,-8,12,8,Color("#645857"))
		_block(c,a,-7,-8,14,3,Color("#c3b098"))
		_block(c,a,-6,-72,12,4,GOLD)
		_block(c,a,-6,-65,12,3,face)
		if festival:
			for j in 2:
				var b:=a+Vector2(0,16*j-49)
				_block(c,b,-6,-7,12,14,INK)
				_block(c,b,-7,-5,14,10,Color("#ce3625") if j==0 else Color("#077386"))
				_block(c,b,-4,-5,7,10,Color("#fb7040") if j==0 else Color("#28b6c7"))
				_block(c,b,-4,-2,3,4,MILK)
				_block(c,b,-2,7,3,4,GOLD)
	_block(c,p,-66,-88,132,15,INK)
	_block(c,p,-64,-87,128,12,face)
	_block(c,p,-66,-89,132,3,Color("#b85837"))
	_block(c,p,-68,-94,136,5,INK)
	_block(c,p,-66,-97,132,6,roof)
	_block(c,p,-53,-100,106,4,roof)
	for k in 23:
		var w:=k*6-66
		var h:=absf(w)/66.0
		var top:=-100+roundi(h*h*6)
		_block(c,p,w,top,5,7,roof)
		_block(c,p,w,top,2,6,edge)
		_block(c,p,w,top,5,1,PALE if snow else edge)
	for side in [-1,1]:
		for j in 3:
			var x:int=side*(43+7*j)
			_block(c,p,x-2,-84,5,5,[GOLD,CHERRY,MINT][j])
			_block(c,p,x-1,-83,2,2,MILK)
	_block(c,p,-39,-93,78,22,INK)
	_block(c,p,-38,-92,76,20,GOLD)
	_block(c,p,-36,-90,72,16,face)
	c._t("솔내 중앙시장",p+Vector2(-36,-78),72,11,MILK,HORIZONTAL_ALIGNMENT_CENTER)
	_clear_caption(c,Rect2(p-Vector2(66,98),Vector2(132,28)))
	if festival:
		# Small pennants inside the beam, above the separate market status tag.
		for j in 11:
			var a:=p+Vector2(j*10-50,-72)
			var shift:=roundf(sin(c._clock*3.0+j)*(3.0 if wind else 1.0))
			var b:=a+Vector2(shift,-shift*0.2+5)
			c.draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(4,0),b]),[CHERRY,GOLD,MINT,PALE][j%4])

static func draw(c,d,view:Rect2)->void:
	var weather:String=c._farm.weather_name()
	var snow:=weather=="Snow"
	var wind:=weather=="Wind"
	var minute:int=c._farm.minute_of_day
	var near:=view.grow(174)
	_furniture(c,d,view,snow,wind)
	for i in LAMPS.size():
		var at:=_lamp_pos(c,d,i)
		if not near.has_point(at): continue
		var live:=_on(c,i)
		_lamp(c,_board(at,i),i,live,snow)
		if live and not snow: _motion(c,at-Vector2(0,26+14*LAMPS[i][1].length()),i,wind)
		if i==0:
			var mascot:=at+Vector2(-108,63)
			if minute>=420 and minute<1200 and weather not in ["Rain","Snow"]:
				_dancer(c,mascot,wind)
			else:
				_easel(c,mascot,"채소",Color("#37664c"))
		if i==8 and live:
			var special:String={"Spring":"녹차","Summer":"커피","Autumn":"쌍화","Winter":"생강"}[d._season]
			_easel(c,at+Vector2(-12,33),special,Color("#31463a"))
	var market:Vector2=c.SHOPS[3][1]-Vector2(0,4)
	if near.has_point(market):
		_market(c,market,c.market_day() or c._farm.market_class_open(),snow,wind)

# Emissive pass follows dusk tint. No opaque sign is repainted over a character.
static func neon(c,d,view:Rect2)->void:
	_switch_on(c,view)
	var dark:=Light.darkness(c._farm.day,c._farm.minute_of_day)
	if dark<0.02: return
	var near:=view.grow(100)
	for i in LAMPS.size():
		var p:=_lamp_pos(c,d,i)
		if not near.has_point(p) or not _on(c,i): continue
		var r:=_board(p,i)
		if r.grow(8).has_point(c.avatar-Vector2(0,18)): continue
		var tint:=Color(LAMPS[i][3])
		var glow:=dark*(0.94+0.06*sin(c._clock*2.0+i))
		for k in 4:
			c.draw_rect(r.grow(2+k*3),Color(tint,glow*0.048))
		c.draw_rect(r.grow(-1),Color(tint,glow*0.82),false,1.5)
		_letters(c,r,i,Color(Color(LAMPS[i][4]),glow))
		for k in 4:
			var a:=r.position+Vector2(1+(k%2)*19,3+(r.size.y-6)*(k>>1))
			var amount:=glow*(0.78+0.22*sin(c._clock*3.0+k*1.57))
			c.draw_circle(a,4,Color(tint,amount*0.25))
			_block(c,a,-1,-1,2,2,Color(PALE,amount))
	var market:Vector2=c.SHOPS[3][1]-Vector2(0,4)
	if near.has_point(market) and (c.market_day() or c._farm.market_class_open()):
		for x in [-57,57]:
			for j in 2:
				var p:=market+Vector2(x,16*j-49)
				var tint:=Color("#ff903a") if j==0 else Color("#85ffef")
				for k in 3:
					c.draw_circle(p,7+k*5,Color(tint,dark*0.13))
				_block(c,p,-4,-3,7,6,Color(MILK,dark*0.61))

# Small pockets of street furniture sit off the traffic lanes and bridge mouths.
# Each row is ordered west to east so pools of light appear in that same order.
const POSTS:=[
	Vector2(185,94),Vector2(908,60),Vector2(1430,121),Vector2(1959,60),
	Vector2(2340,84),Vector2(2849,78),Vector2(3374,8),Vector2(3700,65),
	Vector2(4074,73),Vector2(4775,121),Vector2(5108,43),
	Vector2(1256,456),Vector2(1944,308),Vector2(2285,511),
	Vector2(2566,663),Vector2(3217,652),Vector2(3685,705)
]
const SORTING:=[Vector2(887,44),Vector2(1430,246),Vector2(2202,-59),Vector2(3521,-14),Vector2(3254,493),Vector2(4710,-36)]
const RACKS:=[Vector2(1548,39),Vector2(2072,618),Vector2(2747,435),Vector2(3482,469),Vector2(4603,-140),Vector2(598,94)]
const PLANTERS:=[Vector2(574,-57),Vector2(1302,-20),Vector2(1691,-103),Vector2(1926,62),Vector2(2379,78),Vector2(2814,76),Vector2(3069,-140),Vector2(3304,687),Vector2(3650,709),Vector2(4109,67),Vector2(410,92),Vector2(549,80),Vector2(4512,63),Vector2(4908,-55),Vector2(5143,43)]

static func _post(c,p:Vector2,snow:bool)->void:
	var iron:=Color("334440")
	var brass:=Color("c69554")
	c._ellipse_shadow(p,18,5)
	_block(c,p,-2,-54,5,52,INK)
	_block(c,p,-1,-52,3,50,iron)
	_block(c,p,-1,-49,1,38,Color("8f9f8f"))
	_block(c,p,-4,-10,9,9,iron)
	_block(c,p,-5,-4,11,4,INK)
	_block(c,p,-4,-10,9,2,brass)
	_block(c,p,-4,-4,9,1,brass)
	_block(c,p,-5,-49,11,4,iron)
	_block(c,p,-4,-46,9,1,brass)
	_block(c,p,-6,-60,13,11,INK)
	_block(c,p,-4,-60,9,10,Color("e5d5a8"))
	_block(c,p,1,-59,3,9,Color("bdab88"))
	_block(c,p,0,-59,1,9,iron)
	_block(c,p,-8,-62,17,3,INK)
	_block(c,p,-6,-64,13,3,iron)
	_block(c,p,-4,-65,9,2,Color("587268"))
	_block(c,p,-1,-68,3,4,brass)
	if snow: _block(c,p,-6,-65,13,2,Color("eaf8fa"))

static func _spill(c,p:Vector2,strength:float,wet:bool)->void:
	if strength<=0.0: return
	var gold:=Color("ffe496")
	var bulb:=p+Vector2(0,-55)
	# A broad ellipse on wet cobbles and a small, steady light above it.
	for n in 3:
		var radius:=float(29-7*n)
		var path:=PackedVector2Array()
		for k in 16:
			var phase:=TAU*k/16.0
			path.append(p+Vector2(radius*cos(phase),radius*0.36*sin(phase)))
		c.draw_colored_polygon(path,Color(gold,strength*0.095))
		c.draw_circle(bulb,radius-2,Color(gold,strength*(0.075+n*0.025)))
	_block(c,bulb,-4,-4,9,9,Color(Color("ffdb69"),strength))
	_block(c,bulb,-3,-3,6,7,Color(MILK,strength))
	if wet:
		for k in 4:
			var a:=p+Vector2(roundf(2.0*sin(c._clock*2.0+k*4.0)),-1+4*k)
			_block(c,a,-4+k,0,10-2*k,1,Color(gold,strength*(0.55-0.1*k)))

static func _sorting(c,p:Vector2,snow:bool)->void:
	c._ellipse_shadow(p,50,7)
	_block(c,p,-25,-3,50,3,Color("72695d"))
	for i in 3:
		var a:=p+Vector2(i*15-15,-3)
		var lid:Color=[Color("509d71"),Color("4b85ad"),Color("d89d44")][i]
		_block(c,a,-7,-18,14,18,INK)
		_block(c,a,-6,-15,12,14,Color("c8c7a9"))
		_block(c,a,3,-15,3,14,Color("999980"))
		_block(c,a,-7,-18,14,5,lid)
		_block(c,a,-5,-20,10,3,lid)
		_block(c,a,-3,-18,6,3,INK)
		_block(c,a,-4,-11,8,7,lid.darkened(0.12))
		if i==0:
			_block(c,a,-2,-9,4,4,MILK)
			_block(c,a,-1,-11,2,2,MILK)
		elif i==1:
			_block(c,a,-2,-10,4,5,MILK)
			_block(c,a,-2,-8,4,1,lid)
		else:
			_block(c,a,-3,-10,5,4,MILK)
			_block(c,a,-1,-8,4,3,Color("eee1bf"))
		if snow: _block(c,a,-6,-21,12,2,Color("e6f2ff"))
	_block(c,p,-23,-37,3,17,INK)
	_block(c,p,20,-37,3,17,INK)
	_block(c,p,-24,-38,48,15,INK)
	_block(c,p,-23,-37,46,13,Color("2e625a"))
	_block(c,p,-21,-36,42,1,Color("80bc95"))
	c._t("분리수거",p+Vector2(-22,-26),44,10,MILK,HORIZONTAL_ALIGNMENT_CENTER)
	_clear_caption(c,Rect2(p-Vector2(24,38),Vector2(48,15)))

static func _bikes(c,p:Vector2,paint:Color)->void:
	c._ellipse_shadow(p,58,6)
	var steel:=Color("90a8a6")
	_block(c,p,-27,-3,54,3,Color("626461"))
	for k in 5:
		var q:=p+Vector2(-21+k*10,0)
		for y in [0,-1]:
			var metal:=Color("394c4f") if y==0 else steel
			_block(c,q,0,-11+y,2,10,metal)
			_block(c,q,2,-13+y,4,2,metal)
			_block(c,q,6,-11+y,2,10,metal)
	for x in [-12,12]:
		var a:=p+Vector2(x,-10)
		c.draw_circle(a,8.5,INK,false,2)
		c.draw_circle(a,7.5,Color("c8d6ce"),false,1)
		c.draw_circle(a,2,Color("9c9391"))
	for bar in [[-12,-10,-5,-20],[-5,-20,6,-20],[6,-20,-2,-10],[-2,-10,-12,-10],[-2,-10,-6,-23],[12,-10,4,-25]]:
		c.draw_line(p+Vector2(bar[0],bar[1]),p+Vector2(bar[2],bar[3]),INK,3)
		c.draw_line(p+Vector2(bar[0],bar[1]),p+Vector2(bar[2],bar[3]),paint,1.6)
	_block(c,p,-11,-25,9,3,INK)
	_block(c,p,3,-27,7,2,INK)
	_block(c,p,10,-24,8,6,Color("ae7543"))
	_block(c,p,9,-25,10,2,Color("ffda82"))
	c.draw_circle(p-Vector2(2,10),3,INK)
	c.draw_circle(p-Vector2(2,10),2,steel)

static func _flowers(c,p:Vector2,season:String,wind:bool)->void:
	c._ellipse_shadow(p,27,5)
	_block(c,p,-10,-9,20,8,Color("703c2e"))
	_block(c,p,-9,-8,17,6,Color("b2663b"))
	_block(c,p,-7,-7,3,5,Color("dc8e58"))
	_block(c,p,-12,-12,24,4,Color("77422e"))
	_block(c,p,-11,-11,22,2,Color("efb06a"))
	if season=="Winter":
		_block(c,p,-12,-14,24,4,Color("d6e8ec"))
		_block(c,p,-7,-16,16,3,PALE)
		return
	var petals:Color={"Spring":Color("ff8fad"),"Summer":Color("ebe4fd"),"Autumn":Color("ffc344")}[season]
	for i in 5:
		var stem:=p+Vector2(-8+i*4,-14-3*(i%2))
		var tip:=stem+Vector2(roundf(sin(c._clock*2.3+i*0.8+p.x)*(2 if wind else 0.6)),-3)
		c.draw_line(stem+Vector2(0,3),tip,Color("3b6431"),3)
		_block(c,stem,-3,0,6,2,Color("8eb548"))
		_block(c,tip,-2,-1,5,3,petals)
		_block(c,tip,-1,-2,3,5,petals)
		_block(c,tip,0,0,1,2,AMBER)

static func _furniture(c,d,view:Rect2,snow:bool,wind:bool)->void:
	var check:=view.grow(75)
	for p in POSTS:
		if check.has_point(p): _post(c,p,snow)
	for p in SORTING:
		if check.has_point(p): _sorting(c,p,snow)
	for i in RACKS.size():
		if check.has_point(RACKS[i]): _bikes(c,RACKS[i],GOLD if i%2==0 else MINT)
	for p in PLANTERS:
		if check.has_point(p): _flowers(c,p,d._season,wind)

static func _switch_on(c,view:Rect2)->void:
	var day:int=c._farm.day
	var sun:=Light.sun_times(day)
	var minute:float=c._farm.minute_of_day+c._farm._clock_fraction
	var wet:bool=c._farm.weather_name()=="Rain"
	var span:=view.grow(86)
	for i in POSTS.size():
		if not span.has_point(POSTS[i]): continue
		var cable:=float(i if i<11 else i-11)
		var dusk:=sun.y-9.0+cable*1.5-(13 if wet else 0)
		var dawn:=sun.x+5.0-cable*0.8
		var fade:=maxf(smoothstep(dusk,dusk+2.5,minute),1.0-smoothstep(dawn,dawn+4.0,minute))
		_spill(c,POSTS[i],fade,wet)

# Tiny mechanical animations move only the emblems. The Hangul remains still.
static func _motion(c,at:Vector2,i:int,wind:bool)->void:
	var t:float=c._clock
	if i in [4,5,6,7,8]:
		for k in 3:
			var u:=fposmod(t*0.49+k/3.0,1.0)
			var rise:=u*21.0
			var dx:=(7.0 if wind else 2.0)*u+3.6*sin(k*3.8+t*2.2)
			var p:Vector2=(at+Vector2(dx,-rise)).round()
			var light:=Color(MILK,sin(PI*u)*0.76)
			if i==4:
				c.draw_circle(p,1.0+u*1.6,light,false,1)
			else:
				_block(c,p,-2,0,3+roundi(u*4),2,light)
				_block(c,p,-1,-1,3,1,light)
	if i in [0,2,3]:
		# One slow reflection travels down the edge of enamel.
		var sweep:=fposmod(t*0.19+i*0.27,1.0)
		if sweep<0.44:
			var step:=sweep/0.44
			var h:=float(22+14*LAMPS[i][1].length())
			var q:=(at+Vector2(9.0,2+h*step)).round()
			_block(c,q,0,-3,2,6,Color(MILK,sin(PI*step)*0.84))
			_block(c,q,-1,-1,4,2,Color(MILK,sin(PI*step)*0.63))
