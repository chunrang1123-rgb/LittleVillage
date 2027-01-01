extends RefCounted
## Public works occupy the verges of existing streets. Everything here is
## derived from the council save; repainting never consumes simulation RNG.
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const WOOD:=Color("#633e2b")
const STRAW:=Color("#f6d88b")
const LIGHT:=Color("#fff4cf")
const DARK:=Color("#243b37")
const CREEK:=Color("#b9efe4")
const SITES:=[
	Rect2(1198,-905,214,120),Rect2(1506,423,261,102),
	Rect2(6187,830,261,150),Rect2(3703,-40,328,400)]
const PAPER:=[Color("#fe8a53"),Color("#f8d672"),Color("#62c3bc"),Color("#f1a3bd")]

# Local produce at the market, matching banners at the office and the
# village shop. These decorations have no collision or selectable hotspots.
const CLOTH:=["#2d6952","#995432","#236384","#664b85"]
const LABELS:=["산나물과 표고","농장 꾸러미","강과 바다","광석과 결정"]
const STOCK:=[
	[["supplies",0],["market_life",2],["wildfoods",0]],
	[["crops",1],["supplies",4],["supplies",5]],
	[["fishes",0],["fishes",5],["fishes",3]],
	[["supplies",12],["supplies",13],["supplies",14]]
]

static func _display(c,p:Vector2,index:int)->void:
	c._ellipse_shadow(p,70,11)
	var dye:String=CLOTH[index]
	for x in [-32,29]:
		c._box(Rect2(p+Vector2(x,-52),Vector2(4,53)),"#c49150","#69442a")
	c._box(Rect2(p+Vector2(-36,-13),Vector2(72,12)),dye,"#4a3022")
	c._box(Rect2(p+Vector2(-38,-17),Vector2(76,6)),"#dba66e","#553728")
	for n in 3:
		var icon:Array=STOCK[index][n]
		Art.sprite(c,icon[0],icon[1],Rect2(p+Vector2(n*21-32,-36),Vector2(22,22)))
	for n in 10:
		var dy:=roundi(sin(n*0.54+c._clock*2.0)*1.2)
		c._box(Rect2(p+Vector2(n*8-40,-45),Vector2(8,7+dy)),dye if n%2==0 else "#ffe6ac","#653827")
	c._box(Rect2(p+Vector2(-40,-58),Vector2(80,16)),dye,"#e6c88e")
	c._t(LABELS[index],p+Vector2(-39,-46),78,10,LIGHT,HORIZONTAL_ALIGNMENT_CENTER)

static func _crest(c,p:Vector2,index:int)->void:
	c._box(Rect2(p+Vector2(-1,-56),Vector2(3,56)),"#a67a40","#604234")
	for i in range(0,27,2):
		var y:=roundi(sin(c._clock*2.1+i*0.17)*i*0.08)
		c._r(Rect2(p.x+1+i,p.y-55+y,2,26),CLOTH[index])
		c._r(Rect2(p.x+1+i,p.y-55+y,2,2),"#ffdf96")
		c._r(Rect2(p.x+1+i,p.y-31+y,2,2),"#ffdf96")
	var icon:Array=STOCK[index][1]
	Art.sprite(c,icon[0],icon[1],Rect2(p+Vector2(3,-53),Vector2(22,22)))

static func draw(c, levels:Array)->void:
	var bounds:Rect2=c.scenery_bounds()
	var track:int=c._farm.council.TRACKS.find(c._farm.council.direction(c._farm.day))
	if track>=0:
		var anchors:=bounds.grow(78)
		var stand:=Vector2(1760,390)
		if anchors.has_point(stand):_display(c,stand,track)
		for corner in [Vector2(545,-100),Vector2(1193,-32)]:
			if anchors.has_point(corner):_crest(c,corner,track)
	for i in mini(SITES.size(),levels.size()):
		var tier:=clampi(int(levels[i]),0,3)
		if tier==0 or not bounds.intersects(SITES[i]): continue
		var winter:bool=c._farm.season_name()=="Winter"
		match i:
			0: _waterway(c,tier,winter)
			1: _market(c,tier,winter)
			2: _garden(c,tier,winter)
			3: _creek(c,tier,winter)

