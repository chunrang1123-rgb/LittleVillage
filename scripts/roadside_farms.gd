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
# x, y, frontage, depth, slope, offset of the near edge, crop index, worker.
# Small gaps between parcels are paths for pedestrians, carts and irrigation.
const VILLAGE:=[
	[44,-158,80,94,-8,5,0,0],[43,-39,82,82,3,-4,11,1],[44,63,88,55,-6,3,7,0],
	[177,-199,117,90,-13,7,PADDY,2],[181,-84,88,73,1,4,1,0],
	[794,-119,172,85,11,-3,PADDY,2],
	[992,-178,103,56,-6,1,7,0],[1015,13,55,88,0,-9,9,0],
	[1238,29,144,76,-8,6,1,1],[1285,-111,192,100,-7,-31,PADDY,2],
	[1347,-239,246,80,16,8,0,0],[1519,-90,107,70,-15,3,2,0],
	[1650,3,68,85,7,0,7,0],[1850,-125,117,107,-13,-6,PADDY,2],
	[52,257,259,90,-10,-11,PADDY,2],[346,247,221,60,8,-11,PADDY,0],
	[651,254,222,104,-4,-10,11,1],[40,369,115,67,-2,4,0,0],
	[218,367,193,92,-18,-5,7,1],[443,332,101,109,12,6,2,0],
	[593,379,155,67,-9,7,TUNNEL,0],[41,486,219,108,-10,8,2,0],
	[314,571,170,78,-18,-18,PADDY,0],[779,551,108,86,4,-14,12,0],
	[1101,263,169,81,-15,5,0,1],[1300,268,172,54,12,-3,7,0],
	[1606,247,156,71,-6,-6,PADDY,2],[1820,248,168,89,3,9,2,1],
	[199,-366,107,91,-9,-13,2,0],[44,-383,80,118,5,7,12,0],
	[324,-604,164,95,-20,-5,PADDY,2],[452,-315,120,99,-18,11,11,1],
	[529,-452,87,87,-7,-25,1,0],
]
const WEST:=[
	[-722,112,64,29,-8,0,12,0],[-596,114,101,38,-5,9,0,0],
	[-358,125,78,32,-1,2,11,0],[-45,115,72,32,-5,8,9,0],
	[377,16,128,22,-3,9,0,0],
	[-392,217,147,53,3,-11,PADDY,2],[-617,230,115,39,-9,-3,1,0],
	[-159,210,118,34,-7,5,7,0],[63,363,106,22,1,-8,0,0],
	[230,310,49,43,-9,-6,12,0],[355,503,99,57,4,6,PADDY,0],
	[-699,478,94,63,4,4,7,0],[18,413,79,59,-6,8,2,0],
]
const PLAIN:=[PADDY,7,1]

static func draw(c,view:Rect2)->void:
	var village:bool=c.id=="village"
	if village and (view.position.x>2100 or view.position.y>720 or view.end.y< -710):return
	var season:int=c._farm._season_index()
	for plot:Array in (VILLAGE if village else WEST):
		if not view.intersects(bounds(plot)):continue
		_parcel(c,plot,season)

static func bounds(plot:Array)->Rect2:
	return Rect2(plot[0]+mini(plot[5],0)-12,plot[1]+mini(plot[4],0)-60,
		plot[2]+absi(plot[5])+24,plot[3]+absi(plot[4])+82)

# Rendering stays inside the already solid rows and leaves the crossroad free.
static func field(c,b:Rect2,index:int)->void:
	if not c.view.grow(74).intersects(b):return
	var s:int=c._farm._season_index()
	if c.id=="westfield" and index==OWNER:
		_enterprise(c,b,s)
		return
	var crop:int=PLAIN[index] if c.id=="plain" else [PADDY,EMPTY,1,7][index]
	var lean:int=[6,-5,-6,5][index]
	var plot:=[roundi(b.position.x+9),roundi(b.position.y+6),roundi(b.size.x-18),roundi(b.size.y-14),-2 if index%2 else 2,lean,crop,1 if index!=3 else 0]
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
	var wave:=sin(PI*u)*(sin(TAU*u+plot[0])*4.0+sin(3*PI*u+plot[1])*2.0)
	return Vector2(plot[0]+plot[2]*u+plot[5]*v,plot[1]+plot[3]*v+plot[4]*u+wave).round()

static func phase(s:int,day:int)->int:
	if s==0:return Terrace.CLAY if day<9 else Terrace.DEEP if day<17 else Terrace.PLANT
	if s==1:return Terrace.PLANT if day<11 else Terrace.GREEN if day<26 else Terrace.GOLD
	if s==2:return Terrace.GOLD if day<19 else Terrace.CUT
	return Terrace.ICE

static func _rice(c,p:Array,s:int)->void:
	var kind:=phase(s,c._farm.season_day())
	Terrace.terrace(c,p,kind,s)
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
	if p[2]>170:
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
	var outline:=PackedVector2Array()
	var n:=maxi(4,roundi(float(p[2])/24))
	for j in n+1:outline.append(spot(p,float(j)/n,0))
	for j in range(n,-1,-1):outline.append(spot(p,float(j)/n,1))
	var uv:=PackedVector2Array()
	for at in outline:uv.append((at-Vector2(p[0]-24,p[1]-24))/Vector2(640,288))
	var brim:=outline.duplicate()
	brim.append(brim[0])
	c.draw_polyline(brim,Color("7c898d") if snow else Color("614329"),12)
	c.draw_polyline(brim,Color("eaf1ed") if snow else Color("b59b4f"),9)
	c.draw_polygon(outline,PackedColorArray([Color.WHITE]),uv,Terrace.texture(c,Terrace.ICE if snow else Terrace.CLAY))
	for j in nr:
		var v:=(0.52+j)/nr
		var row:=PackedVector2Array()
		for k in n+1:row.append(spot(p,.03+.94*float(k)/n,v))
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
		var strip:=[389,77,155,55,2,7,0,1]
		_parcel(c,strip,s)
	elif tier==1:
		_rows(c,[388,78,165,54,-3,1,0,0],crop,s)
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
		var footprint:=Rect2(plot[0]+mini(plot[5],0),plot[1]+mini(plot[4],0),
			plot[2]+absi(plot[5]),plot[3]+absi(plot[4]))
		if footprint.grow(24).has_point(p):return true
	return false
