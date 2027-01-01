extends RefCounted
## A privately owned hillside plot. The homestead garden and the
## cooperative's seven-day field remain separate, including in older saves.
const NAMES:=["내 텃밭","산자락 노지","비닐하우스","법인 유리온실","난방 유리온실","스마트팜","AI 대단지"]
const YEARS:=[1,2,3,5,6,8,10]
const PRICE:=[0,32000,65000,210000,330000,950000,2400000]
const SIZE:=[4,12,24,48,96,160,320]
const CUTS:=[0,0,5,17,29,44,64]
const FEATURES:=[
	"집 앞 텃밭에서 기본 농사 익히기",
	"제철 노지 채소 · 비 오는 날 파종하면 급수",
	"덮개로 냉해 방지 · 과채류 재배 기간 연장",
	"공동 작업반 · 환기와 관수 1회 지원",
	"겨울에도 과채류 재배 · 난방비 별도",
	"센서 관수와 온도 조절 · 새벽 자동 수확",
	"수요·시세 분석 추천 · 생육 단축 · 자동 수확"
]
# Ordinary garden plants mature singly. This plot consolidates successive
# pickings into one batch, with preparation/packing days added to the cycle.
const RUNNING:=[0,16,26,43,56,46,39]
const PREP:=[0,2,2,1,1,0,-1]
var tier:=0
var built:=0
var cycles:=0
var in_tier:=0
var cut:=0
var crop:=""
var start:=0
var visits:=0
var last:=0
var auto:=false

func empty()->bool:
	return tier==0

func ready(f)->bool:
	return crop!="" and f.day>=start+_duration(f,crop)

func _duration(f,id:String)->int:
	return _span(f,id,tier)

static func _span(f,id:String,stage:int)->int:
	var spec:Dictionary=f.CROPS[id]
	return maxi(3,int(spec.grow_days)+int(spec.get("regrow_days",0))*(int(spec.get("harvests",1))-1)+PREP[stage])

# These are contract rotations, not restrictions on the small garden.
# The lower fields take hardy staples, the covered rows take tender fruit
# vegetables, and a heated house may sell a summer product in winter.
const HARDY:=[
	["potato","onion","carrot"],
	["corn","potato","onion","carrot"],
	["ember_pumpkin","carrot"],
	["frostleaf","carrot"]
]
const TENDER:=["tomato","cucumber","pepper"]
const SHIP_PERCENT:=[0,90,90,92,92,94,94]
const WORK_MINUTES:=[0,90,75,60,45,30,15]
const ENERGY:=[0,12,10,9,8,5,3]
const LAST:=6

static func _season(day:int)->int:
	return (day-1)/28%4

static func _list(stage:int,day:int)->Array:
	var s:=_season(day)
	var result:Array=HARDY[s].duplicate()
	if stage>=2 and (s!=3 or stage>=4):result.append_array(TENDER)
	return result

# The AI dashboard compares net return per growing day using the information
# the farmer can see today. It cannot see future auction prices or outcomes.
func _ranked(f)->Dictionary:
	var choices_now:=_list(tier,f.day)
	if tier<LAST:return {"ids":choices_now,"advice":""}
	var prices:Dictionary=f.sale_prices()
	var annual:Dictionary=f.Rates.news(f,f.day,true)
	var current:Dictionary=f.Rates.news(f,f.day,false)
	var pick:String=choices_now[0]
	var best:=-INF
	var summary:=""
	for id in choices_now:
		var data:Dictionary=f.CROPS[id]
		var days:=_duration(f,id)
		var demand:=0
		var source:=""
		for note in [annual,current]:
			if note.id==id and note.bonus>0:
				demand+=int(note.bonus)
				source=note.source+" 주문"
		# A sudden spike rarely lasts for a whole crop. Shrink today's price
		# toward the long-term price, especially for volatile crops.
		var base:float=data.price
		var expected:=lerpf(base,float(prices[id]),0.25 if f.Rates.tier(f,id)==2 else 0.4)
		expected*=1.0+0.005*demand
		var amount:=_yield(f,id,2)
		var score:float=(amount*expected*SHIP_PERCENT[tier]/100.0-_expense(f,id,f.day).cost)/days
		if score>best:
			best=score
			pick=id
			summary=source if source!="" else "시세·난방비·재배 일수 반영"
	choices_now.erase(pick)
	choices_now.push_front(pick)
	return {"ids":choices_now,"advice":"추천 %s · %s"%[f.CROPS[pick].label,summary]}

