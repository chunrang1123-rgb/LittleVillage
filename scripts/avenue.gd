extends RefCounted
## Solnae's cultural avenue. The pedestrian spurs branch off the driveable
## network. Scenery is rendered below doorways, vehicles and their prompts.
const Art=preload("res://scripts/minhwa_art.gd")
const Light=preload("res://scripts/seasonal_light.gd")
const Resident=preload("res://scripts/resident_art.gd")
const BOUNDS:=Rect2(5430,-1450,2160,2350)
const PATHS:=[
	[16,6092,-928,6170,-1000,6297,-1030,6416,-1002,6527,-917],
	[15,6297,-1030,6297,-1115,6283,-1156],
	[13,5533,-736,5574,-869,5585,-1021,5631,-1078],
	[12,6958,-830,7030,-915,7124,-998,7156,-1072,7250,-1139],
	[13,6001,-800,6007,-586,5983,-403,5950,-240],
	[11,6704,-788,6714,-628,6697,-462,6754,-307],
	[12,6124,152,6153,39,6192,-49,6320,-103,6388,-105],
	[12,6682,145,6666,36,6638,-31,6647,-96],
	[11,5676,184,5663,62,5602,-9,5502,-70],
	[11,6012,613,6046,694,6172,739,6314,748,6484,737],
	[10,6834,494,6928,459,6971,391]
]
# Each cluster has deliberate gaps so silhouettes frame the nearby facade.
const TREES:=[
	[5532,-1250,81,4],[5726,-1294,80,1],[6024,-1304,99,2],[6203,-1324,72,4],
	[6366,-1318,102,1],[6534,-1289,97,0],[6680,-1269,62,2],[6923,-1278,89,1],
	[7074,-1304,74,4],[7184,-1256,91,2],[7348,-1315,78,1],[7461,-1228,101,0],
	[5570,-1165,76,7],[6166,-1185,100,1],[6449,-1172,87,4],[6974,-1146,75,2],
	[7387,-1100,86,7],[7468,-1028,75,2],[5526,-913,81,1],[6066,-1037,60,8],
	[6518,-1019,71,7],[7067,-1021,78,8],[7289,-919,91,2],[7426,-869,76,1],
	[5591,-812,49,4],[7254,-764,75,1],[7465,-699,83,8],[7446,-532,72,7],
	[6081,-725,56,4],[6634,-680,69,1],[7350,-458,52,8],[6094,-593,79,2],
	[5905,-329,61,4],[6888,-440,63,2],[7348,19,51,1],[5633,-122,53,1],
	[6040,-72,68,4],[6279,23,56,1],[6743,-90,66,7],[7152,41,59,4],
	[6836,420,48,1],[5570,618,58,8],[6162,813,57,4],[6627,789,73,1],
	[7152,818,56,8],[7407,561,70,2],[7431,411,68,1]
]
# Ground contacts double as the three rest points used by the village.
const SEATS:=[Vector2(6173,-1082),Vector2(6728,-27),Vector2(6112,718)]
const RACKS:=[Vector2(5892,-873),Vector2(5950,-421),Vector2(6466,-55),Vector2(7067,50),Vector2(5870,750)]
const SORTING:=[Vector2(6005,-858),Vector2(7322,-1243),Vector2(6527,17),Vector2(7400,289),Vector2(5755,785)]
const BINS:=[Vector2(6247,-1087),Vector2(7163,-821),Vector2(6020,-373),Vector2(5550,69),Vector2(6547,250),Vector2(6074,766)]
const GARDENS:=[Vector2(5622,-688),Vector2(6442,-852),Vector2(6799,-850),Vector2(7147,-769),Vector2(6153,261),Vector2(6791,779)]
# Park objects, flower boxes and traditional garden furniture.
const DETAILS:=[
	["park",0,6294,-1135,116,95],["park",1,6173,-1082,55,36],["park",1,6421,-1087,55,36],
	["park",5,6111,-1082,25,26],["park",5,6490,-1080,25,26],
	["park",7,6338,-973,34,36],["park",1,5655,-910,52,38],["park",5,5722,-910,26,25],
	["park",1,6999,-980,60,35],["park",7,7104,-823,35,40],["park",5,7061,-978,25,26],
	["courtyard",5,7285,-1047,65,57],["courtyard",4,7380,-1021,34,27],
	["park",1,7208,-867,57,30],["courtyard",4,5539,-1058,36,30],
	["park",1,5911,-699,43,33],["park",5,5959,-695,22,22],
	["park",1,6070,-466,55,35],["park",5,6133,-466,27,28],
	["park",1,6786,-529,49,31],["park",7,6671,-338,30,35],
	["park",1,5618,62,45,31],["park",1,6085,34,55,32],["park",5,6018,36,25,24],
	["park",1,6728,-27,52,33],["park",5,6797,-25,24,24],
	["park",7,6893,345,30,34],["park",1,6112,718,47,31],
	["park",5,6638,704,29,25],["park",5,6786,705,29,25]
]
const LIGHTS:=[
	[5628,-963],[6025,-906],[6175,-958],[6421,-961],[6569,-908],[6978,-880],
	[7196,-997],[5787,-717],[6061,-569],[6664,-482],[7191,-610],
	[5731,75],[5985,89],[6297,34],[6593,32],[6949,25],[7246,62],
	[5570,319],[6096,548],[6612,404],[7013,659],[7208,696]
]
const WALKS:=[
	[6,6170,-998,6416,-1000,30.0],[14,5574,-871,5585,-1017,23.0],
	[2,7026,-912,7121,-997,29.0],[8,6009,-732,5998,-510,24.0],
	[5,6708,-658,6701,-447,22.0],[13,6140,62,6188,-36,28.0],
	[10,6671,52,6640,-35,23.0],[4,6142,728,6395,744,29.0]
]

