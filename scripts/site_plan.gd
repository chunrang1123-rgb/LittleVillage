extends RefCounted
## Stable asset IDs keep the farmer's harvest dates, upgrades, household,
## animals and crop care independent of changes to their physical position.
const YARD:=Rect2(-147,-47,734,393)
const EAST:=Rect2(656,-132,780,501)
const SOUTH:=Rect2(-237,423,1673,193)
const BASE:={
	"home":Vector2(372,165),"well":Vector2(230,247),"compost":Vector2(-92,25),
	"porch":Vector2(510,136),"log":Vector2(-82,167),"shed":Vector2(531,201),
	"jars":Vector2(40,52),"bench":Vector2(291,216),
	"feed":Vector2(752,500),"shiitake":Vector2(572,495),
	"cow":Vector2(866,564),"coop":Vector2(1020,292),"grazing":Vector2(1260,292),
	"rabbit":Vector2(1057,491),"pig":Vector2(1287,491),
	"forest0":Vector2(425,466),"forest1":Vector2(510,466),
	"plot0":Vector2(458,247),"plot1":Vector2(506,247),
	"plot2":Vector2(458,295),"plot3":Vector2(506,295)}
const NAMES:={
	"home":"살림집","well":"우물과 수조","compost":"퇴비통","log":"장작더미","porch":"식량 저장고",
	"shed":"빨랫대","bench":"찻마루","jars":"장독대","feed":"사료 작업대","shiitake":"표고 재배대",
	"cow":"우사","coop":"닭장","grazing":"방목 축사","rabbit":"토끼 축사","pig":"돼지 축사",
	"forest0":"임업 터 1","forest1":"임업 터 2"}
const COURT:=Vector2(-85,286)
const RANCH:=["cow","coop","grazing","rabbit","pig"]
const YARD_ONLY:=["home","well","compost","log","porch","shed","bench","jars"]
const PLACE:={
	"home":Rect2(-111,-125,222,140),"well":Rect2(-46,-30,73,43),"compost":Rect2(-26,-24,52,38),
	"porch":Rect2(-24,-24,73,36),"log":Rect2(-30,-22,60,30),"shed":Rect2(-33,-24,66,34),
	"jars":Rect2(-78,-47,156,81),"bench":Rect2(-35,-29,70,40),
	"feed":Rect2(-22,-26,44,38),"shiitake":Rect2(-30,-27,60,40),"cow":Rect2(-78,-138,144,173),
	"pen":Rect2(-98,-85,196,158),"chicks":Rect2(-42,-56,84,81),
	"forest":Rect2(-24,-30,48,48),"plot":Rect2(-21,-21,42,42),"tree":Rect2(-22,-33,44,52)}
var placed:={}

func _yard_coop(f)->bool:
	return f.frontier and not f.buildings.legacy and int(f._housing.levels.get("coop",0))<2

static func _index(id:String,prefix:String,limit:int)->int:
	if not id.begins_with(prefix):return -1
	var suffix:=id.substr(prefix.length())
	if suffix.length()>2 or not suffix.is_valid_int():return -1
	var i:=int(suffix)
	return i if i>=0 and i<limit and str(i)==suffix else -1

func ids(f)->Array:
	var result:Array=[]
	if not f.frontier:return result
	result.assign(["home","well","compost","porch","log","shed"])
	if f.garden.levels[2]>0:result.append("bench")
	if f.garden.levels[1]>=2:result.append("jars")
	for key in RANCH:
		if f._housing.levels.get(key,0)>0:result.append(key)
	result.append("feed")
	if f.mushroom_day>0 or placed.has("shiitake"):result.append("shiitake")
	result.append_array(["forest0","forest1"])
	for i in 4+f.fields.beds.size():result.append("plot"+str(i))
	for i in f.fields.trees.size():result.append("tree"+str(i))
	return result

func label(id:String)->String:
	if NAMES.has(id):return NAMES[id]
	var i:=_index(id,"plot",12)
	if i>=0:return "텃밭 "+str(i+1)
	i=_index(id,"tree",10)
	return "과수 "+str(i+1) if i>=0 else ""

func default_at(f,id:String)->Vector2:
	if id=="coop" and _yard_coop(f):return COURT
	if BASE.has(id):return BASE[id]
	var i:=_index(id,"plot",12)
	if i>=4 and i-4<f.fields.beds.size():return f.fields.beds[i-4]
	i=_index(id,"tree",10)
	if i>=0 and i<f.fields.trees.size():return f.fields.trees[i].at
	return Vector2.INF

func at(f,id:String)->Vector2:
	if placed.has(id):return placed[id]
	return default_at(f,id)

func rect(f,id:String,p:Vector2)->Rect2:
	var kind:=id
	if id=="coop" and _yard_coop(f):kind="chicks"
	elif id in RANCH and id!="cow":kind="pen"
	elif id.begins_with("plot"):kind="plot"
	elif id.begins_with("forest"):kind="forest"
	elif id.begins_with("tree"):kind="tree"
	if not PLACE.has(kind):return Rect2()
	var shape:Rect2=PLACE[kind]
	shape.position+=p
	return shape

func clear(id:String)->void:
	placed.erase(id)

func snapshot()->Dictionary:
	var out:={}
	for k in placed:
		out[k]=[int(placed[k].x),int(placed[k].y)]
	return out

func restore(data:Variant)->bool:
	if not data is Dictionary or data.size()>39:return false
	var candidate:={}
	for k in data:
		if not k is String or k.length()>12 or label(k)=="":return false
		var xy=data[k]
		if not xy is Array or xy.size()!=2:return false
		for value in xy:
			if not (value is int or value is float) or not is_finite(value) or floorf(value)!=value:return false
		if xy[0]<-237 or xy[0]>1436 or xy[1]<-132 or xy[1]>616:return false
		var p:=Vector2(xy[0],xy[1])
		if candidate.values().has(p):return false
		candidate[k]=p
	placed=candidate
	return true

