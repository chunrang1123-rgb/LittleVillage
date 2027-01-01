extends RefCounted
## Working landscapes visible from the farm gates. Only the northeast lot in
## westfield reflects the player's enterprise. The village terraces belong to
## the neighbours, independent of the player's southern paddy and crops.
const Terrace=preload("res://scripts/south_fields.gd")
const Ink=preload("res://scripts/minhwa_art.gd")
const Book=preload("res://scripts/farm_book.gd")
const Hands=preload("res://scripts/roadside_workers.gd")
const Cover=preload("res://scripts/roadside_glass.gd")
const PADDY:=-1
const TUNNEL:=-2
const EMPTY:=-3
const OWNER:=1
# Rectangular surveyed lots. The terrace data format is retained, with
# rise and lean set to zero on the valley floor.
const VILLAGE:=[
	[45,-179,86,86,0,0,0,0],[45,-54,86,80,0,0,11,1],[45,57,86,55,0,0,7,0],
	[180,-179,86,86,0,0,PADDY,2],[180,-54,86,57,0,0,1,0],
	[799,-158,105,110,0,0,PADDY,2],[993,-178,87,53,0,0,7,0],
	[1037,34,48,70,0,0,9,0],[1266,41,106,65,0,0,1,1],
	[1266,-96,92,69,0,0,PADDY,2],[1266,-286,144,81,0,0,0,0],
	[1652,-84,58,49,0,0,2,0],[1652,38,58,68,0,0,7,0],
	[1876,-47,83,89,0,0,PADDY,2],
	# The two rice strips share an irrigation run. Vegetable beds occupy
	# the drier side with handcart access to both ends of each tunnel.
	[49,256,255,79,0,0,PADDY,2],[372,256,206,79,0,0,PADDY,0],
	[647,256,223,79,0,0,11,1],[49,403,119,69,0,0,0,0],
	[249,403,55,69,0,0,7,1],[372,403,206,69,0,0,2,0],
	[647,403,223,69,0,0,TUNNEL,0],[49,533,215,101,0,0,2,0],
	[364,564,116,70,0,0,PADDY,0],[789,578,81,64,0,0,12,0],
	[1101,267,183,63,0,0,0,1],[1416,282,125,48,0,0,12,0],
	[1764,267,112,63,0,0,PADDY,2],[1909,267,137,63,0,0,2,1],
	[180,-377,86,130,0,0,2,0],[45,-377,86,130,0,0,12,0],
	[317,-610,166,97,0,0,PADDY,2],[470,-321,93,92,0,0,11,1],
	[557,-450,68,91,0,0,1,0],
]
const WEST:=[
	[-737,118,78,29,0,0,12,0],[-602,118,87,29,0,0,0,0],
	[-333,118,53,29,0,0,11,0],[-46,118,61,29,0,0,9,0],
	[61,-58,60,30,0,0,12,0],
	[-379,218,146,45,0,0,PADDY,2],[-602,218,89,45,0,0,1,0],
	[-47,218,62,45,0,0,7,0],[65,328,99,28,0,0,0,0],
	[239,328,56,28,0,0,12,0],[359,519,77,47,0,0,PADDY,0],
	[-722,487,112,71,0,0,7,0],[5,414,61,54,0,0,2,0],
]
const PLAIN:=[PADDY,7,1]

static func draw(c,view:Rect2)->void:
	var village:bool=c.id=="village"
	if village and (view.position.x>2100 or view.position.y>720 or view.end.y< -710):return
	var season:int=c._farm._season_index()
	_ditches(c,view,village,season==3)
	for plot:Array in (VILLAGE if village else WEST):
		if not view.intersects(bounds(plot)):continue
		_parcel(c,plot,season)

static func bounds(plot:Array)->Rect2:
	return Rect2(plot[0]-12,plot[1]-60,plot[2]+24,plot[3]+82)

# Rendering stays inside the already solid rows and leaves the crossroad free.
static func field(c,b:Rect2,index:int)->void:
	if not c.view.grow(74).intersects(b):return
	var s:int=c._farm._season_index()
	if c.id=="westfield" and index==OWNER:
		_enterprise(c,b,s)
		return
	var crop:int=PLAIN[index] if c.id=="plain" else [PADDY,EMPTY,1,7][index]
	var plot:=[roundi(b.position.x+9),roundi(b.position.y+6),roundi(b.size.x-18),roundi(b.size.y-14),0,0,crop,1 if index!=3 else 0]
	_parcel(c,plot,s)
	if c.id=="plain" and index==2:
		var s2:=b.position+Vector2(b.size.x*0.82,b.size.y*0.58)
		Hands.farm(c,s2,false,s,1)
		Terrace.scare(c,Vector2(b.position.x+41,b.position.y+8))

