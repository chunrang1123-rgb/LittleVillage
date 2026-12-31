extends RefCounted
## Authoritative coordinates are the ground contacts. Draw positions, visitors,
## interaction reach and map markers all use these same anchors.
const PUBLIC := [2,0,12,8,3,13]
const OFFICES := ["면사무소","우체국","농협","소방서","경찰서","솔내병원"]
const DINERS := [Vector2(882,110),Vector2(1115,58),Vector2(1190,341),Vector2(1487,126),Vector2(1693,70),Vector2(949,324)]
const SITES := [Vector2(204,-20),Vector2(469,382),Vector2(-413,109),Vector2(-634,-44),Vector2(-165,61),Vector2(-287,397)]
const Trail=preload("res://scripts/trail_walk.gd")
const OLD := Rect2(24,53,592,246)
const TOWN := Rect2(24,-318,1800,1020)
const ESTATE := Rect2(-752,-205,1368,816)
const BRIDGES := [-126,180,498]
const RIVER_X := 1313
const COUNTER := Vector2(108,7)
const BEDS := [Rect2(-449,300,24,82),Rect2(-477,300,24,82),Rect2(-505,300,24,82),Rect2(-533,300,24,82)]
const VILLAS := [
	[9,130,-151,114,80],[8,320,-204,89,65],[5,549,-157,116,97],
	[7,747,-180,98,78],[9,992,-212,104,76],[11,1199,-170,79,58],
	[8,1500,-167,109,81],[9,1715,-208,100,86],
	[6,782,376,87,79],[7,949,324,100,80],[11,1482,337,78,64],[10,1687,379,117,102],
	[9,168,454,109,92],[10,459,431,106,89],[8,630,599,92,72],[7,318,626,92,81],
	[9,889,611,126,96],[8,1160,626,96,72],[8,1479,625,89,72],[9,1673,586,125,84]
]
# Appearance stays with the lot when a house moves.
const HOME_ART := [1, 3, 3, 6, 1, 1, 6, 1, 5, 7, 4, 4, 7, 2, 3, 2, 5, 4, 0, 3]
const YARD_SIDE := [-1, -1, 1, 1, 1, 1, -1, -1, 1, 1, 1, 1, -1, 1, -1, -1, 1, -1, 1, -1]
const SCHOOLS := ["솔내초등학교", "햇살유치원"]
const SCHOOL_FEET := [Vector2(889,611), Vector2(1160,626)]
const FARMS := [[8,-570,393,93,77],[10,-461,483,128,105],[9,-103,523,112,94],
	[8,153,457,101,89],[11,-97,306,80,64],[9,459,-70,110,90],[10,-354,-113,100,75]]
static func limits(id:String)->Rect2:
	if id=="backmountain": return Rect2(24,53,1420,525)
	if id=="range": return Rect2(24,53,1820,700)
	return TOWN if id=="village" else ESTATE if id=="westfield" else OLD
static func river(y:float)->float:
	return RIVER_X+sin(y*0.0125+0.45)*15.0-sin((y+36.0)/48.0)*8.0
static func bridge(y:float)->bool:
	for at in BRIDGES:
		if absf(y-at)<=20.0: return true
	return false