func valid(f)->bool:
	for key in placed:
		if placed[key]==default_at(f,key) or check(f,key,placed[key])!="":return false
	return true

func move(f,id:String,p:Vector2)->String:
	var problem:=check(f,id,p)
	if problem!="":return problem
	if p==default_at(f,id):clear(id)
	else:placed[id]=p
	return ""

func _sites(f,skip:String)->Dictionary:
	var result:={}
	for id in BASE:
		if id!=skip:result[id]=rect(f,id,at(f,id))
	for i in f.fields.beds.size():
		var id:="plot"+str(4+i)
		if id!=skip:result[id]=rect(f,id,at(f,id))
	for i in f.fields.trees.size():
		var id:="tree"+str(i)
		if id!=skip:result[id]=rect(f,id,at(f,id))
	if _yard_coop(f):
		var pen:Rect2=PLACE.pen
		pen.position+=BASE.coop
		result["east"]=pen
	return result

func check(f,id:String,p:Vector2)->String:
	if id not in ids(f):return "먼저 시설을 마련해 주세요."
	if not p.is_finite() or p!=p.round():return "지도 안의 자리를 고르세요."
	return _reason(f,id,p,_sites(f,id))

func _reason(f,id:String,p:Vector2,sites:Dictionary)->String:
	var footprint:=rect(f,id,p)
	if "yard" in f and f.yard.overlaps(footprint):return "먼저 그 자리의 포장이나 설치물을 거둬 주세요."
	var original:=p==default_at(f,id)
	if not original:
		var yard:=YARD.encloses(footprint)
		var outside:=EAST.encloses(footprint) or SOUTH.encloses(footprint)
		if id in YARD_ONLY or (id=="coop" and _yard_coop(f)):
			if not yard:return "울타리 안쪽에 놓아 주세요."
		elif id in RANCH or id in ["feed","shiitake","forest0","forest1"]:
			if not outside:return "길 건너 남쪽이나 동쪽 터를 골라 주세요."
		elif not yard and not outside:return "울타리와 도로에서 조금 띄워 주세요."
		var reason:=_reserved(f,footprint)
		if reason!="":return reason
	for other in sites:
		if original and not placed.has(other):
			# The original fixtures are already fitted together. A new F3
			# crop on a vacated site still has priority over a reset.
			if BASE.has(id)==BASE.has(other) or not footprint.intersects(sites[other]):continue
		if _overlap(id,footprint,other,sites[other]):
			if other=="east":return "닭장 확장에 필요한 자리예요."
			return "%s 자리와 겹쳐요."%label(other)
	return ""

static func _overlap(a:String,ra:Rect2,b:String,rb:Rect2)->bool:
	var gap:=4
	if a.begins_with("plot") and b.begins_with("plot"):gap=2
	elif a in RANCH or b in RANCH or a=="east" or b=="east":gap=10
	elif a in ["home","log","porch","well"] or b in ["home","log","porch","well"]:gap=9
	return ra.grow(gap).intersects(rb)

static func _reserved(f,shape:Rect2)->String:
	if shape.intersects(Rect2(339,218,65,147)):return "대문으로 가는 길을 비워 주세요."
	for r in [Rect2(319,224,115,34),Rect2(318,264,117,36),Rect2(530,239,23,72)]:
		if shape.intersects(r):return "가족이 다니는 길을 비워 주세요."
	if YARD.encloses(shape):return ""
	if shape.intersects(Rect2(646,224,211,175)) or shape.intersects(Rect2(721,118,100,111)):
		return "연못이나 광산 입구에서 띄워 주세요."
	for p in f.fields.FELLING:
		if shape.grow(18).has_point(p):return "장작나무가 자라는 자리예요."
	for p in [Vector2(900,50),Vector2(32,607),Vector2(1400,350),Vector2(802,100),Vector2(290,470),Vector2(740,580),Vector2(740,620),Vector2(966,170),Vector2(713,562)]:
		if shape.grow(35).has_point(p):return "통로와 마을 시설 주변은 비워 주세요."
	return ""

func blocked_for_field(f,p:Vector2,ignore:="",kind:=-1)->bool:
	# Keep future animal pens and the crock platform available even if
	# they are not built yet. Native bed/tree spacing is handled by FieldPlan.
	var sites:=_sites(f,ignore)
	var plot:=rect(f,"plot",p)
	var tree:=rect(f,"tree",p)
	if "yard" in f and ((kind!=0 and f.yard.overlaps(tree)) or (kind<=0 and f.yard.overlaps(plot))):return true
	for id in sites:
		if not BASE.has(id) and id!="east" and not placed.has(id):continue
		# The western bed beside the starter coop already fits its short fence.
		if id=="coop" and _yard_coop(f) and not placed.has(id):continue
		if kind!=0 and _overlap("tree",tree,id,sites[id]):return true
		if kind<=0 and _overlap("plot",plot,id,sites[id]):return true
	return false

func suggest(f,id:String)->Vector2:
	if id not in ids(f):return Vector2.INF
	var origin:=at(f,id)
	var sites:=_sites(f,id)
	for step in range(1,142):
		var radius:=step*12
		for j in range(0,step+1):
			for signum in [1,-1]:
				if j==0 and signum<0:continue
				var side:=j*12*int(signum)
				for delta in [Vector2(radius,side),Vector2(side,radius),Vector2(-radius,side),Vector2(side,-radius)]:
					var p:Vector2=origin+delta
					if _reason(f,id,p,sites)=="":return p
	return Vector2.INF