func choices(f)->Array:
	if crop!="":return [crop]
	return _ranked(f).ids

# Heat is quoted at sowing and never charged a second time after a season
# changes. Sensors respond to the day's weather and reduce energy use.
func _expense(f,id:String,day:int)->Dictionary:
	var spec:Dictionary=f.CROPS[id]
	var winter:=_season(day)==3
	var weather:String=f.weather_for_day(day)
	var heating:=0
	if tier>=4 and winter:
		heating=(95 if id in TENDER else 27)+(18 if weather=="Snow" else 0)
		if tier>=5:heating=heating*2/3
	var running:int=(RUNNING[tier]+heating)*SIZE[tier]
	var seeds:int=int(spec.seed_price)*SIZE[tier]
	return {"seed_cost":seeds,"running_cost":running,"cost":running+seeds,"heating":heating*SIZE[tier]}

func _support(f,day:int)->int:
	if tier>=5:return 2
	if tier>=3:return 1
	return int(tier==1 and f.weather_for_day(day)=="Rain")

func _yield(f,id:String,care:int)->int:
	var harvests:int=f.CROPS[id].get("harvests",1)
	# Sensors remove hand watering. The final sorting line also packs the
	# small class of otherwise discarded fruit, without enlarging the garden.
	var percent:=72+14*care+(7 if tier==LAST else 0)
	return maxi(1,SIZE[tier]*harvests*percent/100)

func _year(f,stage:int)->int:
	if stage!=LAST:return YEARS[stage]
	var rank:int=f.pathways.rank_for("farm")
	return 10+clampi(3-rank,0,2)

func _upgrade_reason(f)->String:
	if self!=f.enterprise:return "내 농장 장부에서 다시 열어 주세요."
	if tier==LAST:return "모든 시설을 갖췄어요."
	if crop!="":return "심은 작물을 거둔 뒤에 공사를 시작할 수 있어요."
	var n:=tier+1
	var year:=_year(f,n)
	if f.day<1+(year-1)*f.DAYS_PER_YEAR:
		if n==LAST:return "%d년 차부터 가능해요. 농업 주특기 3단계면 10년 차에 열려요."%year
		return "%d년 차 봄부터 이용할 수 있어요."%year
	if cycles<CUTS[n]:return "이곳에서 %d회 더 수확하세요."%(CUTS[n]-cycles)
	if tier>0 and in_tier==0:return "지금 시설에서 한 번은 수확해야 해요."
	if f.coins<PRICE[n]:return "공사비가 %d원 부족해요."%(PRICE[n]-f.coins) if tier>0 else "땅값이 %d원 부족해요."%(PRICE[n]-f.coins)
	return ""

func upgrade(f)->String:
	var why:=_upgrade_reason(f)
	if not why.is_empty():return why
	tier+=1
	built=f.day
	in_tier=0
	f.coins-=PRICE[tier]
	return "%s %s · %d원 지출 · %d포기까지 재배"%[NAMES[tier],"매입" if tier==1 else "준공",PRICE[tier],SIZE[tier]]

func toggle(f)->String:
	if self!=f.enterprise or tier<5:return "스마트팜부터 새벽 자동 수확을 쓸 수 있어요."
	auto=not auto
	return "매일 새벽 익은 작물을 가방에 넣어요. 파종과 판매는 직접 해요." if auto else "자동 수확을 껐어요. 직접 수확하거나 납품하세요."

