extends RefCounted
## Six independent apprenticeships. The map animates each two-step shift and
## calls act once at the end. Reading an offer never changes the farm.
const SITES := [
	{"id":"field","title":"만식의 밭","owner":"만식","field":"farm","wage":220,"stamina":5,"price":1200,
		"tasks":[["밭 갈기","씨 뿌리기"],["물 주기","당근 캐기"]],
		"buildings":["채소 가공소","동력 착즙소","자동 병입소"],"input":"carrot","label":"당근","product":"당근즙"},
	{"id":"ranch","title":"태경의 목장","owner":"태경","field":"ranch","wage":240,"stamina":5,"price":1400,
		"tasks":[["여물 썰기","먹이 주기"],["외양간 쓸기","젖 짜기"]],
		"buildings":["유가공소","발효실","치즈 공장"],"input":"milk","label":"우유","product":"치즈"},
	{"id":"forest","title":"순덕의 산","owner":"순덕","field":"forest","wage":260,"stamina":6,"price":1500,
		"tasks":[["묘목 심기","물 주기"],["가지 치기","장작 패기"]],
		"buildings":["제재소","동력 제재소","건조장"],"input":"wood","label":"목재","product":"건조 판재"},
	{"id":"mine","title":"산지기의 광산","owner":"산지기","field":"explore","wage":300,"stamina":7,"price":1800,
		"tasks":[["갱목 받치기","광맥 찾기"],["광석 캐기","선별하기"]],
		"buildings":["구리 작업장","압연소","동판 공장"],"input":"copper","label":"구리","product":"동판"},
	{"id":"store","title":"미경의 가게","owner":"미경","field":"farm","wage":180,"stamina":4,"price":1600,
		"tasks":[["모판 채우기","모종 심기"],["채소 다듬기","좌판 진열"]],
		"buildings":["채소 가게","동네 마트","산지 직판장"],"product":"제철 꾸러미"},
	{"id":"land","title":"이장님의 땅","owner":"이장님","field":"farm","wage":240,"stamina":6,"price":1400,
		"tasks":[["돌 고르기","이랑 내기"],["물꼬 트기","제철 채소 거두기"]],
		"buildings":["공동 텃밭","고랭지 밭","시설 농장"]},
]
const PRODUCE := ["potato","corn","buckwheat","frostleaf"]
# Index 0 describes the original owner. Later indexes are the player's facilities.
const SALES_REQUIRED := [0,1,3]
const UPGRADE_PRICE := [0,900,2600]
const SUPPLIES := [{},{"wood":3},{"wood":6,"iron":2}]
const QUANTITY := [0,1,3,6]
const MINUTES := [0,60,90,120]
const PRICE_PERCENT := [0,135,150,170]
const SHIFT_LIMIT := 2
const BAD_SITE := "일할 곳을 다시 골라 주세요."
var _sites := {}

func _init() -> void:
	for site in SITES:
		_sites[site.id]={"stage":0,"shifts":0,"last":0,"batches":0,"harvest":0,"timer":-1.0,"season":-1}

func empty() -> bool:
	for state in _sites.values():
		if state.shifts>0: return false
	return true

func advance(minutes:float) -> void:
	if minutes<=0 or not is_finite(minutes): return
	for state in _sites.values():
		if state.timer>0:
			# Each tick is measured in game minutes, including the night skip.
			state.timer=maxf(0.0,state.timer-minutes)
			if state.timer<0.000001: state.timer=0.0

func stage(index:int) -> int:
	if index<0 or index>=SITES.size(): return 0
	return _sites[SITES[index].id].stage

func rows(farm) -> Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for index in SITES.size():
		result.append(_offer(farm,index))
	return result

