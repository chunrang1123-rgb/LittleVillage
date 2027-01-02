extends RefCounted
## Spatial record for the homestead. Plot ids still own all growth, yield and care.
const WELL:=Vector2(230,247)
const POND:=Rect2(650,250,184,126)
const Courtyard=preload("res://scripts/courtyard.gd")
const INITIAL:=Courtyard.ORCHARD
const OLD_INITIAL:=[Vector2(218,180),Vector2(536,185)]
const OLD_TIMBER:=[Vector2(58,139),Vector2(168,72),Vector2(293,70)]
const SPECIES:=["apple","peach","pear"]
const NAMES:=["사과","복숭아","배"]
const SEASONS:=[2,1,2]
const LEGACY:=[Vector2(75,450),Vector2(123,450),Vector2(171,450),Vector2(219,450),Vector2(75,498),Vector2(123,498),Vector2(171,498),Vector2(219,498)]
const FELLING:=[Vector2(-124,-110),Vector2(77,-115),Vector2(291,-110),Vector2(667,112),Vector2(880,223),Vector2(987,98),Vector2(1162,72),Vector2(1366,109),Vector2(1397,539),Vector2(1165,597),Vector2(952,584),Vector2(640,565),Vector2(320,584),Vector2(58,591)]
# No ornamental trees inside the yard. The pair at the outer pasture
# remains, separate from the fruit trees and the harvestable wood supply.
const GREEN:=[Vector2(966,170),Vector2(713,562)]
# The remaining land is shared infrastructure, road, paddocks and village gates.
const PASTURES:=[Rect2(40,446,262,162),Rect2(310,522,354,84),Rect2(865,57,532,88),Rect2(970,568,389,42),Rect2(1390,64,41,262),Rect2(1390,450,40,153),Rect2(865,184,46,160)]
# Plant around the open west patch and the two patches behind the house.
# Keep the well, the coop path, the south gate and the starter orchard clear.
const HOME_PATCHES:=[Rect2(-22,180,146,140),Rect2(-22,-31,242,109),Rect2(506,-31,62,109),Rect2(54,100,46,80)]
const OLD_PATCHES:=[Rect2(38,62,98,283),Rect2(165,52,470,40)]
const RESERVED:=GREEN+[Vector2(900,50),Vector2(32,607),Vector2(1400,350),Vector2(802,100),Vector2(290,470),Vector2(572,495)]
const OLD_RESERVED:=[Vector2(72,235),Vector2(128,271),Vector2(45,350),Vector2(515,80)]
var water:=0
var seed:=1
var expanded:=false
var beds:Array[Vector2]=[]
var trees:Array=[]
var wild:Array[Vector2]=[]

func start(old:bool)->void:
	water=0
	seed=randi_range(1,9999999)
	expanded=old
	beds.clear()
	if old:beds.assign(LEGACY)
	trees.clear()
	for i in 2:trees.append({"at":INITIAL[i],"fruit":i,"planted":0,"last":0})
	wild.clear()
	spawn(1,6)

func spawn(day:int,count:=1,yard=null)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed*4000001+day
	if count==1 and rng.randf()<0.27:return
	var choices:=FELLING.duplicate()
	while wild.size()<7 and count>0 and not choices.is_empty():
		var p:Vector2=choices.pop_at(rng.randi_range(0,choices.size()-1))
		if safe(p) or wild.has(p) or occupied(p,45):continue
		if yard!=null and yard.overlaps(Rect2(p-Vector2(16,16),Vector2(32,32))):continue
		wild.append(p)
		count-=1

func occupied(p:Vector2,spacing:float)->bool:
	for v in beds:
		if v.distance_to(p)<spacing:return true
	for row in trees:
		if row.at.distance_to(p)<maxf(spacing,52.0):return true
	for v in wild:
		if v.distance_to(p)<maxf(spacing,45.0):return true
	return false

static func safe(p:Vector2)->bool:
	return Courtyard.BASE_YARD.has_point(p)

func allowed(p:Vector2,old:=false)->bool:
	for v in RESERVED:
		if v.distance_to(p)<45:return false
	if old:
		for v in OLD_RESERVED:
			if v.distance_to(p)<45:return false
	for rect in PASTURES:
		if rect.has_point(p):return true
	for rect in OLD_PATCHES if old else HOME_PATCHES:
		if rect.has_point(p):return true
	return false

func snap(p:Vector2)->Vector2:
	return ((p-Vector2(75,450))/48.0).round()*48.0+Vector2(75,450)