static func _rack(c,p:Vector2)->void:
	c._ellipse_shadow(p,69,7)
	var steel:=Color("aabcbc")
	var rubber:=Color("293946")
	c.draw_rect(Rect2(p.x-34,p.y-6,68,3),rubber)
	for j in range(-30,31,10):
		c.draw_rect(Rect2(p.x+j,p.y-13,3,13),rubber)
		c.draw_rect(Rect2(p.x+j+1,p.y-13,1,13),steel)
	for i in 2:
		var center:=p+Vector2(-17+i*32,-7)
		for side in [-1,1]:
			var wheel:=center+Vector2(side*9,0)
			c.draw_circle(wheel,6,rubber,false,2)
			c.draw_circle(wheel,4.8,steel,false,1)
			c.draw_circle(wheel,1,steel)
		var frame:=Color("be4633" if i==0 else "2a667e")
		for part in [[-9,0,-3,-8],[-9,0,0,0],[0,0,-4,-10],[0,0,6,-8],[9,0,5,-12],[-4,-7,6,-8]]:
			c.draw_line(center+Vector2(part[0],part[1]),center+Vector2(part[2],part[3]),frame,2)
		c.draw_rect(Rect2(center+Vector2(-7,-11),Vector2(7,3)),rubber)
		c.draw_rect(Rect2(center+Vector2(4,-13),Vector2(6,2)),rubber)
		c.draw_circle(center,1.8,Color("d9ceac"))

static func _bins(c,p:Vector2,sorted_waste:bool)->void:
	var count:=3 if sorted_waste else 1
	c._ellipse_shadow(p,16*count,5)
	for j in count:
		var x:=p.x-6+j*15-(count-1)*7.5
		var shade:=Color(["338261","3a6d9e","c29136"][j] if sorted_waste else "5c6560")
		c.draw_rect(Rect2(x-1,p.y-19,14,19),Color("353a37"))
		c.draw_rect(Rect2(x,p.y-16,12,14),shade)
		c.draw_rect(Rect2(x,p.y-17,2,14),shade.lightened(0.31))
		c.draw_rect(Rect2(x-2,p.y-20,16,4),shade.darkened(0.18))
		c.draw_rect(Rect2(x-1,p.y-20,14,1),shade.lightened(0.38))
		c.draw_rect(Rect2(x+2,p.y-19,8,2),Color("20373b"))
		if sorted_waste:
			var ink:=Color("fff3cf")
			if j==0:
				c.draw_rect(Rect2(x+4,p.y-11,4,6),ink)
				c.draw_rect(Rect2(x+5,p.y-13,2,2),ink)
			elif j==1:
				c.draw_rect(Rect2(x+3,p.y-12,6,7),ink,false,1)
				c.draw_rect(Rect2(x+3,p.y-10,6,1),ink)
			else:
				c.draw_rect(Rect2(x+3,p.y-10,6,4),ink)
				c.draw_rect(Rect2(x+3,p.y-12,6,1),ink)
		else:
			for i in 3:c.draw_rect(Rect2(x+3+i*3,p.y-12,1,8),shade.darkened(0.42))