func _offer(farm,index:int) -> Dictionary:
	var site:Dictionary=SITES[index]
	var job:Dictionary=_sites[site.id]
	var stage:int=job.stage
	var land:bool=site.id=="land"
	var shift:bool=stage==0
	var worked:bool=job.last==farm.day
	var in_use:bool=job.timer>=0.0
	var ready:bool=job.timer==0.0
	var processing:bool=job.timer>0.0
	var left:=ceili(job.timer) if processing else 0
	var tasks:Array=site.tasks[job.shifts%2]
	var price:int=site.price if shift else (UPGRADE_PRICE[stage] if stage<3 else 0)
	var next:String=site.buildings[stage] if stage<3 else ""
	# A crate packed in spring keeps spring's contents and value through summer.
	var season:int=job.season if in_use else farm._season_index()
	var item:String=site.get("input",PRODUCE[season])
	var name:String=site.label if site.has("label") else farm.CROPS[item].label
	var amount:int=QUANTITY[maxi(1,stage)]*(2 if site.id=="forest" else 1)
	var unit:int=farm.CROPS[item].price if farm.CROPS.has(item) else farm.sale_prices()[item]
	var duration:int=0 if land else MINUTES[maxi(1,stage)]
	var payout:=0 if land else roundi(amount*unit*PRICE_PERCENT[maxi(1,stage)]/100.0)
	var stamina:int=farm.life.cost(site.field,site.stamina,farm.progress) if shift else 0
	var available:int=farm.item_count(item)
	var row:={
		"id":site.id,"title":site.title,"owner":site.owner,"field":site.field,"stage":stage,
		"shifts":job.shifts,"worked":worked,"tasks":tasks.duplicate(),"wage":site.wage,
		"stamina":stamina,"batches":job.batches,"price":price,"next_title":next,
		"duration":duration,"remaining":left,"processing":processing,"ready":ready,
		"payout":payout,"item_id":item,"amount":amount,"description":"","status":"",
		"action":"","stock":"","recipe":"","upgrade":"","cost":"","reason":"","upgrade_reason":""
	}
	if shift:
		row.description="인수하면 %s 운영" % next
		row.status="오늘 일손 마침" if worked else ("일 배우기 완료" if job.shifts>=SHIFT_LIMIT else "일 배우기 %d/2" % job.shifts)
		row.action="일손 돕기"
		row.recipe="%s → %s" % tasks
		row.stock="품삯 %d원 · 기력 %d" % [site.wage,stamina]
		if worked: row.reason="오늘은 이미 도왔어요. 내일 다시 오세요."
		elif not farm.vitals.can_spend(stamina): row.reason="기력이 %d 필요해요. 잠시 쉬었다 오세요." % stamina
		elif farm.coins>farm.MAX_COINS-site.wage: row.reason="품삯을 받을 수 있도록 소지금을 조금 사용하세요."
	elif land:
		row.description=site.buildings[stage-1]
		row.status="오늘 수확 마침" if job.harvest==farm.day else "오늘 수확 가능"
		row.action="수확하기"
		row.recipe="%s %d개 · 매일 아침" % [name,amount]
		row.stock="보유 %d개 · 가게에 공급 가능" % available
		if job.harvest==farm.day: row.reason="내일 아침 또 거둘 수 있어요."
		elif available>farm.MAX_ITEM_COUNT-amount or (available==0 and farm._inventory.size()>=farm.MAX_ITEM_TYPES):
			row.reason="수확할 자리를 가방에 비워 주세요."
		row.ready=row.reason==""
	else:
		row.description=site.buildings[stage-1]
		row.status="판매 준비" if ready else ("가공 중 · %d분 남음" % left if processing else "재료 기다리는 중")
		row.action="판매하기" if ready else ("가공 중" if processing else "가공 시작")
		row.recipe="%s %d개 → %s · %d원" % [name,amount,site.product,payout]
		row.stock="%s %d개 보유 · %d분 소요" % [name,available,duration]
		if processing: row.reason="완성까지 %d분 남았어요." % left
		elif farm.coins>farm.MAX_COINS-payout: row.reason="판매 대금을 받으려면 소지금을 조금 사용하세요."
		elif not ready:
			if available<amount: row.reason="%s %d개가 더 필요해요." % [name,amount-available]
			elif farm.day==farm.MAX_DAY and farm._active_offset()+duration>=farm.ACTIVE_MINUTES:
				row.reason="마지막 날에 끝낼 수 없는 작업이에요."
	row.can_act=row.reason==""
	if stage==3:
		row.upgrade="확장 완료"
		row.cost="마지막 단계"
		row.upgrade_reason="모든 확장을 마쳤어요."
	else:
		row.upgrade="인수하기" if shift else "확장하기"
		var materials:Dictionary=SUPPLIES[stage]
		var cost:="%d원" % price
		if materials.has("wood"): cost+=" · 목재 %d" % materials.wood
		if materials.has("iron"): cost+=" · 철 %d" % materials.iron
		var requirement:int=SALES_REQUIRED[stage]
		if shift:
			cost+=" · 일손 %d/2일" % mini(job.shifts,SHIFT_LIMIT)
		else:
			cost+=" · %s %d/%d회" % ["수확" if land else "판매",mini(job.batches,requirement),requirement]
		row.cost=cost
		if in_use: row.upgrade_reason="만든 물건을 판매하고 나서 확장하세요."
		elif shift and job.shifts<SHIFT_LIMIT: row.upgrade_reason="이곳에서 이틀 동안 일을 배운 뒤 인수할 수 있어요."
		elif job.batches<requirement: row.upgrade_reason="확장 전 %s 횟수가 %d회 부족해요." % ["수확" if land else "판매",requirement-job.batches]
		elif farm.coins<price: row.upgrade_reason="%d원이 더 필요해요." % (price-farm.coins)
		else:
			for id in materials:
				if farm.item_count(id)<materials[id]:
					row.upgrade_reason="확장할 재료가 부족해요."
					break
	row.preview=""
	if stage<3:
		var units:int=QUANTITY[stage+1]*(2 if site.id=="forest" else 1)
		row.preview="매일 %s %d개 수확" % [name,units] if land else "%s %d개 → %s %d원 · %d분" % [name,units,site.product,roundi(units*unit*PRICE_PERCENT[stage+1]/100.0),MINUTES[stage+1]]
	row.can_upgrade=row.upgrade_reason==""
	return row

