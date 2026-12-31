extends RefCounted
## Authoritative coordinates are the ground contacts. Draw positions, visitors,
## interaction reach and map markers all use these same anchors.
const DINERS := [Vector2(710,122),Vector2(897,78),Vector2(957,314),Vector2(1194,135),Vector2(1359,88)]
const SITES := [Vector2(204,-20),Vector2(469,382),Vector2(-413,109),Vector2(-634,-44),Vector2(-165,61),Vector2(-287,397)]
const OLD := Rect2(24,53,592,246)
const TOWN := Rect2(24,-205,1440,816)
const ESTATE := Rect2(-752,-205,1368,816)
const BRIDGES := [-75,180,445]
const VILLAS := [
	[9,109,-96,114,80],[8,261,-140,89,65],[5,444,-101,116,97],
	[7,602,-120,98,78],[9,798,-147,104,76],[11,964,-112,79,58],
	[8,1205,-109,109,81],[9,1377,-143,100,86],
	[6,630,343,87,79],[7,764,300,100,80],[11,1190,311,78,64],[10,1354,346,117,102],
	[9,139,408,109,92],[10,372,389,106,89],[8,509,529,92,72],[7,259,552,92,81],
	[9,716,539,126,96],[8,933,552,96,72],[8,1188,551,89,72],[9,1343,518,125,84]
]
const FARMS := [[8,-570,393,93,77],[10,-461,483,128,105],[9,-103,523,112,94],
	[8,153,457,101,89],[11,-97,306,80,64],[9,459,-70,110,90],[10,-354,-113,100,75]]
static func limits(id:String)->Rect2:
	return TOWN if id=="village" else ESTATE if id=="westfield" else OLD
static func river(y:float)->float:
	return 1055.0+sin(y*0.015)*15.0-sin(y*0.025)*8.0
static func bridge(y:float)->bool:
	for at in BRIDGES:
		if absf(y-at)<=20.0: return true
	return false
static func blocked(id:String,p:Vector2)->bool:
	if id!="village" and id!="westfield": return false
	var town:=id=="village"
	if town and absf(p.x-river(p.y))<36 and not bridge(p.y): return true
	var anchors:Array=DINERS if town else SITES
	for i in range(anchors.size()):
		var foot:Vector2=anchors[i]
		if absf(p.x-foot.x)<(54 if town and i==2 else (61 if town else 67)) and p.y>=foot.y-69 and p.y<foot.y+4: return true
	for spec in (VILLAS if town else FARMS):
		if absf(p.x-spec[1])<spec[3]*0.43 and p.y<spec[2]+4 and p.y>spec[2]-spec[4]*0.65: return true
	return false