# The saved field layer stores legal farming grid points. The site plan
# stores absolute display positions. If a player reuses an old, vacated
# grid point, reassign just that latent slot, never the crop or fruit data.
# Plan the entire change before spending a single seedling or stamina point.
func _spare_point(farm,p:Vector2,changes:Dictionary,current:Vector2)->Vector2:
	for area in PASTURES:
		var first:=snap(area.position)
		for y in range(int(first.y),int(area.end.y),48):
			for x in range(int(first.x),int(area.end.x),48):
				var q:=Vector2(x,y)
				if q==current or q.distance_to(p)<52 or not area.has_point(q) or not allowed(q) or occupied(q,52):continue
				if farm.site_plan.blocked_for_field(farm,q):continue
				var free:=true
				for taken in changes.values():
					if q.distance_to(taken)<52:
						free=false
						break
				if free:return q
	return Vector2.INF

func _slots(farm,p:Vector2,kind:int,changes:Dictionary,skip:=-1)->bool:
	var gap:=44 if kind==0 else 52
	if not occupied(p,gap):return true
	if farm==null or farm.site_plan.placed.is_empty():return false
	for v in wild:
		if p.distance_to(v)<maxi(45,gap):return false
	for i in beds.size()+trees.size():
		if i==skip:continue
		var bed:=i<beds.size()
		var index:=i if bed else i-beds.size()
		var slot:Vector2=beds[index] if bed else trees[index].at
		if p.distance_to(slot)>=(gap if bed else 52):continue
		var id:="plot"+str(index+4) if bed else "tree"+str(index)
		if (not bed and index<2) or not farm.site_plan.placed.has(id):return false
		var other:=_spare_point(farm,p,changes,farm.site_plan.at(farm,id))
		if not other.is_finite():return false
		changes[i]=other
	return true

func _apply_slots(changes:Dictionary)->void:
	for i in changes:
		if i<beds.size():beds[i]=changes[i]
		else:trees[i-beds.size()].at=changes[i]

func error(p:Vector2,kind:int,farm=null,changes:Dictionary={})->String:
	if not expanded:return "첫 수확을 마치고 농지를 넓힐 수 있어요."
	if kind in [1,2,3] and safe(p):return "마당 안 과수는 안전해요. 새 묘목은 울타리 밖에 심으세요."
	if kind<0 or kind>3 or not allowed(p) or snap(p)!=p:return "길과 시설을 피해 빈 풀밭을 골라 주세요."
	if kind==0 and beds.size()>=8:return "개간 한도 8칸 · 빈 밭은 옮길 수 있어요."
	if kind>0 and trees.size()>=10:return "과수 묘목은 여덟 그루까지 심을 수 있어요."
	if farm!=null and farm.site_plan.blocked_for_field(farm,p,"",kind):return "시설 자리와 겹쳐요. 빈 풀밭을 골라 주세요."
	if not _slots(farm,p,kind,changes):return "다른 밭이나 나무와 간격을 두세요."
	return ""

func plant(farm,p:Vector2,kind:int)->String:
	var changes:={}
	var reason:=error(p,kind,farm,changes)
	if reason!="":return reason
	var cost:=maxi(1,6-int(farm.tool_grade))
	if "wardrobe" in farm:cost=farm._equipped_cost("hoe" if kind==0 else "sapling",cost)
	if not farm.vitals.can_spend(cost):return "기력이 부족해요. C로 잠시 쉬세요."
	if kind!=0 and not farm.remove_item("fruit_sapling",1):return "과수 묘목이 필요해요. 마을 마트에서 사세요."
	_apply_slots(changes)
	if kind==0:
		var plot:=4+beds.size()
		beds.append(p)
		farm.tilled[plot]=true
	else:
		trees.append({"at":p,"fruit":kind-1,"planted":farm.day,"last":0})
	farm.vitals.spend(cost)
	farm.life.record("farm")
	farm.train_class("farm")
	return "밭 한 칸을 갈았어요. E 또는 씨앗 도구로 심어요." if kind==0 else "%s나무를 심었어요. 7일 뒤부터 %s에 열매가 열려요."%[NAMES[kind-1],"여름" if kind==2 else "가을"]

func empty_for_move(farm,index:int,p:Vector2,changes:Dictionary={})->bool:
	if index<0 or index>=beds.size() or not allowed(p) or snap(p)!=p:return false
	var id:="plot"+str(index+4)
	if p==farm.site_plan.at(farm,id) or farm.site_plan.blocked_for_field(farm,p,id,0):return false
	return _slots(farm,p,0,changes,index)

