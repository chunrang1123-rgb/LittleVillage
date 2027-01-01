extends RefCounted
## The place and visiting hours are Solnae game rules. No map RNG or combat.
## Each ID owns its first sighting day, most recent day, minute and distinct days.
const IDS:=["dog","chipmunk","hare","pheasant","deer","raccoon","marten","goral","badger","cat","otter","monkey"]
const NAMES:=["마을 개 · 누렁이","다람쥐","멧토끼","꿩","고라니","너구리","담비","산양","오소리","삵","수달","달 건지는 원숭이"]
const ZONES:=["뒷산 초입","뒷산 첫 갈림길","뒷산 서쪽 풀밭","뒷산 북동쪽 숲 끝","뒷산 고개 아래","뒷산 남쪽 다리","깊은 산 들머리","깊은 산 북쪽 너럭바위","깊은 산 서남쪽 흙길","깊은 산 동쪽 숲","깊은 산 솔비폭포","뒷산 달비연못"]
const CLUES:=["낮에 농장 길목을 지켜요.","겨울 빼고 낮에 솔밭을 살펴요.","새벽 첫 해와 저물녘을 노려요.","해가 떠 있을 때 풀숲을 보세요.","이른 아침이나 해 질 무렵에 만나요.","어두워지면 다리 서쪽을 봐요.","낮에 남쪽으로 조금만 걸어 보세요.","날이 밝을 때 돌비탈을 살펴요.","아침 일찍 또는 늦은 오후에 나와요.","해가 지면 광산 아래를 살펴요.","이른 아침과 저녁에 물가로 와요.","계절마다 14~16일, 밤 7시부터예요."]
const STORIES:=[
 ["밥그릇 소리만 나면 산을 내려간단다.","오늘은 내 발소리에도 꼬리가 먼저 흔들렸다."],
 ["도토리가 뺨 한쪽으로 쏙 들어갔다.","아직 한쪽 볼은 비어 있다."],
 ["풀잎 사이로 귀 두 개가 돌아갔다.","내가 멈추자 토끼도 걸음을 멈췄다."],
 ["풀숲이 들썩이더니 붉은 얼굴이 쏙.","긴 꼬리만 한참 뒤에야 풀밭을 빠져나왔다."],
 ["바람이 불어도 두 귀는 이쪽을 향한다.","눈이 마주쳤다. 먼저 고개를 숙인 건 나였다."],
 ["다리 밑을 기웃거리다 물소리에 멈칫한다.","눈가의 검은 털 때문에 꼭 가면을 쓴 것 같다."],
 ["나무 그늘 사이로 노란 목도리가 스쳤다.","돌 하나를 넘는 사이 벌써 저만치 가 있다."],
 ["앞발 두 개가 바위 턱을 가볍게 짚었다.","발 디딜 자리를 고르는 눈이 나보다 훨씬 빠르다."],
 ["코끝이 흙에 닿을 듯 말 듯 움직인다.","지나간 자리에 작은 구덩이가 남았다."],
 ["마른 잎 위를 저리 조용히 걸을 수 있을까.","풀잎 사이로 등 위의 점들이 하나씩 사라졌다."],
 ["잔물결 끝에서 콧등이 불쑥 솟았다.","폭포 소리 사이로 퐁, 다시 물에 드는 소리."],
 ["물에 뜬 달을 두 손으로 건지려 한다.","손을 펼칠 때마다 달이 산산이 반짝인다."]]
const HOME:=[Vector2(246,271),Vector2(613,178),Vector2(185,420),Vector2(1114,181),Vector2(1197,421),Vector2(742,410),Vector2(406,373),Vector2(898,155),Vector2(478,620),Vector2(1718,419),Vector2(1518,908),Vector2(705,774)]
const START:=[6,6,6,6,6,18,6,6,6,18,6,19]
const STOP:=[19,18,10,18,10,26,18,19,10,26,10,24]
const EVENING:={2:16,4:16,8:16,10:16}
var entries:Dictionary={}

static func zone(i:int)->String:
	return "backmountain" if i<=5 or i==11 else "range"

static func appears(i:int,day:int,minute:int)->bool:
	if i==1 and ((day-1)%112)>=84:return false
	if i==11 and (day-1)%28+1 not in [14,15,16]:return false
	var h:=floori(minute/60.0)
	if h<2:h+=24
	return h>=START[i] and h<STOP[i] or (i in EVENING and h>=EVENING[i] and h<21)

func observe(i:int,farm)->bool:
	if i<0 or i>=IDS.size() or not appears(i,farm.day,farm.minute_of_day):return false
	var id:String=IDS[i]
	var a:Array=entries.get(id,[farm.day,0,0,0])
	if a[1]==farm.day:return false
	entries[id]=[a[0],farm.day,farm.minute_of_day,a[3]+1]
	return true

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()>IDS.size():return false
	var valid:={}
	for id in data:
		if not id is String or not id in IDS:return false
		var row:Variant=data[id]
		if not row is Array or row.size()!=4:return false
		for value in row:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(value) or value<0 or value>4000000 or floor(value)!=value:return false
		var start:=int(row[0])
		var last:=int(row[1])
		var minute:=int(row[2])
		var days:=int(row[3])
		if start<1 or last>day or days<1 or days>last-start+1 or (start==last)!=(days==1):return false
		if minute>=1440 or minute>=120 and minute<360:return false
		var i:=IDS.find(id)
		if not appears(i,last,minute) or not appears(i,start,START[i]*60):return false
		valid[id]=[start,last,minute,days]
	entries=valid
	return true
