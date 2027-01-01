extends RefCounted
## Commission permanent improvements using farm stock. No shop, seed
## ordering or sale counter is created at the homestead.
const IDS:=["house","tools","fishing","pick","arms","canteen","larder","well","barn"]
const MATERIALS:={"wood":"목재","iron":"철","copper":"구리","quartz":"석영","silver":"은광석","gold_ore":"금광석"}
const TITLES:=["집 증축","농기구","낚시 장비","곡괭이","무기","물통","저장고","우물","축사"]
# Each order is an incremental upgrade. Effects in the catalog are cumulative.
const NAMES:=[
	["너른 한옥","부엌채 한옥","온돌 사랑채","솔내 대가"],
	["동력 관리기","경량 파종기","정밀 수확기","복합 농기계"],
	["기본 채비","황동 릴","정밀 릴","물결 릴"],
	["기본 곡괭이","강철 날","석영 날","금강 날"],
	["기본 무기","담금질","청옥 각인","별빛 각인"],
	["바가지","대나무 물통","보온 물통","약수 보온병"],
	["나무 상자","그늘 선반","저온 저장고","예냉 선별장"],
	["두레박 우물","빗물받이","저수 탱크","자동 급수대"],
	["기본 축사","바람창","순환 송풍기","안개 냉방"]]
const EFFECTS:=[
	["V로 집을 넓히고 R로 둘러보기","감자 솥밥으로 기력 55 회복","온돌 찜질로 체력 18 회복","가족 차회로 기력 60 · 마나 28"],
	["동력 장비를 갖추면 추가 개량","씨앗 심기 기력 1 절약","파종 절약 · 작물 수확량 +1","파종 절약 · 작물 수확량 +2"],
	["기본 릴과 낚싯줄","장력 상승 10% 감소","장력 상승 −15% · 감기 +8%","장력 상승 −20% · 감기 +15%"],
	["광맥에서 광물을 캐요","채광 기력 1 절약","채광 기력 −1 · 광물 +1","채광 기력 −2 · 광물 +2"],
	["산과 동굴에서 쓰는 무기","공격력 +1","공격력 +2 · 기술 마나 −1","공격력 +3 · 기술 마나 −2"],
	["야외와 벤치에서 10분 휴식","야외 휴식 기력 +2","야외 휴식 기력 +4 · 마나 +1","야외 휴식 기력 +6 · 마나 +2"],
	["신선품을 마트에 직접 판매","신선품 마트 직판 +4%","신선품 마트 직판 +8%","신선품 마트 직판 +12%"],
	["우물에서 물조리개 채우기","새벽 급수 1칸 · 조리개 +2","새벽 급수 3칸 · 조리개 +4","새벽 급수 6칸 · 조리개 +6"],
	["닭장과 축사의 바람길","가축 생산 속도 +10%","생산 +20% · 여름 +30%","생산 +30% · 여름 +45%"]]
const YEARS:=[[3,5,10],[2,4,7],[1,3,6],[1,3,6],[1,3,6],[1,2,4],[2,4,7],[1,3,6],[1,3,6]]
const COSTS:=[
	[32000,98000,320000],[12000,54000,159000],[1800,18500,84000],[2200,20000,89000],[2600,24000,94000],
	[550,6200,26000],[9500,64000,188000],[2500,28000,96000],[2400,26000,99000]]
const NEEDS:=[
	[{"wood":18,"iron":2},{"wood":26,"iron":4},{"wood":36,"iron":6}],
	[{"wood":5,"iron":3},{"iron":5,"copper":4},{"iron":8,"quartz":4}],
	[{"copper":2},{"iron":3,"quartz":2},{"iron":4,"quartz":4}],
	[{"iron":2},{"iron":3,"quartz":2},{"iron":5,"quartz":5}],
	[{"copper":2,"iron":1},{"iron":3,"quartz":2},{"quartz":5,"iron":4}],
	[{"wood":1},{"copper":2},{"iron":2,"quartz":1}],
	[{"wood":6},{"iron":3,"wood":9},{"iron":6,"wood":18}],
	[{"wood":4},{"wood":8,"copper":3},{"iron":5,"copper":4}],
	[{"wood":4},{"iron":3,"wood":6},{"iron":5,"wood":12}]]
const WATER:=[0,1,3,6]
var levels:={}
var room_day:=0

func level(id:String)->int:
	return int(levels.get(id,0))

func home(f)->int:
	return int(f.home_level)+level("house")