func act(farm,index:int) -> String:
	if index<0 or index>=SITES.size(): return BAD_SITE
	var row:=_offer(farm,index)
	if not row.can_act: return row.reason
	var job:Dictionary=_sites[row.id]
	if row.stage==0:
		if not farm.vitals.spend(row.stamina): return "기력이 부족해요."
		job.last=farm.day
		job.shifts+=1
		farm.coins+=row.wage
		var previous:int=farm.life.points(row.field,farm.progress)
		farm.life.record(row.field,2)
		farm.progress.record(row.field)
		var gain:int=farm.life.points(row.field,farm.progress)-previous
		var suffix:=" · %s +%d" % [farm.LifeSkills.INFO[row.field].title,gain] if gain>0 else ""
		return "%s 일손 · 품삯 +%d원%s" % [row.title,row.wage,suffix]
	if row.id=="land":
		if not farm.add_item(row.item_id,row.amount): return "가방에 자리를 비워 주세요."
		job.harvest=farm.day
		job.batches+=1
		return "%s %d개를 거뒀어요." % [farm.CROPS[row.item_id].label,row.amount]
	if row.ready:
		farm.coins+=row.payout
		job.batches+=1
		job.timer=-1.0
		job.season=-1
		return "%s 판매 · +%d원" % [SITES[index].product,row.payout]
	if not farm.remove_item(row.item_id,row.amount): return "가공할 재료가 부족해요."
	job.timer=float(row.duration)
	job.season=farm._season_index()
	return "%s 준비 시작 · %d분 뒤에 오세요." % [SITES[index].product,row.duration]

func upgrade(farm,index:int) -> String:
	if index<0 or index>=SITES.size(): return BAD_SITE
	var row:=_offer(farm,index)
	if not row.can_upgrade: return row.upgrade_reason
	if not farm._exchange(SUPPLIES[row.stage],{}): return "확장할 재료가 부족해요."
	farm.coins-=row.price
	_sites[row.id].stage+=1
	return "%s · %s" % [row.next_title,"인수 완료" if row.stage==0 else "확장 완료"]

func snapshot() -> Dictionary:
	return _sites.duplicate(true)

static func _whole(value:Variant,low:int,high:int) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=low and value<=high and floorf(value)==value

func restore(data:Variant,day:int) -> bool:
	if not data is Dictionary or data.size()!=SITES.size(): return false
	var result:={}
	for site in SITES:
		var raw:Variant=data.get(site.id)
		if not raw is Dictionary or raw.size()!=7: return false
		if not _whole(raw.get("stage"),0,3) or not _whole(raw.get("shifts"),0,day): return false
		if not _whole(raw.get("last"),0,day) or not _whole(raw.get("harvest"),0,day): return false
		if not _whole(raw.get("batches"),0,day*24) or not _whole(raw.get("season"),-1,3): return false
		var stage:=int(raw.stage)
		var timer:Variant=raw.get("timer")
		if not (timer is int or timer is float) or not is_finite(timer): return false
		if timer!=-1 and (timer<0 or timer>MINUTES[stage] or stage==0 or site.id=="land"): return false
		if (timer==-1)!=(raw.season==-1): return false
		if (raw.shifts==0)!=(raw.last==0) or raw.last<raw.shifts: return false
		if stage==0 and raw.batches>0: return false
		if stage>0 and (raw.shifts<SHIFT_LIMIT or raw.batches<SALES_REQUIRED[stage-1]): return false
		if site.id=="land":
			if (raw.batches==0)!=(raw.harvest==0): return false
			if raw.harvest>0 and raw.harvest<raw.last+raw.batches-1: return false
		elif raw.harvest!=0: return false
		result[site.id]={"stage":stage,"shifts":int(raw.shifts),"last":int(raw.last),
			"batches":int(raw.batches),"harvest":int(raw.harvest),"timer":float(timer),"season":int(raw.season)}
	_sites=result
	return true