static func _parcel(c,plot:Array,s:int)->void:
	var frame:int=plot[6]
	if frame==PADDY:
		_rice(c,plot,s)
		return
	if frame==TUNNEL:
		Cover.vinyl(c,Rect2(plot[0],plot[1],plot[2],plot[3]),[12,9,11,EMPTY][s],s)
		return
	var crop:int=frame
	if s==0:crop=12 if frame==7 else 14 if c._farm.season_day()<10 else 0
	if s==1 and frame==7:crop=10
	if s==2:
		crop=7 if frame in [0,12] else 6 if frame==1 else frame
	if s==3:crop=EMPTY
	_rows(c,plot,crop,s)
	if plot[7]:
		Hands.farm(c,spot(plot,.38,.64),false,s,-1 if plot[0]%2 else 1)
		if s==2:Ink.sprite(c,"bapsang",3,Rect2(spot(plot,.73,.87)-Vector2(13,18),Vector2(26,20)))

static func spot(plot:Array,u:float,v:float)->Vector2:
	return Vector2(plot[0]+plot[2]*u,plot[1]+plot[3]*v).round()

# Shallow channels run alongside the farm lane. Bridge slabs at the
# intersections let pedestrians, carts and farm machinery cross the water.
static func _ditches(c,view:Rect2,village:bool,snow:bool)->void:
	var canals:=[[34,351,878,[94,338,509,612,789]]] if village else [
		[61,150,564,[153,320,460]],[-624,275,-214,[-565,-413,-323]]]
	for line in canals:
		var x:int=line[0]
		var y:int=line[1]
		var span:int=line[2]-x
		if not view.intersects(Rect2(x,y-4,span,18)):continue
		c._r(Rect2(x,y,span,12),"#656451")
		c._r(Rect2(x+1,y+1,span-2,10),"#bdb692")
		c._r(Rect2(x+2,y+2,span-4,8),"#819192" if snow else "#35595b")
		c._r(Rect2(x+2,y+4,span-4,5),"#d7eae7" if snow else "#649796")
		for j in int(span/24)-1:
			var offset:=posmod(j*7,11) if snow else int(fposmod(j*13+c._clock*12,15))
			c._r(Rect2(x+4+24*j+offset,y+5+j%3,4+j%6,1),"#b3ded5")
		for n in line[3]:
			c._r(Rect2(n-15,y-3,30,18),"#574c38")
			c._r(Rect2(n-14,y-3,28,16),"#e1e9de" if snow else "#d2bd96")
			for u in [-13,0,13]:c._r(Rect2(n+u,y-3,1,16),"#93846d")
			for edge in [-16,14]:
				c._r(Rect2(n+edge,y-6,3,20),"#534330")
				c._r(Rect2(n+edge,y-6,2,19),"#ad895a")
				for end in [-6,10]:
					c._r(Rect2(n+edge-1,y+end,5,4),"#715438")
					c._r(Rect2(n+edge-1,y+end,5,2),"#f5d892")

static func phase(s:int,day:int)->int:
	if s==0:return Terrace.CLAY if day<9 else Terrace.DEEP if day<17 else Terrace.PLANT
	if s==1:return Terrace.PLANT if day<11 else Terrace.GREEN if day<26 else Terrace.GOLD
	if s==2:return Terrace.GOLD if day<19 else Terrace.CUT
	return Terrace.ICE

static func _rice(c,p:Array,s:int)->void:
	var kind:=phase(s,c._farm.season_day())
	# Flat plots have square corners and a low compacted bank, unlike
	# the stone-faced hillside terraces further south.
	var basin:=Rect2(p[0],p[1],p[2],p[3])
	c.draw_rect(basin.grow(8),Color("8e969c") if s==3 else Color("685432"))
	c.draw_rect(basin.grow(6),Color("f5faf5") if s==3 else Color("b5b162"))
	c.draw_rect(basin.grow(2),Color("8b9d9f") if s==3 else Color("715c3b"))
	c.draw_texture_rect_region(Terrace.texture(c,kind),basin,Rect2(Vector2.ZERO,basin.size))
	c.draw_rect(Rect2(p[0]-5,p[1]-6,p[2]+10,2),Color("f8f5d8") if s==3 else Color("e3d395"))
	for j in range(0,p[2]-4,13):
		c._r(Rect2(p[0]+j,p[1]+p[3]+5,4+j%6,2),"#687c45" if s!=3 else "#c4d9d8")
	var wet:=kind in [Terrace.DEEP,Terrace.PLANT]
	if wet:
		var t:float=c._clock
		var sun:float=clampf((c._farm.minute_of_day-360)/840.0,0,1)
		var sky:=Color("fff9da") if sun>.2 and sun<.76 else Color("ffc981")
		var overcast:bool=c._farm.weather_name()=="Rain"
		if overcast:sky=Color("e5efff")
		# Broken reflected light moves across the paddy with the sun.
		for i in 21:
			var u:=.23+sun*.45+sin(i*5.4+t*.6)*.08
			var at:=spot(p,u,.15+.70*i/20)
			var w:=2+int((1+sin(t*1.72+i*2))*(4+4*sin(i*.16)))
			var alpha:=.13+.13*(1+sin(t*2+i))
			c.draw_rect(Rect2(at,Vector2(w,1)),Color(sky,alpha))
			if i%4==0:c.draw_rect(Rect2(at+Vector2(2,1),Vector2(w*.42,2)),Color(sky,alpha*.5))
		if p[2]>210 and not overcast:
			for j in 2:
				var duck:=spot(p,.66+.1*sin(t*.37)+j*.09,.26+j*.085)
				c._r(Rect2(duck.x-9,duck.y,21,2),"#d3f1df94")
				Ink.sprite(c,"animals",4,Rect2(duck-Vector2(9,14),Vector2(19,16)),Color.WHITE,true,cos(t*.37)<0)
	elif kind==Terrace.CUT:
		for i in 3:Terrace.bale(c,spot(p,.25+i*.22,.64),s)
	if p[7]:Hands.farm(c,spot(p,.69 if c.id=="westfield" else .38,.69),wet,s,1)
	# A sluice in the low bank links the flooded terraces to their ditches.
	if p[2]>170 and p[1]==256:
		var gate:=spot(p,.80,1)
		c._r(Rect2(gate.x-8,gate.y,17,11),"#40332b")
		for x in [-9,6]:
			c._r(Rect2(gate.x+x,gate.y-7,4,18),"#7b5338")
			c._r(Rect2(gate.x+x,gate.y-8,3,3),"#dfc187")
		for i in 3:c._r(Rect2(gate.x-9,gate.y-5+i*3,19,2),"#b9894e")
		if wet:
			c._r(Rect2(gate.x-4,gate.y+4,9,10),"#7cb6b5")
			for j in 5:
				c._r(Rect2(gate.x-4+j*2,gate.y+6+fposmod(c._clock*16+j*3,6),1,3),"#e8fcf4")