const Art=preload("res://scripts/minhwa_art.gd")
const Food=preload("res://scripts/eateries.gd")
const Air=preload("res://scripts/town_atmosphere.gd")
const TOWN_ROADS:=[
	[41,20,180,143,163,277,175,377,192,515,170,631,186,720,169,827,191,924,161,1003,180,1106,180,1199,171,1291,193,1394,168,1470,180],
	[23,92,170,111,133,133,41,187,-60,327,-61,439,-80,552,-44,647,-67,807,-85,920,-68,1010,-75,1110,-75,1223,-56,1350,-94,1433,-49],
	[27,302,179,331,93,309,6,328,-61,294,-110],
	[23,556,179,575,31,550,-44,612,-99],
	[27,718,178,729,94,778,32,772,-85],
	[26,817,191,873,113,931,91,988,32,1008,-72],
	[23,1199,171,1152,91,1167,17,1223,-56],
	[27,1291,193,1340,147,1375,84,1350,-94],
	[21,147,161,152,134,173,105],[22,314,168,318,128],[23,483,182,484,134],
	[33,266,177,274,272,243,343,230,430,172,462,107,435,47,452],
	[24,331,273,421,257,518,267,580,235,635,193],
	[28,230,430,342,404,475,434,585,386,690,362,802,378,858,336,943,348],
	[22,585,386,529,328,518,267],[21,260,553,261,489,231,430],
	[26,475,434,480,502,548,569,668,535,751,476,837,455,953,435,1001,445,1110,445,1265,412,1364,467,1433,453],
	[30,635,193,686,237,691,305,690,362,751,476],
	[30,816,191,865,253,846,301,858,336,837,455,897,529],
	[24,1199,171,1262,255,1250,346,1265,412,1209,488,1180,568],
	[18,1250,346,1377,372,1394,430],[17,686,237,776,214,816,191],
	[17,169,-54,99,-78],[19,458,-73,443,-103],[18,681,358,623,356],
	[19,331,272,279,265],[18,952,350,933,433],[22,342,401,355,372]
]
const FIELD_ROADS:=[
	[41,-775,180,-676,168,-556,194,-401,173,-248,191,-139,171,-20,188,85,169,188,184,313,164,427,178,539,159,634,183],
	[31,315,618,337,505,312,425,322,319,313,164,309,53,268,-19,294,-116],
	[24,552,-51,457,-55,339,-5,236,7,115,-6,49,56,-100,87,-165,79,-222,110,-250,191],
	[27,-164,177,-162,103,-165,79,-143,-46,-220,-94,-354,-89,-483,-38,-569,-8,-633,-31],
	[22,-414,171,-417,128,-467,65,-483,-38],
	[27,-644,180,-621,95,-633,-29],
	[26,34,185,9,298,58,361,155,397,248,384,312,425,421,420,514,390,612,440],
	[26,-173,174,-211,275,-183,385,-210,425,-302,420,-354,441,-435,523,-530,472,-608,418,-639,337,-645,175],
	[21,-183,384,-76,343,10,298],[23,-180,422,-105,552,43,508,177,493,327,502],
	[18,-531,471,-561,402], [20,-311,417,-402,335,-408,175]
]
const TOWN_TREES:=[
	[54,43,63],[230,89,75],[380,60,72],[562,45,52],[673,-9,71],[798,113,64],[850,-19,58],[958,32,57],[1246,23,72],[1320,-20,54],
	[109,274,52],[59,369,70],[186,321,66],[301,360,84],[450,351,75],[546,372,57],
	[609,261,57],[680,328,57],[814,254,69],[962,236,60],[1154,260,70],[1311,262,64],[1438,331,66],
	[354,514,79],[403,499,52],[586,571,81],[812,541,81],[973,519,56],[1147,405,70],[1276,547,79],[1390,380,52],
	[211,-145,50],[364,-130,57],[516,-97,70],[729,-125,63],[899,-134,75],[1277,-110,61]
]
const COUNTRY_TREES:=[
	[-722,-2,82],[-714,93,94],[-706,327,88],[-587,109,82],[-507,30,86],[-494,76,59],[-340,84,63],[-312,49,72],[-389,-43,84],[-262,-77,77],[-73,-45,98],[29,42,64],[340,-100,85],[566,-18,70],
	[-572,289,80],[-536,333,61],[-476,275,86],[-297,296,66],[-158,338,71],[-34,432,80],[119,350,63],[213,475,91],[404,497,70],[574,384,63]
]
var _strokes:={}
var _surfaces:={}
var _current:=Rect2()
var _season:=""
var _minute:=0
var _distance:=0.0

static func entrance(point:Vector2)->Vector2:
	return point+Vector2(0,19)
static func camera(id:String,avatar:Vector2)->Vector2:
	var world:=limits(id)
	if world==OLD: return Vector2.ZERO
	var corner:=(avatar-Vector2(320,218)).clamp(world.position-OLD.position,world.end-OLD.end)
	return corner.round()