static func blocked(id:String,p:Vector2)->bool:
	if id in ["backmountain","range"]: return Trail.blocked(id,p)
	if id!="village" and id!="westfield": return false
	var town:=id=="village"
	if town and absf(p.x-river(p.y))<36 and not bridge(p.y): return true
	if not town and Rect2(SITES[4]+COUNTER-Vector2(31,17),Vector2(62,21)).has_point(p): return true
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
const ShopView=preload("res://scripts/shop_view.gd")
const TOWN_ROADS:=[
	[41,19,180,173,160,340,174,465,194,638,168,783,187,894,167,1028,193,1149,157,1248,180,1377,180,1493,169,1608,196,1737,166,1832,180],
	[23,109,168,133,124,160,13,228,-108,403,-109,543,-132,684,-89,803,-116,1003,-138,1144,-118,1257,-126,1382,-126,1523,-103,1682,-149,1785,-95],
	[27,372,179,408,76,380,-29,404,-109,356,-161,320,-207],
	[23,689,179,713,1,706,-82,748,-183],
	[27,892,178,905,77,967,2,959,-138],
	[26,1015,193,1085,100,1158,73,1229,2,1254,-122],
	[23,1493,169,1434,73,1453,-16,1523,-103],
	[27,1608,196,1669,140,1713,65,1682,-149],
	[21,158,160,177,117,171,82],[22,387,166,392,102],[23,598,182,599,117,610,73],
	[33,327,176,337,290,298,376,282,480,209,518,128,486,53,506],
	[24,408,292,520,272,642,284,719,246,788,196],
	[28,282,480,422,449,588,485,725,427,857,398,997,418,1067,367,1173,382],
	[22,725,427,655,358,642,284],[21,319,628,320,551,283,480],
	[26,588,485,594,566,679,647,829,606,933,535,1040,510,1185,486,1245,498,1382,498,1575,458,1699,524,1785,508],
	[30,788,196,852,248,858,330,857,398,933,535],
	[30,1014,193,1075,268,1052,325,1067,367,1040,510,1115,599],
	[24,1493,169,1572,270,1557,379,1575,458,1505,550,1469,646],
	[18,1557,379,1715,410,1737,480],[17,852,248,964,221,1014,193],
	[17,224,-107,159,-127,130,-154],[19,567,-124,548,-160],[18,855,398,793,392,782,373],
	[19,408,290,343,282],[18,1184,384,1160,484],[22,422,445,438,410],
	[24,690,629,797,640,889,640,1019,644,1159,649,1244,643],
	[24,1043,509,1009,577,1019,644],
	[18,72,176,63,78,68,-15,103,-91],
	[17,209,518,166,484,168,451],[17,422,449,460,428],
	[18,1040,510,969,392,946,321],[18,1173,382,1190,336],
	[19,888,640,889,608],[17,1159,649,1160,624],[18,1493,169,1485,122]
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
	[138,-18,57],[282,71,75],[469,36,72],[783,-16,52],[835,-47,71],[992,100,64],[1057,-59,58],[1192,2,57],[1552,-8,72],[1644,-60,54],
	[130,293,52],[68,407,70],[227,349,66],[370,396,84],[557,385,75],[677,410,57],
	[755,277,57],[844,358,57],[1012,269,69],[1197,247,60],[1437,276,70],[1633,278,64],[1792,361,66],
	[437,581,79],[498,563,52],[727,649,81],[1009,613,81],[1210,587,56],[1428,450,70],[1589,620,79],[1732,420,52],
	[258,-210,50],[449,-192,57],[639,-152,70],[905,-186,63],[1118,-197,75],[1590,-168,61]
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

static func public_foot(i:int)->Vector2:
	var villa:Array=VILLAS[PUBLIC[i]]
	return Vector2(villa[1],villa[2])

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
	if _current.end.x<RIVER_X-82 or _current.position.x>RIVER_X+82: return
	var strip:=[70]
	for y in range(int(TOWN.position.y)-9,int(TOWN.end.y)+18,9): strip.append_array([river(y),y])
	_ribbon(c,strip,80,5,Color("#c4ccad"))
	_ribbon(c,strip,66,3,Color("#8eddea"))
	for j in range(112):
		var y:=fposmod(31.6*j+c._clock*10,TOWN.size.y)+TOWN.position.y
		var p:=Vector2(river(y)+24*sin(5.1*j),y)
		if _current.has_point(p):
			c.draw_line(p,p+Vector2(4+j%9,0),Color(0.86,1,1,0.32+sin(j+c._clock*2.5)*0.18),1.2)
	for j in range(ceili(TOWN.size.y/23.0)):
		var y:=j*23+TOWN.position.y
		if not bridge(y) and _current.grow(22).has_point(Vector2(RIVER_X,y)):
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
	if not _current.intersects(Rect2(p-Vector2(w*0.5,h),Vector2(w,h+12))): return
	c._ellipse_shadow(p,w+6,19)
	var tint:=Color.WHITE if lit else Color("#aaa7a4")
	if c.avatar.y<p.y-28 and absf(c.avatar.x-p.x)<w*0.5 and c.avatar.y>p.y-h-16:
		tint.a=0.49
	Art.sprite(c,sheet,n,Rect2(p-Vector2(w/2,h),Vector2(w,h)),tint)
	if _season=="Winter":
		for j in range(4):
			c.draw_rect(Rect2(p.x-0.35*w+j*w*0.19,p.y-1,10+j*2,2),Color("#f4f7ee"))

# Display the actual consignment outside the shop. The frontage stays in
# place after the sale, so changing the roster never puts a fence underfoot.
func _counter(c,feet:Vector2,row:Dictionary)->void:
	var p:=feet+COUNTER
	c._ellipse_shadow(p,75,12)
	for side in [-1,1]:
		c._box(Rect2(p+Vector2(side*29-2,-55),Vector2(4,55)),"#ac7543","#613b25")
	c._box(Rect2(p+Vector2(-31,-28),Vector2(62,24)),"#754123","#533426")
	for i in 3:
		c._r(Rect2(p+Vector2(-30,-25+8*i),Vector2(60,2)),"#cc8f52")
	c._box(Rect2(p+Vector2(-34,-15),Vector2(68,13)),"#82472f","#5c3e28")
	c._r(Rect2(p+Vector2(-32,-14),Vector2(64,2)),"#ffcf8b")
	for i in 7:
		var x:=i*10-35
		c._r(Rect2(p+Vector2(x,-54),Vector2(10,11)),"#d4613a" if i%2==0 else "#fff4d4")
		c._r(Rect2(p+Vector2(x,-43),Vector2(10,4)),"#ad412e" if i%2==0 else "#efc581")
		c._r(Rect2(p+Vector2(x+1,-39),Vector2(8,1)),"#793d29")
	c._r(Rect2(p+Vector2(-35,-55),Vector2(70,2)),"#6f3b26")
	var shop=c._farm.coop.shop
	if row.processing and not shop.basket.is_empty():
		var ids:Array=shop.basket.keys()
		var n:int=ids.size()
		for i in n:
			var x:=p.x+(i%3-mini(n-1,2)*0.5)*19
			var y:=p.y-7-(14 if n>3 and i<3 else 0)
			ShopView.goods_icon(c,ids[i],Rect2(x-9,y-16,18,16))
		c._r(Rect2(p+Vector2(-29,-7),Vector2(58,3)),"#e29e58")
	elif row.ready:
		c._box(Rect2(p+Vector2(-27,-28),Vector2(54,18)),"#205441","#f7d588")
		c._t("판매 완료",p+Vector2(-27,-15),54,10,Color("#fff4d2"),HORIZONTAL_ALIGNMENT_CENTER)
		var r:=2.0+sin(c._clock*4.0)
		for direction in [Vector2.RIGHT,Vector2.DOWN]:
			var center:=p+Vector2(31,-29)
			c.draw_line(center-direction*r,center+direction*r,Color("#ffec90"),1.5)
	elif row.stage>0 and shop.staff.is_empty():
		c._box(Rect2(p+Vector2(-23,-29),Vector2(46,18)),"#fff0c8","#6e3c26")
		c._t("구인",p+Vector2(-23,-16),46,11,Color("#894022"),HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Art.sprite(c,"market_life",3 if row.processing or row.stage==0 else 1,Rect2(p+Vector2(-18,-30),Vector2(36,22)))

# Keep these beds walkable like the other fields. The label belongs to
# the office. The plot itself shows planting, ripeness and mechanisation.
func _beds(c)->void:
	if not _current.intersects(Rect2(-560,250,148,146)): return
	var field=c._farm.coop.field
	var planted:bool=field.planted()
	var ripe:bool=planted and field.ready(c._farm)
	var size:int=field.size_tier if planted else field.level(c._farm)
	var art:int=ShopView.Book.CROP_ART.find(field.crop) if ripe else (15 if c._farm.day-field.start>=4 else 14)
	for i in [0,1,2,4][size]:
		var b:Rect2=BEDS[i]
		c._box(b.grow(2),"#a37847","#655032")
		Art.tile(c,2,b,Color("#fff2cc"),90.0)
		for col in 2:
			var x:=b.position.x+6+col*12
			c._r(Rect2(x-5,b.position.y+1,10,b.size.y-2),"#60382088")
			c._r(Rect2(x-5,b.position.y+1,2,b.size.y-2),"#e8b774")
			if not planted: continue
			for n in 6:
				var y:=b.position.y+12+n*13
				var span:=17 if ripe else 12
				Art.sprite(c,"crops",art,Rect2(x-span*0.5,y-span,span,span))
				if ripe and n==1 and col==0:
					c.draw_circle(Vector2(x+7,y-15),1.5+sin(c._clock*4+i),Color("#fff6a5"))
		if size>=2:
			c._r(Rect2(b.position+Vector2(-2,-2),Vector2(b.size.x+5,3)),"#477375")
			Art.sprite(c,"market_life",14,Rect2(b.position+Vector2(1,-14),Vector2(22,18)))
	if size>=2:
		Art.sprite(c,"market_life",12,Rect2(-474,254,46,32))
	if size>=3:
		Art.sprite(c,"market_life",15,Rect2(-537,253,61,35))

func _dress(c,town:bool,rows:Array) -> void:
	for a in (VILLAS if town else FARMS):
		var p:=Vector2(a[1],a[2])
		if not _current.grow(126).has_point(p):continue
		var office:=PUBLIC.find(VILLAS.find(a)) if town else -1
		if office>=0:
			_draw_building(c,p,"civic",office,a[3]+12,a[4]+12)
			continue
		var idx:int=a[0]
		var lot:int=VILLAS.find(a) if town else FARMS.find(a)
		if town and lot==9: continue
		if town and p in SCHOOL_FEET:
			var school:=SCHOOL_FEET.find(p)
			var width:float=138 if school==0 else 115
			var height:float=95 if school==0 else 65
			_draw_building(c,p,"yeon_school",school,width,height,_minute>=420 and _minute<1110)
			for side in [-1,1]:
				var bed:=p+Vector2(side*width*0.43,6)
				c.draw_rect(Rect2(bed-Vector2(10,3),Vector2(20,6)),Color("#784c39"))
				c.draw_rect(Rect2(bed-Vector2(11,4),Vector2(22,2)),Color("#c98750"))
				if _season=="Winter":
					c.draw_rect(Rect2(bed-Vector2(10,6),Vector2(20,3)),Color("#eef7fb"))
				else:
					for dx in [-7,-2,3,8]:
						var bloom:=bed+Vector2(dx,-9+sin(dx))
						c.draw_line(bloom,bloom+Vector2(1,5),Color("#4a6d39"),2)
						c.draw_rect(Rect2(bloom-Vector2(2,2),Vector2(4,4)),Color("#ffce60") if dx<0 else Color("#fa927e"))
			continue
		if lot%4==1: _draw_building(c,p,"dining_street",idx,a[3],a[4])
		else: _draw_building(c,p,"hillside",HOME_ART[lot] if town else posmod(lot*5+int(p.y/12)+1,8),a[3],a[4])
		if idx in [8,9]:
			var side:int=YARD_SIDE[lot] if town else (1 if int(p.x)%2==0 else -1)
			c._object(15,p+Vector2(side*float(a[3])*0.49,7),Vector2(28,25))
			Art.sprite(c,"courtyard",1,Rect2(p.x-side*74-23,p.y-16,46,21))
			if _season!="Winter":
				c._object(12,p+Vector2(-side*51,10),Vector2(32,20))
			if _minute>=360 and _minute<=1180:
				Air._smoke(c,p-Vector2(23,a[4]-8),c._clock,0.65,c._farm.weather_name()=="Wind")
	for i in range(DINERS.size() if town else SITES.size()):
		var p:Vector2=DINERS[i] if town else SITES[i]
		if not _current.grow(145 if not town and i==4 else 125).has_point(p): continue
		if town:
			var live:=Food.is_open(i,c._farm)
			var h:int=[105,106,80,106,116,106][i]
			_draw_building(c,p,"cafe" if i==5 else "dining_street",0 if i==5 else i,132,h,live)
			if live:
				Air._smoke(c,p+Vector2(31,-h+10),c._clock,0.88,c._farm.weather_name()=="Wind",true)
			if i in [0,1,3,4]: c._object(12,p+Vector2(63,1),Vector2(20,20))
		else:
			var stage:int=rows[i].stage
			_draw_building(c,p,"trade_sites",i if stage<2 else i+6,133+stage*6,102+stage*6)
			if i==4: _counter(c,p,rows[i])
			elif i!=5 and rows[i].processing:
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
	var bounds:=limits(c.id)
	for j in range(870 if town else 630):
		var p:=Vector2(fposmod(43.27*j*j+417*j,bounds.size.x)+bounds.position.x,fposmod(87.49*j+2.517*j*j,bounds.size.y if town else 810.0)+bounds.position.y)
		if not _current.grow(12).has_point(p): continue
		if j%4==0:
			c.draw_rect(Rect2(p,Vector2(4,1)),Color("#48352346"))
		elif j%5==0: c._object(13,p,Vector2(12,10))
		elif not is_snow and j%3==0: c._object(12,p,Vector2(13+j%9,12+j%5))
	if town: _river(c)
	# Local patios, small vegetable patches, weaving and firewood by the walls.
	for spec in ([[80,372,4,55],[363,511,15,46],[265,400,14,50],[554,463,6,38],
		[465,-119,5,32],[619,-152,6,36],[108,418,13,28],[1638,526,1,57],[199,-150,0,66],
		[1564,134,4,27],[1003,323,3,24],[833,269,13,26],[743,394,13,31],
		[964,119,14,39],[1633,444,6,32],[1097,306,13,25],[682,550,0,77],
		[563,556,14,49],[1154,432,2,43],[1510,432,1,57],[1443,556,0,69]] if town else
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
	for j in range(ceili(TOWN.size.x/31.0)+1 if town else 48):
		var p:=Vector2(bounds.position.x+j*31,bounds.position.y+33+sin(j*4.1)*8)
		if not town or absf(p.x-river(p.y))>45: _tree(c,p,59+j%4*8,j)
		p.y=bounds.end.y-3+sin(j*3.4)*10
		if (town and absf(p.x-river(p.y))>46) or (not town and absf(p.x-320)>47): _tree(c,p,58+j%5*4,j)
	if not town and rows[5].stage>0 and c._farm.day>c._farm.DAYS_PER_YEAR: _beds(c)
	_dress(c,town,rows)
	if town:
		for line in [[788,-1,983,-29],[984,-29,1187,-40],[1410,25,1559,5],[1600,-26,1779,-48],[1087,247,1237,228]]:
			var prev:=Vector2(line[0],line[1])
			for j in range(1,13):
				var u:=j/12.0
				var p:=Vector2(lerpf(line[0],line[2],u),lerpf(line[1],line[3],u)+14*sin(PI*u))
				c.draw_line(prev,p,Color("#453c32"),1)
				c.draw_circle(p+Vector2(0,3),2.1,Color("#ffe198" if _minute>1000 else "#fff4ca"))
				prev=p

func lights(c,dark:float,rows:Array) -> void:
	var town:bool=c.id=="village"
	if town:
		for i in SCHOOLS.size():
			var school:Vector2=SCHOOL_FEET[i]
			c._tag(school-Vector2(0,95 if i==0 else 65),SCHOOLS[i],78 if i==0 else 64,c._near(entrance(school)))
		for idx in PUBLIC.size():
			var feet:=public_foot(idx)
			if not _current.grow(108).has_point(feet): continue
			var near:bool=c._near(entrance(feet))
			var building:Array=VILLAS[PUBLIC[idx]]
			if dark>0.12 and idx>=3:
				Air._lantern(c,feet+Vector2(-25,-21),dark,c._clock)
				Air._lantern(c,feet+Vector2(25,-21),dark,c._clock)
			c._tag(feet-Vector2(0,building[4]*0.75),OFFICES[idx],48,near)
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
		if not town and rows[i].stage>0:
			if i==4:
				if rows[i].ready: label+=" · 정산"
				elif rows[i].processing: label+=" · 판매 중"
				elif c._farm.coop.shop.staff.is_empty(): label+=" · 구인"
				else: label+=" · %d명"%c._farm.coop.shop.staff.size()
			elif i==5:
				if c._farm.coop.field.ready(c._farm): label+=" · 수확"
				elif c._farm.coop.field.planted(): label+=" · 자라는 중"
			elif rows[i].ready: label+=" · 판매"
		c._tag(Vector2(p.x,y),label,48,near)
