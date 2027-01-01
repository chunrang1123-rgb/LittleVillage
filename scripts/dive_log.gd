extends RefCounted
## Bits are local to one habitat. Only surfacing can add to this journal.
const SITES:=["coast","creek","reservoir","river","dam"]
const NAMES:=["동해 바다숲","골짜기 계곡","산울 호수","솔내강 여울","산울댐 옛터"]
const FINDS:=[
	["붉은불가사리","돌돔 무리","나전 소라"],
	["다슬기","산천어","바위샘"],
	["하얀 수련","비단잉어","나룻배 닻"],
	["돌무더기","쉬리","잠긴 징검다리"],
	["옹기 단지","쏘가리","푸른 종"]
]
const NOTES:=[
	["바위에 붙은 다섯 개의 붉은 팔.","세로줄 무늬가 해초 그림자와 꼭 닮았다.","소라 안쪽에 무지갯빛이 맺혔다."],
	["물살을 피해 돌 밑에 붙어 있다.","분홍 반점 하나가 눈앞을 스쳤다.","바위틈에서 찬 물방울이 솟는다."],
	["수련 잎에 맺힌 기포를 찍었다.","붉은 꼬리가 빛에 반짝였다.","닻고리에 오래된 노끈이 남아 있다."],
	["자갈이 포개져 있다. 손대지 않고 돌아섰다.","옆구리의 금빛 줄이 물살에 일렁였다.","물이 불기 전엔 이 길로 장에 갔단다."],
	["흙에 반쯤 묻힌 항아리에 콩알만 한 조개가 산다.","바위 무늬가 움직이더니 눈을 깜빡였다.","옛 분교의 종이다. 물속에서 아직도 종소리가 들릴까?"]
]
var masks:Array[int]=[0,0,0,0,0]
var sessions:=0
var last_day:=0
var best:=0

func total()->int:
	var n:=0
	for flag in masks:
		for i in 3:n+=int((flag&(1<<i))!=0)
	return n

func rank()->int:
	return total()/5

func kick_delay()->float:
	return 1.35 if rank()>=1 else 1.85

func photo_radius()->float:
	return 72.0 if rank()>=2 else 51.0

func commit(day:int,place:int,photos:int,crystals:int)->void:
	if day<=last_day or place<0 or place>=5 or photos<0 or photos>7 or crystals<0 or crystals>3:return
	if crystals==0 and photos==0:return
	masks[place]|=photos
	sessions+=1
	last_day=day
	best=maxi(best,crystals)

func snapshot()->Dictionary:
	if not sessions:return {}
	return {"masks":masks.duplicate(),"last_day":last_day,"sessions":sessions,"best":best}

func _number(x:Variant,lowest:int,highest:int)->bool:
	return (x is int or x is float) and is_finite(x) and x==floorf(x) and x>=lowest and x<=highest

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary:return false
	if data.is_empty():
		_init_empty()
		return true
	if data.size()!=4 or not data.get("masks") is Array or data.masks.size()!=5:return false
	if not _number(data.get("last_day"),1,day) or not _number(data.get("sessions"),1,data.last_day):return false
	if not _number(data.get("best"),0,3):return false
	var present:=0
	var clean:Array[int]=[]
	for x in data.masks:
		if not _number(x,0,7):return false
		present+=int(x>0)
		clean.append(int(x))
	if present>data.sessions or (not present and not data.best):return false
	masks=clean
	last_day=int(data.last_day)
	sessions=int(data.sessions)
	best=int(data.best)
	return true

func _init_empty()->void:
	masks.fill(0)
	best=0
	sessions=0
	last_day=0
