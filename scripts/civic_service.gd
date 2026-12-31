extends RefCounted
## One ledger for counter visits and the carrier's hand deliveries.
## An absolute day represents the most recent successful visit, never a preview.
const TITLES := ["귀농 지원","소포 수령","공동 구매","산불 예방","순찰 협력","외래 진료"]
const HOURS := ["09:00~18:00","09:00~18:00","09:00~16:00","24시간","24시간","24시간"]
const CLOSE := [1080,1080,960,0,0,0]
const PERIOD := [28,7,1,1,1,1]
const FATIGUE := 18
const MAX_DAY := 4_000_000
const SEEDS := {"Spring":"potato","Summer":"corn","Autumn":"buckwheat","Winter":"frostleaf"}
const LESSONS := ["forest","hunt"]
const SERVICE_COST := 4

var sick := false
# Only charity visits are limited at the hospital. Paid treatment stays available.
var _last:Array[int] = [0,0,0,0,0,0]

func new_day(farm)->void:
	var v = farm.vitals
	sick = v.stamina <= 3
	v.refill()
	if sick: v.stamina -= FATIGUE

func empty()->bool:
	return not sick and _last.max()==0

func snapshot()->Dictionary:
	return {"sick":sick,"last":_last.duplicate()}

func restore(data:Variant,day:int=MAX_DAY)->bool:
	if day<1 or day>MAX_DAY or not data is Dictionary or data.size()!=2: return false
	if not data.get("sick") is bool or not data.get("last") is Array or data.last.size()!=TITLES.size(): return false
	var checked:Array[int]=[]
	for value in data.last:
		if not (value is int or value is float) or not is_finite(value) or value<0 or value>day or floorf(value)!=value: return false
		checked.append(int(value))
	sick=data.sick
	_last=checked
	return true

static func is_open(farm,i:int)->bool:
	if i<0 or i>=TITLES.size(): return false
	return CLOSE[i]==0 or (farm.minute_of_day>=540 and farm.minute_of_day<CLOSE[i])

func _used(day:int,i:int)->bool:
	return _last[i]>=day-posmod(day-1,PERIOD[i])

func _stock(farm)->Dictionary:
	var crop:Dictionary=farm.CROPS[SEEDS[farm.season_name()]]
	return {"id":crop.seed,"name":crop.label,"price":roundi(2*crop.seed_price*0.8)}

func _fee(farm)->int:
	var missing:int=farm.vitals.max_health-farm.vitals.health
	return mini(80,missing*3+(FATIGUE if sick else 0))