static func office(c)->void:
	# The office has its own label. The association shares the board beside it.
	var foot:=Vector2(1695,-843)
	if not c.scenery_bounds().grow(88).has_point(foot): return
	var track:int=c._farm.council.TRACKS.find(c._farm.council.direction(c._farm.day))
	if track>=0:
		_crest(c,foot,track)
		c._tag(foot-Vector2(0,70),"F4  "+c._farm.council.TRACK_NAMES[track],106,true)
		return
	c._box(Rect2(foot+Vector2(-2,-63),Vector2(4,63)),"#b5864e","#60392a")
	c.draw_circle(foot+Vector2(0,-64),3,STRAW)
	for x in 30:
		var y:int=roundi(sin(x*0.22-c._clock*3.2)*x*0.07)
		var h:=17 if x<=22 else 17-(x-22)*2
		var top:=foot+Vector2(2+x,-61+y+(17-h)*0.5)
		c.draw_line(top,top+Vector2(0,h),Color("#a33838"),1.2)
		c.draw_line(top+Vector2.DOWN,top+Vector2(0,h-1),Color("#e76540"),1.2)
	var crest:=foot+Vector2(13,-53)
	c.draw_circle(crest,6,LIGHT)
	c.draw_line(crest+Vector2(0,4),crest+Vector2(0,0),DARK,1)
	c.draw_line(crest-Vector2(4,2),crest,Color("#629746"),2.8)
	c.draw_line(crest+Vector2(3,-3),crest,Color("#277154"),2.8)
	c._tag(foot-Vector2(0,70),"F4  청년회 · 마을회",91,true)

static func _board(c, p:Vector2, title:String, tier:int, color:String)->void:
	# Three brass studs indicate how far this project has progressed.
	c._ellipse_shadow(p,65,7)
	for x in [-28,26]:
		c._box(Rect2(p+Vector2(x,-18),Vector2(3,18)),"#ab7243","#5c402a")
	c._box(Rect2(p+Vector2(-34,-26),Vector2(68,21)),"#b48049","#573a30")
	c._box(Rect2(p+Vector2(-32,-24),Vector2(64,17)),color,"#ffd690")
	c._t(title,p+Vector2(-31,-12),62,10,LIGHT,HORIZONTAL_ALIGNMENT_CENTER)
	c._box(Rect2(p+Vector2(-13,-8),Vector2(26,6)),"#5c3f2d","#463022")
	for i in 3:
		c.draw_circle(p+Vector2(i*7-7,-5),1.8,STRAW if i<tier else DARK)

static func _oval(c,p:Vector2,w:float,h:float,paint:Color)->void:
	var poly:=PackedVector2Array()
	for i in 28:
		var t:=TAU*i/28.0
		poly.append(p+Vector2(cos(t)*w,sin(t)*h))
	c.draw_colored_polygon(poly,paint)

static func _wheel(c,p:Vector2,ice:bool)->void:
	var angle:float=0.3 if ice else c._clock*0.48
	c._ellipse_shadow(p+Vector2(3,27),68,13)
	for depth in [7,0]:
		var q:=p+Vector2(depth,-depth*0.4)
		var rim:=Color("#895330") if depth==0 else WOOD
		for i in 12:
			var d:=Vector2.from_angle(angle+i*PI/6)
			c.draw_line(q,q+d*26,WOOD,4)
			c.draw_line(q,q+d*26,Color("#c18a48"),1.6)
			var a:=q+d*29
			var across:=d.orthogonal()*3.2
			c.draw_line(a-across,a+across,WOOD,6)
			c.draw_line(a-across,a+across,rim,4)
			if depth==0:
				c.draw_line(a-across-d*2,a+across-d*2,STRAW,1)
				c.draw_line(a+across,a+across+Vector2(7,-3),Color("#dca45f"),2)
		for stripe in [[7,WOOD],[4,rim],[1,STRAW]]:
			c.draw_arc(q,24,0,TAU,36,stripe[1],stripe[0])
		for i in 12:
			c.draw_circle(q+Vector2.from_angle(angle+i*PI/6)*24,1.3,WOOD)
	for x in [-16,16]:
		c.draw_line(p,p+Vector2(x,34),WOOD,5)
		c.draw_line(p,p+Vector2(x,34),Color("#c99052"),2)
	c.draw_circle(p,7,WOOD)
	c.draw_circle(p,5,STRAW)
	c.draw_circle(p,3,DARK)
	if not ice:
		for i in 9:
			var t:=fposmod(c._clock*1.65+i*0.37,1)
			c.draw_circle(p+Vector2(-29+i*2-t*7,25-11*sin(t*PI)),1.2,CREEK)

