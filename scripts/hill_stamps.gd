extends RefCounted
## One impression per place and season. Today's harvest is separate from
## the permanent stamp, and only a completed interaction consumes it.
const Facades=preload("res://scripts/hill_art.gd")
const OUTSIDE:=[Vector2(1108,-2215),Vector2(1804,-2610),Vector2(3626,-2590),Vector2(5606,-2520),Vector2(6382,-2280),Vector2(1961,-2920),Vector2(5883,-2920),Vector2(1772,698),Vector2(2978,1246),Vector2(283,232)]
const NAMES:=["옹달샘","메밀꽃밭","여울다리","들꽃 언덕","소원 돌탑","바람 전망대","은빛 숲 평상","느린 우체통","학교 앞 돌담","마실길 출발대"]
const ACTIONS:=["승차권 찍기","맷돌 돌리기","풍경화 그리기","차 우리기","물조리개 채우기","들꽃밭 채집","물새 촬영","나비 촬영","돌 쌓기","산등성이 촬영","숲에서 쉬기","내일의 나에게","돌 쌓기","산책 지도 받기"]
const SIZE:=14
const WATER:=4
const HERBS:=5
const PHOTO:=[6,7,9]
const STACK:=[8,12]
const DECK:=10
const LETTER:=11
const START:=13
const SEASONS:=["봄","여름","가을","겨울"]
const POST:=["서두르지 말자. 오늘 심은 작은 씨앗도 제때 싹이 트니까.","개울물에 두 발 담그던 그 오후를 잊지 말자.","수확한 기쁨은 이웃과 조금씩 나누면 더 오래가.","눈 아래 묻힌 밭도 봄을 준비하고 있어. 오늘은 푹 쉬자."]
const VISIT_ORDER:=[13,4,0,5,9,1,6,2,7,10,8,3,12,11]
var last:Array[int]=[]
var masks:Array[int]=[]
var mailed:=0

func _init():
	last.resize(SIZE)
	masks.resize(SIZE)

static func title(i:int)->String:
	return Facades.NAMES[i] if i<4 else NAMES[i-4]

static func point(i:int)->Vector2:
	return Facades.FEET[i]+Vector2(0,22) if i<4 else OUTSIDE[i-4]

static func near(p:Vector2)->int:
	for i in SIZE:
		if p.distance_squared_to(point(i))<=34*34:return i
	return -1

func done(day:int,i:int)->bool:
	return i>=0 and i<SIZE and last[i]==day

func count_at(s:int)->int:
	var n:=0
	for val in masks:
		if val&(1<<s):n+=1
	return n

func total()->int:
	return count_at(0)+count_at(1)+count_at(2)+count_at(3)

func finish(f,i:int)->String:
	if i<0 or i>=SIZE:return ""
	var s:int=f._season_index()
	if done(f.day,i):
		if i==WATER and f.frontier:return f.fields.fill(f)
		return "오늘 도장은 이미 찍었어요. 내일 또 들러요."
	var gift:=""
	var label:=""
	var tag:=""
	match i:
		0:
			f.vitals.recover(0,0,4)
			tag="기념 승차권 · 마나 회복"
		1:
			gift="buckwheat_seed"
			label="메밀 씨앗"
		2:
			f.vitals.recover(0,3,6)
			tag="나만의 풍경화 · 체력과 마나 회복"
		3:
			f.vitals.recover(15,0,4)
			tag="따뜻한 차 한 잔 · 기력과 마나 회복"
		WATER:
			tag=f.fields.fill(f) if f.frontier else "시원한 샘물 한 모금"
			f.vitals.recover(6,0,0)
		HERBS:
			gift=f.TrailFood.BASIC[s]
			label=f.TrailFood.ITEMS[gift][0]
		DECK:
			f.vitals.recover(10+2*f.council.levels[2],2,2)
			tag=["산벚이 흩날려요.","매미 소리가 잦아들어요.","낙엽이 발밑에서 바스락거려요.","가지마다 눈꽃이 피었어요."][s]+"  기력 회복"
		LETTER:
			mailed=f.day
			tag="내일 아침에 엽서가 도착해요."
		START:tag="마실 지도 · 목적지를 고르고 Space로 출발해요."
		_:
			f.train_class("forest" if i!=6 else "water")
			tag="마을 풍경을 한 장 남겼어요." if i in PHOTO else "돌탑 세 층에 소원을 빌었어요."
	if gift!="":
		if not f.add_item(gift,1):return "가방을 비운 뒤 다시 오세요. 아직 도장을 찍지 않았어요."
		tag=label+" +1"
	var fresh:bool=(masks[i]&(1<<s))==0
	last[i]=f.day
	masks[i]|=1<<s
	if fresh and count_at(s)==SIZE:
		f.vitals.refill()
		return SEASONS[s]+" 마실길 완주! 14곳의 도장 · 기력, 체력, 마나 모두 회복"
	return tag+("  ·  "+SEASONS[s]+" 도장 %d/14"%count_at(s) if fresh else "")

func letter(day:int)->String:
	if mailed!=day-1 or not mailed:return ""
	return "어제의 내가 보낸 엽서  ·  "+POST[((mailed-1)/28)%4]

func snapshot()->Dictionary:
	return {"last":last.duplicate(),"masks":masks.duplicate(),"mailed":mailed}

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or d.size()!=3:return false
	for k in ["last","masks"]:
		if not d.get(k) is Array or d[k].size()!=SIZE:return false
		for val in d[k]:
			if not (val is int or val is float) or not is_finite(val) or val<0 or val>day and k=="last" or val>15 and k=="masks" or val!=floorf(val):return false
	if not (d.get("mailed") is int or d.get("mailed") is float) or d.mailed!=d.last[LETTER]:return false
	for i in SIZE:
		var t:=int(d.last[i])
		var seen:=int(d.masks[i])
		if (t==0)!=(seen==0):return false
		if t>0:
			var q:=floori((t-1)/28.0)
			if not (seen&(1<<(q%4))) or (q<3 and seen>=(1<<(q+1))):return false
		last[i]=t
		masks[i]=seen
	mailed=last[LETTER]
	return true
