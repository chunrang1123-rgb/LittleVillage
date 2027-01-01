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
const Marsh=preload("res://scripts/marsh.gd")
var marsh:=Marsh.new()
# The primary stage stays compatible with farms made before tilling was playable.
var tilled:=false
var leveled:=false
var bundled:=false
var ducks:=false
var hired:=false
var sprayed:=0
var care:=0
const JOBS:=["논갈이","볍씨 파종","써레질","모내기","벼 베기","탈곡","볏짚 갈아 넣기","월동 중"]
const EFFORT:=[7,4,5,12,6,3,8,0]
enum { TILL, SEED, LEVEL, PLANT, CUT, THRESH, COMPOST, REST }

func job()->int:
	if stage==FALLOW:return SEED if tilled else TILL
	if stage==TRAY:return PLANT if leveled else LEVEL
	if stage==PLANTED:return THRESH if bundled else CUT
	return COMPOST if stage==STUBBLE else REST

func heading()->int:
	return 38+3*variety

func problem(f)->int:
	if not depth_option(f):return 0
	var d:=date(f)
	if d>=planted+4 and d<heading():return 1
	if d>=heading()+2 and d<READY[variety]-5:return 2
	return 0

func alert(f)->String:
	var period:=problem(f)
	if period==1:return ("오리 순찰 중" if ducks else "김매기 마침") if care&1 else "피가 자라요"
	if period==2:return "해충 점검 마침" if care&2 else "먹노린재 발견"
	if date(f)<heading():return "모가 뿌리를 내려요"
	if date(f)<heading()+2:return "오리가 돌아갔어요" if hired else "이삭이 패요"
	return "황금빛 들판"

func fee(f,method:int)->int:
	if method==1:return 0 if f.animal_owned(15) else 100
	return 35*tier if method==2 else 0

func care_reason(f,method:int)->String:
	var period:=problem(f)
	if self!=f.paddy or not period or method not in [0,1,2]:return "지금은 논을 살펴보기만 해요."
	if care&period:return "이번 돌봄은 마쳤어요."
	if method==1 and (period!=1 or sprayed>0):return "봄부터 이삭이 패기 전까지만 오리를 풀어요."
	if method==2 and hired:return "올해는 오리 논이라 약을 쓰지 않아요."
	if f.coins<fee(f,method):return "비용이 부족해요. 직접 손볼 수도 있어요."
	if not f.vitals.can_spend(cost(f,[7,3,2][method])):return "쉬고 나서 돌봐 주세요."
	return ""

func tend(f,method:int)->String:
	var why_not:=care_reason(f,method)
	if why_not!="":return why_not
	var period:=problem(f)
	care|=period
	f.coins-=fee(f,method)
	f.vitals.spend(cost(f,[7,3,2][method]))
	f.train_class("farm",1)
	f.progress.record("farm",1)
	if method==1:
		hired=true
		ducks=true
		return "오리가 풀을 먹어요. 이삭이 패면 집으로 돌아가요."
	if method==2:
		sprayed=f.day
		return "방제 완료! 오늘부터 사흘은 논둑 생물을 관찰만 해요."
	return "벼 사이의 피를 뽑았어요!" if period==1 else "먹노린재를 걷어 냈어요!"

func score_today(f)->int:
	var d:=date(f)
	var weeds:=int(d>=heading() and (care&1)==0)
	var pests:=int(d>=READY[variety]-5 and (care&2)==0)
	return maxi(0,quality()-weeds*16-pests*15)

func grade()->int:
	return maxi(0,quality()-int((care&1)==0)*16-int((care&2)==0)*15)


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
	var score:=grade()
	var extra:int=f.guardians.farming_yield()+f.career.bonus("farm")
	var yield_size:=tier*(7+score/8+int(hired)+int(fertile)*2+extra+variety*2)
	recovered=rescue
	previous=maxi(1,yield_size/2) if rescue else yield_size
	if score>=72 and not rescue:premium+=previous
	else:rice+=previous
	best=maxi(best,previous)
	cuts+=1
	stage=STUBBLE
	bundled=false
	fertile=false
	gate=0
	worked=f.day

