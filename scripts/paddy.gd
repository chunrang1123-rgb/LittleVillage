extends RefCounted
## One crop per farm year. Paddy stores rice separately from the field bag.
## The mart exchanges the entire lot in one transaction. No menu draws consume RNG.
enum { FALLOW, TRAY, PLANTED, STUBBLE, MULCHED }
const TYPES:=["새벽쌀","달빛찰"]
const FEES:=[180,300]
const PRICE:=[225,310]
const READY:=[60,66]
const GATES:=["물 빼기","얕게","깊게"]
const PLAN:=["못자리","모내기","새끼치기","중간물떼기","이삭 패기","여물기","논 말리기","벼 베기","겨울 갈이"]
const EXPAND:=[0,2400,7800]
const WORK:=[6,12,9,8]
var stage:=FALLOW
var variety:=0
var sow:=0
var planted:=0
var gate:=0
var worked:=0
var fit:=0
var total:=0
var cuts:=0
var tier:=1
var best:=0
var previous:=0
var recovered:=false
var fertile:=false
var rice:=0
var premium:=0

func date(f)->int:
	return (f.day-1)%112+1

func yr(f)->int:
	return (f.day-1)/112+1

func phase_at(d:int,t:int)->int:
	if d>=85:return 8
	if d>=READY[t]:return 7
	if d>=READY[t]-5:return 6
	if d>=51+3*t:return 5
	if d>=38+3*t:return 4
	if d>=30+3*t:return 3
	if d>=9:return 2
	return 0

func phase(f)->int:
	if stage==FALLOW:return 0
	if stage==TRAY:return 1
	if stage>=STUBBLE:return 8
	return phase_at(date(f),variety)

func target(d:int)->int:
	return 0 if d<planted else [0,0,1,0,2,1,0,0,0][phase_at(d,variety)]

func actual(rain:bool)->int:
	# Drainage has priority. An open intake rises one mark in rain.
	return mini(2,gate+int(rain and gate>0))

func quality()->int:
	return roundi(100.0*fit/total) if total else 0

func gates_for(f)->String:
	if stage!=PLANTED:return ""
	return GATES[target(date(f))]

func cost(f,base:int)->int:
	return f.life.cost("farm",maxi(1,base-tier+1),f.progress)

func depth_option(f)->bool:
	return stage==PLANTED and date(f)<READY[variety]

func change(f,setting:int)->String:
	if self!=f.paddy or not depth_option(f) or setting<0 or setting>2:return "모내기부터 벼가 익기 전까지 수문을 조절해요."
	gate=setting
	return "수문을 조절했어요. 비가 오면 열린 물길의 수위가 한 칸 올라요."

func _reap(f,rescue:bool)->void:
	var grade:=quality()
	var extra:int=f.guardians.farming_yield()+f.career.bonus("farm")
	var yield_size:=tier*(7+grade/8+int(fertile)*2+extra+variety*2)
	recovered=rescue
	previous=maxi(1,yield_size/2) if rescue else yield_size
	if grade>=72 and not rescue:premium+=previous
	else:rice+=previous
	best=maxi(best,previous)
	cuts+=1
	stage=STUBBLE
	fertile=false
	gate=0
	worked=f.day

func dawn(f)->void:
	var d:=date(f)
	if d==1:
		fertile=stage==MULCHED
		_reset_field()
	elif d==29 and stage==TRAY:
		_reset_field()
	elif d==85 and stage==PLANTED:
		_reap(f,true)
	elif stage==PLANTED and d<=READY[variety]:
		var rain:bool=f.weather_for_day(f.day-1)=="Rain"
		var intended:=target(d-1)
		var diff:=absi(actual(rain)-intended)
		fit+=maxi(0,2-diff)
		total+=2

func _reset_field()->void:
	stage=FALLOW
	sow=0
	planted=0
	gate=0
	variety=0
	fit=0
	total=0
	worked=0

func explain(f,_choice:int)->String:
	var d:=date(f)
	match stage:
		FALLOW:
			if d>24:return "다음 봄 1~24일에 못자리를 만들어요."
			return "1·2  품종 선택   ·   봄 24일까지 볍씨를 뿌려요."
		TRAY:
			return "봄 %d~28일에 모를 옮겨 심어요."%maxi(9,sow+4)
		PLANTED:
			if d>=READY[variety]:return "가을 28일까지 베세요. 이후엔 이웃이 절반을 건져 줘요."
			var next:int=[0,0,30+3*variety,38+3*variety,51+3*variety,READY[variety]-5,READY[variety]][phase(f)]
			var season:String=["봄","여름","가을"][(next-1)/28]
			var then:String="수확" if next==READY[variety] else GATES[target(next)]
			return "다음 %s %d일  %s  ·  가을 %d일 수확"%[season,(next-1)%28+1,then,READY[variety]-56]
		STUBBLE:
			return "겨울엔 볏짚을 갈아 넣어 내년 수확을 늘려요."
		_:return "겨울 갈이 완료   ·   내년에는 논 한 단마다 두 포 더!"
	return ""

func why(f,choice:int)->String:
	if self!=f.paddy or choice<0 or choice>=TYPES.size():return "밭을 다시 확인해 주세요."
	var d:=date(f)
	match stage:
		FALLOW:
			if d>24:return "다음 봄에 만나요."
			if f.day+READY[choice]-d>f.MAX_DAY:return "수확할 날이 부족해요."
			if f.coins<FEES[choice]*tier:return "볍씨 값이 부족해요."
		TRAY:
			if d<maxi(9,sow+4):return "모가 더 자라야 해요."
		PLANTED:
			if d<READY[variety]:return "수문을 맞추고 가을을 기다려요."
		STUBBLE:
			if d<85:return "겨울에 다시 오세요."
		_:return "논이 봄을 기다려요."
	if not f.vitals.can_spend(cost(f,WORK[stage])):return "기력이 부족해요. 쉬었다 오세요."
	return ""