func info(f,pick:="")->Dictionary:
	var planted:=crop!=""
	var ripe:=ready(f)
	var ranked:Dictionary={"ids":[crop],"advice":"재배 중 · 다음 파종 때 추천을 갱신해요." if tier==LAST else ""} if planted else _ranked(f)
	var options:Array=ranked.ids
	var id:String=pick if pick in options else options[0]
	var size:int=SIZE[tier]
	var day:int=start if planted else f.day
	var expense:=_expense(f,id,day)
	var days:=_duration(f,id)
	var care:=visits+_support(f,day)
	var amount:=_yield(f,id,care)
	var unit:int=f.sale_prices()[id]
	var sale:int=roundi(unit*amount*SHIP_PERCENT[tier]/100.0)
	var action:="가방에 수확" if ripe else (("물 주기" if care==0 else "생육 관리") if planted else "일괄 파종")
	var base_energy:int=ENERGY[tier] if not planted else (maxi(2,ENERGY[tier]/2) if ripe else 4)
	var use:int=f.life.cost("farm",f.pathways.effort("farm",base_energy),f.progress)
	var minutes:int=WORK_MINUTES[tier] if not planted or ripe else 30
	var n:=mini(tier+1,LAST)
	var year:=_year(f,n) if tier<LAST else 0
	var goal:="%d년 차 · 누적 %d회 · %d원"%[year,CUTS[n],PRICE[n]] if tier<LAST else "대단지 완성 · 판매처와 다음 작물을 고르세요."
	var why:=""
	if self!=f.enterprise:why="내 농장 장부에서 열어 주세요."
	elif tier==0:
		action="텃밭 안내"
		why="첫해는 집 앞 텃밭에서 기르고, 2년 차에 내 땅을 사세요." if f.day<=f.DAYS_PER_YEAR else "먼저 산자락 노지를 매입하세요."
	elif pick!="" and pick not in options:why="지금 기를 수 있는 작물을 선택하세요."
	elif not planted:
		if f.day>f.MAX_DAY-days:why="수확할 날이 부족해요."
		elif f.coins<expense.cost:why="씨앗과 운영비가 %d원 부족해요."%(expense.cost-f.coins)
	elif not ripe:
		if care>=2:
			action="생육 확인"
			why="센서가 온도와 물을 관리하고 있어요." if tier>=5 else "충분히 돌봤어요. 익을 때까지 기다려요."
		elif last==f.day:why="오늘 일은 마쳤어요. 내일 다시 들러 주세요."
	if why=="" and not f.vitals.can_spend(use):why="기력이 %d 필요해요."%use
	if why=="" and f._active_offset()+minutes>=f.ACTIVE_MINUTES:why="작업 도중 새벽 2시가 돼요. 내일 다시 만나요."
	return {"tier":tier,"name":NAMES[tier],"size":size,"next_name":NAMES[n] if tier<LAST else "",
		"next_year":year,"next_price":PRICE[n] if tier<LAST else 0,"upgrade_reason":_upgrade_reason(f),
		"crop":id,"label":f.CROPS[id].label,"planted":planted,"ready":ripe,"days":days,
		"remaining":maxi(0,day+days-f.day),"care":care,"cost":expense.cost,"seed_cost":expense.seed_cost,
		"running_cost":expense.running_cost,"heating":expense.heating,"minutes":minutes,"energy":use,
		"yield":amount,"sale":sale,"profit":sale-expense.cost,"cycles":cycles,"action":action,"reason":why,
		"auto":auto,"feature":FEATURES[tier],"goal":goal,"advice":ranked.advice,"unit":unit,"max_yield":_yield(f,id,2)}