func dawn(f)->void:
	var d:=date(f)
	if d>=heading():ducks=false
	if d==1:
		fertile=stage==MULCHED
		_reset_field()
	elif d==29 and stage in [TRAY,FALLOW]:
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
	tilled=false
	leveled=false
	bundled=false
	hired=false
	ducks=false
	sprayed=0
	care=0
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
			if not tilled:return "먼저 논을 갈아요. 볍씨는 봄 24일까지 뿌려요."
			return "1·2  품종 선택   ·   봄 24일까지 볍씨를 뿌려요."
		TRAY:
			if not leveled:return "논에 물을 대고 써레로 흙덩이를 부숴요."
			return "봄 %d~28일에 모를 옮겨 심어요."%maxi(9,sow+4)
		PLANTED:
			if bundled:return "볏단을 털어 낟알을 거두면 쌀이 곳간에 들어가요."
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
			if tilled and f.coins<FEES[choice]*tier:return "볍씨 값이 부족해요."
		TRAY:
			if leveled and d<maxi(9,sow+4):return "모가 더 자라야 해요."
		PLANTED:
			if d<READY[variety]:return "수문을 맞추고 가을을 기다려요."
		STUBBLE:
			if d<85:return "겨울에 다시 오세요."
		_:return "논이 봄을 기다려요."
	if not f.vitals.can_spend(cost(f,EFFORT[job()])):return "기력이 부족해요. 쉬었다 오세요."
	return ""

func perform(f,choice:int)->String:
	var reason:=why(f,choice)
	if reason!="":return reason
	f.vitals.spend(cost(f,EFFORT[job()]))
	f.train_class("farm",2)
	f.progress.record("farm",2)
	if job()==TILL:
		tilled=true
		return "논갈이 완료! 모판에 볍씨를 뿌릴 차례예요."
	if job()==LEVEL:
		leveled=true
		return "논바닥이 반듯해졌어요. 봄 %d일부터 모내기!"%maxi(9,sow+4)
	if job()==CUT:
		bundled=true
		return "벼를 베어 여섯 단 묶었어요. 탈곡을 시작해요."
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
			return "%s %d포 수확!  ·  동쪽 마트에서 P로 납품해요."%["특등미" if grade()>=72 else "쌀",previous]
		_:
			stage=MULCHED
			return "볏짚을 잘게 썰어 논에 갈아 넣었어요."

func expand(f)->String:
	if self!=f.paddy or tier>=3:return "세 단의 다랑논이 모두 열렸어요."
	if cuts<tier or yr(f)<=tier:return "%d년 차부터 수확 경험 %d회가 필요해요."%[tier+1,tier]
	if stage==FALLOW and tilled:return "논갈이 전에 논을 넓힐 수 있어요."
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
	var log:=marsh.snapshot()
	if not cuts and not stage and not tilled and log.is_empty():return {}
	var out:={"recovered":recovered,"fertile":fertile}
	for k in KEYS:out[k]=get(k)
	if not log.is_empty():out.marsh=log
	if tilled:out.tasks=[tilled,leveled,bundled,hired,sprayed,care]
	return out

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or day<1:return false
	if d.is_empty():return stage==FALLOW and cuts==0
	if d.size()!=KEYS.size()+2+int(d.has("tasks"))+int(d.has("marsh")) or not d.get("recovered") is bool or not d.get("fertile") is bool:return false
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
	var next_marsh:=Marsh.new()
	if not next_marsh.restore(d.get("marsh",{}),day):return false
	# Already planted v0.3.7 fields carry credit for any care window past its end.
	var h:=38+int(d.variety)*3
	var a:Variant=d.get("tasks",[d.stage>=1,d.stage>=2,false,false,0,(int(pos>=h)+2*int(pos>=READY[int(d.variety)]-5)) if d.stage>=2 else 0])
	if not a is Array or a.size()!=6:return false
	for i in 4:
		if not a[i] is bool:return false
	for i in [4,5]:
		if not (a[i] is int or a[i] is float) or not is_finite(a[i]) or a[i]!=floorf(a[i]) or a[i]<0:return false
	if a[4]>day or a[5]>3:return false
	var mask:=int(a[5])
	if d.stage==0 and a[0] and pos>28:return false
	if not a[0] and (d.stage>0 or d.has("tasks")):return false
	if (a[1] and d.stage==0) or (not a[1] and d.stage>=2):return false
	if a[2] and (d.stage!=2 or pos<READY[int(d.variety)]):return false
	if (a[3] or a[4] or mask) and d.stage<2:return false
	if a[3] and (a[4] or not (mask&1)):return false
	if (mask&1 and pos<d.planted+4) or (mask&2 and pos<h+2):return false
	if a[4]:
		var when:=int(a[4])-day+pos
		if not ((mask&1 and when>=d.planted+4 and when<h) or (mask&2 and when>=h+2 and when<READY[int(d.variety)]-5)):return false
	tilled=a[0]
	leveled=a[1]
	bundled=a[2]
	hired=a[3]
	ducks=hired and pos<h
	sprayed=int(a[4])
	care=mask
	marsh=next_marsh
	for k in KEYS:set(k,int(d[k]))
	fertile=d.fertile
	recovered=d.recovered
	return true