func perform(f,choice:int)->String:
	var reason:=why(f,choice)
	if reason!="":return reason
	f.vitals.spend(cost(f,WORK[stage]))
	f.train_class("farm",2)
	f.progress.record("farm",2)
	worked=f.day
	match stage:
		FALLOW:
			variety=choice
			sow=date(f)
			stage=TRAY
			f.coins-=FEES[choice]*tier
			return "%s 모판을 채웠어요. 봄 %d~28일에 모내기!"%[TYPES[variety],maxi(9,sow+4)]
		TRAY:
			stage=PLANTED
			planted=date(f)
			gate=1
			return "모내기 완료! 여름 %d일부터 중간물떼기를 해요."%(2+variety*3)
		PLANTED:
			_reap(f,false)
			return "%s %d포 수확!  ·  동쪽 마트에서 P로 납품해요."%["특등미" if quality()>=72 else "쌀",previous]
		_:
			stage=MULCHED
			return "볏짚을 잘게 썰어 논에 갈아 넣었어요."

func expand(f)->String:
	if self!=f.paddy or tier>=3:return "세 단의 다랑논이 모두 열렸어요."
	if cuts<tier or yr(f)<=tier:return "%d년 차부터 수확 경험 %d회가 필요해요."%[tier+1,tier]
	if stage in [TRAY,PLANTED]:return "수확한 뒤에 논을 넓힐 수 있어요."
	if EXPAND[tier]>f.coins:return "개간비가 부족해요."
	f.coins-=EXPAND[tier]
	tier+=1
	return "이웃과 논둑을 쌓아 논을 %d단으로 넓혔어요."%tier

func eat(f)->String:
	if self!=f.paddy or rice+premium<=0:return "곳간에 쌀이 없어요."
	if f.vitals.stamina>=f.vitals.max_stamina and f.vitals.health>=f.vitals.max_health:return "이미 배가 불러요."
	if rice>0:rice-=1
	else:premium-=1
	f.vitals.recover(38,7,0)
	return "갓 지은 솥밥 한 그릇!  ·  기력 38과 체력 7 회복"

func proceeds()->int:
	return rice*PRICE[0]+premium*PRICE[1]

func ship_label()->String:
	return "쌀 %d포  %d원"%[rice+premium,proceeds()] if rice+premium else ""

func ship(f,shop)->String:
	if self!=f.paddy or not f._at_counter(shop,["seeds"]):return "마을 마트에서만 납품할 수 있어요."
	var value:=proceeds()
	if value<=0:return "곳간에 쌀이 없어요."
	if f.coins>f.MAX_COINS-value:return "보유 금액 한도를 확인해 주세요."
	f.coins+=value
	rice=0
	premium=0
	return "다랑논 쌀 납품 완료   +%d원"%value

const KEYS:=["stage","variety","sow","planted","gate","worked","fit","total","cuts","tier","best","previous","rice","premium"]
func snapshot()->Dictionary:
	if not cuts and not stage:return {}
	var out:={"recovered":recovered,"fertile":fertile}
	for k in KEYS:out[k]=get(k)
	return out

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or day<1:return false
	if d.is_empty():return stage==FALLOW and cuts==0
	if d.size()!=KEYS.size()+2 or not d.get("recovered") is bool or not d.get("fertile") is bool:return false
	var y:=(day-1)/112+1
	var pos:=(day-1)%112+1
	var remaining:=y-int(d.get("stage")==FALLOW or d.get("stage")==TRAY or d.get("stage")==PLANTED)
	var limits:=[4,1,24,28,2,day,130,130,remaining,3,100,100,y*100,y*100]
	for j in KEYS.size():
		var v:Variant=d.get(KEYS[j])
		if not (v is float or v is int) or not is_finite(v) or v!=floorf(v) or v<0 or v>limits[j]:return false
	if d.tier<1 or d.tier>y or d.tier>d.cuts+1 or d.fit>d.total or d.previous>d.best:return false
	if d.rice+d.premium>d.cuts*100 or (d.cuts==0)!=(d.previous==0) or (d.cuts==0 and (d.best or d.fertile or d.recovered)):return false
	if d.stage==FALLOW:
		if d.sow or d.worked or d.variety:return false
	elif d.sow<1 or d.sow>pos or d.worked<=day-pos:return false
	if d.stage<=TRAY:
		if d.planted or d.gate or d.total:return false
		if d.stage==TRAY and (pos>28 or d.worked!=day-pos+d.sow):return false
	else:
		if d.planted<maxi(9,int(d.sow)+4) or d.planted>pos:return false
		var ripe:int=READY[int(d.variety)]
		if d.total!=2*(mini(pos,ripe)-int(d.planted)):return false
		if d.stage==PLANTED:
			if pos>=85 or d.worked!=day-pos+d.planted or d.tier>d.cuts+1:return false
		else:
			if d.gate or d.fertile or d.cuts<1 or pos<ripe or d.worked<day-pos+ripe:return false
			if d.stage==MULCHED and d.worked<day-pos+85:return false
			if d.stage==STUBBLE and d.worked>day-pos+85:return false
			if d.recovered and pos<85:return false
	for k in KEYS:set(k,int(d[k]))
	fertile=d.fertile
	recovered=d.recovered
	return true