func act(f,pick:="",ship:=false)->String:
	var r:=info(f,pick)
	if r.reason!="":return r.reason
	if ship and not r.ready:return "수확할 때만 산지에서 납품할 수 있어요."
	var note:=""
	if not r.planted:
		f.coins-=r.cost
		start=f.day
		last=start
		crop=r.crop
		note="%s %d포기 파종 · %d원 지출 · %d일 뒤 수확"%[r.label,r.size,r.cost,r.days]
	elif r.ready:
		if ship:
			if f.coins>f.MAX_COINS-r.sale:return "소지금 한도를 확인하세요."
			f.coins+=r.sale
			if f.frontier:f.neighborhood.neighbor(f.day)
			note="%s %d개 산지 납품 · +%d원 · 순익 %d원"%[r.label,r["yield"],r.sale,r.profit]
		else:
			if not f.add_item(crop,r["yield"]):return "가방을 비우거나 바로 납품하세요."
			note="%s %d개 수확 · 가방에 담았어요."%[r.label,r["yield"]]
		_finish(f.day)
	else:
		visits+=1
		last=f.day
		note="%s 완료 · 예상 수확량 %d개"%[r.action,_yield(f,crop,r.care+1)]
	f.vitals.spend(r.energy)
	f.progress.record("farm")
	f.life.record("farm")
	f.train_class("farm",2)
	f.tick(float(r.minutes)/f.GAME_MINUTES_PER_SECOND)
	return note

func _finish(day:int)->void:
	cycles+=1
	in_tier+=1
	cut=day
	start=0
	last=0
	visits=0
	crop=""

# Auto collection neither spends nor earns money. The harvest stays on the
# plants if the bag is full; the next dawn tries again with the same crop.
func dawn(f)->void:
	if self!=f.enterprise or tier<5 or not auto or not ready(f):return
	if f.add_item(crop,_yield(f,crop,2)):_finish(f.day)

func snapshot()->Dictionary:
	if empty():return {}
	return {"tier":tier,"built":built,"cycles":cycles,"in_tier":in_tier,"cut":cut,"crop":crop,
		"start":start,"visits":visits,"last":last,"auto":auto}

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(v) and lo<=v and v<=hi and floorf(v)==v

# A farmer may change focus after installing the AI controls. Look at
# retained farming skill days, not their present active job.
func valid_focus(pathways)->bool:
	if tier<LAST or built>=1233:return true
	var rank:int=pathways.level(pathways.IDS.find("farm"))
	return rank>=(3 if built<1121 else 2)

func restore(raw:Variant,day:int,f=null)->bool:
	if not raw is Dictionary or day<1:return false
	if raw.is_empty():
		tier=0
		built=0
		cycles=0
		in_tier=0
		cut=0
		crop=""
		start=0
		visits=0
		last=0
		auto=false
		return true
	if raw.size()!=10 or not _whole(raw.get("tier"),1,LAST):return false
	if not raw.get("auto") is bool or not raw.get("crop") is String:return false
	for k in ["built","cycles","in_tier","cut","start","visits","last"]:
		if not _whole(raw.get(k),0,day):return false
	var stage:=int(raw.tier)
	var installed:=int(raw.built)
	if installed<1+112*(YEARS[stage]-1) or raw.auto and stage<5:return false
	if raw.cycles-raw.in_tier<CUTS[stage] or raw.in_tier>raw.cycles:return false
	if stage==1 and raw.cycles!=raw.in_tier:return false
	if (raw.cycles==0)!=(raw.cut==0):return false
	if raw.cycles>0 and raw.cut<113+3*raw.cycles:return false
	if raw.in_tier>0 and raw.cut<installed+3*raw.in_tier:return false
	if raw.in_tier==0 and raw.cut>installed:return false
	if raw.crop=="":
		if raw.start!=0 or raw.visits!=0 or raw.last!=0:return false
	else:
		var s:=int(raw.start)
		if s<maxi(installed,int(raw.cut)) or raw.crop not in _list(stage,s):return false
		if raw.visits>(0 if stage>=5 else (1 if stage>=3 else 2)):return false
		if raw.last<s+raw.visits or (raw.visits==0)!=(raw.last==s):return false
		if f!=null:
			var maturity:=s+_span(f,raw.crop,stage)
			if raw.last>=maturity or maturity>f.MAX_DAY:return false
			if stage==1 and f.weather_for_day(s)=="Rain" and raw.visits>1:return false
	tier=stage
	built=installed
	cycles=int(raw.cycles)
	in_tier=int(raw.in_tier)
	cut=int(raw.cut)
	crop=raw.crop
	start=int(raw.start)
	visits=int(raw.visits)
	last=int(raw.last)
	auto=raw.auto
	return true