func move_bed(farm,index:int,p:Vector2)->String:
	if index<0 or index>=beds.size() or farm.crop_states[4+index]!=farm.CropState.EMPTY:return "작물을 먼저 수확하세요."
	var changes:={}
	if not empty_for_move(farm,index,p,changes):return "빈 풀밭을 골라 주세요."
	if not farm.vitals.can_spend(3):return "기력이 부족해요."
	farm.vitals.spend(3)
	_apply_slots(changes)
	farm.site_plan.clear("plot"+str(index+4))
	beds[index]=p
	return "빈 밭 한 칸을 옮겼어요."

func fill(farm)->String:
	if water==farm.can_capacity():return "물조리개가 이미 가득 찼어요."
	water=farm.can_capacity()
	return "물을 가득 떴어요  ·  %d / %d"%[water,water]

func ready(farm,row:Dictionary)->bool:
	return (row.planted==0 or farm.day>=row.planted+7) and farm._season_index()==SEASONS[row.fruit] and (row.last==0 or farm.day>=row.last+7)

func fruit_hint(farm,i:int)->String:
	var row:Dictionary=trees[i]
	var label:String=NAMES[row.fruit]
	var location:="안전한 마당" if safe(farm.site_plan.at(farm,"tree"+str(i))) else "울타리 밖"
	if ready(farm,row):return "E  %s 따기 · %s"%[label,location]
	if row.planted>0 and row.planted+7>farm.day:return "%s · %s 묘목 · 성장까지 %d일"%[location,label,row.planted+7-farm.day]
	if farm._season_index()!=SEASONS[row.fruit]:return "%s · %s나무 · %s에 열매가 열려요."%[location,label,"여름" if row.fruit==1 else "가을"]
	return "%s · %s나무 · 다음 수확은 %d일 뒤"%[location,label,row.last+7-farm.day]

func harvest(farm,i:int)->String:
	if i<0 or i>=trees.size():return ""
	var row:Dictionary=trees[i]
	if not ready(farm,row):return fruit_hint(farm,i)
	if not farm.vitals.can_spend(2):return "잠시 쉬었다가 따세요."
	if not farm.add_item(SPECIES[row.fruit],2):return "가방에 자리가 부족해요."
	row.last=farm.day
	farm.vitals.spend(2)
	farm.progress.record("farm")
	farm.life.record("farm")
	farm.train_class("farm")
	return "%s 두 알을 땄어요. 동네 마트에 내다 팔 수 있어요."%NAMES[row.fruit]

func chop(farm,p:Vector2)->String:
	if not wild.has(p):return "베어 낼 나무가 없어요."
	var cost:int=farm.pathways.effort("forest",maxi(2,7-int(farm.tool_grade)))
	if "wardrobe" in farm:cost=farm._equipped_cost("axe",cost)
	if not farm.vitals.can_spend(cost):return "기력을 채우고 다시 와요."
	var qty:int=2+int(farm.item_count("saw")>0)+farm.progress.yield_bonus("forest")+farm.pathways.produce("forest")
	if not farm.add_item("wood",qty):return "가방에 자리가 부족해요."
	wild.erase(p)
	farm.vitals.spend(cost)
	farm.progress.record("forest")
	farm.life.record("forest")
	farm.train_class("forest")
	return "장작나무를 베었어요 · 목재 +%d"%qty

func snapshot()->Dictionary:
	var d:={"water":water,"seed":seed,"expanded":expanded,"beds":[],"trees":[],"wild":[]}
	for v in beds:d.beds.append([int(v.x),int(v.y)])
	for row in trees:d.trees.append([int(row.at.x),int(row.at.y),row.fruit,row.planted,row.last])
	# Only inherited, already planted trees may remain in the newly enclosed area.
	for i in range(2,trees.size()):
		if safe(trees[i].at):
			if not d.has("kept"):d.kept=[]
			d.kept.append(i)
	for v in wild:d.wild.append(FELLING.find(v))
	return d

static func valid(v:Variant,limit:int,low:=0)->bool:
	return (v is int or v is float) and is_finite(v) and v>=low and v<=limit and floorf(v)==v

