extends RefCounted
## Permanent harvest stops have named map-local indices. The much smaller
## flower drifts, sedges and willow scrub surrounding them are habitat only.
const Art=preload("res://scripts/wildgrass_art.gd")
const CLOVER=0
const FOX=1
const SILVER=2
const REED=3
const CATTAIL=4
const HERB=5
const SHRUB=6
const WILLOW=7
const TITLES:=["붉은토끼풀","강아지풀","억새","갈대"]
const REGROW:=[3,3,5,4]
const MAX_DAILY:=4
const REACH:=35.0
const STANDS:={
	"village":[[226,47,0],[625,297,1],[1199,-517,0],[1624,39,0],[2061,289,1],
		[2951,772,0],[5089,382,1],[4377,987,0],[2496,1144,0],
		[3813,52,3],[3916,826,3],[3807,-1161,3],[3937,-1722,3],[3804,1678,3],
		[8081,-948,2],[8173,905,2],[1998,-1193,2],[483,-1178,2],[5729,-85,1],[7537,456,0]],
	"westfield":[[69,109,0],[206,319,0],[-73,133,1],[-478,239,0],[-324,7,1],[-695,268,2],[478,518,0],[590,311,1]],
	"plain":[[68,202,2],[226,208,0],[445,205,1],[572,213,2]],
	"meadow":[[62,161,0],[215,101,0],[266,171,3],[394,190,3],[552,218,3],[177,264,1],[349,281,0]],
	"backmountain":[[195,196,0],[398,376,2],[573,359,1],[852,157,3],[1012,449,2],[1291,292,2]],
	"range":[[238,195,0],[424,332,2],[666,473,2],[1083,346,2],[1273,541,1],[1480,479,3],[1700,601,2]]
}
var dates:={}
var _foliage:={}
var _fx_clock:=-2.0
var _fx_site:=""
var _fx_point:=Vector2.ZERO
var _artist:=Art.new()

func snapshot()->Dictionary:
	return dates.duplicate()

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or day<1 or d.size()>64:return false
	var count:={}
	var loaded:={}
	for area in STANDS:
		for i in STANDS[area].size():
			var key:String=area+"/"+str(i)
			if not d.has(key):continue
			var n:Variant=d[key]
			if not (n is int or n is float) or not is_finite(n) or n!=floorf(n) or n<1 or n>day:return false
			var harvest:=int(n)
			if (harvest-1)%112>=84:return false
			count[harvest]=count.get(harvest,0)+1
			if count[harvest]>MAX_DAILY:return false
			loaded[key]=harvest
	if loaded.size()!=d.size():return false
	dates=loaded
	_fx_site=""
	return true

func nearest(c)->int:
	var near:=-1
	var best:=REACH*REACH
	var local:Array=STANDS.get(c.id,[])
	for i in local.size():
		var row:Array=local[i]
		var distance:float=c.avatar.distance_squared_to(Vector2(row[0],row[1]))
		if distance<best:
			best=distance
			near=i
	return near

func left(c,i:int)->int:
	var then:int=dates.get(c.id+"/"+str(i),0)
	if then==0:return 0
	return maxi(0,REGROW[STANDS[c.id][i][2]]+then-c._farm.day)

func reason(c,i:int)->String:
	if i<0:return "꽃이 반짝이는 풀밭에 다가가세요."
	if c._farm._season_index()==3:return "겨울엔 마른 줄기가 작은 동물들의 보금자리가 돼요."
	var wait:=left(c,i)
	if wait>0:return "밑동을 남겼어요. %d일 더 자라야 해요."%wait
	if dates.values().count(c._farm.day)>=MAX_DAILY:return "오늘은 네 곳을 베었어요. 내일 또 와요."
	return ""

func prompt(c)->String:
	var i:=nearest(c)
	if i<0:return ""
	var note:=reason(c,i)
	if note!="":return note
	var kind:int=STANDS[c.id][i][2]
	var result:="사료 1개" if kind==CLOVER else "퇴비 1개"
	var suffix:="   ·   F5 낚시" if kind==REED and c.bank()!="" else ""
	return "Y  %s 낫질   ·   %s   ·   %d일 뒤 다시 자라요%s"%[TITLES[kind],result,REGROW[kind],suffix]

func cut(c)->String:
	var i:=nearest(c)
	var note:=reason(c,i)
	if note!="":return note
	var f=c._farm
	if self!=f.wildgrass or c.suspended or not c.visible:return ""
	var cost:int=f.life.cost("farm",3,f.progress)
	if not f.vitals.can_spend(cost):return "풀을 벨 기력이 부족해요."
	var row:Array=STANDS[c.id][i]
	var kind:int=row[2]
	var clover:=kind==CLOVER
	if not f.add_item("feed" if clover else "compost",1):return "먼저 가방에 자리를 비워 주세요."
	dates[c.id+"/"+str(i)]=f.day
	f.vitals.spend(cost)
	f.train_class("ranch" if clover else "farm",1)
	f.life.record("farm")
	_fx_clock=c._clock
	_fx_site=c.id
	_fx_point=Vector2(row[0],row[1])
	c.queue_redraw()
	return "%s 한 줌    ·    %s +1    ·    기력 -%d    ·    %d일 뒤 새순"%[TITLES[kind],"사료" if clover else "퇴비",cost,REGROW[kind]]