static func _waterway(c,tier:int,winter:bool)->void:
	var autumn:bool=c._farm.season_name()=="Autumn"
	# The existing well at (1350,-770) is south of the demonstration plots.
	for row in (2 if tier>1 else 1):
		var origin:=Vector2(1223,-844+row*19)
		c._box(Rect2(origin,Vector2(93,18)),"#aeccca" if winter else "#73a190","#715138")
		for i in 14:
			var root:=origin+Vector2(5+i*6,13+(i%2)*2)
			if winter:
				c.draw_line(root-Vector2(2,0),root+Vector2(3,0),LIGHT,2)
				continue
			for j in range(-1,2):
				var tip:=root+Vector2(j*2+sin(c._clock*1.8+i*0.3),-7-3*int(j==0))
				c.draw_line(root,tip,Color("#536232" if autumn else "#426332"),2)
				c.draw_line(root.lerp(tip,0.55),tip,STRAW if autumn else Color("#c3da60"),1.5)
		c._r(Rect2(origin+Vector2(0,17),Vector2(93,2)),"#c59752")
	c._box(Rect2(1211,-810,184,15),"#a6cece" if winter else "#367e86","#5c4a35")
	for i in 22:
		var x:float=1214+fposmod(i*37.5-(0 if winter else c._clock*12),172)
		c._r(Rect2(x,-807+i%4*2,5,1),"#aae2e0")
	for y in [-814,-798]:
		for j in 14:
			c._box(Rect2(1208+j*14,y,14,5),"#a49980" if j%3 else "#8c8473","#554f41")
			c._r(Rect2(1209+j*14,y,12,1),"#f7faff" if winter else "#e5c691")
	if tier>=2:
		_wheel(c,Vector2(1354,-835),winter)
	else:
		Art.sprite(c,"sign_lane",11,Rect2(1327,-847,44,42))
	if tier>=3 and (winter or c._farm.weather_name()=="Rain"):
		Art.sprite(c,"market_life",15,Rect2(1273,-880,50,40))
	elif tier>=3:
		Art.sprite(c,"market_life",14,Rect2(1278,-875,40,39))
		for j in 10:
			var f:=fposmod(c._clock*1.35+j*0.2,1)
			c.draw_circle(Vector2(1298+f*(26 if j%2 else -26),-866+24*f-14*sin(PI*f)),1.1,CREEK)
	_board(c,Vector2(1240,-846),"농수로",tier,"#245065")

static func _market(c,tier:int,winter:bool)->void:
	var open:bool=c.market_day() or c._farm.market_class_open()
	var shade:=Color.WHITE if open else Color("#d6c3a6")
	for i in tier:
		var base:=Vector2(1596+62*i,505+i%2*4)
		c._ellipse_shadow(base,68,11)
		Art.sprite(c,"homely",[12,13,15][i],Rect2(base-Vector2(30,52),Vector2(60,52)),shade)
		if i==2:
			Art.sprite(c,"courtyard",7,Rect2(base-Vector2(22,73),Vector2(43,28)),shade)
		if winter:
			c._r(Rect2(base.x-22,base.y-52,44,2),"#f3f6dd")
	var span:=tier*62+6
	var x0:=1562
	for x in [x0,x0+span]:
		c._box(Rect2(x,434,4,72),"#ac7142","#593629")
		c.draw_circle(Vector2(x+2,433),3,STRAW)
	var previous:=Vector2(x0+2,435)
	for i in range(1,tier*6+1):
		var f:=float(i)/(tier*6.0)
		var p:=Vector2(x0+2+span*f,435+8*sin(f*PI))
		c.draw_line(previous,p,WOOD,1.5)
		var peak:Vector2=previous.lerp(p,0.5)+Vector2(sin(i+c._clock*3)*2,8)
		c.draw_colored_polygon(PackedVector2Array([previous+Vector2.RIGHT,p+Vector2.LEFT,peak]),PAPER[i%4]*shade)
		if open:
			c.draw_circle(p,3,Color("#ffd56a67"))
			c.draw_circle(p,1.5,LIGHT)
		previous=p
	_board(c,Vector2(1527,496),"오일장" if open else "오일장 길",tier,"#8c3f32")

static func _fountain(c,p:Vector2,winter:bool)->void:
	c._ellipse_shadow(p+Vector2(0,4),79,27)
	for band in [[4,35,14,"#484f50"],[1,35,14,"#9a9a8c"],[-3,35,14,"#dacbad"],[-3,30,11,"#607074"],[-1,29,9,"#c9e4e8" if winter else "#4f9fa9"]]:
		_oval(c,p+Vector2(0,band[0]),band[1],band[2],Color(band[3]))
	for j in 8:
		var a:=j*PI/7
		c.draw_line(p+Vector2(30*cos(a),11*sin(a)-3),p+Vector2(35*cos(a),14*sin(a)-2),Color("#877a63"),1.2)
	_oval(c,p,10,4,Color("#3f5653"))
	c._box(Rect2(p-Vector2(5,19),Vector2(10,19)),"#baae93","#766653")
	_oval(c,p-Vector2(0,16),12,5,Color("#766653"))
	_oval(c,p-Vector2(0,19),13,5,Color("#d4ccb5"))
	_oval(c,p-Vector2(0,19),10,3,CREEK)
	if winter:
		for x in [-9,-4,6,10]:
			c.draw_line(p+Vector2(x,-19),p+Vector2(x,-8+x%4),LIGHT,2)
		return
	for j in [-1,0,1]:
		for i in 17:
			var u:=fposmod(c._clock*0.9+i/17.0,1)
			var x:float=22*u*j+sin(i+u*7)
			var y:=21*u-(28 if j==0 else 19)*sin(u*PI)
			c.draw_circle(p+Vector2(x,y-19),1.4,LIGHT if i%3==1 else CREEK)