func row(f,id:String)->Dictionary:
	var i:=IDS.find(id)
	if i<0:return {}
	var n:=level(id)
	var j:=mini(2,n)
	var next:=mini(n+1,3)
	var price:int=COSTS[i][j] if n<3 else 0
	var needs:Dictionary=NEEDS[i][j].duplicate() if n<3 else {}
	var year:int=YEARS[i][j]
	var label:String=NAMES[i][n]
	var active:String=EFFECTS[i][n]
	var target:String=NAMES[i][next]
	var perk:String=EFFECTS[i][next]
	var why:=""
	# Earlier steps belong to the house and hardware shop. Preview their
	# own quotes here, while keeping the order tied to the actual place.
	if id=="house" and f.home_level<3:
		label=f.HOME_STAGES[f.home_level].label
		var stage:Dictionary=f.HOME_STAGES[f.home_level]
		year=1
		price=stage.coins
		needs=stage.needs.duplicate()
		target=f.HOME_STAGES[f.home_level+1].label
		perk="아랫방에서 달걀 한 상 차리기" if f.home_level==1 else "대청에서 아침 일손 기록 보기"
		why="집 앞에서 V를 누르면 %s 증축을 신청할 수 있어요."%target
	elif id=="tools" and f.tool_grade<3:
		label=f.tool_label("hoe")
		year=1
		price=f.grade_cost(false)
		needs=f.TOOL_UPGRADES[f.tool_grade].needs.duplicate()
		active="%s  ·  물조리개 %d칸"%[f.tool_label("sickle"),f.can_capacity()]
		target="강철 호미" if f.tool_grade==1 else "동력 관리기"
		perk="강철 낫  ·  물조리개 12칸" if f.tool_grade==1 else "전동 수확기  ·  물조리개 24칸"
		why="마을 철물점에서 교체해요. 재료가 없다면 %d원에 새 세트를 사세요."%f.grade_cost(true)
	elif n==3:why="마지막 단계까지 갖췄어요."
	elif f.day<(year-1)*112+1:why="%d년 차 봄부터 할 수 있어요."%year
	elif f.coins<price:why="%d원이 더 필요해요."%(price-f.coins)
	var parts:=PackedStringArray()
	for key in needs:
		parts.append("%s %d"%[MATERIALS[key],needs[key]])
		if why=="" and f.item_count(key)<needs[key]:
			var source:="울타리 밖 장작나무를 베어 보세요." if key=="wood" else "광산에서 %s 광맥을 찾아보세요."%MATERIALS[key]
			why="%s %d개 부족   ·   %s"%[MATERIALS[key],needs[key]-f.item_count(key),source]
	if not f.frontier:why="새 농장을 시작한 뒤 이용하세요."
	return {"title":TITLES[i],"name":target,"current":label,"level":n,"price":price,"needs":needs,"reason":why,
		"perk":perk,"active":active,"year":year,"maxed":n==3,"cost":"  ·  ".join(parts)}

func buy(f,id:String)->String:
	if self!=f.improvements or not id in IDS:return "다시 확인해 주세요."
	var offer:=row(f,id)
	if offer.reason!="":return offer.reason
	if not f._exchange(offer.needs,{}):return "재료가 부족해요."
	f.coins-=offer.price
	levels[id]=offer.level+1
	return "%s 완성  ·  %s"%[offer.name,offer.perk]

func barn_speed(summer:bool)->float:
	var n:=level("barn")
	return 1.0+n*0.10+(n*0.05 if summer and n>=2 else 0.0)

func fresh(f,id:String)->bool:
	return level("larder")>0 and (id in f.CROPS or id in f.FRUIT_PRICES or id in ["shiitake","milk","egg","duck_egg","goat_milk","silkie_egg","pheasant_egg"] or id in f.StreamFishing.FISH)

func snapshot()->Dictionary:
	if levels.is_empty():return {}
	return {"levels":levels.duplicate(),"room_day":room_day}

func restore(data:Variant,f,day:int,base:int,grade:int)->bool:
	if not data is Dictionary or data.size()!=2 or not data.get("levels") is Dictionary or data.levels.is_empty():return false
	if not f._whole_in_range(data.get("room_day"),0,day):return false
	var checked:={}
	for id in data.levels:
		if not id is String or not id in IDS or not f._whole_in_range(data.levels[id],1,3):return false
		var n:=int(data.levels[id])
		if (id=="house" and base!=3) or (id=="tools" and grade!=3):return false
		if day<1+112*(YEARS[IDS.find(id)][n-1]-1):return false
		checked[id]=n
	if data.room_day>0 and (not checked.has("house") or data.room_day<225):return false
	levels=checked
	room_day=int(data.room_day)
	return true