static func _rows(c,p:Array,crop:int,s:int)->void:
	var snow:=s==3
	var pitch:=15 if crop in [0,9,10,11] else 18
	var nr:=maxi(1,roundi(float(p[3])/pitch))
	var nc:=maxi(2,floori(float(p[2])/17))
	var bed:=Rect2(p[0],p[1],p[2],p[3])
	c.draw_rect(bed.grow(6),Color("7c898d") if snow else Color("614329"))
	c.draw_rect(bed.grow(4),Color("eaf1ed") if snow else Color("b59b4f"))
	c.draw_texture_rect_region(Terrace.texture(c,Terrace.ICE if snow else Terrace.CLAY),bed,Rect2(Vector2(24,24),bed.size))
	for j in nr:
		var v:=(0.52+j)/nr
		var row:=PackedVector2Array([spot(p,.03,v),spot(p,.97,v)])
		var mulch:=crop in [9,10,11]
		c.draw_polyline(row,Color("828b91a0") if snow else Color("623324bc"),12)
		c.draw_polyline(row,Color("d8e4ec") if snow else Color("403d40") if mulch else Color("a76540"),9)
		c.draw_polyline(row,Color("fafbfc") if snow else Color("85817c") if mulch else Color("d6985b"),2)
		if snow or crop<0:continue
		if mulch:
			c.draw_line(row[0]-Vector2(0,12),row[-1]-Vector2(0,12),Color("d5cda2"),1.0)
		for k in nc:
			var at:=spot(p,(k+.49)/nc,v)
			var high:=14+posmod(k*11+j*7,5) if crop not in [14,15] else 11
			if mulch and k%3==0:c._r(Rect2(at.x-4,at.y-17,2,17),"#947e51")
			if crop==1 or crop==11:high+=4
			Ink.sprite(c,"crops",crop,Rect2(at-Vector2(9,high-3),Vector2(18,high)),Color.WHITE,true,(k+j)%3==0)
			if crop==11 and k%2==0:
				c._r(Rect2(at.x+2,at.y-6,2,5),"#de4422")
				c._r(Rect2(at.x+3,at.y-6,1,3),"#ff8c4b")

static func crop_frame(f)->int:
	var e=f.enterprise
	if e.crop=="":return EMPTY
	if not e.ready(f):return 14 if f.day<=e.start+1 else 15
	var frame:int=Book.CROP_ART.find(e.crop)
	return frame if frame>=0 else 8

static func _enterprise(c,b:Rect2,s:int)->void:
	var e=c._farm.enterprise
	var tier:int=e.tier
	var crop:=crop_frame(c._farm)
	if tier==0:
		# Unclaimed ground, still worked by neighbours.
		var strip:=[391,77,162,56,0,0,0,1]
		_parcel(c,strip,s)
	elif tier==1:
		_rows(c,[391,77,162,56,0,0,0,0],crop,s)
		Cover.hose(c,b.position+Vector2(12,51),false)
	elif tier==2:
		Cover.vinyl(c,b.grow(-4),crop,s)
	else:
		Cover.glass(c,b.grow(-3),crop,tier)
	Cover.nameplate(c,b,e)

# Only scatter generated when a background cell first appears uses this.
# Named gathering patches and their persistent IDs stay independent.
static func cultivated(id:String,p:Vector2)->bool:
	if id=="village" and (p.x>2100 or p.y>720 or p.y< -710):return false
	for plot:Array in (VILLAGE if id=="village" else WEST):
		var footprint:=Rect2(plot[0],plot[1],plot[2],plot[3])
		if footprint.grow(24).has_point(p):return true
	return false