static func _garden(c,p:Vector2,season:String,night:bool,fair:bool)->void:
	var winter:=season=="Winter"
	var flower:=Color({"Spring":"ff9cab","Summer":"fff8d5","Autumn":"ef8b2c","Winter":"fbfbff"}[season])
	c._ellipse_shadow(p,58,6)
	c.draw_rect(Rect2(p.x-25,p.y-9,50,9),Color("714331"))
	for j in range(-3,4):
		var q:=p+Vector2(j*7,0)
		c.draw_rect(Rect2(q.x-3,q.y-7,6,6),Color("ab7051" if j%2==0 else "c4885e"))
		if winter:
			c.draw_rect(Rect2(q.x-4,q.y-9,8,3),flower)
			continue
		var bloom:=q+Vector2(roundf(sin(c._clock*1.8+j*0.4)), -13-j*j%5)
		c.draw_line(q+Vector2(0,-7),bloom,Color("386637"),2)
		c.draw_rect(Rect2(q.x-3,q.y-11,7,4),Color("69a349"))
		c.draw_circle(bloom,3,flower)
		c.draw_circle(bloom,1.4,Color("fdd34e"))
	if winter or not fair:return
	var t:float=c._clock*1.9+p.x
	if not night:
		var b:=p+Vector2(20*sin(t*0.85),-24+5*sin(t*2.0))
		var span:=1.5+1.5*absf(sin(t*4.0))
		for side in [-1,1]:c.draw_circle(b+Vector2(side*span,-1),span,Color("ffe676"))
		c.draw_rect(Rect2(b.x,b.y-2,1,4),Color("79543c"))
	elif season=="Summer":
		for i in 5:
			var f:=p+Vector2(39*sin(0.44*t+i*9),-21+17*cos(t*0.53+i*2.4))
			var flicker:=smoothstep(-0.3,0.92,sin(t+i*14.1))
			c.draw_circle(f,5,Color(0.84,1.0,0.41,0.23*flicker))
			c.draw_circle(f,1.5,Color(0.96,1.0,0.53,flicker))

static func _lamp(c,p:Vector2,night:bool,insects:bool)->void:
	c._ellipse_shadow(p,13,4)
	c.draw_rect(Rect2(p.x-4,p.y-5,8,5),Color("463435"))
	c.draw_rect(Rect2(p.x-2,p.y-31,4,29),Color("394042"))
	c.draw_rect(Rect2(p.x-1,p.y-28,1,24),Color("a79279"))
	c.draw_rect(Rect2(p.x-5,p.y-40,10,12),Color("5d3e31"))
	c.draw_rect(Rect2(p.x-4,p.y-39,8,9),Color("ffed9b" if night else "d4b56c"))
	c.draw_rect(Rect2(p.x-1,p.y-39,2,9),Color("7f5332"))
	c.draw_rect(Rect2(p.x-8,p.y-41,16,2),Color("293547"))
	c.draw_rect(Rect2(p.x-5,p.y-43,10,2),Color("3a4b53"))
	c.draw_rect(Rect2(p.x-2,p.y-45,4,2),Color("293547"))
	if night:
		for j in [26,15,8]: c.draw_circle(p-Vector2(0,34),j,Color("ffdb7235"))
		c.draw_circle(p,18,Color("ffd47c22"))
		if insects:
			for j in 2:
				var t:float=c._clock*(2.7+j*0.4)+p.x+3*j
				var insect:=p+Vector2(12*sin(t),-33+7*cos(t*1.6+j))
				c.draw_circle(insect,1.1,Color("ffebb4"))
		c.draw_circle(p-Vector2(0,34),3,Color("fff4b3"))

static func _garland(c,x:int,y:int,w:int,night:bool)->void:
	for px in [x,x+w]:
		c.draw_rect(Rect2(px-2,y-52,4,52),Color("754b33"))
		c.draw_rect(Rect2(px-1,y-50,1,50),Color("dda560"))
		c.draw_rect(Rect2(px-3,y-53,6,3),Color("434551"))
	var prev:=Vector2(x,y-49)
	for j in range(1,13):
		var p:=Vector2(x+j*w/12,y-49+roundf((11.+sin(c._clock*1.8+j*0.35))*sin(j*PI/12.)))
		c.draw_line(prev,p,Color("4a3a32"),1)
		prev=p
		if j==12: continue
		var col:=Color(["e9543e","ffdf83","36a1a1","f4b168","4786b0"][j%5])
		if night: c.draw_circle(p+Vector2(0,4),7,Color("ffdf8f38"))
		c.draw_rect(Rect2(p.x-3,p.y+1,6,5),col)
		c.draw_rect(Rect2(p.x-2,p.y+6,4,2),col)
		c.draw_rect(Rect2(p.x-1,p.y+8,2,2),col)