func clear_for_planting(c,p:Vector2)->bool:
	if c.blocked(p):return false
	if c.id in ["range","backmountain"]:
		var trail=c.District.Trail
		var forest:bool=c.id=="backmountain"
		if trail.Lake.inside(p-(trail.POND if forest else trail.BASIN),forest,42.):return false
		if not forest and trail.CLIFF.grow(27).has_point(p):return false
	if c.id=="village":
		if Rect2(1361,805,68,64).has_point(p) or Rect2(1379,-512,233,140).has_point(p):return false
		if c.streets.margin(p)<20 or c.Precinct.on_walk(p) or c.Precinct.contains(p) or c.Precinct.contains(p+Vector2(0,18)):return false
		if c.District.Park.PARK.grow(10).has_point(p):return false
		if absf(p.x-c.District.river(p.y))<64:return false
	var roads:Array
	match c.id:
		"village":roads=c.District.TOWN_ROADS+c.Alley.PATHS
		"westfield":roads=c.District.FIELD_ROADS
		"backmountain","range":roads=c.District.Trail.ROUTES[c.id]
	for line in roads:
		for n in range(1,line.size()-2,2):
			var a:=Vector2(line[n],line[n+1])
			var b:=Vector2(line[n+2],line[n+3])
			var margin:float=line[0]*.5+17.0
			if Rect2(a,Vector2.ZERO).expand(b).grow(margin).has_point(p) and p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<margin:return false
	for row in STANDS[c.id]:
		if Vector2(row[0],row[1]).distance_squared_to(p)<1600:return false
	return true

func _cell(c,tile:Vector2i)->Array:
	var n:=posmod(tile.x*1931+tile.y*7013+tile.x*tile.y*71,15971)
	var p:=Vector2(tile.x*119+21+(n*29)%75,tile.y*81+16+(n*59)%47)
	if c.id=="village" and p.y>1870:return []
	if c.id in ["village","westfield"] and c.District.Roadside.cultivated(c.id,p):return []
	if not clear_for_planting(c,p):return []
	var kind:int=[FOX,HERB,SHRUB,HERB,SILVER,CLOVER,FOX,HERB,SHRUB][n%9]
	if c.id in ["backmountain","range"] and n%3==0:kind=SILVER
	return [p,kind,n]

func _river(c,v:Rect2)->void:
	if c.id not in ["village","backmountain","range"]:return
	var town:bool=c.id=="village"
	var forest:bool=c.id=="backmountain"
	var mid:float=3859 if town else 828 if forest else 1518
	if mid<v.position.x-95 or mid>v.end.x+95:return
	var bounds:Rect2=c.District.limits(c.id)
	for i in range(floori(v.position.y/36),ceili(v.end.y/36)):
		var y:=i*36+posmod(i*19,17)
		var x:float=c.District.river(y) if town else c.District.Trail._stream(y,forest)
		if town:
			if c.District.bridge(y) or c.District.bridge(y-14) or c.District.bridge(y+12):continue
		elif c.District.Trail._bridge(y,forest):continue
		# The pools have their own vegetation. Never place the old straight
		# bank strips across open water, the plunge pool or a sheer cliff.
		elif y>=(595 if forest else 735):continue
		elif (y>=255 and y<=406 if forest else y>=364 and y<=610):continue
		for side in [-1,1]:
			var n:=posmod(i*39+side*146,565)
			if n%6==0:continue
			var pos:=Vector2(x+side*((42 if town else 25)+n%8),y+n%5)
			if not bounds.has_point(pos):continue
			if town and (c.Precinct.contains(pos) or c.streets.margin(pos)<16):continue
			var kind:int=WILLOW if n%8==0 else CATTAIL if n%3==0 else REED
			_artist.group(pos,kind,n,1.0,false)

func draw(c,view:Rect2)->void:
	if not STANDS.has(c.id):return
	_artist.begin(c)
	var visible:=view.grow(65)
	if not _foliage.has(c.id):_foliage[c.id]={}
	var cache:Dictionary=_foliage[c.id]
	if c.id not in ["meadow","plain"]:
		for x in range(floori(visible.position.x/119),ceili(visible.end.x/119)):
			for y in range(floori(visible.position.y/81),ceili(visible.end.y/81)):
				var key:=Vector2i(x,y)
				if not cache.has(key):cache[key]=_cell(c,key)
				var d:Array=cache[key]
				if d.is_empty():continue
				if c.id=="village" and d[1]==SHRUB:
					c.District.Garden.flowers(c,d[0],[0,1,2,4,5,7][d[2]%6],c._farm._season_index())
				else:_artist.group(d[0],d[1],d[2],1,false)
	else:
		var detail:Array=[[83,222,WILLOW],[108,175,CATTAIL],[148,182,CATTAIL],[198,171,HERB],[229,174,REED],[319,199,REED],[359,197,CATTAIL],[436,194,WILLOW],[474,224,REED],[522,204,HERB],[579,226,CATTAIL],[168,109,SHRUB],[407,108,HERB],[262,267,SHRUB],[123,251,HERB],[52,283,FOX],[51,119,HERB],[465,170,SHRUB]] if c.id=="meadow" else [[124,205,HERB],[163,202,FOX],[264,205,HERB],[363,208,SILVER],[514,210,FOX],[61,264,HERB],[559,264,SHRUB],[572,164,HERB]]
		for i in detail.size():
			var row:Array=detail[i]
			_artist.group(Vector2(row[0],row[1]),row[2],i*387,1,false)
	_river(c,visible)
	var selected:=nearest(c)
	for i in STANDS[c.id].size():
		var row:Array=STANDS[c.id][i]
		var p:=Vector2(row[0],row[1])
		if not visible.has_point(p):continue
		var growth:float=1.0-float(left(c,i))/REGROW[row[2]]
		_artist.group(p,row[2],i*813,growth,true)
		if growth>=1 and c._farm._season_index()!=3:_artist.spark(p,i,selected==i)
	if _fx_site==c.id and c._clock>=_fx_clock and c._clock-_fx_clock<.83:
		_artist.sickle(_fx_point,c._clock-_fx_clock)
	_artist.finish()