func _ribbon(c, pts:Array,width:float,terrain:int,shade:Color) -> void:
	# Each narrow ribbon samples a repeating patch in fixed world coordinates.
	# Cached vertices keep a long street inexpensive when the player turns around.
	if not _surfaces.has(terrain):
		var img:=Art.texture("terrain").get_image()
		if img.is_compressed(): img.decompress()
		var sample:=img.get_region(Rect2i(Art.source_box("terrain",terrain).grow(-2)))
		sample.resize(120,120,Image.INTERPOLATE_LANCZOS)
		_surfaces[terrain]=ImageTexture.create_from_image(sample)
	var key:=[pts,width]
	if not _strokes.has(key):
		var centers:=PackedVector2Array()
		for i in range(1,pts.size()-2,2):
			var a:=Vector2(pts[i],pts[i+1])
			var b:=Vector2(pts[i+2],pts[i+3])
			var k:=maxi(2,ceili(a.distance_to(b)/15.0))
			for j in range(k):
				centers.append(a.lerp(b,float(j)/k))
		centers.append(Vector2(pts[-2],pts[-1]))
		var shape:=PackedVector2Array()
		var last_a:=Vector2.ZERO
		var last_b:=Vector2.ZERO
		var pieces:=[]
		for j in centers.size():
			var p:Vector2=centers[j]
			var normal:Vector2=centers[maxi(0,j-1)].direction_to(centers[mini(j+1,centers.size()-1)]).orthogonal()
			var rad:=width*0.5+sin(j*0.71)*1.8+cos(j*2.6)
			var l:=p+normal*rad
			var r:=p-normal*rad
			if j>0:
				shape=PackedVector2Array([last_a,l,r,last_b])
				if not Geometry2D.triangulate_polygon(shape).is_empty():
					var uv:=PackedVector2Array()
					for v in shape: uv.append(v/118.0)
					pieces.append([shape,uv,Rect2(last_a,Vector2.ZERO).expand(last_b).expand(l).expand(r)])
			last_a=l
			last_b=r
		_strokes[key]=pieces
	var colors:=PackedColorArray([shade])
	for piece in _strokes[key]:
		if _current.intersects(piece[2]):
			c.draw_polygon(piece[0],colors,piece[1],_surfaces[terrain])

func _tree(c,p:Vector2,h:float,n:int) -> void:
	if not _current.grow(74).has_point(p): return
	var kind:int=8 if n%4==0 else {"Spring":9 if n%3==1 else 10,"Summer":10,"Winter":12,"Autumn":11}[_season]
	var alpha:=0.36 if c.avatar.y<=p.y and c.avatar.y>=p.y-h and absf(c.avatar.x-p.x)<h*0.51 else 1.0
	c._ellipse_shadow(p,h*0.71,10.0)
	Art.sprite(c,"courtyard",kind,Rect2(p.x-h*0.62,p.y-h,h*1.24,h),Color(1,1,1,alpha),true,n%2==1)

func _river(c) -> void:
	if _current.end.x<972 or _current.position.x>1130: return
	var strip:=[70]
	for y in range(-212,630,9): strip.append_array([river(y),y])
	_ribbon(c,strip,80,5,Color("#c4ccad"))
	_ribbon(c,strip,66,3,Color("#8eddea"))
	for j in range(90):
		var y:=fposmod(31.6*j+c._clock*10,820.0)-206.0
		var p:=Vector2(river(y)+24*sin(5.1*j),y)
		if _current.has_point(p):
			c.draw_line(p,p+Vector2(4+j%9,0),Color(0.86,1,1,0.32+sin(j+c._clock*2.5)*0.18),1.2)
	for j in range(36):
		var y:=j*23-206
		if not bridge(y) and _current.grow(22).has_point(Vector2(1055,y)):
			c._object(13,Vector2(river(y)+(-38 if j%2 else 38),y),Vector2(17+j%10,18))
	for y in BRIDGES:
		var x:=roundi(river(float(y)))-51
		c.draw_rect(Rect2(x,y-21,102,44),Color("#614633"))
		for j in range(15):
			c.draw_rect(Rect2(x+j*7,y-21,6,42),Color("#ca9158" if j%2==0 else "#d7a769"))
			c.draw_rect(Rect2(x+j*7+2,y-16,1,23+j%9),Color("#b07a45"))
		for dy in [-21,21]:
			c.draw_rect(Rect2(x-4,y+dy-6,110,5),Color("#64402c"))
			c.draw_rect(Rect2(x-4,y+dy-7,110,2),Color("#f0b567"))
			for k in [0,34,68,102]:
				c.draw_rect(Rect2(x+k-3,y+dy-10,6,14),Color("#604333"))
				c.draw_rect(Rect2(x+k-3,y+dy-11,6,3),Color("#dfa365"))

func _draw_building(c,p:Vector2,sheet:String,n:int,w:float,h:float,lit:bool=true) -> void:
	if not _current.grow(94).has_point(p): return
	c._ellipse_shadow(p,w+6,19)
	var tint:=Color.WHITE if lit else Color("#aaa7a4")
	if c.avatar.y<p.y-28 and absf(c.avatar.x-p.x)<w*0.5 and c.avatar.y>p.y-h-16:
		tint.a=0.49
	Art.sprite(c,sheet,n,Rect2(p-Vector2(w/2,h),Vector2(w,h)),tint)
	if _season=="Winter":
		for j in range(4):
			c.draw_rect(Rect2(p.x-0.35*w+j*w*0.19,p.y-1,10+j*2,2),Color("#f4f7ee"))