static func _walker(c,row:Array,v:Rect2)->void:
	var a:=Vector2(row[1],row[2])
	var b:=Vector2(row[3],row[4])
	var n:int=row[0]
	var phase:float=fposmod(c._clock*row[5]/a.distance_to(b)+n*0.75,2.6)
	var going:=phase<1.3
	var t:=minf(fmod(phase,1.3),1.0)
	var p:=a.lerp(b,t) if going else b.lerp(a,t)
	if not v.has_point(p): return
	var facing:=a.direction_to(b) if going else b.direction_to(a)
	var person:={"pos":p,"frame":n,"id":"avenue"+str(n),"facing":facing,
		"opacity":smoothstep(1,23,p.distance_to(c.avatar)),
		"phase":c._clock*row[5]*0.19,"activity":"walk" if t<1.0 else "wave","walking":t<1.0}
	var origin:Vector2=c.view.position-c.PLAY.position
	Resident.draw(c,person,c._clock,c._farm.weather_name(),c._farm.season_name(),false,origin)
	c.scene_transform(-origin)

static func draw(c,d,view:Rect2)->void:
	if not BOUNDS.intersects(view): return
	var visible:=view.grow(70)
	var winter:bool=d._season=="Winter"
	var sun:=Light.sun_times(c._farm.day)
	var night:bool=d._minute>=sun.y or d._minute<sun.x
	var fair:bool=c._farm.weather_name() not in ["Snow","Rain","Storm"]
	for path in PATHS:
		d._ribbon(c,path,path[0]+4,1,Color("dbccad80"))
		d._ribbon(c,path,path[0],1,Color("e3dacc" if winter else "fbe8cb"))
	for fence in [[5502,-1196,2],[6146,-1213,4],[7047,-1183,3],[7215,-1013,2],[5887,-471,1],[6630,731,2]]:
		for i in fence[2]:
			var p:=Vector2(fence[0]+i*57,fence[1])
			if visible.has_point(p):
				Art.sprite(c,"courtyard",0,Rect2(p.x-30,p.y-25,60,25))
	for row in TREES:
		var p:=Vector2(row[0],row[1])
		if not visible.has_point(p): continue
		d._tree(c,p,row[2],row[3])
		if not winter and row[3] in [1,7]:
			Art.sprite(c,"courtyard",13,Rect2(p.x-29,p.y-13,34,18))
		else:c._object(13,p+Vector2(10,4),Vector2(14,11))
	for item in DETAILS:
		var p:=Vector2(item[2],item[3])
		if not visible.has_point(p): continue
		var tint:=Color.WHITE
		if c.avatar.y<=p.y and c.avatar.y>p.y-item[5] and absf(c.avatar.x-p.x)<item[4]*0.48:tint.a=0.45
		c._ellipse_shadow(p,item[4]*0.74,7)
		Art.sprite(c,item[0],item[1],Rect2(p.x-item[4]*0.5,p.y-item[5],item[4],item[5]),tint)
	for p in RACKS:
		if visible.has_point(p): _rack(c,p)
	for p in SORTING:
		if visible.has_point(p): _bins(c,p,true)
	for p in BINS:
		if visible.has_point(p): _bins(c,p,false)
	for p in GARDENS:
		if visible.has_point(p): _garden(c,p,d._season,night,fair)
	for item in LIGHTS:
		var p:=Vector2(item[0],item[1])
		if not visible.has_point(p):continue
		# Sequence the route from west to east over 18 game minutes, following
		# the same seasonal sunrise and sunset as the rest of the village.
		var delay:=roundi(18.0*clampf(inverse_lerp(5570.0,7246.0,p.x),0.0,1.0))
		var lit:bool=d._minute>=sun.y-9+delay or d._minute<sun.x+9-delay
		_lamp(c,p,lit,fair and not winter)
	for item in [[6144,-1047,154],[6986,-1037,113],[6031,-9,84],[6593,-70,108]]:
		if visible.intersects(Rect2(item[0],item[1]-54,item[2],55)):
			_garland(c,item[0],item[1],item[2],night)
	if d._minute>=424 and d._minute<1240:
		for row in WALKS:
			if not night or row[0]%2==0:_walker(c,row,visible)