func _offer(farm,i:int,delivery:bool)->Dictionary:
	var o:={"title":"","hours":"","line1":"","line2":"","action":"","enabled":false}
	if i<0 or i>=TITLES.size():
		o.line2="다시 방문해 주세요."
		return o
	o.title="야간 진료" if i==5 and (farm.minute_of_day>=1080 or farm.minute_of_day<420) else TITLES[i]
	o.hours=HOURS[i]
	var used:=_used(farm.day,i)
	var reason:=""
	match i:
		0:
			o.line1="새로 심을 나무는 어디에 둘까요?"
			o.line2="귀농 지원 · 계절마다 묘목 1그루"
			o.action="묘목 받기"
			if used: reason="이번 철 묘목은 이미 받았어요."
		1:
			o.line1="어머니가 싸 보낸 주먹밥이에요."
			o.line2="매주 보리주먹밥 1개 · 배달과 동일"
			o.action="소포 받기"
			if used: reason="이번 주 소포는 이미 받았어요."
		2:
			var seed:=_stock(farm)
			o.line1="오늘의 공동 구매 · 하루 한 묶음"
			o.line2="%s 씨앗 2개 · 20%% 할인 %d원"%[seed.name,seed.price]
			o.action="씨앗 사기"
			if used: reason="오늘 준비한 씨앗은 다 나갔어요."
			elif farm.coins<seed.price: reason="씨앗 살 돈이 %d원 부족해요."%(seed.price-farm.coins)
		3,4:
			var fire:=i==3
			var job:String=LESSONS[i-3]
			o.line1="뒷산 산불 예방 교육이 있어요." if fire else "밭에 난 멧돼지 발자국을 살펴봐요."
			o.line2="기력 %d 사용 · %s 경험치 +1"%[SERVICE_COST,"임업" if fire else "사냥"]
			o.action="교육 받기" if fire else "순찰 돕기"
			if used: reason="오늘은 고생하셨어요. 내일 또 봬요."
			elif farm.career.xp(job)>=farm.career.MASTERY: reason="이미 이 분야의 달인이에요."
			elif farm.career.daily_left(farm.day)==0 or farm.career.today(job,farm.day)>=farm.career.DAILY: reason="오늘의 숙련 한도에 도달했어요."
			elif not farm.vitals.can_spend(SERVICE_COST): reason="기력이 %d 필요해요. 쉬었다 오세요."%SERVICE_COST
		5:
			var fee:=_fee(farm)
			var missing:int=farm.vitals.max_health-farm.vitals.health
			o.line1="상처 치료 · 체력 +%d"%missing
			if sick:
				var gain:=mini(FATIGUE,farm.vitals.max_stamina-farm.vitals.stamina)
				o.line1="몸살 치료"
				if missing>0: o.line1+=" · 체력 +%d"%missing
				if gain>0: o.line1+=" · 기력 +%d"%gain
			o.action="진료 받기"
			if fee==0:
				o.line1="다친 곳도 없고 몸살 기운도 없어요."
				reason="오늘은 진료가 필요 없어요."
			elif farm.coins>=fee:
				o.line2="진료비 %d원 · 소지금 %d원"%[fee,farm.coins]
			elif used:
				reason="오늘 구호를 썼어요. 진료비 %d원"%fee
			else:
				o.line2="진료비 면제 · 하루 한 번 긴급 구호"
				o.action="구호 받기"
	if not delivery and not is_open(farm,i): reason="창구가 닫혔어요. 내일 만나요." if farm.minute_of_day>=CLOSE[i] else "아침 9시에 문을 열어요."
	o.enabled=reason==""
	if not o.enabled: o.line2=reason
	return o

func status(farm,i:int)->Dictionary:
	return _offer(farm,i,false)

func receive_mail(farm)->String:
	# The carrier can deliver before the post-office counter opens.
	return _claim(farm,1,true)

func use(farm,i:int)->String:
	return _claim(farm,i,false)

func _claim(farm,i:int,delivery:bool)->String:
	var o:=_offer(farm,i,delivery)
	if not o.enabled: return o.line2
	var result:=""
	var full:="가방에 자리를 비우고 다시 와 주세요."
	match i:
		0:
			if not farm.add_item("sapling",1): return full
			result="묘목 한 그루를 받았어요."
		1:
			if not farm.add_item("rice_ball",1): return full
			result="어머니의 소포 · 보리주먹밥 1개"
		2:
			var seed:=_stock(farm)
			if not farm.add_item(seed.id,2): return full
			farm.coins-=seed.price
			result="%s 씨앗 2개를 %d원에 샀어요."%[seed.name,seed.price]
		3,4:
			farm.vitals.spend(SERVICE_COST)
			farm.train_class(LESSONS[i-3])
			result="불씨를 덮는 법을 배웠어요. 임업 +1" if i==3 else "멧돼지 길목에 표식을 세웠어요. 사냥 +1"
		5:
			var fee:=_fee(farm)
			if farm.coins<fee:
				_last[5]=farm.day
				fee=0
			farm.coins-=fee
			farm.vitals.recover(FATIGUE if sick else 0,farm.vitals.max_health,0)
			sick=false
			return "치료를 마쳤어요. 진료비 %d원"%fee if fee>0 else "마을 구호로 무료 치료를 받았어요."
	_last[i]=farm.day
	return result