func _dress(c,town:bool,rows:Array) -> void:
	for a in (VILLAS if town else FARMS):
		var p:=Vector2(a[1],a[2])
		if not _current.grow(102).has_point(p):continue
		var idx:int=a[0]
		_draw_building(c,p,"dining_street",idx,a[3],a[4])
		if idx in [8,9]:
			var side:=1 if int(p.x)%2==0 else -1
			c._object(15,p+Vector2(side*float(a[3])*0.49,7),Vector2(28,25))
			Art.sprite(c,"courtyard",1,Rect2(p.x-side*74-23,p.y-16,46,21))
			if _season!="Winter":
				c._object(12,p+Vector2(-side*51,10),Vector2(32,20))
			if _minute>=360 and _minute<=1180:
				Air._smoke(c,p-Vector2(23,a[4]-8),c._clock,0.65,c._farm.weather_name()=="Wind")
	for i in range(DINERS.size() if town else SITES.size()):
		var p:Vector2=DINERS[i] if town else SITES[i]
		if not _current.grow(110).has_point(p): continue
		if town:
			var live:=Food.is_open(i,c._farm)
			var h:int=[105,106,80,106,116][i]
			_draw_building(c,p,"dining_street",i,132,h,live)
			if live:
				Air._smoke(c,p+Vector2(31,-h+10),c._clock,0.88,c._farm.weather_name()=="Wind",true)
			if i in [0,1,3,4]: c._object(12,p+Vector2(63,1),Vector2(20,20))
		else:
			var stage:int=rows[i].stage
			_draw_building(c,p,"trade_sites",i if stage<2 else i+6,133+stage*6,102+stage*6)
			if rows[i].processing:
				Air._smoke(c,p-Vector2(27,96),c._clock,1.0,false)
			if stage>0:
				Art.sprite(c,"courtyard",6,Rect2(p.x+50,p.y-22,35,26))
				c.draw_line(p+Vector2(-57,-4),p+Vector2(-57,-45),Color("#5a3c26"),2)
				c.draw_rect(Rect2(p+Vector2(-56,-45),Vector2(22,14)),Color("#cb592e"))
				c._t(str(stage),p+Vector2(-56,-34),22,11,Color("#fff0ae"),HORIZONTAL_ALIGNMENT_CENTER)
			if stage==3:
				Art.sprite(c,"courtyard",6,Rect2(p.x-76,p.y-22,34,22))
				c.draw_circle(p+Vector2(-56,-40),2,Color("#ffe39b"))
			if i==1:
				for j in range(3):
					Art.sprite(c,"animals",0,Rect2(369+56*j,455+sin(j*6.9)*20,42,38))
			if i==3:
				for j in range(4):
					c._object(7,Vector2(-716+52*j,104+j%2*19),Vector2(43,41))