static func _garden(c,tier:int,winter:bool)->void:
	if tier>=3:
		Art.sprite(c,"park",0,Rect2(6322,844,72,82))
		Art.sprite(c,"homely",9,Rect2(6356,879,11,42))
		var petals:Color={"Spring":Color("#fdbac2"),"Summer":STRAW,"Autumn":Color("#ed882b"),"Winter":LIGHT}[c._farm.season_name()]
		for i in 12:
			var seed:=i*71
			var r:=fposmod(seed+c._clock*8,83)
			var p:=Vector2(6330+seed%55+sin(r*0.14)*6,849+r)
			c.draw_line(p,p+Vector2(2,1),petals,1.5)
	if tier>=2:
		_fountain(c,Vector2(6288,894),winter)
	Art.sprite(c,"park",1,Rect2(6219,897,70,53))
	for x in [6203,6284]:
		Art.sprite(c,"courtyard",13,Rect2(x,920,36,36),c._season_tint(4))
	_board(c,Vector2(6262,973),"마을 쉼터",tier,"#35583d")

static func _heron(c,feet:Vector2)->void:
	var beak:=feet+Vector2(-13,-27+5*sin(c._clock*1.4))
	c._ellipse_shadow(feet,16,4)
	for x in [-2,2]:
		c.draw_line(feet+Vector2(x,0),feet+Vector2(x,-13),DARK,1)
	_oval(c,feet+Vector2(0,-12),9,5,Color("#b8cacf"))
	_oval(c,feet+Vector2(1,-14),8,4,LIGHT)
	var neck:=PackedVector2Array([feet+Vector2(-6,-12),feet+Vector2(-10,-14),beak+Vector2(6,5),beak+Vector2(4,0),beak])
	c.draw_polyline(neck,LIGHT,3.5)
	c.draw_circle(beak,3.3,LIGHT)
	c.draw_circle(beak-Vector2(1,1),1,DARK)
	c.draw_line(beak-Vector2(2,0),beak-Vector2(10,-1),Color("#efa134"),1.7)

static func _creek(c,tier:int,winter:bool)->void:
	var foliage:int={"Spring":9,"Summer":10,"Autumn":11,"Winter":12}[c._farm.season_name()]
	if tier>=3:
		for tree in [[3937,33,85],[3796,64,71],[3926,75,52],[3824,253,49],[3936,294,82],[3800,291,86],[3970,311,66]]:
			var size:int=tree[2]
			Art.sprite(c,"courtyard",foliage,Rect2(tree[0]-size*0.5,tree[1]-size,size,size))
	for j in (7 if tier>=2 else 3):
		var y:int=[136,90,58,221,238,276,324][j]
		for side in [-1,1]:
			var bank:=Vector2(District.river(y)+side*(36+j%5),y+side*5)
			var flowers:bool=not winter and (j+side)%3==0
			Art.sprite(c,"world_objects",12 if flowers else 13,Rect2(bank-Vector2(15,23),Vector2(30,24)),c._season_tint(4))
	if tier>=2:
		for i in 6:
			var y:=60+fposmod(c._clock*(7+i)+i*17,74)+(151 if i%2 else 0)
			var p:=Vector2(District.river(y)+17*sin(y*0.04+i),y)
			var tail:=p+Vector2(2*sin(c._clock*9+i),6)
			c.draw_line(p,tail,Color("#ffc879a1"),2.0)
			_oval(c,p,2,4,Color("#fe9c58cb" if i%2 else "#ffeab2c8"))
			c._r(Rect2(p.x-2,p.y+1,4,1),"#fef6df")
	if tier>=3:
		_oval(c,Vector2(3890,122),10,4,Color("#a9b3a5"))
		_heron(c,Vector2(3890,120))
		for i in (16 if not winter else 0):
			var pos:=Vector2(3814+posmod(i*31,115)+sin(c._clock*1.3+i)*7,72+posmod(i*23,67)+cos(c._clock+i)*4)
			if sin(c._clock*2+i)>0.4:
				c.draw_circle(pos,3,Color("#e4ff796a"))
				c.draw_circle(pos,1,LIGHT)
	_board(c,Vector2(3780,141),"생태숲",tier,"#235753")
