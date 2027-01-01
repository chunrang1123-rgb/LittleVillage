extends RefCounted
## Spatial record for the homestead. Plot ids still own all growth, yield and care.
const WELL:=Vector2(230,247)
const POND:=Rect2(650,250,184,126)
const INITIAL:=[Vector2(218,180),Vector2(536,185)]
const SPECIES:=["apple","peach","pear"]
const NAMES:=["사과","복숭아","배"]
const SEASONS:=[2,1,2]
const LEGACY:=[Vector2(75,450),Vector2(123,450),Vector2(171,450),Vector2(219,450),Vector2(75,498),Vector2(123,498),Vector2(171,498),Vector2(219,498)]
const FELLING:=[Vector2(58,139),Vector2(168,72),Vector2(293,70),Vector2(667,112),Vector2(880,223),Vector2(987,98),Vector2(1162,72),Vector2(1366,109),Vector2(1397,539),Vector2(1165,597),Vector2(952,584),Vector2(640,565),Vector2(320,584),Vector2(58,591)]
# No ornamental trees inside the yard. The pair at the outer pasture
# remains, separate from the fruit trees and the harvestable wood supply.
const GREEN:=[Vector2(966,170),Vector2(713,562)]
# The remaining land is shared infrastructure, road, paddocks and village gates.
const MEADOWS:=[Rect2(40,446,262,162),Rect2(310,522,354,84),Rect2(38,62,98,283),Rect2(165,52,470,40),Rect2(865,57,532,88),Rect2(970,568,389,42),Rect2(1390,64,41,262),Rect2(1390,450,40,153),Rect2(865,184,46,160)]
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

func spawn(day:int,count:=1)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed*4000001+day
	if count==1 and rng.randf()<0.27:return
	var choices:=FELLING.duplicate()
	while wild.size()<7 and count>0 and not choices.is_empty():
		var p:Vector2=choices.pop_at(rng.randi_range(0,choices.size()-1))
		if wild.has(p) or occupied(p,45):continue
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

func allowed(p:Vector2)->bool:
	var inside:=false
	for rect in MEADOWS:
		if rect.has_point(p):inside=true
	if not inside:return false
	for v in GREEN+[Vector2(900,50),Vector2(32,607),Vector2(72,235),Vector2(128,271),Vector2(45,350),Vector2(515,80),Vector2(1400,350),Vector2(802,100),Vector2(290,470),Vector2(572,495)]:
		if v.distance_to(p)<45:return false
	return true

func snap(p:Vector2)->Vector2:
	return ((p-Vector2(75,450))/48.0).round()*48.0+Vector2(75,450)

func error(p:Vector2,kind:int)->String:
	if not expanded:return "첫 수확을 마치고 농지를 넓힐 수 있어요."
	if kind<0 or kind>3 or not allowed(p) or snap(p)!=p:return "길과 시설을 피해 빈 풀밭을 골라 주세요."
	if kind==0 and beds.size()>=8:return "개간 한도 8칸 · 빈 밭은 옮길 수 있어요."
	if kind>0 and trees.size()>=10:return "과수 묘목은 여덟 그루까지 심을 수 있어요."
	if occupied(p,44 if kind==0 else 52):return "다른 밭이나 나무와 간격을 두세요."
	return ""

func plant(farm,p:Vector2,kind:int)->String:
	var reason:=error(p,kind)
	if reason!="":return reason
	var cost:=maxi(1,6-int(farm.tool_grade))
	if not farm.vitals.can_spend(cost):return "기력이 부족해요. C로 잠시 쉬세요."
	if kind==0:
		var plot:=4+beds.size()
		beds.append(p)
		farm.tilled[plot]=true
	else:
		if not farm.remove_item("fruit_sapling",1):return "과수 묘목이 필요해요. 마을 마트에서 사세요."
		trees.append({"at":p,"fruit":kind-1,"planted":farm.day,"last":0})
	farm.vitals.spend(cost)
	farm.life.record("farm")
	farm.train_class("farm")
	return "밭 한 칸을 갈았어요. E 또는 씨앗 도구로 심어요." if kind==0 else "%s나무를 심었어요. 7일 뒤부터 %s에 열매가 열려요."%[NAMES[kind-1],"여름" if kind==2 else "가을"]

func move_bed(farm,index:int,p:Vector2)->String:
	if index<0 or index>=beds.size() or farm.crop_states[4+index]!=farm.CropState.EMPTY:return "작물을 먼저 수확하세요."
	if not allowed(p) or snap(p)!=p or occupied(p,44):return "빈 풀밭을 골라 주세요."
	if not farm.vitals.can_spend(3):return "기력이 부족해요."
	farm.vitals.spend(3)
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
	if ready(farm,row):return "E  %s 따기 · 바구니에 담기"%label
	if row.planted>0 and row.planted+7>farm.day:return "%s 묘목 · 성장까지 %d일"%[label,row.planted+7-farm.day]
	if farm._season_index()!=SEASONS[row.fruit]:return "%s나무 · %s에 열매가 열려요."%[label,"여름" if row.fruit==1 else "가을"]
	return "%s나무 · 다음 수확은 %d일 뒤"%[label,row.last+7-farm.day]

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
	var cost:=maxi(2,7-int(farm.tool_grade))
	if not farm.vitals.can_spend(cost):return "기력을 채우고 다시 와요."
	var qty:int=2+int(farm.item_count("saw")>0)+farm.progress.yield_bonus("forest")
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
	for v in wild:d.wild.append(FELLING.find(v))
	return d

static func valid(v:Variant,limit:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=0 and v<=limit and floorf(v)==v

func restore(data:Variant,day:int,capacity:int,tilled:Array,states:Array)->bool:
	if not data is Dictionary or not valid(data.get("water"),capacity) or not valid(data.get("seed"),9999999) or data.seed<1 or not data.get("expanded") is bool:return false
	for key in ["beds","trees","wild"]:
		if not data.get(key) is Array:return false
	if data.beds.size()>8 or data.trees.size()<2 or data.trees.size()>10 or data.wild.size()>7:return false
	if not data.expanded and (data.beds.size()>0 or data.trees.size()>2):return false
	expanded=data.expanded
	water=int(data.water)
	seed=int(data.seed)
	for row in data.beds:
		if not row is Array or row.size()!=2 or not valid(row[0],1460) or not valid(row[1],640):return false
		var p:=Vector2(row[0],row[1])
		if error(p,0)!="" and not (p in LEGACY and not occupied(p,44)):return false
		beds.append(p)
	for i in range(beds.size()+4,12):
		if tilled[i] or states[i]!=0:return false
	for row in data.trees:
		if not row is Array or row.size()!=5 or not valid(row[0],1460) or not valid(row[1],640) or not valid(row[2],2) or not valid(row[3],day) or not valid(row[4],day):return false
		var p:=Vector2(row[0],row[1])
		if trees.size()<2:
			if p!=INITIAL[trees.size()] or int(row[2])!=trees.size() or row[3]!=0:return false
		elif row[3]==0 or error(p,int(row[2])+1)!="":return false
		if row[4]>0 and ((row[3]>0 and row[4]<row[3]+7) or floori((float(row[4])-1)/28.0)%4!=SEASONS[int(row[2])]):return false
		trees.append({"at":p,"fruit":int(row[2]),"planted":int(row[3]),"last":int(row[4])})
	for idx in data.wild:
		if not valid(idx,FELLING.size()-1) or occupied(FELLING[int(idx)],45):return false
		wild.append(FELLING[int(idx)])
	return true