func landscape(c,view:Rect2,rows:Array) -> void:
	var town:bool=c.id=="village"
	_current=view.grow(12)
	_season=c._farm.season_name()
	_minute=c._farm.minute_of_day
	var is_snow:=_season=="Winter"
	var grass:Color={"Spring":Color("#e4f1c7"),"Summer":Color("#b4ddb6"),"Autumn":Color("#ffda92"),"Winter":Color("#c6d1d8")}[_season]
	Art.tile(c,0,_current,grass,138.0)
	if is_snow: c.draw_rect(_current,Color("#e3ecedd0"))
	var roads:Array=TOWN_ROADS if town else FIELD_ROADS
	for road in roads:
		_ribbon(c,road,road[0]+10,1,Color(0.93,0.91,0.82,0.38))
		_ribbon(c,road,road[0],1,Color("#fce4bf" if not is_snow else "#cbc6bd"))
	for j in range(630):
		var p:=Vector2(fposmod(43.27*j*j+417*j,limits(c.id).size.x)+limits(c.id).position.x,fposmod(87.49*j+2.517*j*j,810.0)-205)
		if not _current.grow(12).has_point(p): continue
		if j%4==0:
			c.draw_rect(Rect2(p,Vector2(4,1)),Color("#48352346"))
		elif j%5==0: c._object(13,p,Vector2(12,10))
		elif not is_snow and j%3==0: c._object(12,p,Vector2(13+j%9,12+j%5))
	if town: _river(c)
	# Local patios, small vegetable patches, weaving and firewood by the walls.
	for spec in ([[69,340,4,55],[295,456,15,46],[217,363,14,50],[448,416,6,38],
		[377,-69,5,32],[500,-97,6,36],[91,378,13,28],[1315,468,1,57],[164,-95,0,66],
		[1256,142,4,27],[807,299,3,24],[671,254,13,26],[599,358,13,31],
		[776,129,14,39],[1311,400,6,32],[882,285,13,25],[550,488,0,77],
		[455,493,14,49],[928,390,2,43],[1213,390,1,57],[1159,493,0,69]] if town else
		[[76,-16,0,64],[286,-45,1,53],[531,386,1,70],[373,395,1,62],[194,408,14,62],
		[-321,109,6,50],[-486,109,6,42],[-290,8,0,57],[-222,317,1,55],[-394,452,1,45],
		[111,78,1,57],[514,442,1,64],[385,453,1,64],[-295,-67,14,42],[-210,70,6,45]]):
		var p:=Vector2(spec[0],spec[1])
		if _current.grow(65).has_point(p):
			Art.sprite(c,"courtyard",spec[2],Rect2(p.x-spec[3]*0.5,p.y-spec[3]*0.75,spec[3],spec[3]*0.75))
	if not town:
		for b in [Rect2(41,-120,71,71),Rect2(351,-148,45,63),Rect2(-400,288,139,40),Rect2(-92,17,103,32),Rect2(-128,360,105,45)]:
			if not b.intersects(_current): continue
			Art.tile(c,2,b,Color("#fff3cd"),98.0)
			for x in range(int(b.position.x)+8,int(b.end.x),17):
				for y in range(int(b.position.y)+12,int(b.end.y),14):
					if not is_snow: Art.sprite(c,"crops",14 if _season=="Spring" else 6,Rect2(x-8,y-12,16,16))

	var trees:Array=TOWN_TREES if town else COUNTRY_TREES
	for i in range(trees.size()):
		var a:Array=trees[i]
		_tree(c,Vector2(a[0],a[1]),a[2],i)
	for j in range(48):
		var p:=Vector2(limits(c.id).position.x+j*31,-172+sin(j*4.1)*8)
		if not town or absf(p.x-river(p.y))>45: _tree(c,p,59+j%4*8,j)
		p.y=608+sin(j*3.4)*10
		if (town and absf(p.x-river(p.y))>46) or (not town and absf(p.x-320)>47): _tree(c,p,58+j%5*4,j)
	_dress(c,town,rows)
	if town:
		for line in [[635,29,791,6],[792,6,954,-3],[1133,51,1252,34],[1285,8,1428,-10],[874,236,994,220]]:
			var prev:=Vector2(line[0],line[1])
			for j in range(1,13):
				var u:=j/12.0
				var p:=Vector2(lerpf(line[0],line[2],u),lerpf(line[1],line[3],u)+14*sin(PI*u))
				c.draw_line(prev,p,Color("#453c32"),1)
				c.draw_circle(p+Vector2(0,3),2.1,Color("#ffe198" if _minute>1000 else "#fff4ca"))
				prev=p

func lights(c,dark:float,rows:Array) -> void:
	var town:bool=c.id=="village"
	for i in range(DINERS.size() if town else SITES.size()):
		var p:Vector2=DINERS[i] if town else SITES[i]
		if not _current.grow(95).has_point(p): continue
		var label:String=Food.PLACES[i].title if town else (rows[i].title if rows[i].stage==0 else rows[i].description)
		var lit:bool=Food.is_open(i,c._farm) if town else rows[i].stage>0
		if lit and dark>0.12:
			Air._lantern(c,p+Vector2(-40,-40),dark,c._clock)
			Air._lantern(c,p+Vector2(40,-40),dark,c._clock)
			for r in [29,22,13]: c.draw_circle(p+Vector2(0,-20),r,Color(1,0.65,0.19,dark*0.105))
		var near:bool=c._near(entrance(p))
		var y:=p.y-65 if not town or i!=2 else p.y-48
		if town and not lit: label+=" · 닫힘"
		if not town and rows[i].ready: label+=" · 판매"
		c._tag(Vector2(p.x,y),label,48,near)