# Moving an old plot never changes its index (and thus crop, progress or yield).
# Only positions that now collide with a structure or the orchard need moving.
func _closest_empty(origin:Vector2,bed:bool)->Vector2:
	var best:=Vector2.INF
	var patches:=PASTURES.duplicate()
	if bed:patches.append_array(HOME_PATCHES)
	for area in patches:
		var first:=snap(area.position)
		for x in range(int(first.x),int(area.end.x),48):
			for y in range(int(first.y),int(area.end.y),48):
				var p:=Vector2(x,y)
				if p.distance_squared_to(origin)>=best.distance_squared_to(origin):continue
				if area.has_point(p) and allowed(p) and not occupied(p,44 if bed else 52):best=p
	return best

func _upgrade(data:Dictionary)->bool:
	for i in 2:trees[i].at=INITIAL[i]
	for i in wild.size():wild[i]=FELLING[int(data.wild[i])]
	var pending:Array[int]=[]
	for i in beds.size():
		var p:=beds[i]
		if not allowed(p) or p.distance_to(INITIAL[0])<52 or p.distance_to(INITIAL[1])<52:
			beds[i]=Vector2.INF
			pending.append(i)
	for i in range(2,trees.size()):
		var p:Vector2=trees[i].at
		if not allowed(p) or p.distance_to(INITIAL[0])<52 or p.distance_to(INITIAL[1])<52:
			trees[i].at=Vector2.INF
			trees[i].at=_closest_empty(p,false)
			if not trees[i].at.is_finite():return false
	for i in pending:
		beds[i]=_closest_empty(Vector2(data.beds[i][0],data.beds[i][1]),true)
		if not beds[i].is_finite():return false
	return true

func restore(data:Variant,day:int,capacity:int,tilled:Array,states:Array)->bool:
	if not data is Dictionary or not valid(data.get("water"),capacity) or not valid(data.get("seed"),9999999) or data.seed<1 or not data.get("expanded") is bool:return false
	for key in ["beds","trees","wild"]:
		if not data.get(key) is Array:return false
	if data.beds.size()>8 or data.trees.size()<2 or data.trees.size()>10 or data.wild.size()>7:return false
	if not data.expanded and (data.beds.size()>0 or data.trees.size()>2):return false
	var first=data.trees[0]
	if not first is Array or first.size()!=5 or not valid(first[0],1460) or not valid(first[1],640):return false
	var old:bool=first[0]==OLD_INITIAL[0].x and first[1]==OLD_INITIAL[0].y
	var initial:=OLD_INITIAL if old else INITIAL
	var saved_kept=data.get("kept",[])
	if not saved_kept is Array or saved_kept.size()>8 or (old and not saved_kept.is_empty()):return false
	var kept:Array[int]=[]
	for i in saved_kept:
		if not valid(i,data.trees.size()-1,2) or kept.has(int(i)):return false
		kept.append(int(i))
	expanded=data.expanded
	water=int(data.water)
	seed=int(data.seed)
	for row in data.beds:
		if not row is Array or row.size()!=2 or not valid(row[0],1460,-265) or not valid(row[1],640,-164):return false
		var p:=Vector2(row[0],row[1])
		if snap(p)!=p or (not allowed(p,old) and p not in LEGACY) or occupied(p,44):return false
		beds.append(p)
	for i in range(beds.size()+4,12):
		if tilled[i] or states[i]!=0:return false
	for row in data.trees:
		if not row is Array or row.size()!=5 or not valid(row[0],1460,-265) or not valid(row[1],640,-164) or not valid(row[2],2) or not valid(row[3],day) or not valid(row[4],day):return false
		var p:=Vector2(row[0],row[1])
		if trees.size()<2:
			if p!=initial[trees.size()] or int(row[2])!=trees.size() or row[3]!=0 or occupied(p,52):return false
		else:
			if row[3]==0 or snap(p)!=p or not allowed(p,old) or occupied(p,52):return false
			if not old:
				if safe(p)!=kept.has(trees.size()) or (safe(p) and not allowed(p,true)):return false
		if row[4]>0 and ((row[3]>0 and row[4]<row[3]+7) or floori((float(row[4])-1)/28.0)%4!=SEASONS[int(row[2])]):return false
		trees.append({"at":p,"fruit":int(row[2]),"planted":int(row[3]),"last":int(row[4])})
	for idx in data.wild:
		if not valid(idx,FELLING.size()-1):return false
		var p:Vector2=OLD_TIMBER[int(idx)] if old and idx<OLD_TIMBER.size() else FELLING[int(idx)]
		if occupied(p,45) or (not old and safe(p)):return false
		wild.append(p)
	return _upgrade(data) if old else true
